
## Overview

GridNet is a decentralized autonomous organization (DAO) for smart grid energy balancing built on the Stacks blockchain using Clarity smart contracts. The system enables automated energy distribution, peer-to-peer energy trading, and democratic governance for grid operations.

## Features

### Energy Management
- **Energy Production Registration**: Grid participants can register as energy producers with specified capacity
- **Energy Consumption Tracking**: Monitor and track energy consumption across the grid
- **Automated Balancing**: Smart algorithms to balance energy supply and demand
- **Energy Trading**: Peer-to-peer energy trading between producers and consumers

### DAO Governance
- **Proposal Creation**: Community members can create governance proposals
- **Voting System**: Democratic voting mechanism for grid decisions
- **Grid Parameter Management**: Vote on critical grid parameters like energy prices and distribution rules
- **Emergency Controls**: Multi-signature emergency shutdown capabilities

### Grid Monitoring
- **Real-time Grid Status**: Monitor current grid load, production, and consumption
- **Energy Pricing**: Dynamic pricing based on supply and demand
- **Performance Metrics**: Track grid efficiency and participant performance
- **Historical Data**: Maintain records of energy transactions and grid operations

## Smart Contract Architecture

### Core Contract: `grid-dao.clar`

The main contract implements:
- Energy producer/consumer management
- Energy balance tracking
- Governance voting system
- Grid parameter controls
- Emergency management
- Energy trading marketplace

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Node.js for running tests

### Installation

1. Clone the repository
2. Navigate to the project directory
3. Run `clarinet check` to verify contract syntax
4. Run tests with `npm test`

### Usage

#### Register as Energy Producer
```clarity
(contract-call? .grid-dao register-producer u1000) ;; Register with 1000kW capacity
```

#### Register as Energy Consumer
```clarity
(contract-call? .grid-dao register-consumer u500) ;; Register with 500kW demand
```

#### Create Governance Proposal
```clarity
(contract-call? .grid-dao create-proposal "Increase base energy price" u86400) ;; 24 hour voting period
```

#### Vote on Proposal
```clarity
(contract-call? .grid-dao vote-proposal u1 true) ;; Vote yes on proposal 1
```

## Grid Economics

### Energy Pricing
- Base price determined by DAO governance
- Dynamic pricing based on supply/demand ratio
- Incentives for peak/off-peak production

### Token Rewards
- Producers earn tokens for energy contribution
- Efficient grid operators receive bonus rewards
- DAO participants earn governance tokens

## Security Features

- Multi-signature emergency controls
- Rate limiting on critical functions
- Proposal validation and spam protection
- Energy balance verification
- Access control for grid operations

## Development

### Contract Testing
```bash
clarinet check
clarinet test
```

### Local Development
```bash
clarinet integrate
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For technical support or questions about GridNet, please open an issue on the GitHub repository.

## Roadmap

- [ ] Advanced energy forecasting algorithms
- [ ] Integration with IoT grid sensors
- [ ] Cross-chain energy trading
- [ ] Carbon credit tracking
- [ ] Mobile app for grid participants