# CoverStack 

A decentralized insurance protocol built on Stacks, enabling Bitcoin-backed insurance policies for crypto assets and smart contracts.

## Overview

CoverStack provides decentralized insurance coverage for various crypto-related risks, leveraging the security of Bitcoin through the Stacks blockchain. Users can purchase insurance policies, submit claims, and participate in the insurance pool to earn premiums.

## Features

- **Multiple Policy Types**: Support for wallet insurance, smart contract coverage, and transaction protection
- **Flexible Coverage**: Customizable coverage amounts and duration
- **Decentralized Claims**: Transparent claim submission and processing
- **Insurance Pool**: Community-driven liquidity pool for coverage payouts
- **Premium Calculation**: Dynamic premium pricing based on coverage amount and duration
- **Policy Management**: Cancel policies with partial refunds, view all active policies

## Smart Contract Functions

### Read-Only Functions

- `get-policy(policy-id)` - Retrieve policy details
- `get-claim(claim-id)` - Retrieve claim details
- `get-user-policies(user)` - Get all policies for a user
- `get-pool-balance()` - View total insurance pool balance
- `get-user-contribution(user)` - View user's contribution to the pool
- `calculate-premium(coverage-amount, duration-blocks)` - Calculate premium for a policy

### Public Functions

- `purchase-policy(policy-type, coverage-amount, duration-blocks)` - Buy an insurance policy
- `submit-claim(policy-id, claim-amount, evidence-hash)` - Submit a claim on an active policy
- `approve-claim(claim-id)` - Approve a pending claim (owner only)
- `pay-claim(claim-id)` - Process payment for approved claims
- `contribute-to-pool(amount)` - Add liquidity to the insurance pool
- `cancel-policy(policy-id)` - Cancel active policy (50% refund)

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testing

### Installation

1. Clone the repository:
```bash
git clone https://github.com/mandystella/CoverStack.git
cd coverstack
```

2. Initialize Clarinet project (if not already done):
```bash
clarinet integrate
```

3. Add the contract to your Clarinet.toml:
```toml
[contracts.coverstack]
path = "contracts/coverstack.clar"
```

## Policy Types

1. **Wallet Insurance (u1)**: Protection against wallet hacks and unauthorized access
2. **Smart Contract Insurance (u2)**: Coverage for smart contract vulnerabilities and exploits
3. **Transaction Insurance (u3)**: Protection for high-value transactions

## Premium Calculation

Premiums are calculated based on:
- 1% of the coverage amount (base premium)
- 0.01 STX per block of coverage duration

Example: For 10 STX coverage over 1000 blocks:
- Base premium: 0.1 STX
- Duration premium: 0.1 STX
- Total: 0.2 STX

## Roadmap

- [ ] Implement DAO governance for claim approvals
- [ ] Add oracle integration for automated claim verification
- [ ] Support for multiple token types beyond STX
- [ ] Implement staking rewards for pool contributors
- [ ] Add reinsurance mechanisms
- [ ] Build frontend dApp interface
- [ ] Audit smart contracts
- [ ] Mainnet deployment