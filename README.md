# Data Quality Verification Smart Contract

A decentralized Clarity smart contract for verifying and managing data quality scores with a reputation-based verification system.

## Overview

This contract enables dataset owners to register their data and allows trusted verifiers to assess data quality. The system uses a reputation mechanism to ensure reliable verifications and automatically validates datasets that meet quality thresholds.

## Key Features

### 📊 Dataset Management
- **Register Datasets**: Submit data with cryptographic hash and initial quality score
- **Track Ownership**: Each dataset is linked to its owner's principal
- **Version Control**: Update dataset hashes while resetting verification status
- **Quality Metrics**: Automatic average score calculation from multiple verifications

### ✅ Verification System
- **Decentralized Verification**: Multiple independent verifiers assess each dataset
- **Score Aggregation**: Automatic averaging of all verification scores (0-100 scale)
- **Auto-Validation**: Datasets are verified when average score meets threshold (default: 70%)
- **Duplicate Prevention**: Each verifier can only submit one verification per dataset
- **Self-Verification Block**: Dataset owners cannot verify their own data

### 🏆 Reputation System
- **Verifier Registration**: Anyone can register as a verifier with initial reputation
- **Reputation Rewards**: Earn points for each verification submitted (default: 10 points)
- **Entry Requirements**: Minimum reputation needed to verify datasets (default: 50 points)
- **Performance Tracking**: Monitor verified count and total contributions
- **Admin Controls**: Contract owner can award bonus reputation or deactivate verifiers

### 🔒 Security & Access Control
- **Owner Privileges**: Only contract owner can modify system parameters
- **Authorization Checks**: Dataset updates restricted to owners
- **Score Validation**: All quality scores must be between 0-100
- **Error Handling**: Comprehensive error codes for all failure scenarios

## Contract Functions

### Public Functions

#### Dataset Operations
```clarity
(register-dataset (hash (string-ascii 64)) (initial-score uint))
```
Register a new dataset with SHA-256 hash and initial quality score.

```clarity
(update-dataset-hash (dataset-id uint) (new-hash (string-ascii 64)))
```
Update dataset hash (resets verification status).

#### Verification Operations
```clarity
(register-verifier)
```
Register as a verifier with initial reputation of 50 points.

```clarity
(submit-verification (dataset-id uint) (score uint) (comment (string-utf8 256)))
```
Submit quality score and optional comment for a dataset.

#### Administrative Functions
```clarity
(set-quality-threshold (new-threshold uint))
```
Set minimum average score for automatic verification (0-100).

```clarity
(set-min-verifier-reputation (new-min uint))
```
Set minimum reputation required to verify datasets.

```clarity
(set-verification-reward (new-reward uint))
```
Set reputation points awarded per verification.

```clarity
(award-reputation (verifier principal) (points uint))
```
Manually award reputation points to a verifier.

```clarity
(update-verifier-status (verifier principal) (active bool))
```
Activate or deactivate a verifier.

### Read-Only Functions

```clarity
(get-dataset (dataset-id uint))
```
Retrieve complete dataset information.

```clarity
(get-verifier (verifier principal))
```
Get verifier reputation and statistics.

```clarity
(get-verification (dataset-id uint) (verifier principal))
```
Fetch specific verification details.

```clarity
(calculate-average-score (dataset-id uint))
```
Calculate current average quality score.

```clarity
(is-dataset-verified (dataset-id uint))
```
Check if dataset meets verification threshold.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires contract owner privileges |
| u101 | `err-not-found` | Dataset or verifier not found |
| u102 | `err-unauthorized` | Caller lacks permission for this action |
| u103 | `err-invalid-score` | Score must be between 0-100 |
| u104 | `err-already-exists` | Dataset/verifier already registered |
| u105 | `err-insufficient-reputation` | Verifier lacks minimum reputation |
| u106 | `err-invalid-threshold` | Threshold must be between 0-100 |

## Usage Example

### 1. Register as Verifier
```clarity
(contract-call? .data-quality register-verifier)
```

### 2. Register Dataset
```clarity
(contract-call? .data-quality register-dataset 
  "a3c5e8d2f1b4..." 
  u80)
```

### 3. Submit Verification
```clarity
(contract-call? .data-quality submit-verification 
  u1 
  u85 
  u"High quality data with complete records")
```

### 4. Check Verification Status
```clarity
(contract-call? .data-quality is-dataset-verified u1)
```

## Data Structures

### Dataset
- **owner**: Principal address of dataset owner
- **hash**: 64-character ASCII hash (SHA-256)
- **quality-score**: Current average quality score
- **verification-count**: Number of verifications received
- **total-score**: Sum of all verification scores
- **verified**: Boolean indicating if threshold is met
- **timestamp**: Block height of last update

### Verifier
- **reputation**: Accumulated reputation points
- **verified-count**: Total datasets verified
- **total-contributions**: Sum of all reputation earned
- **active**: Boolean indicating if verifier is active

### Verification Record
- **score**: Quality score submitted (0-100)
- **timestamp**: Block height of submission
- **comment**: UTF-8 comment (max 256 characters)

## Configuration Defaults

- **Quality Threshold**: 70 (datasets with ≥70 average are verified)
- **Minimum Verifier Reputation**: 50 points
- **Verification Reward**: 10 reputation points per verification
- **Initial Verifier Reputation**: 50 points

