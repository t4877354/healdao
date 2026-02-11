;; HealDAO - Blockchain Wellness DAO
;; A decentralized autonomous organization for funding mental health communities

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-invalid-proposal (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-cannot-execute (err u106))
(define-constant err-already-executed (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-member-exists (err u109))
(define-constant err-voting-period-ended (err u110))
(define-constant err-quorum-not-met (err u111))

;; Governance parameters
(define-constant minimum-quorum u50) ;; 50 votes minimum
(define-constant voting-period u144) ;; ~1 day in blocks
(define-constant execution-delay u10) ;; blocks before execution
(define-constant min-proposal-amount u1000) ;; minimum microSTX

;; Data Variables
(define-data-var treasury-balance uint u0)
(define-data-var proposal-count uint u0)
(define-data-var member-count uint u0)
(define-data-var total-voting-power uint u0)

;; Data Maps

;; Proposal data structure
(define-map proposals
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount: uint,
    beneficiary: principal,
    proposer: principal,
    yes-votes: uint,
    no-votes: uint,
    created-at: uint,
    voting-ends-at: uint,
    executed: bool,
    approved: bool,
    active: bool
  }
)

;; Member data structure
(define-map members
  principal
  {
    voting-power: uint,
    joined-at: uint,
    proposals-created: uint,
    votes-cast: uint,
    active: bool
  }
)

;; Vote tracking
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint, voted-at: uint }
)

;; Proposal supporters tracking
(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  bool
)

;; Private Functions

(define-private (calculate-quorum (yes-votes uint) (no-votes uint))
  (>= (+ yes-votes no-votes) minimum-quorum)
)

(define-private (has-majority (yes-votes uint) (no-votes uint))
  (> yes-votes no-votes)
)

(define-private (is-voting-active (ends-at uint))
  (<= stacks-block-height ends-at)
)

;; Read-only Functions

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

(define-read-only (get-member-count)
  (ok (var-get member-count))
)

(define-read-only (get-total-voting-power)
  (ok (var-get total-voting-power))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (can-execute (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (ok (and
      (not (get executed proposal))
      (get approved proposal)
      (not (get active proposal))
      (>= (var-get treasury-balance) (get amount proposal))
    ))
    (ok false)
  )
)

(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (ok {
      active: (get active proposal),
      executed: (get executed proposal),
      approved: (get approved proposal),
      yes-votes: (get yes-votes proposal),
      no-votes: (get no-votes proposal),
      quorum-met: (calculate-quorum (get yes-votes proposal) (get no-votes proposal))
    })
    err-invalid-proposal
  )
)

;; Public Functions

;; Register a new member
(define-public (register-member (initial-voting-power uint))
  (let
    (
      (caller tx-sender)
      (existing-member (map-get? members caller))
    )
    (asserts! (is-none existing-member) err-member-exists)
    (asserts! (> initial-voting-power u0) err-invalid-amount)
    
    (map-set members caller {
      voting-power: initial-voting-power,
      joined-at: stacks-block-height,
      proposals-created: u0,
      votes-cast: u0,
      active: true
    })
    
    (var-set member-count (+ (var-get member-count) u1))
    (var-set total-voting-power (+ (var-get total-voting-power) initial-voting-power))
    (ok true)
  )
)

;; Create a new funding proposal
(define-public (create-proposal 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (amount uint)
    (beneficiary principal)
  )
  (let
    (
      (caller tx-sender)
      (new-proposal-id (+ (var-get proposal-count) u1))
      (member-data (unwrap! (map-get? members caller) err-not-member))
    )
    (asserts! (get active member-data) err-not-member)
    (asserts! (>= amount min-proposal-amount) err-invalid-amount)
    
    (map-set proposals new-proposal-id {
      title: title,
      description: description,
      amount: amount,
      beneficiary: beneficiary,
      proposer: caller,
      yes-votes: u0,
      no-votes: u0,
      created-at: stacks-block-height,
      voting-ends-at: (+ stacks-block-height voting-period),
      executed: false,
      approved: false,
      active: true
    })
    
    (map-set members caller
      (merge member-data { proposals-created: (+ (get proposals-created member-data) u1) })
    )
    
    (var-set proposal-count new-proposal-id)
    (ok new-proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (member-data (unwrap! (map-get? members caller) err-not-member))
      (voter-power (get voting-power member-data))
    )
    (asserts! (get active member-data) err-not-member)
    (asserts! (get active proposal) err-proposal-not-active)
    (asserts! (is-voting-active (get voting-ends-at proposal)) err-voting-period-ended)
    (asserts! (not (has-voted proposal-id caller)) err-already-voted)
    
    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: caller }
      { vote: vote-yes, voting-power: voter-power, voted-at: stacks-block-height }
    )
    
    (map-set proposal-votes
      { proposal-id: proposal-id, voter: caller }
      true
    )
    
    ;; Update proposal vote counts
    (if vote-yes
      (map-set proposals proposal-id
        (merge proposal { yes-votes: (+ (get yes-votes proposal) voter-power) })
      )
      (map-set proposals proposal-id
        (merge proposal { no-votes: (+ (get no-votes proposal) voter-power) })
      )
    )
    
    ;; Update member stats
    (map-set members caller
      (merge member-data { votes-cast: (+ (get votes-cast member-data) u1) })
    )
    
    (ok true)
  )
)

;; Finalize voting on a proposal
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (yes-votes (get yes-votes proposal))
      (no-votes (get no-votes proposal))
    )
    (asserts! (get active proposal) err-proposal-not-active)
    (asserts! (not (is-voting-active (get voting-ends-at proposal))) err-voting-period-ended)
    
    (let
      (
        (quorum-met (calculate-quorum yes-votes no-votes))
        (majority-yes (has-majority yes-votes no-votes))
        (approved (and quorum-met majority-yes))
      )
      (map-set proposals proposal-id
        (merge proposal {
          active: false,
          approved: approved
        })
      )
      (ok approved)
    )
  )
)

;; Execute an approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (amount (get amount proposal))
      (beneficiary (get beneficiary proposal))
    )
    (asserts! (not (get executed proposal)) err-already-executed)
    (asserts! (get approved proposal) err-cannot-execute)
    (asserts! (not (get active proposal)) err-proposal-not-active)
    (asserts! (>= (var-get treasury-balance) amount) err-insufficient-funds)
    
    ;; Transfer funds to beneficiary
    (try! (as-contract (stx-transfer? amount tx-sender beneficiary)))
    
    ;; Update treasury and proposal status
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (map-set proposals proposal-id
      (merge proposal { executed: true })
    )
    
    (ok true)
  )
)

;; Deposit funds to the DAO treasury
(define-public (deposit-funds (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Update member voting power (owner only)
(define-public (update-voting-power (member principal) (new-power uint))
  (let
    (
      (member-data (unwrap! (map-get? members member) err-not-member))
      (old-power (get voting-power member-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-power u0) err-invalid-amount)
    
    (map-set members member
      (merge member-data { voting-power: new-power })
    )
    
    (var-set total-voting-power
      (+ (- (var-get total-voting-power) old-power) new-power)
    )
    (ok true)
  )
)

;; Deactivate a member (owner only)
(define-public (deactivate-member (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members member) err-not-member))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set members member
      (merge member-data { active: false })
    )
    (ok true)
  )
)

;; Reactivate a member (owner only)
(define-public (reactivate-member (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members member) err-not-member))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set members member
      (merge member-data { active: true })
    )
    (ok true)
  )
)

;; title: healdao
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

