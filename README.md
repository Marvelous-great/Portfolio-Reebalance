# Portfolio Rebalancer Smart Contract

## Overview

The Portfolio Rebalancer is a Clarity smart contract built for the Stacks blockchain that enables asset managers to synthetically adjust portfolio allocations using options positions without triggering taxable events from spot trading.

## Purpose

Traditional portfolio rebalancing requires buying and selling assets directly, which can trigger taxable events. This contract allows asset managers to create synthetic positions using options (calls and puts) to adjust portfolio exposure while avoiding direct spot trading and its associated tax implications.

## Features

### Core Functionality

- **Portfolio Initialization**: Create and track portfolio values and rebalancing history
- **Synthetic Position Management**: Create, track, and close options positions
- **Allocation Tracking**: Monitor target vs. current allocations in basis points
- **Position Indexing**: Efficient lookup of all positions for a given manager
- **Expiry Validation**: Automatic validation of position expiration dates

### Security Features

- Owner-only access controls for position management
- Input validation for allocations and amounts
- Active status tracking to prevent double-closing positions
- Expiry checks to prevent trading expired positions

## Data Structures

### Portfolios

Each portfolio tracks:
- `total-value`: Total portfolio value in base units
- `last-rebalance`: Block height of last rebalancing operation

### Synthetic Positions

Each position contains:
- `manager`: Principal address of the portfolio manager
- `asset`: Asset identifier (up to 10 ASCII characters)
- `target-allocation`: Desired allocation in basis points (100 = 1%)
- `current-allocation`: Current allocation in basis points
- `position-type`: Either "call" or "put"
- `strike-price`: Strike price for the option
- `expiry`: Block height when position expires
- `premium-paid`: Premium paid for the position
- `active`: Boolean status of the position

## Functions

### Read-Only Functions

#### get-portfolio
```clarity
(get-portfolio (manager principal))
```
Returns portfolio data for a specific manager.

#### get-position
```clarity
(get-position (position-id uint))
```
Returns details of a specific synthetic position.

#### get-manager-position-count
```clarity
(get-manager-position-count (manager principal))
```
Returns the total number of positions created by a manager.

#### get-position-by-index
```clarity
(get-position-by-index (manager principal) (index uint))
```
Retrieves a position by its index for a specific manager.

### Public Functions

#### initialize-portfolio
```clarity
(initialize-portfolio (initial-value uint))
```
Creates a new portfolio for the transaction sender. Returns an error if portfolio already exists.

**Parameters:**
- `initial-value`: Starting portfolio value

**Returns:** `(ok bool)` on success

#### create-synthetic-position
```clarity
(create-synthetic-position 
  (asset (string-ascii 10))
  (target-allocation uint)
  (current-allocation uint)
  (position-type (string-ascii 10))
  (strike-price uint)
  (expiry uint)
  (premium-paid uint))
```
Creates a new synthetic position for portfolio rebalancing.

**Parameters:**
- `asset`: Asset identifier
- `target-allocation`: Target allocation in basis points (max 10000 = 100%)
- `current-allocation`: Current allocation in basis points
- `position-type`: "call" or "put"
- `strike-price`: Option strike price
- `expiry`: Block height when position expires
- `premium-paid`: Premium amount paid

**Returns:** `(ok uint)` with position ID on success

**Validations:**
- Expiry must be in the future
- Premium must be greater than zero
- Target allocation cannot exceed 10000 basis points (100%)

#### close-position
```clarity
(close-position (position-id uint))
```
Closes an active position. Only the position manager can close their positions.

**Parameters:**
- `position-id`: ID of the position to close

**Returns:** `(ok bool)` on success

#### update-allocation
```clarity
(update-allocation (position-id uint) (new-allocation uint))
```
Updates the current allocation for an active position.

**Parameters:**
- `position-id`: ID of the position to update
- `new-allocation`: New allocation value in basis points

**Returns:** `(ok bool)` on success

#### rebalance-portfolio
```clarity
(rebalance-portfolio (position-id uint) (adjustment uint))
```
Executes a portfolio rebalancing operation by adjusting a position's allocation.

**Parameters:**
- `position-id`: ID of the position to adjust
- `adjustment`: New allocation value

**Returns:** `(ok bool)` on success

**Validations:**
- Position must be active
- Position must not be expired
- Only position manager can rebalance

## Error Codes

- `u100`: `err-owner-only` - Caller is not the position owner
- `u101`: `err-not-found` - Position or portfolio not found
- `u102`: `err-already-exists` - Portfolio already exists for this manager
- `u103`: `err-insufficient-balance` - Insufficient balance (reserved for future use)
- `u104`: `err-expired` - Position has expired
- `u105`: `err-invalid-amount` - Invalid amount or allocation value

## Usage Example

### 1. Initialize Portfolio
```clarity
(contract-call? .portfolio-rebalancer initialize-portfolio u1000000)
```

### 2. Create Synthetic Position
```clarity
(contract-call? .portfolio-rebalancer create-synthetic-position
  "STX"           ;; asset
  u2000           ;; target 20% allocation
  u1500           ;; current 15% allocation
  "call"          ;; position type
  u100000         ;; strike price
  u1000000        ;; expiry block height
  u5000)          ;; premium paid
```

### 3. Rebalance Portfolio
```clarity
(contract-call? .portfolio-rebalancer rebalance-portfolio
  u0              ;; position-id
  u2000)          ;; adjust to 20%
```

### 4. Close Position
```clarity
(contract-call? .portfolio-rebalancer close-position u0)
```

## Deployment

### Prerequisites
- Clarinet CLI installed
- Stacks blockchain node access

### Steps

1. Clone the repository
2. Run syntax check:
   ```bash
   clarinet check
   ```
3. Run tests:
   ```bash
   clarinet test
   ```
4. Deploy to testnet or mainnet using Clarinet

## Testing

The contract should be thoroughly tested with the following scenarios:
- Portfolio initialization
- Creating multiple positions
- Position expiry validation
- Access control enforcement
- Allocation limits
- Rebalancing operations

## Limitations

- Asset identifiers are limited to 10 ASCII characters
- Maximum allocation is 10000 basis points (100%)
- No automated position settlement on expiry
- Premium payment tracking only (no actual token transfers)

## Future Enhancements

- Integration with fungible token standard (SIP-010)
- Automated position settlement
- Multi-asset portfolio support
- Advanced rebalancing algorithms
- Position collateral management

## License

This smart contract is provided as-is for educational and commercial use.

## Security Considerations

This contract has not been formally audited. Before deploying to mainnet with real assets, consider:
- Comprehensive unit testing
- Integration testing
- Professional security audit
- Gradual rollout with limited exposure

## Support

For issues, questions, or contributions, please refer to the project repository.