# DirectorVault

Board-level governance with committee-gated voting and multi-sig authorization for director selection

## Overview

DirectorVault is a smart contract built on the Stacks blockchain using Clarity that implements a robust governance system for director selection and management. The contract combines committee-based proposal mechanisms with multi-signature authorization to ensure transparent and secure board-level decision-making.

## Features

- **Committee-Gated Governance**: Only authorized committee members can create proposals and participate in voting
- **Multi-Signature Authorization**: Director appointments require multiple committee member signatures for enhanced security
- **Proposal-Based Voting**: Structured voting process with time-bound proposals
- **Director Management**: Comprehensive tracking of active directors with appointment history
- **Configurable Thresholds**: Adjustable signature requirements for multi-sig operations
- **Transparent Audit Trail**: All votes, signatures, and appointments are permanently recorded on-chain
- **Access Control**: Role-based permissions ensure only authorized parties can execute sensitive operations

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v3
- **Contract Version**: 1.0.0
- **Default Signature Threshold**: 3 signatures
- **Maximum Signers per Nomination**: 10
- **Vote Mechanism**: Simple majority (votes-for > votes-against)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing and development)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DirectorVault
```

2. Navigate to the contract directory:
```bash
cd DirectorVault_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet check to verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Contract Architecture

### Data Structures

**Committee Members Map**
- Tracks authorized committee members who can create proposals and vote

**Directors Map**
- Stores active directors with appointment timestamp and list of appointers
- Tracks director status (active/inactive)

**Proposals Map**
- Contains proposal details including nominee, votes, expiration, and execution status
- Maintains vote counts (for/against)

**Director Nominations Map**
- Manages multi-sig authorization process for director appointments
- Tracks signature collection and execution status

### Key Variables

- `proposal-nonce`: Auto-incrementing proposal ID counter
- `committee-size`: Current number of committee members
- `director-count`: Number of active directors
- `signature-threshold`: Required signatures for director appointment (default: 3)

## Usage Examples

### Adding Committee Members

Only the contract owner can add committee members:

```clarity
(contract-call? .DirectorVault add-committee-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Creating a Proposal

Committee members can create proposals for director selection:

```clarity
;; Create a proposal with 144 blocks (~24 hours) duration
(contract-call? .DirectorVault create-proposal 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u144)
```

### Voting on Proposals

Committee members vote on active proposals:

```clarity
;; Vote in favor of proposal #0
(contract-call? .DirectorVault vote-on-proposal u0 true)

