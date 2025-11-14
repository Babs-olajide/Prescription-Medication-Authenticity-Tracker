# Prescription Medication Authenticity Tracker

A comprehensive Clarity smart contract for tracking pharmaceutical supply chains and verifying medication authenticity on the Stacks blockchain.

## Overview

This smart contract provides an immutable, transparent system for tracking prescription medications from manufacture to dispensing, ensuring authenticity and preventing counterfeit drugs from entering the supply chain.

## Features

### 🏭 Entity Management
- **Multi-stakeholder Registration**: Manufacturers, distributors, pharmacies, and regulators
- **License Tracking**: Store and validate entity credentials
- **Activation Controls**: Enable/disable entities for compliance

### 💊 Medication Lifecycle
- **Manufacturing**: Create medication batches with batch numbers, dates, and quantities
- **Supply Chain Tracking**: Complete provenance from manufacturer to patient
- **Status Management**: 7 distinct status codes tracking medication journey
- **Expiry Management**: Automatic blocking of expired medications

### 🔒 Security & Authenticity
- **Role-Based Access Control**: Only authorized entities can perform specific actions
- **Recall System**: Emergency recall capabilities for safety incidents
- **Verification System**: Public verification with timestamped audit trails
- **Anti-Counterfeit**: Immutable chain of custody prevents forgery

### 📊 Transparency
- **Complete Audit Trail**: Every transfer recorded with timestamp and location
- **Multi-Sequence Tracking**: View entire journey of any medication batch
- **Public Verification**: Anyone can verify medication authenticity

## Entity Types

| Type | Code | Capabilities |
|------|------|-------------|
| Manufacturer | `u1` | Create medications, initiate recalls |
| Distributor | `u2` | Receive and transfer medications |
| Pharmacy | `u3` | Receive and dispense medications |
| Regulator | `u4` | Oversight and monitoring |

## Medication Status Codes

| Status | Code | Description |
|--------|------|-------------|
| Manufactured | `u1` | Initial production complete |
| In Transit | `u2` | Being transported |
| At Distributor | `u3` | Received by distributor |
| Shipped to Pharmacy | `u4` | En route to pharmacy |
| At Pharmacy | `u5` | Available for dispensing |
| Dispensed | `u6` | Provided to patient |
| Recalled | `u7` | Safety recall active |

## Key Functions

### Entity Management

#### `register-entity`
Register a new supply chain participant.
```clarity
(contract-call? .medication-tracker register-entity 
  u1                           ;; entity-type (manufacturer)
  "PharmaCorp Inc"            ;; name
  "LIC-2024-001234"           ;; license-number
)
```

#### `update-entity-status`
Activate or deactivate an entity (owner only).
```clarity
(contract-call? .medication-tracker update-entity-status 
  u1     ;; entity-id
  false  ;; is-active
)
```

### Medication Operations

#### `manufacture-medication`
Create a new medication batch (manufacturers only).
```clarity
(contract-call? .medication-tracker manufacture-medication
  "BATCH-2024-A1234"    ;; batch-number
  "Aspirin 100mg"       ;; name
  u1000                 ;; manufacture-date (block height)
  u2000                 ;; expiry-date (block height)
  u5000                 ;; quantity (units)
)
```

#### `transfer-medication`
Move medication through supply chain.
```clarity
(contract-call? .medication-tracker transfer-medication
  u1                    ;; medication-id
  u2                    ;; to-entity-id
  "Distribution Center A"  ;; location
)
```

#### `dispense-medication`
Mark medication as dispensed to patient (pharmacies only).
```clarity
(contract-call? .medication-tracker dispense-medication
  u1  ;; medication-id
)
```

#### `recall-medication`
Initiate safety recall (manufacturer or owner only).
```clarity
(contract-call? .medication-tracker recall-medication
  u1  ;; medication-id
)
```

#### `verify-medication`
Add verification record.
```clarity
(contract-call? .medication-tracker verify-medication
  u1                          ;; medication-id
  true                        ;; is-authentic
  "QR code verified, hologram intact"  ;; notes
)
```

### Query Functions

#### `get-entity`
Retrieve entity details by ID.
```clarity
(contract-call? .medication-tracker get-entity u1)
```

#### `get-medication`
Get complete medication information.
```clarity
(contract-call? .medication-tracker get-medication u1)
```

#### `is-medication-authentic`
Quick authenticity check.
```clarity
(contract-call? .medication-tracker is-medication-authentic u1)
;; Returns: {exists: bool, is-recalled: bool, is-expired: bool, status: uint}
```

#### `get-chain-entry`
View specific transfer in chain.
```clarity
(contract-call? .medication-tracker get-chain-entry
  u1  ;; medication-id
  u0  ;; sequence number
)
```

#### `get-chain-length`
Get total number of transfers.
```clarity
(contract-call? .medication-tracker get-chain-length u1)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| `u100` | `err-owner-only` | Action restricted to contract owner |
| `u101` | `err-not-found` | Entity or medication not found |
| `u102` | `err-unauthorized` | Caller lacks permission |
| `u103` | `err-already-exists` | Entity already registered |
| `u104` | `err-invalid-status` | Invalid status transition |
| `u105` | `err-expired` | Medication past expiry date |
| `u106` | `err-invalid-data` | Input validation failed |
| `u107` | `err-not-manufacturer` | Action requires manufacturer role |
| `u108` | `err-not-distributor` | Action requires distributor role |
| `u109` | `err-not-pharmacy` | Action requires pharmacy role |

## Validation Rules

### String Inputs
- **Names**: 1-50 characters
- **Batch Numbers**: 1-30 characters
- **License Numbers**: 1-30 characters
- **Locations**: 1-50 characters
- **Notes**: 0-100 characters

### Business Rules
- Only one entity per principal address
- Medications cannot be transferred after expiry
- Recalled medications cannot be transferred or dispensed
- Only manufacturers can create medications
- Only pharmacies can dispense medications
- Only current holder can transfer medication

## Use Cases

### 1. Preventing Counterfeit Drugs
Verify any medication's authenticity by checking its complete chain of custody from manufacture to pharmacy.

### 2. Regulatory Compliance
Regulators can audit complete supply chain with immutable timestamps and locations.

### 3. Emergency Recalls
Manufacturers can instantly mark affected batches as recalled, preventing dispensing.

### 4. Supply Chain Transparency
Track exact location and status of medication batches in real-time.

### 5. Consumer Verification
Patients can verify their medication's journey using the medication ID or batch number.

## Deployment

1. Deploy contract to Stacks blockchain
2. Contract deployer becomes owner with special privileges
3. Entities register using `register-entity`
4. Begin tracking medications through supply chain

## Security Considerations

- ✅ Input validation on all user-provided data
- ✅ Role-based access control enforced
- ✅ No storage of sensitive patient information
- ✅ Immutable audit trail prevents tampering
- ✅ Expiry date enforcement prevents old medication use
- ✅ Active entity status checked before operations

## Contract Stats

- **Lines of Code**: 299
- **Warnings**: 0
- **Errors**: 0
- **Data Maps**: 6
- **Public Functions**: 7
- **Read-Only Functions**: 8
- **Error Codes**: 10

## Future Enhancements

- Batch splitting for partial distributions
- Temperature tracking for cold chain compliance
- Integration with IoT sensors for real-time monitoring
- NFT representation for individual medication units
- Multi-signature approvals for high-value medications
