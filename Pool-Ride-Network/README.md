# Eco-Ride Token Network

A blockchain-based carpooling platform that incentivizes shared transportation through tokenized rewards. Users earn tokens for participating in carpools, reducing carbon emissions and traffic congestion.

## Overview

The Eco-Ride Token Network is a smart contract built on the Stacks blockchain using Clarity. It creates an ecosystem where drivers and passengers are rewarded with CarpoolReward (CPR) tokens for participating in shared rides, promoting sustainable transportation and community engagement.

## Features

### Core Functionality

- **User Account Management**: Register and maintain user profiles with reputation tracking
- **Journey Organization**: Drivers can create carpool journeys with route details and capacity
- **Passenger Enrollment**: Users can join available carpool journeys
- **Token Rewards**: Automated distribution of rewards upon journey completion
- **Journey Management**: Cancel or finalize journeys with verification

### Token System

- **Token Name**: CarpoolReward
- **Token Symbol**: CPR
- **Decimals**: 6
- **Reward Structure**:
  - Base reward: 100 tokens per kilometer
  - Driver multiplier: 2x base reward
  - Standard journey reward: 1,000,000 tokens

## Contract Constants

### Error Codes

- `ERR-UNAUTHORIZED-ACCESS (100)`: User lacks permission for action
- `ERR-INSUFFICIENT-TOKEN-BALANCE (101)`: Insufficient tokens for transfer
- `ERR-JOURNEY-NOT-FOUND (102)`: Journey does not exist
- `ERR-JOURNEY-ALREADY-FINISHED (103)`: Journey already completed
- `ERR-JOURNEY-ALREADY-CANCELED (104)`: Journey already cancelled
- `ERR-INVALID-USER-ADDRESS (105)`: Invalid principal address
- `ERR-PASSENGER-LIMIT-REACHED (106)`: Maximum passengers enrolled
- `ERR-JOURNEY-NOT-AVAILABLE (107)`: Journey not available for enrollment
- `ERR-INVALID-AMOUNT-PROVIDED (108)`: Invalid amount parameter
- `ERR-USER-NOT-IN-SYSTEM (109)`: User account not registered
- `ERR-USER-ALREADY-IN-SYSTEM (110)`: User already has account
- `ERR-INVALID-LOCATION-DATA (111)`: Geographic coordinates invalid
- `ERR-ALREADY-PASSENGER-IN-JOURNEY (112)`: User already enrolled in journey
- `ERR-DRIVER-CANNOT-JOIN-OWN-JOURNEY (113)`: Driver cannot be passenger
- `ERR-JOURNEY-NOT-INITIATED (114)`: Journey not started
- `ERR-CONFIRMATION-PERIOD-EXPIRED (115)`: Confirmation window closed

### Geographic Boundaries

- Latitude range: -90,000,000 to 90,000,000 (microunits)
- Longitude range: -180,000,000 to 180,000,000 (microunits)

### System Limits

- Maximum transferable tokens: 1,000,000,000,000
- Validation time window: 144 blocks

## Data Structures

### User Accounts

Each user profile contains:
- `is-active-member`: Account status
- `community-reputation`: Reputation score (starts at 100)
- `completed-journey-count`: Number of completed journeys
- `cumulative-distance-kilometers`: Total distance traveled
- `environmental-credits-accumulated`: Environmental impact credits

### Carpool Journeys

Journey records include:
- `journey-organizer`: Driver's principal address
- `starting-point-latitude/longitude`: Origin coordinates
- `ending-point-latitude/longitude`: Destination coordinates
- `scheduled-departure-block`: Planned departure block height
- `maximum-rider-capacity`: Maximum passengers allowed
- `current-rider-count`: Current enrolled passengers
- `token-reward-per-rider`: Reward amount per participant
- `journey-state`: Status (active, completed, cancelled)
- `estimated-distance-kilometers`: Expected trip distance
- `journey-creation-block`: Creation block height

### Journey Membership

Tracks passenger enrollment:
- `enrollment-block-height`: When user joined
- `participation-confirmed`: Confirmation status
- `journey-completion-status`: Completion flag

### Journey Completion Records

Verification data for completed journeys:
- `completion-block-height`: When journey finished
- `verifying-party`: Who verified completion
- `actual-distance-traveled`: Actual distance covered
- `verified-participants-list`: List of verified participants

## Public Functions

### User Management

#### `create-user-account`
Creates a new user account in the platform.

**Returns**: `(ok true)` on success

**Errors**: `ERR-USER-ALREADY-IN-SYSTEM`

### Journey Management

#### `organize-carpool-journey`
Creates a new carpool journey.

