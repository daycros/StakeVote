# StakeVote

A decentralized stake-based decision protocol for crypto community coordination on the Stacks blockchain. StakeVote enables democratic governance through proportional voting power based on staked STX tokens.

## Overview

StakeVote is a smart contract that implements a transparent voting system where participants stake STX tokens to gain voting power. The more tokens staked, the greater the influence in proposal decisions. This creates an incentive-aligned governance mechanism where stakeholders have proportional say in community decisions.

## Features

- **Token Staking**: Stake and unstake STX tokens with transparent tracking
- **Proposal Creation**: Create governance proposals with title and description (requires minimum stake)
- **Weighted Voting**: Vote on proposals with voting power proportional to staked amount
- **Time-Bound Voting**: Automatic voting period enforcement (approximately 1 week)
- **Proposal Execution**: Track proposal status and execution after voting ends
- **Vote Transparency**: Public visibility of all votes, proposals, and results
- **Double-Vote Prevention**: Built-in protection against voting multiple times on the same proposal
- **Stake Management**: Flexible staking and unstaking without losing voting history

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| MIN_PROPOSAL_STAKE | 1 STX (1,000,000 micro-STX) | Minimum stake required to create proposals |
| VOTING_PERIOD | 1,008 blocks | Voting duration (~1 week at 10 min/block) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Unauthorized operation |
| u101 | ERR_INSUFFICIENT_STAKE | Insufficient staked amount |
| u102 | ERR_PROPOSAL_NOT_FOUND | Proposal does not exist |
| u103 | ERR_VOTING_ENDED | Voting period has ended |
| u104 | ERR_VOTING_NOT_ENDED | Voting period still active |
| u105 | ERR_ALREADY_VOTED | User has already voted |
| u106 | ERR_INVALID_AMOUNT | Invalid amount specified |
| u107 | ERR_PROPOSAL_ALREADY_EXECUTED | Proposal already executed |
| u108 | ERR_NO_STAKE | No stake found for user |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd StakeVote
```

2. Navigate to the contract directory:
```bash
cd StakeVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Staking STX

Stake tokens to gain voting power:

```clarity
;; Stake 10 STX (10,000,000 micro-STX)
(contract-call? .StakeVote stake u10000000)
```

### Creating a Proposal

Create a governance proposal (requires minimum 1 STX staked):

```clarity
(contract-call? .StakeVote create-proposal
    "Increase community treasury allocation"
    "Proposal to allocate 10% of protocol fees to community development fund for Q1 2024")
```

### Voting on a Proposal

Cast your vote (voting power equals your staked amount):

```clarity
;; Vote FOR proposal #1
(contract-call? .StakeVote vote u1 true)

;; Vote AGAINST proposal #2
(contract-call? .StakeVote vote u2 false)
```

### Checking Proposal Status

View proposal details and results:

```clarity
;; Get proposal information
(contract-call? .StakeVote get-proposal u1)

;; Check if proposal passed
(contract-call? .StakeVote proposal-passed u1)

;; Get detailed results
(contract-call? .StakeVote get-proposal-result u1)
```

### Unstaking STX

Withdraw staked tokens:

```clarity
;; Unstake 5 STX (5,000,000 micro-STX)
(contract-call? .StakeVote unstake u5000000)
```

## Contract Functions Documentation

### Public Functions

#### `stake`
Stakes STX tokens to gain voting power.

**Parameters:**
- `amount` (uint): Amount of STX to stake in micro-STX

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .StakeVote stake u5000000)
```

---

#### `unstake`
Withdraws staked STX tokens.

**Parameters:**
- `amount` (uint): Amount of STX to unstake in micro-STX

**Returns:** `(response bool uint)`

**Requirements:**
- User must have sufficient staked amount
- Amount must be greater than 0

---

#### `create-proposal`
Creates a new governance proposal.

**Parameters:**
- `title` (string-ascii 100): Proposal title
- `description` (string-ascii 500): Detailed proposal description

**Returns:** `(response uint uint)` - Returns the new proposal ID

**Requirements:**
- User must have at least MIN_PROPOSAL_STAKE (1 STX) staked

**Example:**
```clarity
(contract-call? .StakeVote create-proposal
    "Protocol Upgrade V2"
    "Implement new features including advanced delegation and quadratic voting")
```

---

#### `vote`
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id` (uint): The ID of the proposal to vote on
- `vote-for` (bool): true for YES, false for NO

**Returns:** `(response bool uint)`

**Requirements:**
- User must have staked tokens (voting power > 0)
- Voting period must still be active
- User cannot have already voted on this proposal

**Example:**
```clarity
(contract-call? .StakeVote vote u1 true)
```

---

#### `execute-proposal`
Marks a proposal as executed after voting ends.

**Parameters:**
- `proposal-id` (uint): The ID of the proposal to execute

**Returns:** `(response bool uint)`

**Requirements:**
- Voting period must have ended
- Proposal must not already be executed

