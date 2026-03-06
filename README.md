# SelectionDAO

A decentralized provider voting contract for supplier and contractor selection using multi-criteria evaluation oracles and reputation-weighted determination mechanisms on the Stacks blockchain.

## Overview

SelectionDAO is a smart contract system that enables transparent, democratic selection of suppliers and contractors through a reputation-weighted voting mechanism. The contract implements multi-criteria evaluation to ensure comprehensive assessment of providers across various parameters, with voter reputation scores influencing the weight of their votes.

## Features

### Provider Management
- Provider registration with profile information
- Self-managed provider profiles with name and description
- Provider reputation tracking based on votes received
- Active/inactive status management
- Unique address-based identification system

### Proposal System
- Create selection proposals with custom parameters
- Configurable voting duration
- Minimum voter reputation requirements
- Multi-criteria evaluation framework
- Proposal finalization with status tracking
- Automatic vote aggregation and result calculation

### Reputation-Weighted Voting
- Voter reputation initialization and tracking
- Reputation-based vote weighting
- Vote validation system
- Progressive reputation growth
- Minimum reputation thresholds
- Vote history and statistics

### Multi-Criteria Evaluation
- Configurable evaluation criteria per proposal
- Custom criterion names and weights
- Maximum score definitions
- Individual criterion scoring
- Weighted score aggregation
- Detailed vote breakdown tracking

### Governance Features
- Contract owner administrative controls
- Minimum reputation threshold management
- Voter reputation updates
- Vote validation and reputation rewards
- Proposal creator authorization

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Architecture

#### Data Structures

**Providers**
- Unique provider ID system
- Address-to-provider mapping
- Reputation scoring
- Vote count tracking
- Registration timestamp

**Proposals**
- Sequential proposal IDs
- Status management (active/finalized)
- Time-based voting windows
- Creator authorization
- Vote count aggregation

**Voter Reputation**
- Initial reputation: 10 points
- Votes cast tracking
- Votes validated tracking
- Last updated timestamp
- Reputation growth mechanism

**Voting Records**
- Per-proposal, per-voter, per-provider votes
- Individual criterion scores
- Weighted score calculation
- Voting timestamp
- Double-vote prevention

**Results Aggregation**
- Total weighted scores
- Vote count per provider
- Average score calculation
- Real-time result updates

### Constants

```clarity
err-owner-only (u100)         - Owner-only operation
err-not-found (u101)          - Entity not found
err-already-exists (u102)     - Duplicate entry
err-unauthorized (u103)       - Unauthorized access
err-invalid-criteria (u104)   - Invalid criterion parameters
err-voting-closed (u105)      - Voting period ended
err-voting-active (u106)      - Voting still active
err-already-voted (u107)      - Duplicate vote attempt
err-invalid-score (u108)      - Invalid score value
err-no-reputation (u109)      - No reputation record
err-proposal-finalized (u110) - Proposal already finalized
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SelectionDAO
```

2. Navigate to the contract directory:
```bash
cd SelectionDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet checks:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Provider Registration

Register as a provider in the system:

```clarity
(contract-call? .SelectionDAO register-provider
  "ACME Construction"
  u"Professional construction services with 15 years of experience"
)
```

### Initialize Voter Reputation

Before voting, initialize your reputation:

```clarity
(contract-call? .SelectionDAO initialize-voter-reputation)
```

### Create a Proposal

Create a new provider selection proposal:

```clarity
(contract-call? .SelectionDAO create-proposal
  "Q1 2026 Office Renovation Contractor"
  u"Seeking contractor for office renovation project including electrical and plumbing work"
  u1440  ;; voting duration in blocks (approximately 10 days)
  u10    ;; minimum voter reputation required
)
```

### Add Evaluation Criteria

Define evaluation criteria for a proposal:

```clarity
;; Criterion 0: Price
(contract-call? .SelectionDAO add-proposal-criterion
  u0      ;; proposal-id
  u0      ;; criterion-index
  "Price"
  u30     ;; weight (30%)
  u100    ;; max-score
)

