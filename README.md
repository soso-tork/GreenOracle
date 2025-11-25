# GreenOracle

A decentralized oracle smart contract for the Stacks blockchain that provides reliable price feeds and market data for carbon credit trading platforms. GreenOracle enables secure and trustless access to real-time carbon credit pricing and environmental market metrics.

## Overview

GreenOracle serves as a critical infrastructure component for green finance and carbon trading applications built on Stacks. The contract manages authorized data providers, maintains carbon credit price feeds with freshness guarantees, and tracks market metrics essential for carbon credit trading platforms.

## Features

- **Decentralized Price Feeds**: Maintain accurate carbon credit prices from multiple authorized oracle providers
- **Multi-Credit Support**: Track prices for various carbon credit types simultaneously
- **Data Freshness Validation**: Built-in staleness checks to ensure price data reliability (24-hour maximum age)
- **Market Data Metrics**: Store and retrieve general market data beyond pricing
- **Batch Updates**: Efficiently update multiple prices in a single transaction
- **Access Control**: Owner-managed authorization system for oracle providers
- **Emergency Controls**: Circuit breaker pattern with contract pause/unpause functionality
- **Oracle Accountability**: Track update counts per oracle provider for transparency
- **Price Precision**: Supports micro-USD pricing with 6 decimal places

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (version 3)
- **Contract Name**: GreenOracle
- **Version**: 1.0.0
- **Epoch**: Latest
- **Price Precision**: 6 decimals (micro-USD)
- **Max Price Age**: 144 blocks (approximately 24 hours)
- **Batch Update Limit**: 10 prices per transaction

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing and development)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GreenOracle
```

2. Navigate to the contract directory:
```bash
cd GreenOracle_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract compiles:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Reading Carbon Credit Prices

```clarity
;; Get the current price for a specific carbon credit type
(contract-call? .GreenOracle get-carbon-price "VCS-2024")

;; Get fresh price (returns none if data is stale)
(contract-call? .GreenOracle get-fresh-carbon-price "VCS-2024")

;; Get multiple prices at once
(contract-call? .GreenOracle get-multiple-prices
    (list "VCS-2024" "GOLD-2024" "CDM-2024"))
```

### Updating Prices (Authorized Oracles Only)

```clarity
;; Update a single carbon credit price
(contract-call? .GreenOracle update-carbon-price "VCS-2024" u15000000)

;; Batch update multiple prices
(contract-call? .GreenOracle batch-update-prices
    (list
        {credit-type: "VCS-2024", price: u15000000}
        {credit-type: "GOLD-2024", price: u18500000}
        {credit-type: "CDM-2024", price: u12000000}
    )
)
```

### Managing Market Data

```clarity
;; Update a market metric
(contract-call? .GreenOracle update-market-data "total-volume" u1000000000)

;; Read market data
(contract-call? .GreenOracle get-market-data "total-volume")
```

### Administrative Functions

```clarity
;; Add a new authorized oracle (owner only)
(contract-call? .GreenOracle add-oracle 'SP2ORACLE123...)

;; Remove an oracle (owner only)
(contract-call? .GreenOracle remove-oracle 'SP2ORACLE123...)

;; Check if address is authorized
(contract-call? .GreenOracle is-oracle-authorized 'SP2ORACLE123...)

;; Pause contract in emergency (owner only)
(contract-call? .GreenOracle pause-contract)

;; Resume contract operations (owner only)
(contract-call? .GreenOracle unpause-contract)
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
Initializes the contract and authorizes the contract owner as the first oracle provider.
- **Access**: Owner only
- **Returns**: `(response bool uint)`

#### `add-oracle(oracle-address: principal)`
Adds a new authorized oracle provider to the system.
- **Parameters**:
  - `oracle-address`: The principal address to authorize
- **Access**: Owner only
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-owner-only (u100)`: Caller is not the contract owner
  - `err-already-authorized (u105)`: Oracle is already authorized

#### `remove-oracle(oracle-address: principal)`
Removes an authorized oracle provider from the system.
- **Parameters**:
  - `oracle-address`: The principal address to deauthorize
- **Access**: Owner only
- **Returns**: `(response bool uint)`

#### `update-carbon-price(credit-type: string-ascii 50, price: uint)`
Updates the price for a specific carbon credit type.
- **Parameters**:
  - `credit-type`: Carbon credit identifier (max 50 characters)
  - `price`: Price in micro-USD (6 decimals)
