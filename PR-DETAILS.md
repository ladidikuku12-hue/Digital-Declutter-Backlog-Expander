## Overview

This PR introduces two Clarity smart contracts that gamify digital organization chaos by tracking folder proliferation and duplicate screenshots on the Stacks blockchain.

## Contracts Added

### 1. `misc-folder-proliferation-score.clar` (276 lines)

A comprehensive scoring system that rewards users for their creative folder naming disasters.

**Key Features:**
- Folder registration with chaos score calculation
- Pattern detection (FINAL, Copy, version suffixes)
- User score tracking and leaderboard system
- Global statistics and analytics
- Duplicate folder name prevention

**Public Functions:**
- `register-folder` - Register a new folder and calculate its chaos score
- `reset-user-score` - Admin function to reset user scores

**Read-Only Functions:**
- `get-folder` - Retrieve folder details by ID
- `get-user-score` - Get user statistics
- `get-total-folders` - Total folders tracked
- `get-total-users` - Total active users
- `get-leader` - Current leaderboard leader
- `get-leaderboard-entry` - Get leaderboard by rank
- `folder-exists` - Check if folder name exists
- `get-stats` - Complete contract statistics

**Scoring Algorithm:**
- Base score: 10 points
- Length multiplier: 5 points per character
- FINAL suffix: +25 points
- Copy suffix: +15 points
- Version suffix: +20 points
- Nesting depth: +30 points per level

### 2. `duplicate-screenshot-recognition.clar` (430 lines)

Detects and catalogs duplicate screenshots using pattern recognition and clustering.

**Key Features:**
- Screenshot registration with duplicate detection
- Pattern hashing for similarity detection
- Collection management with size limits (max 1000)
- Duplicate cluster creation
- Recognition scoring and leaderboards

**Public Functions:**
- `register-screenshot` - Register a screenshot with automatic duplicate detection
- `create-cluster` - Group related duplicates into clusters
- `reset-collection` - Admin function to reset collections

**Read-Only Functions:**
- `get-screenshot` - Retrieve screenshot details
- `get-collection` - Get user collection stats
- `get-pattern-info` - Get pattern information by filename
- `get-cluster` - Get duplicate cluster details
- `get-total-screenshots` - Total screenshots registered
- `get-total-collectors` - Total collectors
- `get-total-duplicates` - Total duplicates detected
- `get-top-collector` - Top collector information
- `get-leaderboard-entry` - Get leaderboard entry by rank
- `get-stats` - Complete contract statistics
- `is-screenshot-duplicate` - Check if screenshot is a duplicate

**Scoring Algorithm:**
- Base recognition score: 5 points
- Sequential bonus: +20 points for duplicates
- High count multiplier: 10 points per 10 screenshots
- Pattern match bonus: +15 points for common patterns (S, i, I, _)

## Technical Implementation

**Data Structures:**
- Maps for efficient data storage and retrieval
- Principal-based user tracking
- SHA256 hashing for pattern detection
- Leaderboard systems for gamification
- Timestamp tracking using stacks-block-height

**Security Features:**
- Owner-only admin functions
- Input validation for all public functions
- Duplicate prevention mechanisms
- Collection size limits to prevent abuse
- Error handling with descriptive error codes

**Error Codes:**

*Folder Proliferation Contract:*
- `u100` - Owner only
- `u101` - Not found
- `u102` - Invalid score
- `u103` - Already exists
- `u104` - Invalid name

*Screenshot Recognition Contract:*
- `u200` - Owner only
- `u201` - Not found
- `u202` - Invalid input
- `u203` - Already registered
- `u204` - Invalid sequence
- `u205` - Collection full

## Testing

Both contracts have been validated using `clarinet check` with zero errors. Test scaffolds have been generated for comprehensive unit testing.

## Design Philosophy

Instead of fighting digital entropy, these contracts embrace it. Users are rewarded for:
- Creating folders with increasingly desperate names
- Accumulating screenshot duplicates
- Building impressive collections of organizational failures

The system converts digital hoarding guilt into blockchain-verified achievements, gamifying what was previously a source of frustration.

## Future Enhancements

- Integration with file system monitors
- Cross-contract achievement system
- NFT generation for exceptional chaos
- Social features and community leaderboards
- Advanced pattern recognition algorithms

## Code Quality

- Clean, well-documented Clarity code
- Consistent naming conventions
- Efficient data structures
- Comprehensive error handling
- No cross-contract dependencies
- Follows Clarity best practices

---

**Contract Line Counts:**
- misc-folder-proliferation-score: 276 lines
- duplicate-screenshot-recognition: 430 lines
- **Total: 706 lines of functional Clarity code**
