# ArtDAO

Community-driven visual arts governance platform for design selection and creative project awards featuring portfolio-based evaluation and reputation weighting.

## Overview

ArtDAO is a decentralized autonomous organization built on the Stacks blockchain that enables artists to collaborate, showcase their work, and participate in community-governed design selection and creative project funding. The platform uses a reputation-weighted voting system to ensure experienced and active community members have proportional influence in governance decisions.

## Features

- **Artist Registration**: Artists can register profiles with initial reputation scores
- **Portfolio Management**: Artists can upload and showcase their work using IPFS for decentralized storage
- **Peer Endorsements**: Community members can endorse portfolio items, increasing artist reputation
- **Reputation-Weighted Governance**: Voting power scales with artist reputation earned through community participation
- **Proposal Submission**: Artists with sufficient reputation can submit design proposals for community review
- **Democratic Voting**: Time-bound voting periods allow community members to vote on proposals
- **Automated Award Distribution**: Approved proposals automatically generate awards for successful artists
- **Transparent Results**: All proposals, votes, and awards are recorded on-chain for full transparency

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Contract Version**: 1.0.0
- **Voting Period**: 144 blocks (approximately 24 hours)
- **Minimum Reputation to Propose**: 10 reputation points
- **Initial Reputation**: 5 points upon registration
- **Storage**: IPFS for design assets and portfolio items
- **Maximum Portfolio Items per Artist**: 50

## Architecture

### Data Structures

**Artists Map**
- Stores artist profiles with reputation, proposal history, and join date
- Tracks total proposals and successful proposals for each artist

**Portfolios Map**
- Stores individual portfolio items with IPFS references
- Records endorsement counts for reputation building

**Proposals Map**
- Manages design proposals with voting data and status
- Tracks votes for/against and total voting power
- Includes award amounts and time-based constraints

**Votes Map**
- Records individual votes with voting power and timestamps
- Prevents double voting on proposals

**Awards Map**
- Tracks approved proposal awards
- Manages claim status for award distribution

### Reputation System

Artists earn reputation through:
- Initial registration: 5 points
- Portfolio endorsements: 1 point per endorsement
- Successful proposals: 3 points per approved proposal

Higher reputation enables:
- Greater voting power in governance decisions
- Ability to submit proposals (minimum 10 reputation required)
- Increased credibility within the community

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ArtDAO
```

2. Install dependencies:
```bash
cd ArtDAO_contract
npm install
```

3. Check Clarinet installation:
```bash
clarinet --version
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Registering as an Artist

```clarity
(contract-call? .ArtDAO register-artist)
```

Returns: `(ok true)` if successful

### Adding a Portfolio Item

```clarity
(contract-call? .ArtDAO add-portfolio-item
  "Digital Landscape Design"
  u"A modern interpretation of natural landscapes using digital media"
  "QmX7Kd9fJ2eL8pN5vR3wT6hU9mB1cA4sD7fG8jK2lN5pQ8r")
```

Returns: `(ok <portfolio-id>)` with the new portfolio ID

### Endorsing a Portfolio

```clarity
(contract-call? .ArtDAO endorse-portfolio u0)
```

Returns: `(ok true)` and increases the artist's reputation

### Submitting a Proposal

```clarity
(contract-call? .ArtDAO submit-proposal
  "Community Mural Design"
  u"Proposal for a vibrant community mural celebrating local art culture"
  "QmY8Le0fK3gM9qO6wS4xU7iV0nC2dB5tE8gH9kL3mO6qR9s"
  u1000)
```

Returns: `(ok <proposal-id>)` with the new proposal ID

### Voting on a Proposal

```clarity
;; Vote in favor
(contract-call? .ArtDAO vote-on-proposal u0 true)

;; Vote against
(contract-call? .ArtDAO vote-on-proposal u0 false)
```

Returns: `(ok true)` if vote is recorded successfully

### Finalizing a Proposal

```clarity
(contract-call? .ArtDAO finalize-proposal u0)
```

Returns: `(ok true)` if proposal passed, `(ok false)` if rejected