- **Access**: Authorized oracles only
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-not-authorized (u101)`: Caller is not authorized or contract is paused
  - `err-invalid-price (u102)`: Price must be greater than zero

#### `update-market-data(metric-type: string-ascii 50, value: uint)`
Updates a market data metric.
- **Parameters**:
  - `metric-type`: Metric identifier (max 50 characters)
  - `value`: Metric value
- **Access**: Authorized oracles only
- **Returns**: `(response bool uint)`

#### `batch-update-prices(updates: list)`
Updates multiple carbon credit prices in a single transaction.
- **Parameters**:
  - `updates`: List of up to 10 price updates with structure `{credit-type: string, price: uint}`
- **Access**: Authorized oracles only
- **Returns**: `(response (list bool) uint)`

#### `pause-contract()`
Pauses all oracle update operations (emergency function).
- **Access**: Owner only
- **Returns**: `(response bool uint)`

#### `unpause-contract()`
Resumes normal contract operations.
- **Access**: Owner only
- **Returns**: `(response bool uint)`

### Read-Only Functions

#### `is-oracle-authorized(oracle-address: principal)`
Checks if an address is an authorized oracle provider.
- **Returns**: `bool`

#### `get-carbon-price(credit-type: string-ascii 50)`
Retrieves price data for a specific carbon credit type.
- **Returns**: `(optional {price: uint, last-updated: uint, oracle-address: principal})`

#### `get-fresh-carbon-price(credit-type: string-ascii 50)`
Retrieves price data only if it's fresh (within 144 blocks).
- **Returns**: `(optional {price: uint, last-updated: uint, oracle-address: principal})`

#### `get-market-data(metric-type: string-ascii 50)`
Retrieves a specific market data metric.
- **Returns**: `(optional {value: uint, last-updated: uint, oracle-address: principal})`

#### `get-oracle-update-count(oracle-address: principal)`
Gets the total number of updates submitted by an oracle.
- **Returns**: `uint`

#### `is-contract-paused()`
Checks if the contract is currently paused.
- **Returns**: `bool`

#### `get-contract-owner()`
Returns the contract owner's principal address.
- **Returns**: `principal`

#### `is-price-fresh(last-updated: uint)`
Checks if price data is within the maximum age threshold.
- **Parameters**:
  - `last-updated`: Block height of last update
- **Returns**: `bool`

#### `get-multiple-prices(credit-types: list)`
Retrieves prices for multiple carbon credit types at once.
- **Parameters**:
  - `credit-types`: List of up to 10 credit type identifiers
- **Returns**: `(list (optional {price: uint, last-updated: uint, oracle-address: principal}))`

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `GreenOracle_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Review and update `GreenOracle_contract/settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the generated plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

6. After deployment, initialize the contract:
```bash
# Call the initialize function from your deployer address
```

### Post-Deployment Setup

1. Call `initialize()` to set up the contract owner as the first oracle
2. Add additional authorized oracle providers using `add-oracle()`
3. Verify the contract is not paused with `is-contract-paused()`
4. Begin submitting price feeds from authorized oracles

## Security Notes

### Access Control
- The contract implements a strict owner-only model for administrative functions
- Only authorized oracles can update prices and market data
- The contract owner is set at deployment time and cannot be changed

### Data Validation
- All prices must be greater than zero
- Price data includes staleness checks to prevent using outdated information
- The 144-block maximum age (approximately 24 hours) ensures data freshness

### Emergency Controls
- The contract owner can pause all update operations in case of emergency
- When paused, no oracle can update prices or market data
- Read operations remain available even when paused

### Oracle Authorization
- Oracles cannot be added twice (prevents accidental duplicate authorizations)
- The contract owner can remove oracles at any time
- Oracle update counts provide transparency and accountability

### Best Practices
1. **Oracle Selection**: Only authorize trusted and reliable oracle providers
2. **Regular Updates**: Ensure oracles update prices within the 144-block window
3. **Monitoring**: Track oracle update counts to identify inactive or unreliable providers
4. **Emergency Response**: Have procedures in place to pause the contract if needed
5. **Testing**: Thoroughly test on testnet before mainnet deployment
6. **Price Precision**: Always use micro-USD (6 decimals) for price values
7. **Batch Updates**: Use batch operations when updating multiple prices to save transaction costs

### Known Limitations
- Maximum of 10 prices can be updated per batch transaction
- Credit type identifiers limited to 50 ASCII characters
- Price data older than 144 blocks is considered stale
- No built-in dispute resolution mechanism for conflicting oracle data
- Contract owner address cannot be changed after deployment

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action can only be performed by contract owner |
| u101 | `err-not-authorized` | Caller is not an authorized oracle or contract is paused |
| u102 | `err-invalid-price` | Price value is invalid (must be > 0) |
| u103 | `err-stale-data` | Price data is older than maximum allowed age |
| u104 | `err-oracle-not-found` | Oracle address not found in authorized list |
| u105 | `err-already-authorized` | Oracle is already authorized |
| u106 | `err-invalid-timestamp` | Timestamp/block height is invalid |

## License

This project is provided as-is. Please ensure you understand the code and test thoroughly before deploying to mainnet.

## Contributing

When contributing to this repository, please first discuss the change you wish to make via issue or other method with the owners of this repository before making a change.

## Support

For questions, issues, or feature requests, please open an issue in the repository.
