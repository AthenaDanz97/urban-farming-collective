# Urban Farming Collective

A blockchain-based platform for managing urban farming cooperatives, enabling resource sharing, harvest distribution, and community-supported agriculture programs. This decentralized system features automated crop planning, yield prediction, and fair distribution algorithms built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Urban Farming Collective platform addresses the growing need for sustainable urban agriculture by providing a transparent, automated system for managing farming cooperatives. By leveraging blockchain technology, we ensure fair resource allocation, transparent harvest distribution, and community-driven agricultural programs.

## Key Features

### Resource Sharing System
- **Equipment Management**: Track and allocate farming tools, equipment, and infrastructure
- **Resource Allocation**: Implement fair distribution algorithms for seeds, fertilizers, and supplies
- **Rental Agreements**: Manage time-based equipment rentals with automated returns
- **Maintenance Scheduling**: Track equipment maintenance and availability status

### Harvest Distribution Network
- **Yield Tracking**: Monitor crop production with quality metrics and seasonal data
- **Fair Distribution**: Calculate member allocations based on contributions and participation
- **CSA Programs**: Manage Community Supported Agriculture subscription services
- **Dynamic Pricing**: Implement market-responsive pricing for produce shares

### Community Features
- **Member Contributions**: Track labor, resource, and financial contributions
- **Governance System**: Enable community voting on resource allocation and policies
- **Reputation System**: Build trust through transparent participation tracking
- **Automated Planning**: AI-driven crop planning based on historical data and member preferences

## Smart Contracts Architecture

### Resource Sharing Contract (`resource-sharing.clar`)
Manages the shared farming resources ecosystem:
- Resource registration and categorization
- Fair allocation algorithms based on member contributions
- Rental agreement automation with time-based locks
- Equipment maintenance scheduling and status tracking
- Usage analytics and optimization recommendations

### Harvest Distributor Contract (`harvest-distributor.clar`)
Handles crop distribution and CSA management:
- Seasonal yield tracking with quality assessments
- Member contribution-based distribution calculations
- Subscription management for CSA programs
- Dynamic pricing algorithms based on supply and demand
- Automated harvest allocation and delivery coordination

## Technology Stack

- **Blockchain**: Stacks Network
- **Smart Contracts**: Clarity Language
- **Development Framework**: Clarinet
- **Testing**: Clarinet Testing Framework
- **Frontend**: (To be implemented)
- **Data Storage**: On-chain for critical data, IPFS for metadata

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation
```bash
# Clone the repository
git clone https://github.com/AthenaDanz97/urban-farming-collective.git
cd urban-farming-collective

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
clarinet test
```

### Development Workflow
1. Create new contracts: `clarinet contract new <contract-name>`
2. Develop in `contracts/` directory
3. Test with `clarinet test`
4. Deploy to testnet: `clarinet deployments apply --network testnet`

## Contract Functions

### Resource Sharing Contract
- `register-resource`: Add new farming equipment or supplies
- `request-resource`: Request access to shared resources
- `allocate-resource`: Assign resources based on availability and fairness
- `return-resource`: Mark equipment as returned and available
- `schedule-maintenance`: Set maintenance periods for equipment

### Harvest Distributor Contract
- `record-harvest`: Log crop yields with quality metrics
- `calculate-distribution`: Determine member allocations
- `create-csa-share`: Set up Community Supported Agriculture subscriptions
- `distribute-harvest`: Execute allocation to members
- `update-pricing`: Adjust prices based on market conditions

## Community Governance

The platform implements a decentralized governance model where:
- Members vote on resource allocation policies
- Contribution weights influence voting power
- Transparent decision-making through on-chain governance
- Community-driven feature development and improvements

## Sustainability Impact

- **Resource Efficiency**: Maximize utilization of farming equipment and supplies
- **Food Security**: Improve local food production and distribution
- **Community Building**: Strengthen urban farming networks
- **Environmental Benefits**: Reduce waste through optimized resource sharing
- **Economic Empowerment**: Create sustainable income streams for urban farmers

## Future Roadmap

### Phase 1: Core Infrastructure
- ✅ Smart contract development
- ✅ Basic resource sharing functionality
- ✅ Harvest distribution system

### Phase 2: Enhanced Features
- [ ] Mobile application development
- [ ] IoT integration for automated monitoring
- [ ] Advanced analytics dashboard
- [ ] Multi-language support

### Phase 3: Ecosystem Expansion
- [ ] Integration with other farming platforms
- [ ] Marketplace for surplus produce
- [ ] Educational resources and training modules
- [ ] Carbon credit tracking and trading

## Contributing

We welcome contributions from the community! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details on:
- Code standards and review process
- Bug reporting and feature requests
- Community governance participation
- Documentation improvements

## Security

Smart contracts are audited and tested extensively. For security concerns:
- Review our [Security Policy](SECURITY.md)
- Report vulnerabilities through responsible disclosure
- Participate in bug bounty programs
- Follow security best practices for wallet management

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

- **Documentation**: [docs.urbanfarmingcollective.org](https://docs.urbanfarmingcollective.org)
- **Community Forum**: [forum.urbanfarmingcollective.org](https://forum.urbanfarmingcollective.org)
- **Discord**: [discord.gg/urban-farming](https://discord.gg/urban-farming)
- **Email**: support@urbanfarmingcollective.org

---

*Building sustainable communities through blockchain-enabled urban agriculture* 🌱