;; Criterion 1: Quality
(contract-call? .SelectionDAO add-proposal-criterion
  u0
  u1
  "Quality"
  u40     ;; weight (40%)
  u100
)

;; Criterion 2: Timeline
(contract-call? .SelectionDAO add-proposal-criterion
  u0
  u2
  "Timeline"
  u30     ;; weight (30%)
  u100
)
```

### Cast a Vote

Vote for a provider with multi-criteria scores:

```clarity
(contract-call? .SelectionDAO cast-vote
  u0  ;; proposal-id
  u5  ;; provider-id
  (list u85 u90 u75 u0 u0 u0 u0 u0 u0 u0)  ;; scores for up to 10 criteria
)
```

### Finalize a Proposal

Close voting and finalize results:

```clarity
(contract-call? .SelectionDAO finalize-proposal u0)
```

### Query Results

Check the results for a specific provider:

```clarity
(contract-call? .SelectionDAO get-proposal-result u0 u5)
;; Returns: {total-weighted-score: uint, vote-count: uint, average-score: uint}
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-provider (provider-id uint)`
Retrieve provider information by ID.

**Returns**: `(optional provider-data)`

#### `get-provider-by-address (address principal)`
Retrieve provider information by wallet address.

**Returns**: `(optional provider-data)`

#### `get-voter-reputation (voter principal)`
Get reputation data for a voter.

**Returns**: `{reputation: uint, votes-cast: uint, votes-validated: uint, last-updated: uint}`

#### `get-proposal (proposal-id uint)`
Retrieve proposal details.

**Returns**: `(optional proposal-data)`

#### `get-proposal-criterion (proposal-id uint) (criterion-index uint)`
Get specific criterion details for a proposal.

**Returns**: `(optional criterion-data)`

#### `get-vote (proposal-id uint) (voter principal) (provider-id uint)`
Retrieve a specific vote record.

**Returns**: `(optional vote-data)`

#### `get-vote-criterion-score (proposal-id uint) (voter principal) (provider-id uint) (criterion-index uint)`
Get individual criterion score from a vote.

**Returns**: `(optional {score: uint})`

#### `get-proposal-result (proposal-id uint) (provider-id uint)`
Get aggregated results for a provider on a proposal.

**Returns**: `(optional result-data)`

#### `has-voter-voted (proposal-id uint) (voter principal)`
Check if a voter has already voted on a proposal.

**Returns**: `bool`

#### `is-voting-active (proposal-id uint)`
Check if voting is currently active for a proposal.

**Returns**: `bool`

#### `get-next-proposal-id`
Get the next proposal ID to be assigned.

**Returns**: `uint`

#### `get-next-provider-id`
Get the next provider ID to be assigned.

**Returns**: `uint`

### Public Functions

#### `register-provider (name (string-ascii 100)) (description (string-utf8 500))`
Register as a new provider.

**Returns**: `(response uint uint)` - Provider ID on success

**Errors**:
- `err-already-exists` - Address already registered

#### `update-provider (name (string-ascii 100)) (description (string-utf8 500))`
Update your provider profile.

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found` - Provider not found

#### `initialize-voter-reputation`
Initialize reputation for voting (starting at 10 points).

**Returns**: `(response bool uint)`

**Errors**:
- `err-already-exists` - Reputation already initialized

#### `create-proposal (title) (description) (voting-duration) (min-voter-reputation)`
Create a new provider selection proposal.

**Parameters**:
- `title` - Proposal title (max 100 chars)
- `description` - Detailed description (max 500 chars)
- `voting-duration` - Duration in blocks
- `min-voter-reputation` - Minimum reputation to vote

**Returns**: `(response uint uint)` - Proposal ID on success

