# TreasuryChoice

TreasuryChoice is a community-driven platform for decentralized fund management and grant approvals built on the Stacks blockchain. This smart contract enables communities to manage treasuries, create funding proposals, vote on grants, and distribute funds in a fully decentralized manner.

## Features

- **Community Treasury Management**: Secure STX token storage and management
- **Proposal System**: Create detailed funding proposals with customizable voting periods
- **Democratic Voting**: Member-based voting with configurable voting power
- **Quorum & Approval Thresholds**: Ensures proposals meet participation and approval requirements
- **Transaction Logging**: Complete audit trail of all treasury activities
- **Member Management**: Add new members with specified voting power
- **Automated Execution**: Execute approved proposals automatically once voting concludes

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Token Standard**: STX (native Stacks tokens)

### Key Parameters

- **Minimum Voting Period**: 144 blocks (~1 day)
- **Maximum Voting Period**: 1008 blocks (~1 week)
- **Quorum Threshold**: 50% participation required
- **Approval Threshold**: 60% approval required
- **Maximum Voting Power**: 100 per member

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for development tools)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TreasuryChoice
```

2. Navigate to the contract directory:
```bash
cd TreasuryChoice_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Initialize the Contract

```clarity
;; Initialize the treasury (contract owner only)
(contract-call? .TreasuryChoice initialize)
```

### Add Members

```clarity
;; Add a new member with voting power
(contract-call? .TreasuryChoice add-member 'SP1234567890ABCDEF123456789 u75)
```

### Deposit Funds

```clarity
;; Deposit STX to the treasury
(contract-call? .TreasuryChoice deposit u1000000) ;; 1 STX in microSTX
```

### Create Proposal

```clarity
;; Create a funding proposal
(contract-call? .TreasuryChoice create-proposal
  'SP1RECIPIENT123456789 ;; recipient
  u500000                ;; amount (0.5 STX)
  "Community Event"      ;; title
  "Funding for community meetup and developer workshop" ;; description
  u288)                  ;; voting period (2 days)
```

### Vote on Proposal

```clarity
;; Vote on a proposal (true = support, false = against)
(contract-call? .TreasuryChoice vote u1 true)
```

### Execute Proposal

```clarity
;; Execute a passed proposal after voting period ends
(contract-call? .TreasuryChoice execute-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
Initializes the contract and sets the deployer as the first member with full voting power.
- **Access**: Contract owner only
- **Returns**: `(ok true)` on success

#### `add-member(new-member principal, voting-power uint)`
Adds a new member to the treasury with specified voting power.
- **Access**: Existing members only
- **Parameters**:
  - `new-member`: Principal address of the new member
  - `voting-power`: Voting power (1-100)
- **Returns**: `(ok true)` on success

#### `deposit(amount uint)`
Deposits STX tokens to the treasury.
- **Access**: Anyone
- **Parameters**:
  - `amount`: Amount in microSTX to deposit
- **Returns**: `(ok true)` on success

#### `create-proposal(recipient, amount, title, description, voting-period)`
Creates a new funding proposal.
- **Access**: Members only
- **Parameters**:
  - `recipient`: Principal to receive funds
  - `amount`: Amount in microSTX to request
  - `title`: Proposal title (max 100 characters)
  - `description`: Proposal description (max 500 characters)
  - `voting-period`: Duration in blocks (144-1008)
- **Returns**: Proposal ID on success

#### `vote(proposal-id uint, support bool)`
Casts a vote on a proposal.
- **Access**: Members only
- **Parameters**:
  - `proposal-id`: ID of the proposal to vote on
  - `support`: true for support, false for opposition
- **Returns**: `(ok true)` on success

#### `execute-proposal(proposal-id uint)`
Executes a proposal that has passed voting requirements.
- **Access**: Anyone (after voting period ends)
- **Parameters**:
  - `proposal-id`: ID of the proposal to execute
- **Returns**: `(ok true)` on success

### Read-Only Functions

#### `get-proposal(proposal-id uint)`
Returns proposal details by ID.

#### `is-member(user principal)`
Checks if a user is a treasury member.

#### `get-voting-power(user principal)`
Returns the voting power of a member.

#### `get-treasury-balance()`
Returns the current treasury balance.

#### `get-total-members()`
Returns the total number of members.

#### `get-proposal-count()`
Returns the total number of proposals created.

#### `has-voted(proposal-id uint, user principal)`
Checks if a user has voted on a specific proposal.

#### `get-vote(proposal-id uint, user principal)`
Returns vote details for a user on a proposal.

#### `is-proposal-passed(proposal-id uint)`
Checks if a proposal meets quorum and approval thresholds.

#### `get-treasury-transaction(tx-id uint)`
Returns details of a treasury transaction.

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and initialize:
```clarity
::deploy_contracts
(contract-call? .TreasuryChoice initialize)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p mainnet
```

## Security Notes

### Smart Contract Security

- **Access Control**: Functions are protected with member-only access where appropriate
- **Input Validation**: All inputs are validated for type and range
- **State Consistency**: Contract state is maintained consistently across operations
- **Reentrancy Protection**: Functions use proper state updates before external calls

### Operational Security

- **Voting Power Distribution**: Carefully consider voting power allocation among members
- **Proposal Review**: Thoroughly review all proposals before voting
- **Treasury Management**: Monitor treasury balance and transaction history regularly
- **Member Vetting**: Ensure new members are trustworthy before adding them

### Known Limitations

- **Voting Power Calculation**: Current implementation uses simplified voting power calculation
- **Member Removal**: No mechanism exists to remove members once added
- **Proposal Modification**: Proposals cannot be modified after creation
- **Emergency Controls**: No emergency pause or upgrade mechanisms

### Best Practices

1. **Start Small**: Begin with small treasury amounts and simple proposals
2. **Clear Governance**: Establish clear governance rules before deployment
3. **Regular Audits**: Regularly review treasury transactions and member activity
4. **Backup Plans**: Have contingency plans for various scenarios
5. **Documentation**: Maintain detailed records of all governance decisions

## Error Codes

- `u100`: Unauthorized access
- `u101`: Proposal not found
- `u102`: Proposal expired
- `u103`: Proposal already executed
- `u104`: Insufficient funds
- `u105`: Already voted
- `u106`: Invalid amount
- `u107`: Proposal not passed
- `u108`: Voting period still active

## Contributing

This project follows standard smart contract development practices. When contributing:

1. Ensure all tests pass
2. Follow Clarity coding standards
3. Update documentation for any new features
4. Consider security implications of changes

## License

This project is provided as-is for educational and development purposes. Use at your own risk and ensure proper auditing before production deployment.