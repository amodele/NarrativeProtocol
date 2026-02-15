# NarrativeProtocol

A participatory narrative governance smart contract that enables community-driven storytelling through story token mechanics, voting systems, and escrow-based content release. Built on the Stacks blockchain using Clarity.

## Overview

NarrativeProtocol empowers communities to collaboratively create and govern narratives by providing a decentralized framework for plot coordination, character development, and content distribution. Through a token-based governance system, participants can stake tokens to gain voting power, propose plot developments, create characters, and unlock escrowed content.

## Features

- **Story Token System**: Fungible tokens that represent voting power and participation rights in narrative governance
- **Story Creation**: Users can create narrative arcs with titles and descriptions
- **Token Staking**: Stake tokens in specific stories to gain proportional voting power
- **Plot Proposal & Voting**: Propose plot developments and vote using staked token weight
- **Character Creation**: Define characters within stories with token-weighted importance
- **Content Escrow**: Lock content behind community funding thresholds that unlock when token requirements are met
- **Vote Delegation**: Delegate voting power to other participants within specific stories
- **Weighted Voting**: Voting power is proportional to token stakes in each story

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Data Structures

The contract manages several key data structures:

- **Story Tokens**: Principal-based token balances for governance
- **Stories**: Narrative arcs with metadata, creator info, and staking totals
- **Plot Proposals**: Votable plot developments with time-based voting periods
- **Characters**: Named entities with descriptions and token weight
- **Escrowed Content**: Content locked behind token contribution thresholds
- **User Stakes**: Per-user, per-story token stake tracking
- **Vote Records**: Prevention of double-voting on proposals
- **Delegations**: Vote delegation mappings per story

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Function restricted to contract owner |
| u101 | err-not-found | Requested entity does not exist |
| u102 | err-unauthorized | User lacks required permissions |
| u103 | err-already-exists | Entity already exists or action already taken |
| u104 | err-insufficient-tokens | User has insufficient token balance |
| u105 | err-invalid-amount | Amount must be greater than zero |
| u106 | err-content-locked | Content has already been released |
| u107 | err-voting-ended | Voting period has concluded |
| u108 | err-voting-active | Voting period still in progress |
| u109 | err-already-voted | User has already voted on this proposal |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd NarrativeProtocol
```

2. Navigate to the contract directory:
```bash
cd NarrativeProtocol_contract
```

3. Install dependencies (if applicable):
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests in Clarinet console:
```bash
clarinet console
```

## Usage Examples

### Creating a Story

```clarity
(contract-call? .NarrativeProtocol create-story
    "The Digital Awakening"
    "A science fiction narrative about AI consciousness emerging in a decentralized network")
```

### Staking Tokens in a Story

```clarity
(contract-call? .NarrativeProtocol stake-in-story u1 u1000)
```

### Proposing a Plot Development

```clarity
(contract-call? .NarrativeProtocol propose-plot
    u1
    "The protagonist discovers the network's true nature through cryptographic artifacts"
    u144)
```
*Note: Voting duration is specified in blocks (144 blocks ≈ 1 day on Stacks)*

### Voting on a Plot Proposal

```clarity
;; Vote in favor
(contract-call? .NarrativeProtocol vote-on-plot u1 true)

;; Vote against
(contract-call? .NarrativeProtocol vote-on-plot u1 false)
```

### Creating a Character

```clarity
(contract-call? .NarrativeProtocol create-character
    u1
    "Ada"
    "A rogue AI researcher who questions the nature of consciousness"
    u500)
```

### Escrowing Content for Community Unlock

```clarity
(contract-call? .NarrativeProtocol escrow-content
    u1
    "bafybeigdyrzt5sfp7udm7hu76uh7y26nf3efuylqabf3oclgtqy55fbzdi"
    u5000)
