
HealDAO is a decentralized autonomous organization (DAO) focused on funding mental health communities and wellness initiatives through blockchain technology. This smart contract enables transparent, community-driven funding decisions for mental health projects, therapist grants, and wellness programs.

## Features

### Core Functionality

- **Proposal System**: Community members can create funding proposals for mental health initiatives
- **Voting Mechanism**: Token holders can vote on proposals with weighted voting power
- **Treasury Management**: Secure management of DAO funds with transparent tracking
- **Membership System**: Track active members and their participation
- **Grant Distribution**: Automated distribution of approved funds to beneficiaries
- **Proposal Lifecycle**: Complete workflow from submission to execution or rejection

### Key Components

1. **Proposals**: Create and manage funding requests with details, amounts, and timelines
2. **Voting**: Democratic decision-making with configurable quorum requirements
3. **Treasury**: Track deposits, withdrawals, and fund allocation
4. **Members**: Manage voting power and participation tracking
5. **Governance**: Configurable parameters for proposal thresholds and voting periods

## Technical Specifications

- **Language**: Clarity (Smart Contract Language for Stacks Blockchain)
- **Contract Type**: Single contract implementation
- **No External Dependencies**: Self-contained logic without cross-contract calls or traits

## Contract Features

### Data Structures

- Proposal tracking with status management
- Member registry with voting power
- Vote records for transparency
- Treasury balance tracking

### Public Functions

- `create-proposal`: Submit new funding proposals
- `vote-on-proposal`: Cast votes on active proposals
- `execute-proposal`: Execute approved proposals
- `deposit-funds`: Add funds to the DAO treasury
- `register-member`: Join the DAO as a member
- `update-voting-power`: Adjust member voting influence

### Read-Only Functions

- `get-proposal`: Retrieve proposal details
- `get-member-info`: View member data
- `get-treasury-balance`: Check available funds
- `get-vote`: View voting records
- `can-execute`: Check if proposal is ready for execution

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Navigate to project directory
cd healdao

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Validate contracts
clarinet check

# Run the console
clarinet console
```

## Usage Examples

### Creating a Proposal

```clarity
(contract-call? .healdao create-proposal 
  "Mental Health App Development" 
  u1000000 
  tx-sender 
  u100)
```

### Voting on a Proposal

```clarity
(contract-call? .healdao vote-on-proposal u1 true)
```

### Depositing Funds

```clarity
(contract-call? .healdao deposit-funds u5000000)
```

## Governance Parameters

- **Quorum Requirement**: Minimum votes needed for proposal passage
- **Voting Period**: Duration proposals remain open for voting
- **Execution Delay**: Time between approval and execution
- **Minimum Proposal Amount**: Threshold for funding requests

## Security Considerations

- All funds are held in contract treasury
- Only approved proposals can withdraw funds
- Voting power prevents single-entity control
- Transparent audit trail for all transactions

## Project Structure

```
healdao/
├── contracts/
│   └── healdao.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

HealDAO welcomes contributions focused on mental health and wellness funding. Please ensure all code is logically correct, syntactically valid, and passes `clarinet check` before submission.

## License

MIT License

## Support

For mental health support and wellness resources, this DAO aims to fund community-driven initiatives that make a real difference in people's lives.

---

**Built with Clarinet | Powered by Stacks Blockchain**