**Parameters**:
- `start-lat` (int): Starting latitude
- `start-lng` (int): Starting longitude
- `end-lat` (int): Ending latitude
- `end-lng` (int): Ending longitude
- `departure-block` (uint): Scheduled departure block
- `rider-capacity` (uint): Maximum passengers
- `trip-distance-km` (uint): Estimated distance in kilometers

**Returns**: `(ok journey-id)` on success

**Errors**: 
- `ERR-USER-NOT-IN-SYSTEM`
- `ERR-INVALID-AMOUNT-PROVIDED`
- `ERR-INVALID-LOCATION-DATA`

#### `enroll-as-passenger`
Enrolls a user as a passenger in a journey.

**Parameters**:
- `journey-id` (uint): Target journey identifier

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-USER-NOT-IN-SYSTEM`
- `ERR-JOURNEY-NOT-FOUND`
- `ERR-DRIVER-CANNOT-JOIN-OWN-JOURNEY`
- `ERR-JOURNEY-NOT-AVAILABLE`
- `ERR-PASSENGER-LIMIT-REACHED`
- `ERR-ALREADY-PASSENGER-IN-JOURNEY`

#### `finalize-carpool-journey`
Completes a journey and distributes rewards.

**Parameters**:
- `journey-id` (uint): Journey to finalize
- `verified-distance` (uint): Actual distance traveled

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-JOURNEY-NOT-FOUND`
- `ERR-UNAUTHORIZED-ACCESS`
- `ERR-JOURNEY-ALREADY-FINISHED`
- `ERR-INVALID-AMOUNT-PROVIDED`

#### `cancel-scheduled-journey`
Cancels a scheduled journey (driver only).

**Parameters**:
- `journey-id` (uint): Journey to cancel

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-JOURNEY-NOT-FOUND`
- `ERR-UNAUTHORIZED-ACCESS`
- `ERR-JOURNEY-ALREADY-FINISHED`

### Token Management

#### `issue-platform-tokens`
Mints new tokens to a recipient (admin only).

**Parameters**:
- `recipient-address` (principal): Token recipient
- `token-amount` (uint): Amount to mint

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-UNAUTHORIZED-ACCESS`
- `ERR-INVALID-AMOUNT-PROVIDED`
- `ERR-INVALID-USER-ADDRESS`

#### `execute-token-transfer`
Transfers tokens between accounts.

**Parameters**:
- `receiving-address` (principal): Token recipient
- `transfer-amount` (uint): Amount to transfer

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-INSUFFICIENT-TOKEN-BALANCE`
- `ERR-INVALID-AMOUNT-PROVIDED`
- `ERR-INVALID-USER-ADDRESS`

## Read-Only Functions

### `retrieve-user-profile`
Returns user account information.

**Parameters**: `user-address` (principal)

**Returns**: User profile data or none

### `query-token-balance`
Returns token balance for a user.

**Parameters**: `user-address` (principal)

**Returns**: Token balance (uint)

### `fetch-journey-information`
Returns complete journey details.

**Parameters**: `journey-id` (uint)

**Returns**: Journey data or none

### `verify-journey-membership`
Checks if user is enrolled in a journey.

**Parameters**: 
- `journey-id` (uint)
- `user-address` (principal)

**Returns**: Boolean

### `get-completion-verification`
Returns journey completion verification data.

**Parameters**: `journey-id` (uint)

**Returns**: Completion record or none

### `fetch-platform-statistics`
Returns overall platform statistics.

**Returns**: Object with total-supply, next-ride-id, contract-balance

### `get-token-metadata`
Returns token information.

**Returns**: Object with name, symbol, decimals, total-supply

## Reward Distribution

When a journey is finalized:

1. **Driver Reward**: `distance-traveled * reward-per-kilometer * driver-reward-multiplier`
2. **Passenger Reward**: `distance-traveled * reward-per-kilometer`
3. **Reputation Update**: Driver gains 10 reputation points per completed journey

## Usage Example

### Creating an Account
```clarity
(contract-call? .eco-ride-token create-user-account)
```

### Organizing a Journey
```clarity
(contract-call? .eco-ride-token organize-carpool-journey 
  40748817    ;; start latitude (New York)
  -73985428   ;; start longitude
  42360083    ;; end latitude (Boston)
  -71058880   ;; end longitude
  u150000     ;; departure block
  u3          ;; capacity: 3 passengers
  u346        ;; distance: 346 km
)
```

### Enrolling as Passenger
```clarity
(contract-call? .eco-ride-token enroll-as-passenger u1)
```

### Finalizing Journey
```clarity
(contract-call? .eco-ride-token finalize-carpool-journey u1 u346)
```

## Security Considerations

- Only journey organizers can finalize or cancel their journeys
- Only contract administrator can mint new tokens
- Geographic coordinates are validated within realistic bounds
- Token transfers are validated for sufficient balance
- Users cannot enroll in their own journeys as passengers
- Maximum transfer limits prevent overflow attacks