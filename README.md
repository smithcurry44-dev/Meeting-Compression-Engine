# Meeting-Compression-Engine

**Losslessly compresses 60-minute meetings into 6-minute emails**

## Overview

Meeting-Compression-Engine is a blockchain-based smart contract system designed to extract actionable intelligence from lengthy meetings. By leveraging Clarity smart contracts on the Stacks blockchain, this system ensures transparency, immutability, and decentralized processing of meeting data.

## Core Features

### 1. Agenda Enforcement
- Automatically monitors meeting conversations
- Detects tangential discussions that exceed time limits
- Implements auto-mute functionality after 90 seconds of off-topic dialogue
- Maintains meeting efficiency and focus

### 2. Decision Extraction
- Intelligently analyzes meeting transcripts
- Identifies and extracts critical decision points
- Outputs only the essential sentences that drive action
- Eliminates noise and focuses on outcomes

## Architecture

The system consists of two primary smart contracts:

### `agenda-enforcer-bot`
Manages real-time meeting flow control, tracking speaker time allocations, detecting topic deviations, and enforcing time-based constraints to keep meetings on track.

### `decision-extractor`
Processes meeting content to identify key decisions, action items, and critical outcomes. Stores verified decisions on-chain for immutable record-keeping and accountability.

## Smart Contract Design

Both contracts are built using Clarity, Stacks' smart contract language, which provides:
- **Decidability**: Predictable execution and cost
- **Security**: No reentrancy attacks or unexpected behavior
- **Transparency**: Open-source and auditable code
- **Immutability**: Permanent record of meeting outcomes

## Use Cases

- **Corporate Meetings**: Streamline executive decisions and meeting efficiency
- **DAO Governance**: Track and verify governance decisions
- **Remote Teams**: Ensure distributed teams stay aligned and focused
- **Project Management**: Extract actionable items from planning sessions
- **Legal Compliance**: Maintain immutable records of critical business decisions

## Technical Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Development Tool**: Clarinet
- **Testing**: Clarinet Test Framework

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Node.js (for testing framework)

### Installation

```bash
# Clone the repository
git clone https://github.com/smithcurry44-dev/Meeting-Compression-Engine.git

# Navigate to project directory
cd Meeting-Compression-Engine

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development Workflow

1. **Check out development branch** for active development
2. **Main branch** contains stable, production-ready code
3. **Use clarinet check** to validate contract syntax
4. **Run tests** before submitting pull requests

## Contract Interactions

### Agenda Enforcer Bot
```clarity
;; Track speaker time
(track-speaker-time speaker-principal duration)

;; Check if topic is tangential
(detect-tangent topic-id threshold)

;; Enforce mute action
(enforce-mute meeting-id speaker-principal)
```

### Decision Extractor
```clarity
;; Submit meeting content for analysis
(submit-meeting-content meeting-id content)

;; Extract key decisions
(extract-decisions meeting-id)

;; Retrieve decision summary
(get-decision-summary meeting-id)
```

## Project Structure

```
Meeting-Compression-Engine/
├── contracts/
│   ├── agenda-enforcer-bot.clar
│   └── decision-extractor.clar
├── tests/
│   ├── agenda-enforcer-bot.test.ts
│   └── decision-extractor.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- All meeting data is hashed before on-chain storage
- Speaker identities are managed through Stacks principals
- Time-based constraints are enforced at the contract level
- Decision records are immutable once committed

## Contributing

1. Fork the repository
2. Create a feature branch from `development`
3. Make your changes and test thoroughly
4. Run `clarinet check` to validate syntax
5. Submit a pull request with clear description

## Roadmap

- [ ] Integration with popular meeting platforms (Zoom, Teams, Meet)
- [ ] AI-powered sentiment analysis for decision quality
- [ ] Multi-language support for global teams
- [ ] Mobile app for meeting participants
- [ ] Real-time dashboard for meeting analytics

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue on GitHub or reach out to the development team.

## Acknowledgments

Built with Clarity and Clarinet by the Stacks ecosystem. Special thanks to the Hiro team for their excellent developer tools.

---

**Transform your meetings from time-sinks into productivity engines with Meeting-Compression-Engine.**