---

### Read-Only Functions

#### `get-stake`
Returns the staked amount for a user.

**Parameters:**
- `user` (principal): The user's principal address

**Returns:** `uint` - Staked amount in micro-STX

---

#### `get-stake-details`
Returns detailed stake information for a user.

**Parameters:**
- `user` (principal): The user's principal address

**Returns:** `(optional { amount: uint, staked-at: uint })`

---

#### `get-proposal`
Returns full proposal details.

**Parameters:**
- `proposal-id` (uint): The proposal ID

**Returns:** `(optional { proposer: principal, title: string-ascii, description: string-ascii, start-block: uint, end-block: uint, votes-for: uint, votes-against: uint, executed: bool })`

---

#### `get-proposal-count`
Returns the total number of proposals created.

**Returns:** `(response uint uint)`

---

#### `get-user-vote`
Returns a user's vote on a specific proposal.

**Parameters:**
- `proposal-id` (uint): The proposal ID
- `voter` (principal): The voter's principal address

**Returns:** `(optional { vote-for: bool, voting-power: uint })`

---

#### `proposal-passed`
Checks if a proposal passed (more votes for than against).

**Parameters:**
- `proposal-id` (uint): The proposal ID

**Returns:** `(response bool uint)`

---

#### `get-proposal-result`
Returns comprehensive proposal results and status.

**Parameters:**
- `proposal-id` (uint): The proposal ID

**Returns:** `(response { votes-for: uint, votes-against: uint, passed: bool, ended: bool, executed: bool } uint)`

## Deployment Guide

### Development Network (Devnet)

1. Start a local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on [Stacks Explorer (Testnet)](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment

After deployment, note the contract address and update your frontend/integration code:

```clarity
;; Contract address format
'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.StakeVote
```

## Development Workflow

### Running Tests

```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check

# Open Clarinet console
clarinet console
```

### Local Development

Use Clarinet console for interactive testing:

```bash
clarinet console
```

Example console commands:
```clarity
;; Deploy contract
(contract-call? .StakeVote stake u10000000)

;; Check results
(contract-call? .StakeVote get-stake tx-sender)
```

## Security Notes

### Audit Status
This contract has not undergone a professional security audit. Use at your own risk.

### Security Considerations

1. **Stake Locking**: Staked tokens are transferred to the contract. Ensure the unstake function works correctly before staking large amounts.

2. **Voting Power Snapshot**: Voting power is calculated at the time of voting, not at proposal creation. Users can stake more tokens and vote with increased power.

3. **No Vote Changes**: Once cast, votes cannot be changed or revoked. Review proposals carefully before voting.

4. **Proposal Execution**: The `execute-proposal` function only marks proposals as executed. It does not implement on-chain execution of proposal actions.

5. **Block Time Variation**: Voting periods are based on block heights. Actual time may vary based on network conditions.

6. **Integer Overflow**: Clarity prevents integer overflow, but be aware of maximum uint values when staking large amounts.

### Best Practices

- **Start Small**: Test with small amounts on devnet/testnet before using on mainnet
- **Verify Proposals**: Always read proposal details before voting
- **Monitor Stakes**: Regularly check your staked balance
- **Backup Keys**: Securely store your wallet private keys
- **Review Transactions**: Double-check transaction details before signing

### Known Limitations

1. **No Delegation**: Users cannot delegate their voting power to others
2. **Simple Majority**: Proposals pass with simple majority (>50% of votes)
3. **No Quorum**: No minimum participation requirement for proposal validity
4. **No Proposal Cancellation**: Proposals cannot be cancelled once created
5. **No Emergency Pause**: Contract does not include emergency pause functionality

## Project Structure

```
StakeVote/
├── README.md
└── StakeVote_contract/
    ├── Clarinet.toml          # Clarinet configuration
    ├── contracts/
    │   └── StakeVote.clar     # Main contract
    ├── settings/
    │   ├── Devnet.toml        # Devnet configuration
    │   ├── Testnet.toml       # Testnet configuration
    │   └── Mainnet.toml       # Mainnet configuration
    ├── tests/                 # Contract tests
    ├── package.json           # Node.js dependencies
    └── tsconfig.json          # TypeScript configuration
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Write tests for new functionality
4. Ensure all tests pass (`clarinet test`)
5. Submit a pull request with a clear description

## License

This project is open source. Please add an appropriate license file before production use.

## Support

For questions, issues, or contributions:

- Open an issue on GitHub
- Join the Stacks community Discord
- Review Clarity documentation at [clarity-lang.org](https://clarity-lang.org/)

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet/)
- [Stacks Explorer](https://explorer.stacks.co/)
- [Hiro Platform](https://www.hiro.so/)

## Version History

- **v1.0.0** - Initial release
  - Basic staking functionality
  - Proposal creation and voting
  - Read-only query functions
  - Time-bound voting periods

---

Built with Clarity on Stacks blockchain
