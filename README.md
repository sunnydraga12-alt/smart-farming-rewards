
A blockchain-based rewards system that incentivizes farmers to adopt sustainable agricultural practices through token distribution and verification mechanisms.

## Overview

This smart contract establishes a transparent token economy where farmers receive rewards for implementing verified sustainable farming practices. The system tracks farming activities, validates sustainability claims through authorized verifiers, and distributes tokens based on practice impact and consistency.

## Core Features

### Farmer Registration
- Farmers register with location and farm size details
- Unique identifier assignment for tracking
- Profile management capabilities

### Sustainable Practice Tracking
- Multiple practice categories (water conservation, organic methods, soil health, carbon reduction, biodiversity)
- Practice submission with evidence documentation
- Timestamp-based activity logging

### Verification System
- Authorized verifier network
- Multi-level verification (pending, approved, rejected)
- Immutable verification records

### Token Distribution
- Automatic token calculation based on practice type and impact
- Claim mechanism for approved practices
- Balance tracking per farmer

### Impact Metrics
- Practice-specific impact multipliers
- Seasonal bonus structures
- Cumulative sustainability scoring

## Contract Functions

### Administrative
- `initialize` - Set up contract owner
- `register-verifier` - Add authorized verifiers
- `remove-verifier` - Revoke verifier access
- `update-token-rate` - Adjust reward multipliers

### Farmer Operations
- `register-farmer` - Join the program
- `submit-practice` - Report sustainable activity
- `claim-rewards` - Withdraw earned tokens
- `get-farmer-info` - View profile data
- `get-token-balance` - Check available rewards

### Verifier Operations
- `verify-practice` - Approve or reject submissions
- `batch-verify` - Process multiple submissions
- `get-verification-status` - Check practice status

### Read-Only
- `get-total-tokens-distributed` - System-wide token stats
- `get-practice-count-by-type` - Category analytics
- `calculate-potential-reward` - Preview token calculation

## Practice Categories

1. **Water Conservation** - Efficient irrigation, rainwater harvesting
2. **Organic Farming** - Chemical-free cultivation methods
3. **Soil Health** - Composting, crop rotation, cover crops
4. **Carbon Reduction** - Low-emission equipment, renewable energy
5. **Biodiversity Protection** - Habitat preservation, native species

## Token Economics

Base token amounts are multiplied by impact factors:
- High-impact practices: 3x multiplier
- Medium-impact: 2x multiplier
- Standard practices: 1x multiplier

Seasonal bonuses apply during peak agricultural periods to encourage timely sustainable interventions.

## Security Features

- Owner-only administrative functions
- Verifier authorization controls
- Double-claim prevention
- Practice ownership validation

## Technology Stack

- **Language**: Clarity
- **Development Tool**: Clarinet
- **Blockchain**: Stacks

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Deploy to devnet
clarinet integrate
```

## License

MIT