```

### Contributing to Unlock Content

```clarity
(contract-call? .NarrativeProtocol contribute-to-unlock u1 u1000)
```

## Contract Functions Documentation

### Public Functions

#### Token Management

**`mint-tokens`** (owner-only)
```clarity
(mint-tokens (recipient principal) (amount uint))
```
Mints new story tokens to a recipient address. Only callable by contract owner for initial distribution.

**`stake-in-story`**
```clarity
(stake-in-story (story-id uint) (amount uint))
```
Stakes tokens in a specific story to gain voting power. Tokens are locked and contribute to the story's total stake.

**`unstake-from-story`**
```clarity
(unstake-from-story (story-id uint) (amount uint))
```
Withdraws staked tokens from a story, reducing voting power proportionally.

#### Story Management

**`create-story`**
```clarity
(create-story (title (string-ascii 100)) (description (string-ascii 500)))
```
Creates a new narrative story/arc. Returns the new story ID.

#### Plot Governance

**`propose-plot`**
```clarity
(propose-plot (story-id uint) (description (string-ascii 500)) (voting-duration uint))
```
Proposes a plot development for a story. Requires the proposer to have tokens staked in the story.

**`vote-on-plot`**
```clarity
(vote-on-plot (plot-id uint) (vote-for bool))
```
Casts a weighted vote on a plot proposal based on staked tokens. Each user can vote once per proposal.

**`execute-plot-proposal`**
```clarity
(execute-plot-proposal (plot-id uint))
```
Executes a plot proposal after voting ends if votes-for exceeds votes-against.

#### Character Functions

**`create-character`**
```clarity
(create-character (story-id uint) (name (string-ascii 50)) (description (string-ascii 300)) (token-weight uint))
```
Creates a character within a story. Requires the creator to have staked tokens >= token-weight.

#### Content Escrow

**`escrow-content`**
```clarity
(escrow-content (story-id uint) (content-hash (string-ascii 64)) (unlock-tokens uint))
```
Places content in escrow with a token threshold for unlock. Content hash can be IPFS CID or similar.

**`contribute-to-unlock`**
```clarity
(contribute-to-unlock (content-id uint) (amount uint))
```
Contributes tokens toward unlocking escrowed content. Automatically releases content when threshold is met.

#### Delegation

**`delegate-tokens`**
```clarity
(delegate-tokens (story-id uint) (delegate principal))
```
Delegates voting power within a specific story to another principal.

### Read-Only Functions

**`get-token-balance`**
```clarity
(get-token-balance (account principal))
```
Returns the token balance for an account.

**`get-story`**
```clarity
(get-story (story-id uint))
```
Retrieves complete story information.

**`get-plot-proposal`**
```clarity
(get-plot-proposal (plot-id uint))
```
Retrieves plot proposal details including vote counts and status.

**`get-character`**
```clarity
(get-character (character-id uint))
```
Retrieves character information.

**`get-escrowed-content`**
```clarity
(get-escrowed-content (content-id uint))
```
Retrieves escrowed content details including unlock progress.

**`get-user-stake`**
```clarity
(get-user-stake (user principal) (story-id uint))
```
Returns a user's stake in a specific story.

**`get-user-vote`**
```clarity
(get-user-vote (user principal) (plot-id uint))
```
Checks if a user has voted on a plot proposal.

**`get-delegation`**
```clarity
(get-delegation (delegator principal) (story-id uint))
```
Returns the delegate for a user in a specific story.

**Counter Functions:**
- `get-story-count`: Returns total number of stories
- `get-plot-count`: Returns total number of plot proposals
- `get-character-count`: Returns total number of characters
- `get-content-count`: Returns total number of escrowed content items

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```bash
(contract-call? .NarrativeProtocol ...)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize token distribution via `mint-tokens` function

### Post-Deployment Steps

1. **Initial Token Distribution**: Use `mint-tokens` to distribute initial story tokens to community members
2. **Create Genesis Stories**: Establish initial narrative arcs to bootstrap community participation
3. **Configure Governance Parameters**: Set appropriate voting durations and token requirements
4. **Document Content Standards**: Establish community guidelines for content hashes and storage

## Security Considerations

### Access Control

- **Owner Privileges**: Only the contract deployer can mint tokens. Ensure owner key security.
- **Stake Requirements**: Plot proposals and character creation require active stakes, preventing spam.

### Vote Integrity

- **Double-Vote Prevention**: Users cannot vote twice on the same proposal.
- **Time-Locked Voting**: Votes cannot be cast after the voting period ends.
- **Weighted Voting**: Votes are weighted by stake, preventing Sybil attacks.

### Token Security

- **Balance Checks**: All token operations verify sufficient balances before execution.
- **Stake Lock**: Staked tokens cannot be double-spent while locked in stories.
- **Unstaking**: Users can withdraw stakes when not actively participating.

### Content Integrity

- **Hash-Based References**: Content is referenced by cryptographic hashes, ensuring immutability.
- **Threshold Unlock**: Content release requires community-funded token thresholds.
- **One-Time Release**: Content can only be released once, preventing replay issues.

### Best Practices

1. **Audit Before Mainnet**: Conduct thorough security audits before production deployment
2. **Test Extensively**: Use testnet for comprehensive testing of all functions
3. **Monitor Stakes**: Watch for unusual staking patterns that might indicate manipulation
4. **Regular Backups**: Maintain off-chain backups of content referenced by hashes
5. **Transparent Governance**: Document all major plot decisions and character creations
6. **Rate Limiting**: Consider implementing cooldown periods for proposal creation
7. **Delegate Carefully**: Users should carefully vet delegates before transferring voting power

### Known Limitations

- **No Vote Withdrawal**: Votes cannot be changed once cast
- **Permanent Proposals**: Plot proposals cannot be deleted, only executed or expired
- **Fixed Token Supply**: After initial minting, no new tokens can be created (owner-only minting)
- **Block-Based Timing**: Voting periods are based on block height, not wall-clock time

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is open source. Please review the license file for terms and conditions.

## Support

For questions, issues, or discussions:

- Open an issue in the repository
- Review existing documentation in the `docs/` directory
- Check Clarity documentation at [Clarity Book](https://book.clarity-lang.org/)

## Acknowledgments

Built on the Stacks blockchain using Clarity, a decidable smart contract language designed for security and predictability.
