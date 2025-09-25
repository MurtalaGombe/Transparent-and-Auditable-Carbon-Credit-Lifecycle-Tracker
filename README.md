# Transparent and Auditable Carbon Credit Lifecycle Tracker

A modular, dependency-free set of Clarity smart contracts for tracking the complete lifecycle of carbon credits on the Stacks blockchain. This system provides end-to-end traceability from project registration to credit retirement with a focus on transparency and auditability.

## Overview

This project implements a comprehensive carbon credit tracking system with eight distinct but interoperable contracts that manage different stages of the carbon credit lifecycle:

1. **Roles and Identity Registry** - Access control and organization management
2. **Project Registry** - Carbon project registration and metadata
3. **Verification Registry** - Validator attestations and dispute management
4. **Issuance Registry** - Batch creation and issuance records
5. **Credit Tokenization** - NFT representation of carbon credits
6. **Retirement Registry** - Retirement records and aggregations
7. **Transfer Ledger** - Transfer history and marketplace integration
8. **Audit Log** - Unified event journal for all activities

## Key Features

- **Modular Design**: Each contract is self-contained with clearly defined purposes
- **Zero Dependencies**: No cross-contract calls for maximum flexibility and security
- **Immutable Records**: Append-only registries ensure auditability
- **URI References**: Evidence stored off-chain with on-chain references for verification
- **Granular Tracking**: NFTs enable per-ton transparency and retirement tracking
- **Dispute Management**: Verification challenges with transparent resolution
- **Comprehensive Auditing**: Unified audit log for complete traceability

## Contract Architecture

All contracts communicate through shared identifiers without direct dependencies:

```
Project → Verification → Issuance → Token → Transfer → Retirement
   ↘         ↘            ↘         ↘        ↘          ↘
                            Audit Log ← ← ← ← ← ← ← ← ← ←
```

### 1. Roles and Identity Registry
Manages organization registration, role assignments (project developer, validator, issuer, buyer, retiree), and compliance attestations.

### 2. Project Registry
Registers carbon projects with metadata including name, methodology, geography, and lifecycle states (draft, registered, approved, suspended, archived).

### 3. Verification Registry
Records validator attestations for monitoring periods, with support for dispute challenges and resolution.

### 4. Issuance Registry
Creates issuance records for validated carbon credits, linking to projects and verifications with batch attributes.

### 5. Credit Tokenization
Mints NFTs representing discrete carbon credits with provenance tracking from batch to project.

### 6. Retirement Registry
Maintains an append-only ledger of retirements with precomputed aggregates for reporting.

### 7. Transfer Ledger
Records all token transfers with optional pricing information for market transparency.

### 8. Audit Log
Provides a unified event journal referencing any entity for comprehensive audit trails.

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool

### Installation
```bash
# Clone the repository
git clone <repository-url>

# Navigate to the project directory
cd Transparent-and-Auditable-Carbon-Credit-Lifecycle-Tracker

# Run tests
npm test
```

### Deployment Order
1. Roles and Identity Registry
2. Project Registry
3. Verification Registry
4. Issuance Registry
5. Credit Tokenization
6. Retirement Registry
7. Transfer Ledger (optional)
8. Audit Log

## Design Principles

- **No Hidden Coupling**: Contracts reference shared IDs only without inter-contract calls
- **Evidence-First Design**: URIs and attestations stored alongside IDs for third-party review
- **Finality of Retirement**: Dedicated registry and token status prevent double-counting
- **Privacy by Design**: Optional fields allow redaction while preserving structural integrity

## Production Considerations

- Add role assertions via local allowlists
- Implement rate limits for spam protection
- Provide read-only functions for list pagination
- Use versioned contracts with clear migration paths
- Enforce schema constraints for data validation

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.