# MeritBadge Protocol

A merit-based credential issuance system built on Stacks blockchain that enables transparent and verifiable achievement tracking through fungible merit points.

## Overview

MeritBadge is a decentralized achievement badge protocol that allows organizations to issue, verify, and manage merit-based credentials. The system uses fungible tokens to represent merit points that users can earn through verified achievements and badge claims.

## Features

- **Merit Point System**: Fungible token-based points (BADGE) with 6 decimal precision
- **Multi-Tier Badges**: Support for different achievement tiers
- **Dual Issuance Methods**:
  - Direct admin awards
  - User-submitted claims with evidence verification
- **Authorized Issuers**: Role-based access control for badge verification
- **Claim Tracking**: Immutable records of all badge claims and verifications
- **System Controls**: Pausable issuance for emergency situations
- **Transfer Support**: Users can transfer merit points between accounts

## Token Specifications

- **Name**: MeritBadge
- **Symbol**: BADGE
- **Decimals**: 6
- **Max Supply**: 1,000,000,000,000 (1 trillion base units)
- **Initial Mint**: 500,000,000,000 to system admin

## Key Functions

### Read-Only Functions

- `get-name()` - Returns the token name
- `get-symbol()` - Returns the token symbol
- `get-decimals()` - Returns decimal precision
- `get-balance(principal)` - Check user's merit point balance
- `get-total-supply()` - Get total circulating supply
- `get-token-uri()` - Retrieve metadata URI
- `check-issuer-status(principal)` - Verify if address is authorized issuer
- `check-system-status()` - Check if issuance is active
- `get-badge-claim(buff, uint)` - Retrieve claim details
- `get-verification(buff, uint)` - Retrieve verification details

### Public Functions

#### For Users

**`transfer(uint, principal, principal, optional buff)`**
Transfer merit points to another user with optional memo note.

**`submit-claim(uint, uint, buff)`**
Submit a badge claim by burning points and providing evidence.
- Parameters: points to stake, badge tier, evidence hash
- Returns: claim ID hash

#### For Administrators

**`award-points(uint, principal)`**
Mint merit points directly to a recipient (admin only).

**`revoke-points(uint, principal)`**
Burn merit points from a user (admin or self).

**`add-issuer(principal)`**
Authorize a new badge issuer (admin only).

**`revoke-issuer(principal)`**
Remove issuer authorization (admin only).

**`pause-system()`**
Toggle issuance system on/off (admin only).

**`set-metadata(optional string-utf8)`**
Update token metadata URI (admin only).

#### For Authorized Issuers

**`verify-badge(uint, principal, uint, buff)`**
Verify a badge claim and mint points to awardee.
- Parameters: points to award, recipient, badge tier, verification proof
- Requires: Authorized issuer status and active system

## Workflow

### Standard Badge Issuance

1. Admin authorizes issuers using `add-issuer`
2. User submits claim with `submit-claim` (stakes points + evidence)
3. Authorized issuer verifies with `verify-badge` (mints points to user)

### Direct Award

1. Admin directly awards points using `award-points`
2. Points are immediately minted to recipient

## Error Codes

- `u500` - ERR_ACCESS_DENIED: Unauthorized access
- `u501` - ERR_NO_BALANCE: Insufficient balance
- `u502` - ERR_ZERO_INPUT: Invalid zero input
- `u503` - ERR_SYSTEM_LOCKED: Issuance paused
- `u504` - ERR_ISSUER_ACTIVE: Issuer already active
- `u505` - ERR_ISSUER_INACTIVE: Issuer not authorized
- `u506` - ERR_INVALID_USER: Invalid user address
- `u507` - ERR_BADGE_CLAIMED: Claim already processed

## Security Features

- Contract address validation prevents self-transfers
- Role-based access control for critical functions
- Duplicate claim prevention via unique claim IDs
- Emergency pause mechanism
- Immutable claim and verification records

## Events

The contract emits print events for:
- Badge claims with claimant, evidence, and tier information
- Badge verifications with awardee and points awarded

## Getting Started

### Deploy

Deploy the contract to Stacks blockchain using Clarinet or another deployment tool.

### Initialize

The contract automatically:
- Sets up system admin as deployer
- Mints initial supply to admin
- Activates issuance system

### Configure

1. Add authorized issuers: `(contract-call? .merit-badge add-issuer 'SP...)`
2. Set metadata URI: `(contract-call? .merit-badge set-metadata (some u"https://..."))`

## Use Cases

- Educational achievement tracking
- Professional certification systems
- Community contribution recognition
- Skill verification platforms
- Reputation systems
- Gamified learning platforms