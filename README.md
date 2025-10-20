# MemberInvoice

A comprehensive membership billing system built on the Stacks blockchain using Clarity smart contracts. MemberInvoice provides tiered pricing, family plan support, and integrated loyalty rewards for managing member subscriptions and payments.

## Overview

MemberInvoice is a decentralized membership management solution that enables organizations to handle subscription billing with flexible pricing tiers, family plan discounts, and a built-in loyalty rewards program. The smart contract automates invoice generation, payment processing, and membership lifecycle management on the Stacks blockchain.

## Features

- **Tiered Membership Plans**: Three membership tiers (Basic, Premium, Enterprise) with distinct pricing
- **Family Plans**: Support for family memberships with up to 5 members and 20% discount
- **Loyalty Rewards System**: Earn points with every payment that can be redeemed for discounts
- **Automated Invoice Management**: Automatic invoice generation and tracking for all members
- **Membership Lifecycle**: Complete member registration, upgrade, deactivation, and reactivation flows
- **Payment Processing**: Secure STX payment handling with loyalty point redemption
- **Family Member Management**: Family heads can add and manage family members under one plan
- **Transparent Pricing**: Read-only functions for price calculations and member information

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3
- **Token**: STX (Stacks)
- **Version**: 1.0.0

### Membership Tiers and Pricing

| Tier | Price (STX) | Price (microSTX) |
|------|-------------|------------------|
| Basic | 10 STX | 10,000,000 |
| Premium | 25 STX | 25,000,000 |
| Enterprise | 50 STX | 50,000,000 |

### Family Plan Benefits

- **Discount**: 20% off regular tier pricing
- **Maximum Members**: 5 members per family plan
- **Shared Tier**: All family members inherit the family head's tier

### Loyalty Rewards