#### `add-proposal-criterion (proposal-id) (criterion-index) (name) (weight) (max-score)`
Add evaluation criterion to a proposal.

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found` - Proposal not found
- `err-unauthorized` - Not proposal creator
- `err-voting-closed` - Voting already closed
- `err-invalid-criteria` - Invalid weight or max-score

#### `cast-vote (proposal-id) (provider-id) (criteria-scores)`
Cast a vote for a provider with multi-criteria scores.

**Parameters**:
- `proposal-id` - The proposal to vote on
- `provider-id` - The provider being voted for
- `criteria-scores` - List of up to 10 criterion scores

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found` - Proposal or provider not found
- `err-voting-closed` - Voting period ended
- `err-already-voted` - Already voted on this proposal
- `err-unauthorized` - Insufficient reputation
- `err-no-reputation` - Voter reputation not initialized

#### `finalize-proposal (proposal-id)`
Close voting and finalize a proposal.

**Authorization**: Proposal creator (or contract owner after voting period)

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found` - Proposal not found
- `err-unauthorized` - Not authorized to finalize
- `err-proposal-finalized` - Already finalized
- `err-voting-active` - Voting period not ended

#### `update-voter-reputation-score (voter principal) (new-reputation uint)`
Manually update a voter's reputation score.

**Authorization**: Contract owner only

**Returns**: `(response bool uint)`

**Errors**:
- `err-owner-only` - Not contract owner
- `err-not-found` - Voter not found

#### `validate-voter-votes (voter principal)`
Validate a voter's contributions and increase their reputation.

**Authorization**: Contract owner only

**Returns**: `(response bool uint)`

**Errors**:
- `err-owner-only` - Not contract owner
- `err-not-found` - Voter not found

#### `set-min-reputation-to-vote (new-min uint)`
Update the global minimum reputation required to vote.

**Authorization**: Contract owner only

**Returns**: `(response bool uint)`

**Errors**:
- `err-owner-only` - Not contract owner

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL:
```clarity
(contract-call? .SelectionDAO register-provider "Test Provider" u"Test Description")
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Verification

1. Verify contract deployment:
```bash
clarinet deployments check --network <network>
```

2. Test basic functionality:
- Register a test provider
- Initialize voter reputation
- Create a test proposal
- Verify read-only functions

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to update voter reputations, validate votes, and set global parameters
- **Proposal Creators**: Can add criteria and finalize their own proposals
- **Providers**: Can only update their own profiles
- **Voters**: Require initialized reputation to participate

### Voting Integrity

- **Double-Vote Prevention**: The contract prevents voters from casting multiple votes on the same proposal
- **Reputation Requirements**: Proposals can set minimum reputation thresholds to ensure quality participation
- **Time-Based Voting**: Voting periods are enforced by block height, preventing late votes
- **Finalization Protection**: Proposals can only be finalized by authorized parties after the voting period

### Data Validation

- Weight and max-score validation for criteria
- Provider active status checks
- Reputation initialization requirements
- Proposal status verification

### Known Limitations

- Maximum of 10 evaluation criteria per proposal (list limitation)
- Reputation scores are managed by contract owner, requiring trust in governance
- No built-in token incentives or slashing mechanisms
- Results are aggregated but not automatically ranked
- No dispute resolution mechanism

### Best Practices

1. **Initialize Reputation**: Voters must initialize their reputation before participating
2. **Criteria Definition**: Define all evaluation criteria before voting begins
3. **Reputation Management**: Contract owner should establish clear criteria for reputation updates
4. **Voting Duration**: Set appropriate voting durations based on proposal importance
5. **Score Normalization**: Use consistent scoring scales across criteria (e.g., 0-100)
6. **Result Analysis**: Compare average scores and vote counts when evaluating results
7. **Provider Verification**: Verify provider information before registration
8. **Proposal Review**: Review all criteria and weights before casting votes

### Audit Recommendations

Before production use, consider:
- Third-party security audit
- Comprehensive test coverage
- Stress testing with large datasets
- Economic attack vector analysis
- Governance process documentation
- Reputation manipulation safeguards

## License

This project is provided as-is for educational and commercial use. Review the contract code and conduct proper security audits before deploying to production environments.

## Contributing

Contributions are welcome. Please ensure:
- Code follows Clarity best practices
- All functions include proper error handling
- Changes are tested thoroughly
- Documentation is updated accordingly

## Support

For questions, issues, or feature requests, please open an issue in the repository.
