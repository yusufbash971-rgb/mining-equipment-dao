A blockchain-based system enabling collective ownership and operation of cryptocurrency mining hardware through pooled capital and automated profit distribution.

## Overview

This smart contract establishes a decentralized autonomous organization where members contribute funds to acquire mining equipment, collectively govern the operation, and receive proportional returns from mining activities.

## Core Functionality

### Capital Formation
- Members deposit STX tokens to join the DAO
- Contributions tracked individually for proportional ownership calculation
- Minimum threshold required before equipment purchase authorization
- Real-time tracking of total pooled capital

### Equipment Acquisition
- Proposal system for specific mining hardware purchases
- Voting mechanism weighted by ownership percentage
- Approval threshold requirement before fund release
- Purchase records maintain transparency

### Revenue Distribution
- Mining revenue deposited into contract treasury
- Automated calculation of member share based on ownership percentage
- Withdrawal function for members to claim accumulated earnings
- Historical tracking of all distributions

### Governance
- Member voting on operational decisions
- Equipment maintenance fund allocation
- Proposal creation and voting periods
- Emergency pause mechanism for security

## Key Features

- **Proportional Ownership**: Share calculation based on capital contribution
- **Transparent Accounting**: All transactions recorded on-chain
- **Democratic Control**: One token equals one vote
- **Automated Payouts**: Smart contract handles distribution logic
- **Operational Flexibility**: Governance adjusts to changing conditions

## Contract Functions

### Member Operations
- `deposit-capital`: Add funds to personal stake
- `withdraw-earnings`: Claim accumulated mining profits
- `get-ownership-percentage`: View current ownership share
- `get-claimable-amount`: Check available earnings

### Administrative Operations
- `propose-equipment-purchase`: Submit hardware acquisition proposal
- `vote-on-proposal`: Cast vote on active proposal
- `execute-purchase`: Finalize approved equipment buy
- `deposit-mining-revenue`: Add mining earnings to treasury

### Query Functions
- `get-member-info`: Retrieve member statistics
- `get-dao-stats`: View overall DAO metrics
- `get-proposal-details`: Check proposal information
- `get-total-treasury`: See current fund balance

## Technical Specifications

- Written in Clarity smart contract language
- Deployed on Stacks blockchain
- No external dependencies or trait requirements
- Gas-optimized operations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with STX tokens

### Setup
```bash
clarinet check
clarinet test
clarinet console
```

### Deployment
```bash
clarinet deploy
```

## Security Considerations

- Ownership calculations use precise percentage tracking
- Re-entrancy protection on withdrawal functions
- Time-locks on proposal execution
- Admin functions restricted to contract deployer
- Pause functionality for emergency situations

## Development

Built using Clarinet development toolkit with comprehensive testing suite and local simulation environment.

## License

MIT License
