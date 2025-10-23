
A decentralized digital birth registry system built on the Stacks blockchain using Clarity smart contracts. BirthNet enables verified identity creation through blockchain-based birth certificate registration with immutable record-keeping.

## Overview

BirthNet provides a trustless, transparent, and permanent system for registering birth records on the blockchain. Each birth certificate is cryptographically secured and linked to verified identities, creating a foundation for digital identity management.

## Features

- **Birth Certificate Registration**: Register new birth records with complete details
- **Identity Verification**: Create verified digital identities from birth
- **Guardian Management**: Multi-guardian support for minors
- **Immutable Records**: Permanent, tamper-proof birth records on blockchain
- **Access Control**: Privacy-preserving access controls for sensitive data
- **Certificate Lookup**: Query and verify birth certificates
- **Statistics Tracking**: System-wide analytics and metrics

## Smart Contract Functions

### Public Functions

- `register-birth`: Register a new birth certificate
- `add-guardian`: Add additional guardian to an existing record
- `remove-guardian`: Remove a guardian from a record
- `update-contact-info`: Update guardian contact information
- `grant-access`: Grant access to view birth record
- `revoke-access`: Revoke access to view birth record
- `mark-as-verified`: Official verification by authorized entities

### Read-Only Functions

- `get-birth-record`: Retrieve complete birth record
- `get-record-by-id`: Get record by certificate ID
- `check-access`: Verify if caller has access to view record
- `is-guardian`: Check if address is guardian
- `get-total-registrations`: Get total number of registrations
- `get-verification-status`: Check if record is verified

## Data Structure

Each birth certificate contains:
- Full name (first, middle, last)
- Date and time of birth
- Place of birth (city, country)
- Gender
- Primary guardian information
- Registration timestamp
- Verification status
- Unique certificate ID

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js (for testing)

### Installation

```bash
cd birthnet
clarinet check
```

### Running Tests

```bash
npm test
```

### Contract Deployment

```bash
clarinet deploy
```

## Usage Example

```clarity
;; Register a new birth
(contract-call? .birthnet register-birth
  "John"
  "Michael"
  "Doe"
  u1672531200  ;; timestamp
  "New York"
  "USA"
  "male"
  tx-sender
  "guardian@email.com"
)
```

## Security Considerations

- Only guardians can modify records they registered
- Access control enforced for viewing sensitive data
- Immutable core data prevents tampering
- Official verification adds trust layer

## License

MIT License

## Contributing

Contributions welcome! Please submit pull requests or open issues for bugs and feature requests.

## Contact

For questions or support, please open an issue in the repository.
