# Decentralized DNS Alternative

A censorship-resistant domain name system alternative built on blockchain technology.

## Overview

This project provides a decentralized alternative to traditional DNS systems, enabling uncensorable name resolution and distributed DNS record management. By leveraging blockchain technology, it ensures domain ownership cannot be arbitrarily revoked and DNS records remain resistant to takedowns.

## Features

- **Uncensorable Name Resolution**: Domain names cannot be censored or removed by central authorities
- **Distributed DNS Records**: Records are stored across the blockchain network
- **Domain Ownership**: Cryptographic proof of domain ownership
- **Resistance to Takedowns**: No single point of failure for domain resolution
- **Free Internet Infrastructure**: Open and permissionless access to domain registration

## Smart Contracts

### name-registry

The core contract that manages the decentralized DNS system:

- Registers domain names with distributed ownership
- Manages DNS record updates and propagation
- Handles subdomain delegation
- Provides censorship-resistant name resolution

## Technical Architecture

The system uses Clarity smart contracts on the Stacks blockchain to ensure:
- Immutable ownership records
- Transparent registration process
- Decentralized resolution mechanism
- Secure subdomain management

## Use Cases

- **Free Speech Platforms**: Websites that need protection from takedown attempts
- **Decentralized Applications**: dApps requiring permanent, uncensorable domain names
- **Anonymous Services**: Services requiring domain name privacy
- **Alternative Networks**: Building blocks for decentralized internet infrastructure

## Getting Started

### Prerequisites

- Clarinet installed
- Stacks wallet
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet integrate
```

### Testing

```bash
clarinet test
```

## Contract Functions

The name-registry contract provides the following key functions:

- `register-domain`: Register a new domain name
- `update-dns-record`: Update DNS records for owned domains
- `transfer-domain`: Transfer domain ownership
- `create-subdomain`: Delegate subdomain management
- `resolve-name`: Look up DNS records for a domain

## Security Considerations

- Domain ownership is tied to blockchain addresses
- All transactions are publicly verifiable
- DNS records are immutable once set (updates require ownership proof)
- Subdomain delegation can be revoked by parent domain owner

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting pull requests.

## License

MIT License

## Contact

For questions and support, please open an issue in the repository.