;; Vote against proposal #0
(contract-call? .DirectorVault vote-on-proposal u0 false)
```

### Executing a Proposal

After achieving majority support, any committee member can execute:

```clarity
(contract-call? .DirectorVault execute-proposal u0)
```

### Multi-Signature Authorization

Committee members sign the nomination:

```clarity
(contract-call? .DirectorVault sign-nomination 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Finalizing Director Appointment

Once signature threshold is met:

```clarity
(contract-call? .DirectorVault finalize-director-appointment 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**add-committee-member**
```clarity
(define-public (add-committee-member (member principal)))
```
Adds a new committee member. Only callable by contract owner.
- Parameters: `member` - Principal address to add
- Returns: `(ok true)` on success
- Errors: `ERR_UNAUTHORIZED`, `ERR_ALREADY_MEMBER`

**remove-committee-member**
```clarity
(define-public (remove-committee-member (member principal)))
```
Removes a committee member. Only callable by contract owner.
- Parameters: `member` - Principal address to remove
- Returns: `(ok true)` on success
- Errors: `ERR_UNAUTHORIZED`, `ERR_NOT_MEMBER`

**set-signature-threshold**
```clarity
(define-public (set-signature-threshold (threshold uint)))
```
Updates the required number of signatures for director appointments.
- Parameters: `threshold` - New minimum signature count (must be > 0)
- Returns: `(ok true)` on success
- Errors: `ERR_UNAUTHORIZED`, `ERR_INVALID_THRESHOLD`

#### Proposal Functions

**create-proposal**
```clarity
(define-public (create-proposal (nominee principal) (duration uint)))
```
Creates a new proposal for director selection. Committee members only.
- Parameters:
  - `nominee` - Principal address of proposed director
  - `duration` - Number of blocks until proposal expires
- Returns: `(ok proposal-id)` on success
- Errors: `ERR_NOT_COMMITTEE_MEMBER`

**vote-on-proposal**
```clarity
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool)))
```
Cast a vote on an active proposal. Committee members only.
- Parameters:
  - `proposal-id` - ID of the proposal
  - `vote-for` - `true` for yes, `false` for no
- Returns: `(ok true)` on success
- Errors: `ERR_NOT_COMMITTEE_MEMBER`, `ERR_PROPOSAL_NOT_FOUND`, `ERR_PROPOSAL_EXPIRED`, `ERR_PROPOSAL_NOT_ACTIVE`, `ERR_ALREADY_VOTED`

**execute-proposal**
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes a proposal that has achieved majority support. Initiates multi-sig process.
- Parameters: `proposal-id` - ID of the proposal to execute
- Returns: `(ok true)` on success
- Errors: `ERR_NOT_COMMITTEE_MEMBER`, `ERR_PROPOSAL_NOT_FOUND`, `ERR_PROPOSAL_NOT_ACTIVE`, `ERR_INSUFFICIENT_SIGNATURES`

#### Director Appointment Functions

**sign-nomination**
```clarity
(define-public (sign-nomination (nominee principal)))
```
Add signature to a director nomination. Committee members only.
- Parameters: `nominee` - Principal address of the nominee
- Returns: `(ok true)` on success
- Errors: `ERR_NOT_COMMITTEE_MEMBER`, `ERR_PROPOSAL_NOT_FOUND`, `ERR_PROPOSAL_NOT_ACTIVE`, `ERR_ALREADY_SIGNED`

**finalize-director-appointment**
```clarity
(define-public (finalize-director-appointment (nominee principal)))
```
Finalizes director appointment after signature threshold is met.
- Parameters: `nominee` - Principal address of the nominee
- Returns: `(ok true)` on success
- Errors: `ERR_NOT_COMMITTEE_MEMBER`, `ERR_PROPOSAL_NOT_FOUND`, `ERR_PROPOSAL_NOT_ACTIVE`, `ERR_INSUFFICIENT_SIGNATURES`

**remove-director**
```clarity
(define-public (remove-director (director principal)))
```
Removes an active director. Committee members only.
- Parameters: `director` - Principal address of the director to remove
- Returns: `(ok true)` on success
- Errors: `ERR_NOT_COMMITTEE_MEMBER`, `ERR_NOT_DIRECTOR`

### Read-Only Functions

**is-committee-member**
```clarity
(define-read-only (is-committee-member (member principal)))
```
Checks if an address is a committee member.
- Returns: `true` or `false`

**is-director**
```clarity
(define-read-only (is-director (director principal)))
```
Checks if an address is an active director.
- Returns: `true` or `false`

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves complete proposal details.
- Returns: Optional proposal data or `none`

**get-director-info**
```clarity
(define-read-only (get-director-info (director principal)))
```
Retrieves director information including appointment details.
- Returns: Optional director data or `none`

**get-nomination-status**
```clarity
(define-read-only (get-nomination-status (nominee principal)))
```
Retrieves current nomination status including signature count.
- Returns: Optional nomination data or `none`

**has-voted**
```clarity
(define-read-only (has-voted (proposal-id uint) (voter principal)))
```
Checks if an address has voted on a specific proposal.
- Returns: `true` or `false`

**get-vote**
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Retrieves how an address voted on a proposal.
- Returns: Optional vote value (`true`/`false`) or `none`

**get-committee-size**
```clarity
(define-read-only (get-committee-size))
```
Returns the current number of committee members.

**get-director-count**
```clarity
(define-read-only (get-director-count))
```
Returns the current number of active directors.

**get-signature-threshold**
```clarity
(define-read-only (get-signature-threshold))
```
Returns the required number of signatures for appointments.

**get-proposal-nonce**
```clarity
(define-read-only (get-proposal-nonce))
```
Returns the next proposal ID that will be assigned.

**has-signed-nomination**
```clarity
(define-read-only (has-signed-nomination (nominee principal) (signer principal)))
```
Checks if an address has signed a specific nomination.
- Returns: `true` or `false`

## Deployment Guide

### Development/Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production configuration

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

4. Verify deployment:
```bash
clarinet deployments check -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

