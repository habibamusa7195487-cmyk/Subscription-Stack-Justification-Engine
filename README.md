# Subscription Stack Justification Engine

A Clarity smart contract system that generates increasingly creative reasons to keep subscriptions you forgot to cancel.

## Overview

The Subscription Stack Justification Engine is a blockchain-based solution designed to track, analyze, and justify subscription behaviors. This system leverages smart contracts to predict subscription amnesia patterns and calculate the value derived from push notifications and subscription services.

## Features

### Free Trial Amnesia Scheduler
- Predicts the exact day users will forget to unsubscribe from free trials
- Tracks subscription start dates and trial periods
- Generates reminders and probability scores for cancellation amnesia
- Maintains historical data for pattern analysis

### Value Per Notification Calculator
- Converts push alerts into measurable monthly burn rate
- Tracks notification frequency and associated costs
- Calculates ROI for subscription notifications
- Provides transparency on notification-to-cost ratios

## Architecture

This project consists of two primary smart contracts:

1. **free-trial-amnesia-scheduler.clar** - Manages subscription tracking and amnesia prediction
2. **value-per-notification-calculator.clar** - Handles notification value calculations and cost analysis

Both contracts are built with pure Clarity, utilizing native data types and functions without external dependencies or cross-contract calls.

## Technical Details

- **Language**: Clarity
- **Framework**: Clarinet
- **Blockchain**: Stacks
- **Contract Standards**: Independent contracts with no trait dependencies

## Smart Contract Capabilities

### Data Storage
- Map-based data structures for efficient lookups
- Persistent storage of subscription records
- Historical tracking of user behavior patterns

### Core Functions
- Subscription registration and management
- Date-based prediction algorithms
- Notification tracking and valuation
- Statistical analysis of user patterns

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm (for testing)
- Git for version control

### Installation

```bash
# Clone the repository
git clone https://github.com/yahyahabiba377-netizen/Subscription-Stack-Justification-Engine.git

# Navigate to project directory
cd Subscription-Stack-Justification-Engine

# Install dependencies
npm install

# Run contract checks
clarinet check
```

### Testing

```bash
# Run all tests
npm test

# Check contract syntax
clarinet check

# Open Clarinet console
clarinet console
```

## Contract Functions

### Free Trial Amnesia Scheduler
- `register-subscription`: Register a new subscription with trial details
- `predict-amnesia-date`: Calculate predicted cancellation amnesia date
- `get-subscription-status`: Retrieve current subscription information
- `update-reminder`: Modify reminder settings
- `calculate-risk-score`: Determine amnesia probability

### Value Per Notification Calculator
- `register-notification`: Log a new notification event
- `calculate-value-per-notification`: Compute individual notification value
- `get-monthly-burn-rate`: Calculate total monthly notification costs
- `analyze-roi`: Determine return on investment for notifications
- `get-notification-stats`: Retrieve statistical data

## Use Cases

1. **Personal Finance Management**: Track subscription costs and notification value
2. **Behavioral Analysis**: Understand subscription cancellation patterns
3. **Budget Optimization**: Identify high-cost, low-value subscriptions
4. **Reminder Systems**: Automated alerts for trial end dates
5. **Data Analytics**: Aggregate patterns across multiple users

## Security Considerations

- All user data is stored on-chain with privacy considerations
- Principal-based access control for user-specific data
- No administrative override functions
- Immutable historical records for transparency

## Development Roadmap

- [x] Core contract architecture
- [x] Subscription tracking functionality
- [x] Notification value calculation
- [x] Amnesia prediction algorithms
- [ ] Enhanced analytics dashboard
- [ ] Multi-subscription bundling
- [ ] Integration with common subscription platforms

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Ensure `clarinet check` passes
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For questions, issues, or feature requests, please open an issue on GitHub.

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.
