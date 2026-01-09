## Overview

LibraryFi is a decentralized E-Library system built on the Stacks blockchain using Clarity smart contracts. The platform enables users to purchase access passes for academic content, manage digital library resources, and track reading activities through blockchain technology.

## Features

### 🎫 Access Pass System
- Purchase different tiers of access passes (Basic, Premium, Enterprise)
- Time-based pass validity with automatic expiration
- Pass transfer capabilities between users
- Bulk pass purchases with discounts

### 📖 Content Management
- Add and manage academic content (books, papers, articles)
- Content categorization and metadata tracking
- Publisher revenue sharing system
- Access control based on pass tier requirements

### 👥 User Management
- User registration and profile management
- Reading history and activity tracking
- Pass ownership and usage statistics
- Reputation system based on contributions

### 💰 Economic Model
- STX token integration for pass purchases
- Publisher royalty distribution
- Platform fee collection
- Revenue analytics and reporting

## Smart Contract Architecture

The LibraryFi system consists of a single main contract:

- **library-token.clar**: Core contract handling passes, content, users, and economic functions

## Pass Tiers

| Tier | Price (STX) | Duration (Days) | Content Access |
|------|-------------|-----------------|----------------|
| Basic | 10 | 30 | Basic articles and papers |
| Premium | 25 | 60 | Premium content + journals |
| Enterprise | 50 | 90 | Full library access |

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd library-fi

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Usage

1. **Purchase Access Pass**
   ```clarity
   (contract-call? .library-token purchase-pass u1) ;; Buy Basic pass
   ```

2. **Add Content**
   ```clarity
   (contract-call? .library-token add-content 
     "Introduction to Blockchain" 
     "Educational content about blockchain technology" 
     "Technology" 
     u1)
   ```

3. **Access Content**
   ```clarity
   (contract-call? .library-token access-content u1)
   ```

## Contract Functions

### Public Functions
- `purchase-pass(pass-type)` - Purchase an access pass
- `transfer-pass(pass-id, recipient)` - Transfer pass to another user
- `add-content(title, description, category, required-tier)` - Add new content
- `access-content(content-id)` - Access specific content
- `register-user(username)` - Register new user
- `withdraw-earnings()` - Withdraw publisher earnings

### Read-Only Functions
- `get-pass-info(pass-id)` - Get pass details
- `get-content-info(content-id)` - Get content details
- `get-user-info(user)` - Get user profile
- `get-user-passes(user)` - Get user's active passes
- `check-access(user, content-id)` - Check if user can access content

## Economic Model

- **Pass Sales**: Primary revenue from access pass purchases
- **Publisher Royalties**: 70% of relevant pass revenue goes to content publishers
- **Platform Fee**: 30% platform fee for maintenance and development
- **Transfer Fee**: 5% fee on pass transfers to prevent speculation

## Testing

The project includes comprehensive tests covering:
- Pass purchase and validation
- Content management and access control
- User registration and profile management
- Economic functions and fee distribution
- Error handling and edge cases

Run tests with:
```bash
clarinet test
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes and add tests
4. Run `clarinet check` to validate syntax
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For questions and support:
- Create an issue in the GitHub repository
- Join our Discord community
- Check the documentation wiki

---

**LibraryFi** - Democratizing access to academic knowledge through blockchain technology 🚀