### Claiming an Award

```clarity
(contract-call? .ArtDAO claim-award u0)
```

Returns: `(ok true)` when award is claimed

## Contract Functions Documentation

### Public Functions

#### register-artist
Registers the caller as an artist in the DAO with initial reputation of 5 points.

**Parameters**: None

**Returns**: `(ok true)` on success

**Errors**:
- `err-already-exists` (u103): Artist is already registered

#### add-portfolio-item
Adds a new portfolio item for the calling artist.

**Parameters**:
- `title` (string-ascii 100): Portfolio item title
- `description` (string-utf8 500): Detailed description
- `ipfs-hash` (string-ascii 64): IPFS hash of the artwork

**Returns**: `(ok <portfolio-id>)` with the new portfolio item ID

**Errors**:
- `err-unauthorized` (u102): Caller is not a registered artist
- `err-invalid-params` (u104): Invalid parameter length

#### endorse-portfolio
Endorses a portfolio item, increasing the artist's reputation by 1 point.

**Parameters**:
- `portfolio-id` (uint): ID of the portfolio item to endorse

**Returns**: `(ok true)` on success

**Errors**:
- `err-not-found` (u101): Portfolio item not found
- `err-unauthorized` (u102): Caller is not a registered artist
- `err-invalid-params` (u104): Cannot endorse own portfolio

#### submit-proposal
Submits a new design proposal for community voting.

**Parameters**:
- `title` (string-ascii 100): Proposal title
- `description` (string-utf8 1000): Detailed proposal description
- `ipfs-hash` (string-ascii 64): IPFS hash of the design
- `award-amount` (uint): Requested award amount

**Returns**: `(ok <proposal-id>)` with the new proposal ID

**Errors**:
- `err-unauthorized` (u102): Caller is not a registered artist
- `err-insufficient-reputation` (u107): Caller has less than 10 reputation
- `err-invalid-params` (u104): Invalid parameter length

#### vote-on-proposal
Casts a reputation-weighted vote on an active proposal.

**Parameters**:
- `proposal-id` (uint): ID of the proposal to vote on
- `vote-for` (bool): true to vote in favor, false to vote against

**Returns**: `(ok true)` on success

**Errors**:
- `err-not-found` (u101): Proposal not found
- `err-unauthorized` (u102): Caller is not a registered artist
- `err-already-voted` (u105): Caller has already voted on this proposal
- `err-proposal-closed` (u106): Voting period has ended or proposal is closed

#### finalize-proposal
Finalizes a proposal after the voting period ends, determining if it passed.

**Parameters**:
- `proposal-id` (uint): ID of the proposal to finalize

**Returns**: `(ok true)` if proposal passed, `(ok false)` if rejected

**Errors**:
- `err-not-found` (u101): Proposal not found
- `err-invalid-params` (u104): Voting period not ended or proposal already finalized

#### claim-award
Claims an award for an approved proposal.

**Parameters**:
- `proposal-id` (uint): ID of the approved proposal

**Returns**: `(ok true)` on success

**Errors**:
- `err-not-found` (u101): Award not found
- `err-unauthorized` (u102): Caller is not the award recipient
- `err-invalid-params` (u104): Award already claimed or proposal not approved

### Read-Only Functions

#### get-artist
Retrieves artist profile information.

**Parameters**:
- `artist` (principal): Address of the artist

**Returns**: `(ok (some {...}))` with artist data, or `(ok none)` if not found

#### get-portfolio-item
Retrieves details of a specific portfolio item.

**Parameters**:
- `portfolio-id` (uint): Portfolio item ID

**Returns**: `(ok (some {...}))` with portfolio data, or `(ok none)` if not found

#### get-artist-portfolio
Retrieves the list of portfolio item IDs for an artist.

**Parameters**:
- `artist` (principal): Address of the artist

**Returns**: `(ok (some [...]))` with portfolio IDs, or `(ok none)` if not found

#### get-proposal
Retrieves details of a specific proposal.

**Parameters**:
- `proposal-id` (uint): Proposal ID

