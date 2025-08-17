# RentYield - Synthetic Real Estate Yield Protocol

RentYield is a decentralized finance (DeFi) protocol built on the Stacks blockchain that enables users to gain synthetic exposure to real estate assets with rental yield tracking. The protocol allows tokenization of real estate properties and distributes rental income to token holders proportionally.

## Features

- **Synthetic Property Tokenization**: Create fungible tokens representing real estate properties
- **Rental Yield Distribution**: Automatically distribute rental income to token holders based on their stake
- **Property Management**: Track property values, rental income, and yield rates
- **Oracle Integration**: Support for authorized oracles to update rental income data
- **Flexible Token Economics**: Mint and burn property tokens with dynamic pricing
- **Administrative Controls**: Property activation/deactivation and protocol fee management

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: SIP-010 Compatible Fungible Token
- **Clarity Version**: 2
- **Epoch**: 2.5

## Project Structure

```
RentYield_contract/
├── contracts/
│   └── RentYield.clar          # Main smart contract
├── tests/
│   └── RentYield.test.ts       # Test suite
├── settings/
│   ├── Devnet.toml             # Development network settings
│   ├── Testnet.toml            # Testnet settings
│   └── Mainnet.toml            # Mainnet settings
├── deployments/
│   └── default.simnet-plan.yaml # Deployment configuration
├── Clarinet.toml               # Clarinet project configuration
├── package.json                # Node.js dependencies
├── tsconfig.json              # TypeScript configuration
└── vitest.config.js           # Testing configuration
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) for smart contract development
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd RentYield
   ```

2. **Install dependencies**:
   ```bash
   cd RentYield_contract
   npm install
   ```

3. **Run tests**:
   ```bash
   npm test
   ```

4. **Start local development**:
   ```bash
   clarinet console
   ```

## Usage Examples

### Creating a Property

```clarity
;; Create a new property for tokenization
(contract-call? .RentYield create-property 
  "123 Main St, City, State" 
  u50000000000  ;; 500,000 STX property value
  u500)         ;; 5% initial yield rate
```

### Minting Property Tokens

```clarity
;; Mint 100 tokens for property ID 1
(contract-call? .RentYield mint-property-tokens u1 u100)
```

### Claiming Rental Yield

```clarity
;; Claim accumulated yield for property ID 1
(contract-call? .RentYield claim-yield u1)
```

### Burning Tokens

```clarity
;; Burn 50 tokens and receive STX refund
(contract-call? .RentYield burn-property-tokens u1 u50)
```

## Contract Functions Documentation

### Public Functions

#### Property Management

- **`create-property`**: Initialize a new property for synthetic tokenization
  - Parameters: `property-address`, `total-value`, `initial-yield-rate`
  - Returns: Property ID
  - Restrictions: Property value must meet minimum threshold

- **`mint-property-tokens`**: Mint synthetic tokens for a property
  - Parameters: `property-id`, `amount`
  - Returns: Number of tokens minted
  - Cost: Based on current token price

- **`burn-property-tokens`**: Burn synthetic tokens and receive STX refund
  - Parameters: `property-id`, `amount`
  - Returns: STX refund amount

#### Yield Management

- **`claim-yield`**: Claim accumulated rental yield rewards
  - Parameters: `property-id`
  - Returns: Yield amount in STX
  - Calculation: Based on token ownership percentage and time elapsed

- **`update-rental-income`**: Update rental income for a property (Oracle only)
  - Parameters: `property-id`, `new-income`
  - Restrictions: Authorized oracles only

#### Administrative Functions

- **`set-authorized-oracle`**: Authorize/deauthorize oracles
  - Parameters: `oracle`, `authorized`
  - Restrictions: Contract owner only

- **`update-protocol-fee`**: Update protocol fee percentage
  - Parameters: `new-fee`
  - Restrictions: Contract owner only, max 10%

- **`deactivate-property`**: Deactivate a property
  - Parameters: `property-id`
  - Restrictions: Contract owner only

### Read-Only Functions

- **`get-property`**: Retrieve property information
- **`get-property-tokens`**: Get token supply and pricing data
- **`get-user-position`**: Get user's position for a specific property
- **`calculate-yield`**: Calculate pending yield for a user
- **`get-total-properties`**: Get total number of properties
- **`is-authorized-oracle`**: Check if an address is an authorized oracle
- **`get-protocol-fee`**: Get current protocol fee

## Data Structures

### Property Structure
```clarity
{
  owner: principal,
  property-address: (string-ascii 200),
  total-value: uint,
  rental-income: uint,
  yield-rate: uint,        ;; basis points (500 = 5%)
  active: bool,
  last-updated: uint
}
```

### User Position Structure
```clarity
{
  token-balance: uint,
  last-claim: uint
}
```

## Deployment Guide

### Local Deployment (Simnet)

1. **Start Clarinet console**:
   ```bash
   clarinet console
   ```

2. **Deploy contract**:
   ```clarity
   ::deploy_contracts
   ```

### Testnet Deployment

1. **Configure testnet settings** in `settings/Testnet.toml`

2. **Deploy to testnet**:
   ```bash
   clarinet deployments apply --network testnet
   ```

### Mainnet Deployment

1. **Configure mainnet settings** in `settings/Mainnet.toml`

2. **Deploy to mainnet**:
   ```bash
   clarinet deployments apply --network mainnet
   ```

## Security Notes

### Access Controls
- **Contract Owner**: Has administrative privileges for oracle management, fee updates, and property deactivation
- **Authorized Oracles**: Can update rental income data for properties
- **Property Owners**: Can create properties and have ongoing ownership rights

### Security Considerations

1. **Oracle Risk**: The protocol relies on authorized oracles for rental income updates. Ensure oracles are trustworthy and implement proper validation.

2. **Yield Calculation**: Yield calculations are based on blocks elapsed and may need adjustment for different network conditions.

3. **Property Valuation**: Initial property values are set by creators and should be verified through external means.

4. **Token Economics**: The protocol uses a simple pricing model that may need refinement for complex market conditions.

### Error Codes

- `u100`: Owner only operation
- `u101`: Property/resource not found
- `u102`: Unauthorized operation
- `u103`: Invalid amount
- `u104`: Insufficient balance
- `u105`: Property already exists
- `u106`: Property not active
- `u107`: Invalid yield rate

### Best Practices

1. **Property Creation**: Verify property information and set realistic yield rates
2. **Oracle Management**: Regularly review and update authorized oracles
3. **Fee Management**: Monitor and adjust protocol fees based on market conditions
4. **Property Monitoring**: Keep property information updated and deactivate if necessary

## Testing

Run the test suite to ensure contract functionality:

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for development
npm run test:watch
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

ISC License

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits and due diligence before using in production. The protocol involves financial risks including potential loss of funds.