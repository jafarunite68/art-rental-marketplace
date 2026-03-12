
## Overview

This smart contract system manages a peer-to-peer art rental marketplace where NFT holders can list their digital artwork for temporary rental periods. Renters gain display rights while owners maintain underlying ownership and earn passive income from their digital art collections.

## Core Features

### Art Listing Management
- Register digital art pieces with metadata and pricing
- Set rental rates (hourly, daily, weekly, monthly)
- Define minimum and maximum rental periods
- Enable or disable availability status

### Rental Operations
- Browse available artwork listings
- Initiate rental agreements with upfront payment
- Automatic rental period tracking
- Secure deposit handling for damage protection

### Payment System
- Automated payment distribution
- Platform fee collection (configurable percentage)
- Deposit management and refund logic
- Revenue tracking for art owners

### Access Control
- Owner-only listing management
- Renter verification and authentication
- Admin functions for platform governance
- Emergency pause functionality

## Smart Contract Architecture

The system consists of a single comprehensive contract handling:
- NFT artwork registration and metadata storage
- Rental agreement creation and lifecycle management
- Payment processing and escrow services
- Dispute resolution mechanisms
- Platform analytics and reporting

## Data Structures

### Art Listings
- Unique artwork identifier
- Owner principal address
- Metadata URI and description
- Pricing tiers and rental terms
- Availability status
- Total rental count and revenue

### Rental Agreements
- Rental ID and associated artwork
- Renter principal address
- Start and end timestamps
- Payment amount and deposit
- Agreement status (active, completed, disputed)

### User Profiles
- Reputation scores
- Rental history
- Revenue statistics
- Dispute records

## Security Features

- Reentrancy protection on payment functions
- Time-based access controls
- Owner authorization checks
- Deposit locking mechanisms
- Emergency shutdown capability

## Use Cases

1. **Digital Art Collectors**: Monetize NFT holdings through temporary rentals
2. **Interior Designers**: Access rotating art for client spaces
3. **Corporate Offices**: Display curated digital art without permanent purchase
4. **Event Planners**: Rent themed artwork for temporary installations
5. **Residential Users**: Refresh home decor with seasonal digital art

## Technical Requirements

- Stacks blockchain compatibility
- Clarity smart contract language
- NFT standard compliance
- Timestamp-based rental tracking
- Secure payment handling

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Configure network settings in `settings/` directory and deploy using Clarinet deployment plans.

## Contract Functions

### Public Functions
- `list-artwork`: Register new art piece for rental
- `update-listing`: Modify pricing and availability
- `rent-artwork`: Initiate rental agreement
- `complete-rental`: Finalize rental and process payments
- `cancel-rental`: Early termination with partial refund
- `submit-dispute`: Flag issues for resolution

### Read-Only Functions
- `get-artwork-details`: Retrieve listing information
- `get-rental-status`: Check active rental details
- `calculate-rental-cost`: Preview pricing
- `get-owner-earnings`: View revenue statistics
- `check-availability`: Verify rental availability

### Admin Functions
- `set-platform-fee`: Adjust marketplace commission
- `pause-contract`: Emergency shutdown
- `resolve-dispute`: Mediate rental conflicts

## Economic Model

- Platform fee: 5% of each rental transaction
- Deposit requirement: 20% of total rental cost
- Owner payout: 95% of rental fee
- Refundable deposit upon successful completion

## Development Roadmap

- [x] Core rental marketplace functionality
- [x] Payment and deposit system
- [x] Basic dispute resolution
- [ ] Multi-chain NFT support
- [ ] Advanced reputation system
- [ ] Automated price optimization
- [ ] Integration with digital display hardware

## License

MIT License - Open source and community-driven

## Support

For questions and technical support, refer to the documentation in the `/docs` directory.