**Returns**: `(ok (some {...}))` with proposal data, or `(ok none)` if not found

#### get-vote
Retrieves vote information for a specific voter on a proposal.

**Parameters**:
- `proposal-id` (uint): Proposal ID
- `voter` (principal): Address of the voter

**Returns**: `(ok (some {...}))` with vote data, or `(ok none)` if not found

#### get-award
Retrieves award details for a proposal.

**Parameters**:
- `proposal-id` (uint): Proposal ID

**Returns**: `(ok (some {...}))` with award data, or `(ok none)` if not found

#### get-total-proposals
Returns the total number of proposals created.

**Returns**: `(ok <count>)` with total proposal count

#### get-total-portfolios
Returns the total number of portfolio items created.

**Returns**: `(ok <count>)` with total portfolio count

#### has-voted
Checks if a user has voted on a specific proposal.

**Parameters**:
- `proposal-id` (uint): Proposal ID
- `voter` (principal): Address of the voter

**Returns**: `(ok true)` if voted, `(ok false)` otherwise

#### get-proposal-results
Retrieves comprehensive voting results and status for a proposal.

**Parameters**:
- `proposal-id` (uint): Proposal ID

**Returns**: `(ok {...})` with status, vote counts, and activity status

## Deployment Guide

### Local Development

1. Start the Clarinet console:
```bash
cd ArtDAO_contract
clarinet console
```

2. Test contract functions interactively:
```clarity
(contract-call? .ArtDAO register-artist)
```

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`

2. Generate deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in deployment plan

2. Review and test thoroughly on testnet first

3. Deploy to mainnet:
```bash
clarinet deployment apply --mainnet
```

**Important**: Ensure sufficient STX for deployment fees and test all functionality on testnet before mainnet deployment.

## Testing

Run the test suite:

```bash
cd ArtDAO_contract
npm test
```

Run tests with coverage report:

```bash
npm run test:report
```

Watch mode for development:

```bash
npm run test:watch
```

## Security Notes

### Auditing

This contract has not undergone a formal security audit. Before deploying to mainnet or handling real assets, a comprehensive security audit by qualified blockchain security professionals is strongly recommended.

### Known Considerations

1. **Reputation Manipulation**: The reputation system relies on honest endorsements. Consider implementing anti-sybil mechanisms for production use.

2. **Award Distribution**: The current implementation marks awards as claimed but does not include actual token transfer logic. Implement STX or token transfer functionality before production use.

3. **Voting Period**: The 144-block voting period assumes 10-minute block times. Monitor actual Stacks block times and adjust if necessary.

4. **Portfolio Limit**: Artists are limited to 50 portfolio items due to Clarity list constraints. Consider implementing pagination or alternative storage for larger portfolios.

5. **Finalization**: Any user can finalize a proposal after the voting period ends. This is by design for transparency but means malicious actors cannot prevent finalization.

6. **No Vote Withdrawal**: Once cast, votes cannot be changed or withdrawn. Users should carefully consider their votes.

7. **Reputation Reset**: There is no mechanism to reset or reduce reputation for malicious behavior. Consider implementing governance controls for reputation management.

### Best Practices

- Always verify proposal details and IPFS content before voting
- Maintain backup references to IPFS hashes for portfolio and proposal content
- Monitor reputation changes and voting patterns for unusual activity
- Implement additional governance controls before handling significant award amounts
- Consider multi-signature requirements for high-value awards
- Establish clear community guidelines for proposal submission and endorsements

## Error Codes

- `u100` - err-owner-only: Operation requires contract owner
- `u101` - err-not-found: Requested resource not found
- `u102` - err-unauthorized: Caller not authorized for this operation
- `u103` - err-already-exists: Resource already exists
- `u104` - err-invalid-params: Invalid parameters provided
- `u105` - err-already-voted: User has already voted on this proposal
- `u106` - err-proposal-closed: Proposal voting period has ended
- `u107` - err-insufficient-reputation: Insufficient reputation for this operation

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

ISC

## Support

For questions, issues, or contributions, please open an issue in the project repository.

---

Built with Clarity on Stacks blockchain
