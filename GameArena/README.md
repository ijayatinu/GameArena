# GameArena - Quadratic Tournament Support System

A decentralized tournament platform built on Stacks blockchain where support costs increase quadratically, creating a balanced and fair tournament ecosystem.

## Overview

GameArena is a smart contract that enables anyone to organize tournaments and allows community members to support them with increasing cost commitment. The unique quadratic pricing mechanism ensures that higher levels of support require exponentially more stake, preventing whale dominance while encouraging broader community participation.

## Key Features

- **Tournament Organization**: Anyone can create and organize tournaments
- **Quadratic Support System**: Support costs scale quadratically (level² STX)
- **Time-bound Registration**: Tournaments have configurable registration periods
- **Stake-based Commitment**: Supporters stake STX tokens based on their support level
- **Organizer Controls**: Tournament creators can end registration early

## Smart Contract Details

### Constants

- `arena-master`: The contract deployer (receives all stakes)
- Error codes for various failure conditions (400-406)

### Core Data Structures

#### Tournaments
```clarity
{
  event-name: (string-ascii 128),
  event-details: (string-ascii 512),
  organizer: principal,
  end-registration-block: uint,
  total-supporters: uint,
  is-accepting: bool
}
```

#### Supporters
```clarity
{
  support-level: uint,
  stake-paid: uint
}
```

## Public Functions

### `organize-tournament`
Creates a new tournament with specified parameters.

**Parameters:**
- `event-name` (string-ascii 128): Name of the tournament
- `event-details` (string-ascii 512): Detailed description
- `registration-duration` (uint): Number of blocks for registration period

**Returns:** Tournament ID on success

**Example:**
```clarity
(contract-call? .gamearena organize-tournament 
  "Spring Gaming Championship" 
  "A competitive tournament featuring multiple gaming categories with prizes"
  u1440) ;; ~10 days assuming 10-minute blocks
```

### `support-tournament`
Support a tournament by staking STX tokens.

**Parameters:**
- `tournament-id` (uint): ID of the tournament to support
- `support-level` (uint): Level of support (determines quadratic cost)

**Returns:** Amount of STX staked

**Cost Formula:** `support-level²` STX

**Examples:**
- Support level 1 = 1 STX
- Support level 2 = 4 STX  
- Support level 3 = 9 STX
- Support level 10 = 100 STX

```clarity
(contract-call? .gamearena support-tournament u1 u3) ;; Stakes 9 STX
```

### `end-registration`
Allows tournament organizer to manually end registration period.

**Parameters:**
- `tournament-id` (uint): Tournament to close registration for

**Authorization:** Only callable by tournament organizer

## Read-Only Functions

### `get-tournament`
Retrieve complete tournament information.
```clarity
(contract-call? .gamearena get-tournament u1)
```

### `get-support`
Get support details for a specific supporter and tournament.
```clarity
(contract-call? .gamearena get-support u1 'SP1ABC...)
```

### `get-tournament-support`
Get total support amount for a tournament.
```clarity
(contract-call? .gamearena get-tournament-support u1)
```

### `get-support-stake`
Calculate required stake for a support level without making a transaction.
```clarity
(contract-call? .gamearena get-support-stake u5) ;; Returns u25
```

### `is-tournament-registration-active`
Check if a tournament is still accepting supporters.
```clarity
(contract-call? .gamearena is-tournament-registration-active u1)
```

### `get-tournament-counter`
Get the total number of tournaments created.

### `get-arena-master`
Get the arena master's principal address.

## Usage Examples

### Creating a Tournament
```clarity
;; Organize a 7-day tournament
(contract-call? .gamearena organize-tournament 
  "Weekly Esports Challenge"
  "Join our weekly competitive gaming event with community prizes!"
  u1008) ;; ~7 days
```

### Supporting Multiple Levels
```clarity
;; Low commitment - 1 STX stake
(contract-call? .gamearena support-tournament u1 u1)

;; Medium commitment - 25 STX stake  
(contract-call? .gamearena support-tournament u2 u5)

;; High commitment - 100 STX stake
(contract-call? .gamearena support-tournament u3 u10)
```

### Checking Tournament Status
```clarity
;; Get tournament details
(contract-call? .gamearena get-tournament u1)

;; Check if still accepting supporters
(contract-call? .gamearena is-tournament-registration-active u1)

;; View total community support
(contract-call? .gamearena get-tournament-support u1)
```

## Economic Model

### Quadratic Pricing Benefits
1. **Prevents Whale Dominance**: Exponential cost increase limits single-entity control
2. **Encourages Broad Participation**: Lower levels remain accessible to many users
3. **Value Alignment**: Higher stakes demonstrate genuine commitment
4. **Community Building**: Rewards widespread community engagement over capital concentration

### Stake Distribution
- All stakes are transferred to the arena master (contract deployer)
- Stakes are locked until tournament conclusion
- Future versions may implement reward distribution mechanisms

## Error Handling

| Error Code | Description |
|------------|-------------|
| u400 | Master-only operation |
| u401 | Tournament not found |
| u402 | Tournament already exists |
| u403 | Insufficient STX balance |
| u404 | Registration period closed |
| u405 | Invalid support level (must be > 0) |
| u406 | User already supported this tournament |

## Security Considerations

### Access Controls
- Only tournament organizers can end registration early
- Arena master receives all stakes (consider multi-sig for production)
- One support entry per user per tournament

### Validation
- Tournament names and details have length limits
- Support levels must be positive integers
- Registration duration must be positive
- Automatic time-based registration closure

## Development Setup

1. Deploy the contract to Stacks blockchain
2. Update the `arena-master` constant if needed for your deployment
3. Test with small stake amounts on testnet first
4. Consider implementing reward distribution logic for production use

## Future Enhancements

- **Reward Distribution**: Automatic prize distribution based on support levels
- **Tournament Categories**: Different types with varying parameters  
- **Reputation System**: Track organizer and supporter history
- **Multi-token Support**: Accept other SIP-10 tokens beyond STX
- **Governance**: Community voting on platform parameters
- **Escrow System**: Time-locked stake release mechanisms