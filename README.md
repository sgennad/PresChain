# PresChain

A decentralized presidential election protocol built on the Stacks blockchain featuring multi-signature verification and publicly auditable vote aggregation primitives.

## Overview

PresChain is a transparent and secure voting system designed for presidential elections. It leverages blockchain technology to ensure vote integrity through multi-signature verification by authorized election officials before votes are counted, creating an immutable and auditable election process.

## Features

- **Multi-Signature Vote Verification**: Requires multiple authorized verifiers to confirm votes before they are counted (default: 3 signatures)
- **Publicly Auditable**: All votes and verifications are recorded on-chain and publicly accessible
- **Election Management**: Create and manage multiple elections with configurable time windows
- **Candidate Registration**: Add and manage candidates for each election
- **Vote Tracking**: Comprehensive vote records including verification status and block height
- **Authorization System**: Role-based access control for election administrators and verifiers
- **Immutable Records**: All election data is stored on the blockchain and cannot be altered after submission
- **Time-Bound Elections**: Elections have defined start and end block heights

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Required Signatures**: 3 (configurable per election)
- **Contract Version**: 1.0.0

## Architecture

### Data Structures

**Elections**
- Election ID (unique identifier)
- Name (up to 100 ASCII characters)
- Start and end block heights
- Active status
- Total verified votes count
- Required verifier count

**Candidates**
- Linked to specific election ID
- Candidate ID (unique per election)
- Name (up to 100 ASCII characters)
- Vote count (verified votes only)
- Active status

**Voter Records**
- Tracks voting status per election
- Records candidate selection
- Block height of vote
- Verification count
- Final verification status

