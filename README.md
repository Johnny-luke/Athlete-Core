# Athlete Core Performance Tracking Smart Contract

## Overview

Athlete Core is a comprehensive performance tracking smart contract built on the Stacks blockchain using Clarity. It enables athletes to record their performance data, biometric information, and build on-chain reputation scores based on their consistency, performance, and improvement over time.

## Features

### 🏃‍♀️ Athlete Management
- **Registration System**: Athletes can register with their name and sport
- **Profile Management**: Store and retrieve athlete information
- **Verification Status**: Track verified vs unverified athletes

### 📊 Performance Tracking
- **Workout Sessions**: Record detailed performance metrics for each training session
- **Biometric Integration**: Store comprehensive health and fitness data
- **Session History**: Maintain complete workout history with timestamps

### 🏆 Reputation System
- **Multi-Factor Scoring**: Calculate reputation based on three key metrics:
  - **Consistency Score** (0-1000): Based on workout frequency
  - **Performance Score** (0-1000): Based on workout intensity and duration
  - **Improvement Score** (0-1000): Tracks progress over time
- **Total Reputation**: Combined score up to 3000 points
- **Achievement System**: Award achievements with reputation bonuses

## Contract Architecture

### Data Structures

#### Athletes Map
```clarity
{
  athlete-id: principal,
  name: string-ascii,
  sport: string-ascii,
  registration-block: uint,
  is-verified: bool,
  total-sessions: uint
}
```

#### Performance Data Map
```clarity
{
  athlete-id: principal,
  session-id: uint,
  timestamp: uint,
  heart-rate-avg: uint,
  heart-rate-max: uint,
  calories-burned: uint,
  distance-covered: uint,
  duration: uint,
  workout-type: string-ascii,
  intensity-level: uint,
  recovery-time: uint
}
```

#### Biometric Data Map
```clarity
{
  athlete-id: principal,
  timestamp: uint,
  weight: uint,
  body-fat: uint,
  muscle-mass: uint,
  resting-heart-rate: uint,
  blood-pressure-systolic: uint,
  blood-pressure-diastolic: uint,
  hydration-level: uint
}
```

#### Reputation Scores Map
```clarity
{
  athlete-id: principal,
  consistency-score: uint,
  performance-score: uint,
  improvement-score: uint,
  total-reputation: uint,
  last-updated: uint
}
```

## Public Functions

### Registration Functions

#### `register-athlete`
```clarity
(register-athlete (name (string-ascii 50)) (sport (string-ascii 30)))
```
Register a new athlete in the system.

**Parameters:**
- `name`: Athlete's name (max 50 characters)
- `sport`: Athlete's primary sport (max 30 characters)

**Returns:** `(ok true)` on success

### Data Recording Functions

#### `record-performance`
```clarity
(record-performance 
  (heart-rate-avg uint)
  (heart-rate-max uint) 
  (calories-burned uint)
  (distance-covered uint)
  (duration uint)
  (workout-type (string-ascii 30))
  (intensity-level uint)
  (recovery-time uint))
```
Record a training session with detailed performance metrics.

**Parameters:**
- `heart-rate-avg`: Average heart rate during session
- `heart-rate-max`: Maximum heart rate reached
- `calories-burned`: Total calories burned
- `distance-covered`: Distance covered in meters
- `duration`: Session duration in seconds
- `workout-type`: Type of workout (e.g., "running", "cycling")
- `intensity-level`: Intensity on a scale of 1-10
- `recovery-time`: Recovery time in seconds

**Returns:** Session ID on success

#### `record-biometrics`
```clarity
(record-biometrics
  (weight uint)
  (body-fat uint)
  (muscle-mass uint)
  (resting-heart-rate uint)
  (bp-systolic uint)
  (bp-diastolic uint)
  (hydration-level uint))
```
Record biometric and health data.

