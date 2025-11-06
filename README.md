# Digital Declutter Backlog Expander

A blockchain-based solution for tracking digital organization chaos through smart contracts on the Stacks blockchain.

## Overview

Digital Declutter Backlog Expander is a decentralized application that gamifies the common struggle of digital organization. Instead of fighting against the natural entropy of digital files, this system embraces it by tracking and rewarding the proliferation of miscellaneous folders and duplicate screenshots.

## Concept

This project uses Clarity smart contracts to:
- **Track folder proliferation**: Monitor the exponential growth of folders named "New Folder (final) FINAL" and similar naming patterns
- **Recognize duplicate screenshots**: Detect and catalog the recurring phenomenon of "image (23).png" style files
- **Reward digital chaos**: Convert organizational entropy into trackable, verifiable blockchain data

## Architecture

The system consists of two primary smart contracts:

### 1. Misc Folder Proliferation Score
Tracks the growth and accumulation of folders with increasingly desperate naming conventions. This contract maintains a scoring system that rewards users for the creative ways they fail to organize their files.

**Key Features:**
- Score tracking per user
- Folder pattern recognition
- Historical proliferation data
- Leaderboard functionality

### 2. Duplicate Screenshot Recognition
Detects and catalogs the endless cycle of screenshot duplication. This contract identifies patterns in filename incrementing and rewards users for their impressive collections of nearly identical images.

**Key Features:**
- Screenshot detection and tracking
- Duplicate counting mechanisms
- User-based collections
- Recognition scoring system

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet testing framework

## Smart Contracts

### Contract 1: `misc-folder-proliferation-score`
Manages the scoring system for folder proliferation tracking.

### Contract 2: `duplicate-screenshot-recognition`
Handles screenshot duplicate detection and recognition.

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
git clone <repository-url>
cd Digital-Declutter-Backlog-Expander
npm install
```

### Running Tests

```bash
clarinet test
```

### Checking Contracts

```bash
clarinet check
```

## Development

The project follows a standard Clarinet structure:

```
Digital-Declutter-Backlog-Expander/
├── contracts/           # Clarity smart contracts
├── tests/              # Contract test files
├── settings/           # Network configuration
├── Clarinet.toml       # Project configuration
└── README.md          # This file
```

## Usage

### Tracking Folder Proliferation

Users can submit their folder naming catastrophes to the blockchain, earning points based on:
- Length of the folder name
- Number of suffixes (final, FINAL, v2, copy, etc.)
- Age of the folder
- Nesting depth

### Recording Screenshot Duplicates

Users can register their screenshot collections, earning recognition for:
- Number of sequential duplicates
- File size patterns
- Timestamp clustering
- Filename creativity

## Philosophy

In the eternal struggle between organization and chaos, Digital Declutter Backlog Expander takes a radical stance: what if we just accepted the chaos? This project transforms the guilt of digital hoarding into blockchain-verified achievements.

Instead of yet another productivity tool promising to fix your digital life, this system celebrates the reality: every attempt to organize creates two new "Misc" folders, and every screenshot is destined to have at least 23 copies.

## Contributing

Contributions are welcome! Please follow the standard fork-and-pull-request workflow.

## License

MIT License - feel free to fork, modify, and use as you see fit.

## Roadmap

- [ ] Integration with file system monitors
- [ ] Mobile app for on-the-go chaos tracking
- [ ] NFT generation for particularly impressive organizational failures
- [ ] Social features and sharing
- [ ] Achievements and badges system

## Acknowledgments

Dedicated to everyone who has ever created a folder named "New Folder (1) - Copy (2) FINAL USE THIS ONE".

---

Built with Clarity on Stacks blockchain.
