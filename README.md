# Budget-vs-Vibes-Reconciliation-Engine

A Clarity smart contract system that aligns spreadsheets with the siren song of online carts, helping users reconcile their budgeting intentions with their actual spending impulses.

## Overview

The Budget-vs-Vibes-Reconciliation-Engine is a decentralized financial awareness system built on the Stacks blockchain. It provides automated monitoring and auditing capabilities to help users understand their spending patterns, particularly focusing on impulse purchases and subscription management.

## Architecture

This project consists of two main smart contracts:

### 1. Impulse Buy Precrime Contract (`impulse-buy-precrime.clar`)

Flags items described as 'little treat' three times in a row. This contract acts as a preventive system that identifies patterns of impulse buying behavior before they become problematic financial habits.

**Key Features:**
- Pattern detection for repeated small purchases
- Threshold-based alerting system
- User-specific tracking and analytics
- Immutable purchase history on-chain

### 2. Subscription Amnesia Auditor Contract (`subscription-amnesia-auditor.clar`)

Finds trials you married by accident. This contract monitors and tracks subscription services, especially those that started as free trials and converted to paid subscriptions without the user's full awareness.

**Key Features:**
- Trial-to-paid subscription tracking
- Automated reminder system
- Subscription health scoring
- Cost accumulation analytics

## Technology Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Version Control:** Git/GitHub

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Git

### Installation

```bash
git clone <repository-url>
cd Budget-vs-Vibes-Reconciliation-Engine
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local development environment
clarinet integrate
```

## Project Structure

```
Budget-vs-Vibes-Reconciliation-Engine/
├── contracts/
│   ├── impulse-buy-precrime.clar
│   └── subscription-amnesia-auditor.clar
├── tests/
│   ├── impulse-buy-precrime.test.ts
│   └── subscription-amnesia-auditor.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Smart Contract Functions

### Impulse Buy Precrime

- **track-purchase**: Record a new purchase with description and amount
- **get-purchase-count**: Retrieve total purchases for a user
- **check-pattern**: Analyze if a pattern of impulse buying exists
- **get-alert-status**: Check if user has triggered alerts

### Subscription Amnesia Auditor

- **register-trial**: Register a new trial subscription
- **convert-to-paid**: Mark a trial as converted to paid
- **get-subscription-status**: Check current status of a subscription
- **calculate-total-cost**: Get total cost of all active subscriptions

## Use Cases

1. **Personal Finance Management**: Individuals can track and control their impulse spending
2. **Subscription Oversight**: Prevent unwanted subscription charges from forgotten trials
3. **Financial Education**: Learn spending patterns through on-chain analytics
4. **Budget Accountability**: Immutable record of financial decisions

## Security Considerations

- All data is stored on-chain and immutable
- Contract functions include proper authorization checks
- Input validation prevents malicious data entry
- No cross-contract calls to minimize attack surface

## Testing

Run the test suite to verify contract functionality:

```bash
clarinet test
```

## Deployment

Contracts can be deployed to Devnet, Testnet, or Mainnet using Clarinet's deployment tools:

```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is open source and available under the MIT License.

## Acknowledgments

- Built with Clarinet
- Powered by Stacks blockchain
- Inspired by the universal struggle between budget consciousness and the siren song of online shopping

## Contact

For questions, issues, or suggestions, please open an issue on GitHub or contact the development team.

---

**Remember:** Every 'little treat' counts. Let's bring awareness to our spending habits, one smart contract at a time.