**Parameters:**
- `weight`: Weight in kg * 100 (for decimal precision)
- `body-fat`: Body fat percentage * 100
- `muscle-mass`: Muscle mass in kg * 100
- `resting-heart-rate`: Resting heart rate in BPM
- `bp-systolic`: Systolic blood pressure
- `bp-diastolic`: Diastolic blood pressure
- `hydration-level`: Hydration level percentage * 100

### Reputation Functions

#### `update-reputation-score`
```clarity
(update-reputation-score (athlete-id principal))
```
Recalculate reputation scores for an athlete.

#### `award-achievement`
```clarity
(award-achievement 
  (athlete-id principal) 
  (achievement-type (string-ascii 30))
  (description (string-ascii 100))
  (reputation-bonus uint))
```
Award an achievement to an athlete (contract owner only).

## Read-Only Functions

### Data Retrieval

- `get-athlete-info`: Get athlete profile information
- `get-performance-data`: Get specific performance session data
- `get-biometric-data`: Get biometric data for a specific timestamp
- `get-reputation-score`: Get current reputation scores
- `get-achievement`: Get achievement information
- `get-total-athletes`: Get total number of registered athletes

## Usage Examples

### 1. Register as an Athlete
```bash
clarinet console
::get_stx_account deployer
::set_tx_sender ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM

(contract-call? .Athlete-Core register-athlete "John Doe" "Running")
```

### 2. Record a Training Session
```bash
(contract-call? .Athlete-Core record-performance 
  u150    ;; heart-rate-avg
  u180    ;; heart-rate-max  
  u500    ;; calories-burned
  u5000   ;; distance-covered (5km)
  u1800   ;; duration (30 minutes)
  "running" ;; workout-type
  u7      ;; intensity-level
  u300)   ;; recovery-time (5 minutes)
```

### 3. Record Biometric Data
```bash
(contract-call? .Athlete-Core record-biometrics
  u7500   ;; weight (75kg)
  u1200   ;; body-fat (12%)
  u6000   ;; muscle-mass (60kg)
  u60     ;; resting-heart-rate
  u120    ;; bp-systolic
  u80)    ;; bp-diastolic
  u8500   ;; hydration-level (85%)
```

### 4. Check Reputation Score
```bash
(contract-call? .Athlete-Core get-reputation-score 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Installation and Testing

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js for TypeScript tests

### Setup
```bash
# Clone the repository
git clone <repository-url>
cd Athlete-Core

# Check contract syntax
clarinet check

# Run tests
npm install
npm test
```

### Project Structure
```
Athlete-Core/
├── contracts/
│   └── Athlete-Core.clar
├── tests/
│   └── Athlete-Core_test.ts
├── Clarinet.toml
├── package.json
└── README.md
```

## Reputation Scoring Algorithm

### Consistency Score (0-1000)
Based on workout frequency compared to expected sessions:
- Calculates expected daily sessions since registration
- Compares actual sessions to expected sessions
- Higher frequency = higher consistency score

### Performance Score (0-1000)
Based on recent workout performance:
- Intensity level contributes up to 1000 points (intensity × 100)
- Duration contributes up to 500 points (duration/60 seconds)
- Combined and capped at 1000 points

### Improvement Score (0-1000)
Tracks progress over time:
- Currently returns base score of 300
- Can be enhanced to compare recent vs historical performance

## Security Features

- **Principal-based Authentication**: Uses Stacks blockchain addresses
- **Input Validation**: Validates all input parameters
- **Access Control**: Admin functions restricted to contract owner
- **Error Handling**: Comprehensive error codes and messages

## Error Codes

- `u100`: Not authorized
- `u101`: Athlete not found
- `u102`: Invalid data
- `u103`: Already registered
- `u104`: Insufficient reputation

## Future Enhancements

- **Advanced Analytics**: More sophisticated performance analysis
- **Social Features**: Athlete comparisons and leaderboards
- **NFT Integration**: Achievement badges as NFTs
- **Coaching Integration**: Coach-athlete relationship management
- **Competition Tracking**: Tournament and race result recording

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or contributions, please:
- Open an issue on GitHub
- Contact the development team
- Check the documentation at [docs.stacks.co](https://docs.stacks.co)
