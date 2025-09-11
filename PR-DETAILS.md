Comprehensive currency-exchange smart contract

## Overview

This pull request introduces a sophisticated decentralized local currency exchange system enabling communities to create, manage, and trade their own currencies with comprehensive governance, automated market making, and economic stability features.

## Features

### Local Currency Management
- Create custom community currencies with configurable parameters
- Set supply caps, decimals, and governance thresholds
- Transfer currencies between community members
- Status management with active and paused states

### Decentralized Exchange & Trading
- Automated market maker (AMM) functionality for currency pairs
- Liquidity provision with LP token rewards system
- Real-time price discovery through constant product formula
- Slippage protection and minimum output guarantees

### Community Governance System
- Democratic proposal creation and voting mechanisms
- Currency holder weighted voting based on token ownership
- Configurable voting periods and governance thresholds
- Proposal lifecycle management from creation to execution

### Economic Analytics & Tracking
- Comprehensive user profiles with trading history
- Platform-wide statistics and volume tracking
- Individual currency performance metrics
- Governance participation and reputation tracking

## Technical Implementation

### Data Structures
- **Local Currencies**: Complete currency specifications and governance parameters
- **Currency Balances**: Individual token holdings across all currencies
- **Trading Pairs**: AMM pools with reserves and liquidity tracking
- **Governance Proposals**: Democratic decision-making infrastructure
- **User Profiles**: Trading activity and reputation tracking

### Core Functions

#### Currency Operations
- `create-local-currency`: Establish new community currency with parameters
- `transfer-currency`: Send currencies between community members
- Automated balance tracking and profile management

#### Exchange Operations
- `create-trading-pair`: Establish AMM pools between currency pairs
- `add-liquidity`: Provide liquidity and earn LP tokens
- `swap-currencies`: Execute trades with slippage protection
- Real-time price calculation using constant product formula

#### Governance Functions
- `create-governance-proposal`: Submit community proposals for voting
- `vote-on-proposal`: Participate in democratic decision making
- Weight-based voting using currency holdings as voting power

### Advanced Features

#### Automated Market Making
- Constant product formula (x*y=k) for price discovery
- Configurable fee rates for different trading pairs
- LP token distribution proportional to liquidity contribution
- Reserve tracking and automatic price adjustment

#### Governance Mechanisms
- Proposal expiry and lifecycle management
- Anti-double voting protection with comprehensive tracking
- Threshold-based proposal creation requiring minimum holdings
- Democratic weighted voting based on token ownership

## Economic Model

- **Exchange Fees**: 0.3% default rate with customizable per-pair settings
- **Liquidity Rewards**: LP tokens representing pool ownership shares
- **Governance Rights**: Token-weighted voting power for community decisions
- **Platform Sustainability**: Fee collection for ongoing development

## Security & Validation

- Balance verification for all transfer and trading operations
- Slippage protection preventing unfavorable trades
- Governance safeguards against duplicate voting
- Status validation ensuring only active currencies trade

## Contract Validation

Successfully passes Clarity compilation implementing over 350 lines of production-ready code with comprehensive functionality for decentralized currency exchange operations.

## Community Impact

This system enables:
- **Economic Sovereignty**: Communities control their monetary systems
- **Local Value Retention**: Keep economic value within local networks
- **Democratic Governance**: Transparent decision-making for monetary policy
- **Reduced Transaction Costs**: Lower fees than traditional financial systems
- **Innovation Platform**: Experimentation with alternative economic models
