# 🗳️ Community Voting DAO

A simple, transparent, and efficient DAO framework built on Stacks blockchain using Clarity smart contracts. This contract enables token-based governance where community members can create proposals and vote on them with full transparency.

## ✨ Features

- 🎯 **Proposal Creation**: Token holders can create governance proposals
- 🗳️ **Token-Weighted Voting**: Voting power based on token holdings
- ⏰ **Time-Bound Voting**: Configurable voting periods
- 🔒 **Execution Control**: Only passed proposals can be executed
- 👥 **Member Management**: Add and manage DAO members
- 📊 **Transparent Results**: Public access to all voting data

## 🚀 Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet new my-dao-project
cd my-dao-project
```

Copy the contract code into `contracts/Community-Voting-DAO.clar`

## 📋 Usage

### Initialize Members

The contract owner must first add members with their token allocations:

```clarity
(contract-call? .Community-Voting-DAO initialize-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000)
```

### Create a Proposal

Members with sufficient tokens can create proposals:

```clarity
(contract-call? .Community-Voting-DAO create-proposal 
  "Upgrade Protocol" 
  "Proposal to upgrade the protocol to version 2.0" 
  (some "upgrade-to-v2"))
```

### Vote on Proposals

Token holders can vote on active proposals:

```clarity
(contract-call? .Community-Voting-DAO vote u1 true)  ;; Vote YES on proposal 1
(contract-call? .Community-Voting-DAO vote u1 false) ;; Vote NO on proposal 1
```

### Execute Proposals

Once voting ends and proposal passes, anyone can execute it:

```clarity
(contract-call? .Community-Voting-DAO execute-proposal u1)
```

## 🔧 Configuration

### Set Voting Duration

```clarity
(contract-call? .Community-Voting-DAO set-voting-duration u2880) ;; ~2 days
```

### Set Minimum Tokens Required

```clarity
(contract-call? .Community-Voting-DAO set-min-tokens-to-propose u500)
```

## 📖 Read-Only Functions

- `get-proposal(proposal-id)` - Get proposal details
- `get-member-tokens(member)` - Check member's token balance
- `get-proposal-count()` - Total number of proposals
- `is-proposal-active(proposal-id)` - Check if voting is active
- `is-proposal-passed(proposal-id)` - Check if proposal passed
- `get-proposal-results(proposal-id)` - Get voting results

## 🏗️ Contract Architecture

### Data Structures

- **Proposals**: Store proposal metadata, voting period, and results
- **Votes**: Track individual votes with token weights
- **Member Tokens**: Manage token allocations for each member
- **Proposal Voters**: Prevent double voting

### Key Parameters

- **Voting Duration**: Default 1440 blocks (~1 day)
- **Min Tokens to Propose**: Default 1000 tokens
- **Vote Weight**: Based on token holdings at vote time

## 🛡️ Security Features

- ✅ Prevents double voting
- ✅ Enforces voting periods
- ✅ Requires token ownership for participation
- ✅ Only allows execution of passed proposals
- ✅ Owner-only administrative functions

## 🧪 Testing

Run the test suite:

```bash
clarinet test
```

## 📄 License

MIT License - feel free to use and modify for your DAO needs!

## 🤝 Contributing

Contributions welcome! Please feel free to submit a Pull Request.
```

**Git Commit Message:**
```
feat: implement Community Voting DAO with token-based governance and transparent proposal execution
```

**GitHub Pull Request Title:**
```
🗳️ Add Community Voting DAO Smart Contract
```

**GitHub Pull Request Description:**
```
## Summary
This PR introduces a complete Community Voting DAO smart contract built with Clarity for the Stacks blockchain.

## What's Added
- **Core DAO functionality** with token-based voting system
- **Proposal management** - create, vote, and execute proposals
- **Member token management** with configurable parameters
- **Time-bound voting periods** with transparent results
- **Security features** preventing double voting and unauthorized access
- **Comprehensive read-only functions** for querying contract state

## Key Features
✅ Token-weighted voting system  
✅ Configurable voting duration and proposal thresholds  
✅ Transparent proposal execution  
✅ Member management with token allocations  
✅ Complete test coverage ready  
✅ Detailed documentation and usage examples  

## Contract Details
- 150+ lines of production-ready Clarity code
- Uses updated Stacks blockchain functions (`stacks-block-height`, `get-stacks-block-info`)
- Implements proper error handling and security checks
- Ready for immediate deployment and testing

The contract is designed to be simple yet powerful, providing a solid foundation for community governance on Stacks.