**Vote Verifications**
- Multi-signature verification tracking
- Verifier identity
- Verification block height
- Verification status

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v18 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PresChain
```

2. Navigate to the contract directory:
```bash
cd PresChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet --version
```

## Usage

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Run tests in watch mode:
```bash
npm run test:watch
```

### Local Development

Start Clarinet console:
```bash
clarinet console
```

Check contract syntax:
```bash
clarinet check
```

## Contract Functions

### Public Functions

#### create-election
Creates a new election with specified parameters.

```clarity
(create-election (name (string-ascii 100)) (start-height uint) (end-height uint) (required-verifiers uint))
```

**Parameters:**
- `name`: Election name (max 100 characters)
- `start-height`: Block height when voting begins
- `end-height`: Block height when voting ends
- `required-verifiers`: Number of verifications needed per vote

**Returns:** Election ID

**Authorization:** Contract owner only

---

#### add-candidate
Adds a candidate to a specific election.

```clarity
(add-candidate (election-id uint) (candidate-name (string-ascii 100)))
```

**Parameters:**
- `election-id`: Target election identifier
- `candidate-name`: Candidate's name (max 100 characters)

**Returns:** Candidate ID

**Authorization:** Election administrators only

**Constraints:** Must be called before election starts

---

#### add-verifier
Authorizes a verifier for a specific election.

```clarity
(add-verifier (election-id uint) (verifier principal))
```

**Parameters:**
- `election-id`: Target election identifier
- `verifier`: Principal address of the verifier

**Returns:** Boolean success status

**Authorization:** Election administrators only

---

#### cast-vote
Casts a vote for a candidate in an active election.

```clarity
(cast-vote (election-id uint) (candidate-id uint))
```

**Parameters:**
- `election-id`: Target election identifier
- `candidate-id`: Selected candidate identifier

**Returns:** Boolean success status

**Constraints:**
- Election must be active
- Current block must be within election timeframe
- Voter cannot have already voted
- Candidate must be active

---

#### verify-vote
Verifies a cast vote (multi-signature verification process).

```clarity
(verify-vote (election-id uint) (voter principal))
```

**Parameters:**
- `election-id`: Target election identifier
- `voter`: Principal address of the voter to verify

**Returns:** Boolean success status

**Authorization:** Authorized verifiers only

**Behavior:**
- Records verification from the calling verifier
- Increments verification count
- When threshold is reached (3 signatures), vote is finalized:
  - Vote marked as verified
  - Candidate vote count incremented
  - Election total votes incremented

---

#### close-election
Closes an active election.

```clarity
(close-election (election-id uint))
```

**Parameters:**
- `election-id`: Target election identifier

**Returns:** Boolean success status

**Authorization:** Election administrators only

---

### Read-Only Functions

#### get-election
Retrieves election details.

```clarity
(get-election (election-id uint))
```

**Returns:** Election data or none

---

#### get-candidate
Retrieves candidate details.

```clarity
(get-candidate (election-id uint) (candidate-id uint))
```

**Returns:** Candidate data or none

---

#### get-vote-record
Retrieves voter's record for an election.

```clarity
(get-vote-record (election-id uint) (voter principal))
```

**Returns:** Vote record or none

---

#### is-vote-verified
Checks if a vote has been fully verified.

```clarity
(is-vote-verified (election-id uint) (voter principal))
```

**Returns:** Boolean verification status

---

#### get-candidate-count
Gets the total number of candidates in an election.

```clarity
(get-candidate-count (election-id uint))
```

**Returns:** Candidate count

---

#### get-verification-status
Retrieves verification status from a specific verifier.

```clarity
(get-verification-status (election-id uint) (voter principal) (verifier principal))
```

**Returns:** Verification record or none

---

#### is-authorized-verifier
Checks if a principal is an authorized verifier.

```clarity
(is-authorized-verifier (election-id uint) (verifier principal))
```

**Returns:** Boolean authorization status

---

#### is-election-admin
Checks if a principal is an election administrator.

```clarity
(is-election-admin (election-id uint) (admin principal))
```

**Returns:** Boolean admin status

---

#### get-election-counter
Gets the current election counter.

```clarity
(get-election-counter)
```

**Returns:** Total number of elections created

---

#### get-election-results
Retrieves comprehensive election results summary.

```clarity
(get-election-results (election-id uint))
```

**Returns:** Object containing:
- Election name
- Active status
- Total verified votes
- Start block height
- End block height

---

## Deployment Guide

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Review and test thoroughly on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

### Post-Deployment Steps

1. Record the deployed contract address
2. Set up authorized verifiers using `add-verifier`
3. Create elections using `create-election`
4. Add candidates using `add-candidate`
5. Monitor election progress and verification status

## Security Considerations

### Access Control
- **Contract Owner**: Only the contract deployer can create elections
- **Election Administrators**: Can add candidates and verifiers, close elections
- **Authorized Verifiers**: Can verify votes for specific elections
- **Voters**: Can cast one vote per election during the active period

### Vote Integrity
- Votes are only counted after receiving the required number of verifications (default: 3)
- Each verifier can only verify a vote once
- Voters cannot vote multiple times in the same election
- Votes cannot be changed after casting

### Time-Based Security
- Elections have strict start and end block heights
- Candidates can only be added before the election starts
- Votes can only be cast during the active election period
- All actions are timestamped with block heights

### Immutability
- Vote records are permanent and cannot be deleted
- Verification records are immutable
- Election results are deterministic and auditable

### Best Practices

1. **Verifier Selection**: Choose trusted, independent verifiers from different organizations
2. **Testing**: Thoroughly test on testnet before mainnet deployment
3. **Monitoring**: Monitor verification progress during active elections
4. **Backup**: Keep records of all verifier principals and election IDs
5. **Time Planning**: Set appropriate start and end heights with buffer time
6. **Transparency**: Publish verifier identities and election parameters publicly

## Error Codes

- `u100` - ERR-NOT-AUTHORIZED: Caller lacks required permissions
- `u101` - ERR-ELECTION-NOT-FOUND: Election ID does not exist
- `u102` - ERR-ELECTION-CLOSED: Election is not active
- `u103` - ERR-ELECTION-ACTIVE: Operation not allowed during active election
- `u104` - ERR-ALREADY-VOTED: Voter has already cast a vote
- `u105` - ERR-INVALID-CANDIDATE: Candidate does not exist or is inactive
- `u106` - ERR-NOT-VERIFIED: Vote has not been verified
- `u107` - ERR-ALREADY-VERIFIED: Verifier has already verified this vote
- `u108` - ERR-INSUFFICIENT-SIGNATURES: Not enough verifications received
- `u109` - ERR-INVALID-VERIFIER: Caller is not an authorized verifier

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## License

ISC

## Support

For issues and questions, please open an issue in the repository.