After deployment, the contract owner must:

1. Add initial committee members using `add-committee-member`
2. Optionally adjust the signature threshold using `set-signature-threshold`
3. Verify committee member access using `is-committee-member`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR_UNAUTHORIZED | Caller not authorized for this operation |
| 101 | ERR_NOT_COMMITTEE_MEMBER | Caller is not a committee member |
| 102 | ERR_NOT_DIRECTOR | Address is not an active director |
| 103 | ERR_ALREADY_VOTED | Voter has already voted on this proposal |
| 104 | ERR_PROPOSAL_NOT_FOUND | Proposal ID does not exist |
| 105 | ERR_PROPOSAL_EXPIRED | Proposal voting period has ended |
| 106 | ERR_PROPOSAL_NOT_ACTIVE | Proposal is not active or already executed |
| 107 | ERR_INSUFFICIENT_SIGNATURES | Not enough signatures to proceed |
| 108 | ERR_ALREADY_SIGNED | Signer has already signed this nomination |
| 109 | ERR_INVALID_THRESHOLD | Threshold value is invalid |
| 110 | ERR_ALREADY_MEMBER | Principal is already a committee member |
| 111 | ERR_NOT_MEMBER | Principal is not a committee member |

## Security Considerations

### Access Control
- Critical functions are protected by committee membership checks
- Owner-only functions are restricted to the contract deployer
- Double-voting and double-signing are prevented through mapping checks

### Governance Security
- Time-bound proposals prevent indefinite voting periods
- Multi-signature requirement ensures no single point of failure
- Majority voting prevents minority control
- All actions are permanently recorded on-chain for auditability

### Best Practices
- Always verify committee membership before granting access
- Set appropriate proposal durations based on urgency and participation needs
- Configure signature threshold based on committee size (recommended: 50-75% of committee)
- Regularly audit active directors and committee members
- Monitor proposal execution to ensure timely processing

### Known Limitations
- Maximum 10 signers can be tracked per nomination due to list size constraints
- Proposal expiration is based on block height, not wall-clock time
- Director removal requires committee member action but has no built-in proposal mechanism
- No automatic cleanup of expired or executed proposals

## Workflow Example

Complete director appointment workflow:

1. **Setup Phase** (Contract Owner)
   - Deploy contract
   - Add committee members (3-7 recommended)
   - Set signature threshold (e.g., 3 signatures)

2. **Proposal Phase** (Committee Member)
   - Create proposal for new director nominee
   - Set appropriate duration (e.g., 144 blocks = ~24 hours)

3. **Voting Phase** (All Committee Members)
   - Review proposal details
   - Cast votes (for or against)
   - Monitor vote tallies

4. **Execution Phase** (Any Committee Member)
   - Execute proposal when majority achieved
   - Nomination created automatically

5. **Authorization Phase** (Committee Members)
   - Sign the nomination
   - Track signature count until threshold met

6. **Finalization Phase** (Any Committee Member)
   - Finalize appointment when threshold reached
   - Director officially appointed

## Development

### Project Structure
```
DirectorVault/
├── DirectorVault_contract/
│   ├── contracts/
│   │   └── DirectorVault.clar        # Main contract
│   ├── settings/
│   │   ├── Devnet.toml               # Development settings
│   │   ├── Testnet.toml              # Testnet settings
│   │   └── Mainnet.toml              # Production settings
│   ├── Clarinet.toml                 # Clarinet configuration
│   └── package.json                  # NPM dependencies
└── README.md                         # This file
```

### Testing

Create tests in the `tests/` directory (to be added):
```bash
clarinet test
```

### Local Development

Run a local Clarinet console:
```bash
clarinet console
```

This opens an interactive REPL for testing contract functions.

## Contributing

When contributing to this project:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Verify contract with `clarinet check`
6. Submit a pull request with detailed description

## License

This project is provided as-is for governance and board management purposes. Ensure compliance with local regulations regarding digital governance and smart contract usage.

## Support

For issues, questions, or contributions, please open an issue in the repository or contact the development team.

## Version History

- **1.0.0** - Initial release
  - Committee-based governance
  - Multi-signature authorization
  - Proposal voting system
  - Director management functions