- **Earn Rate**: 100 points per payment
- **Redemption Rate**: 1,000 points = 1 STX discount
- **Usage**: Points can be applied during invoice payment

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- Node.js (v14 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MemberInvoice
```

2. Install dependencies:
```bash
cd MemberInvoice_contract
npm install
```

3. Run Clarinet checks:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register as a New Member

Register with a Basic tier individual membership:
```clarity
(contract-call? .MemberInvoice register-member u1 false)
```

Register with a Premium tier family plan:
```clarity
(contract-call? .MemberInvoice register-member u2 true)
```

### Add Family Members

As a family plan head, add a family member:
```clarity
(contract-call? .MemberInvoice add-family-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Pay an Invoice

Pay invoice #1 without using loyalty points:
```clarity
(contract-call? .MemberInvoice pay-invoice u1 u0)
```

Pay invoice #2 using 5,000 loyalty points (5 STX discount):
```clarity
(contract-call? .MemberInvoice pay-invoice u2 u5000)
```

### Upgrade Membership Tier

Upgrade from Basic (u1) to Premium (u2):
```clarity
(contract-call? .MemberInvoice upgrade-tier u2)
```

### Manage Membership Status

Deactivate membership:
```clarity
(contract-call? .MemberInvoice deactivate-membership)
```

Reactivate membership:
```clarity
(contract-call? .MemberInvoice reactivate-membership)
```

### Query Member Information

Get member details:
```clarity
(contract-call? .MemberInvoice get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Get invoice details:
```clarity
(contract-call? .MemberInvoice get-invoice u1)
```

Get all member invoices:
```clarity
(contract-call? .MemberInvoice get-member-invoices 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Get family members list:
```clarity
(contract-call? .MemberInvoice get-family-members 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Calculate invoice amount with family discount:
```clarity
(contract-call? .MemberInvoice calculate-invoice-amount u2 true)
```

## Contract Functions Documentation

### Public Functions

#### `register-member`
Registers a new member with specified tier and plan type.

**Parameters:**
- `tier` (uint): Membership tier (1=Basic, 2=Premium, 3=Enterprise)
- `is-family-plan` (bool): Whether to register as family plan

**Returns:** `(response uint uint)` - Invoice ID on success

**Errors:**
- `ERR-ALREADY-MEMBER (u106)`: Caller is already registered
- `ERR-INVALID-TIER (u105)`: Invalid tier specified

#### `add-family-member`
Adds a new member to the caller's family plan.

**Parameters:**
- `new-member` (principal): Address of the new family member

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-MEMBER-NOT-FOUND (u101)`: Caller is not a registered member
- `ERR-NOT-AUTHORIZED (u100)`: Caller doesn't have a family plan
- `ERR-FAMILY-LIMIT-REACHED (u107)`: Maximum 5 family members reached
- `ERR-ALREADY-MEMBER (u106)`: New member is already registered

#### `create-invoice`
Creates a new invoice for a member.

**Parameters:**
- `member` (principal): Member address
- `tier` (uint): Membership tier
- `is-family-plan` (bool): Whether family discount applies

**Returns:** `(response uint uint)` - Invoice ID

**Errors:**
- `ERR-MEMBER-NOT-FOUND (u101)`: Member not found

#### `pay-invoice`
Pays an outstanding invoice with optional loyalty point redemption.

**Parameters:**
- `invoice-id` (uint): Invoice identifier
- `use-loyalty-points` (uint): Loyalty points to redeem (1000 points = 1 STX)

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-INVOICE-NOT-FOUND (u102)`: Invoice doesn't exist
- `ERR-MEMBER-NOT-FOUND (u101)`: Member not found
- `ERR-NOT-AUTHORIZED (u100)`: Invoice doesn't belong to caller
- `ERR-ALREADY-PAID (u103)`: Invoice already paid
- `ERR-INVALID-PAYMENT (u109)`: Insufficient loyalty points

#### `upgrade-tier`
Upgrades member to a higher tier.

**Parameters:**
- `new-tier` (uint): Target tier (must be higher than current)

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-MEMBER-NOT-FOUND (u101)`: Member not found
- `ERR-INVALID-TIER (u105)`: Invalid tier or attempting downgrade

#### `deactivate-membership`
Deactivates the caller's membership.

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-MEMBER-NOT-FOUND (u101)`: Member not found

#### `reactivate-membership`
Reactivates a previously deactivated membership.

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-MEMBER-NOT-FOUND (u101)`: Member not found

### Read-Only Functions

#### `get-member`
Retrieves member information.

**Parameters:**
- `member` (principal): Member address

**Returns:** `(optional {...})` - Member data or none

#### `get-invoice`
Retrieves invoice details.

**Parameters:**
- `invoice-id` (uint): Invoice identifier

**Returns:** `(optional {...})` - Invoice data or none

#### `get-member-invoices`
Gets list of all invoice IDs for a member.

**Parameters:**
- `member` (principal): Member address

**Returns:** `(optional (list 100 uint))` - List of invoice IDs or none

#### `get-family-members`
Gets list of family members for a family head.

**Parameters:**
- `family-head` (principal): Family head address

**Returns:** `(optional (list 5 principal))` - List of family member addresses or none

#### `get-tier-price`
Gets the base price for a tier.

**Parameters:**
- `tier` (uint): Tier identifier

**Returns:** `uint` - Price in microSTX

#### `calculate-invoice-amount`
Calculates invoice amount including family discount if applicable.

**Parameters:**
- `tier` (uint): Membership tier
- `is-family-plan` (bool): Whether family discount applies

**Returns:** `uint` - Final amount in microSTX

#### `get-loyalty-discount`
Converts loyalty points to STX discount value.

**Parameters:**
- `points` (uint): Loyalty points

**Returns:** `uint` - Discount in microSTX

#### `has-unpaid-invoices`
Checks if member has any invoices on record.

**Parameters:**
- `member` (principal): Member address

**Returns:** `bool` - True if member has invoices

## Data Structures

### Member Record
```clarity
{
  tier: uint,                      ;; Membership tier
  is-family-plan: bool,            ;; Family plan flag
  family-head: (optional principal), ;; Family head if family member
  joined-at: uint,                 ;; Block height at registration
  loyalty-points: uint,            ;; Accumulated loyalty points
  active: bool                     ;; Membership status
}
```

### Invoice Record
```clarity
{
  member: principal,               ;; Member address
  amount: uint,                    ;; Invoice amount in microSTX
  due-date: uint,                  ;; Due date in block height
  paid: bool,                      ;; Payment status
  paid-at: (optional uint),        ;; Payment block height
  tier: uint,                      ;; Tier at invoice creation
  is-family-plan: bool            ;; Family discount applied
}
```

## Deployment Guide

### Development Environment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with contract in REPL

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Thoroughly test on testnet first

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify deployment on Stacks Explorer

## Security Notes

### Important Considerations

1. **Contract Owner**: The contract owner is set to `tx-sender` at deployment and receives all membership payments. Ensure the deploying address is properly secured.

2. **Payment Security**: All payments are transferred to the contract owner address. Verify this address is a secure, multisig, or organizational wallet.

3. **Immutability**: Once deployed, the contract cannot be modified. Thoroughly test on testnet before mainnet deployment.

4. **Family Plan Limits**: The contract enforces a maximum of 5 family members per family plan to prevent abuse.

5. **Loyalty Points**: Points are stored per member and can only be used by that member. Points cannot be transferred between members.

6. **Invoice Due Dates**: Invoices are created with a due date ~1000 blocks (~1 week) in the future. This is for tracking purposes only; the contract does not enforce late payment penalties.

7. **No Refunds**: The contract does not implement refund functionality. Payments are final once processed.

8. **Upgrade Only**: Members can only upgrade their tier, not downgrade. This prevents gaming the pricing system.

### Best Practices

- Test all functions thoroughly on devnet and testnet before mainnet deployment
- Monitor the contract owner wallet for incoming payments
- Maintain off-chain records for accounting and customer service
- Consider implementing administrative functions in a future version for emergency controls
- Document all member interactions and maintain backup records
- Regularly audit family plan memberships to ensure compliance with limits

### Known Limitations

- Maximum 100 invoices per member (list size limit)
- Maximum 5 family members per family plan
- No built-in refund or dispute resolution mechanism
- No automated recurring billing (invoices must be created manually)
- Tier upgrades are one-way (cannot downgrade)

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-MEMBER-NOT-FOUND | Member doesn't exist |
| u102 | ERR-INVOICE-NOT-FOUND | Invoice doesn't exist |
| u103 | ERR-ALREADY-PAID | Invoice already paid |
| u104 | ERR-INVALID-AMOUNT | Invalid payment amount |
| u105 | ERR-INVALID-TIER | Invalid tier or downgrade attempt |
| u106 | ERR-ALREADY-MEMBER | Address already registered |
| u107 | ERR-FAMILY-LIMIT-REACHED | Maximum family members reached |
| u108 | ERR-NOT-FAMILY-MEMBER | Not a family member |
| u109 | ERR-INVALID-PAYMENT | Insufficient loyalty points |

## Contributing

Contributions are welcome. Please ensure all changes are tested and documented.

## License

Please refer to the LICENSE file in the repository for licensing information.

## Support

For issues, questions, or contributions, please open an issue in the project repository.
