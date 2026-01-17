# ExpenseTracker Smart Contract

A secure, gas-efficient Solidity smart contract for expense tracking and budgeting, designed for mobile app integration.

## 🎯 Overview

The ExpenseTracker contract serves as the on-chain backend for a mobile expense tracking app. It provides comprehensive expense management, budget enforcement, and analytics capabilities while maintaining security and gas efficiency.

## ✨ Features

### Core Functionality

- **Expense Management**: Add, update, delete, and query expenses
- **Budget Management**: Set category-specific and global budgets with enforcement
- **Analytics**: Real-time spending analytics and aggregations
- **Pagination**: Efficient data retrieval for mobile apps
- **Event Logging**: Comprehensive events for mobile app indexing

### Security & Optimization

- **Access Control**: Users can only manage their own data
- **Gas Optimized**: Packed structs, unchecked arithmetic where safe
- **Custom Errors**: Gas-efficient error handling
- **No Reentrancy**: Safe from reentrancy attacks
- **Input Validation**: Comprehensive input validation

## 📊 Data Models

### Expense Structure

```solidity
struct Expense {
    uint256 id;           // Unique expense identifier
    uint256 amount;       // Amount in wei
    string category;      // Category (e.g., "Food", "Transport")
    string note;          // Optional description
    uint64 timestamp;     // Block timestamp
}
```

### Budget Structure

```solidity
struct Budget {
    uint256 limit;        // Budget limit in wei
    uint256 spent;        // Current spent amount
    uint64 startDate;     // Budget period start
    uint64 endDate;       // Budget period end
    bool enforceLimit;    // Whether to revert on exceed
}
```

## 🚀 Quick Start

### Deployment

```bash
# Install dependencies
forge install

# Run tests
forge test

# Deploy to testnet
forge script script/DeployExpenseTracker.s.sol --rpc-url $RPC_URL --broadcast
```

### Basic Usage

```javascript
// Add an expense
const tx = await contract.addExpense(
  ethers.parseEther("0.05"), // 0.05 ETH
  "Food",
  "Lunch at restaurant",
);

// Set a budget
await contract.setBudget(
  "Food",
  ethers.parseEther("1.0"), // 1 ETH budget
  Math.floor(Date.now() / 1000), // Start now
  Math.floor(Date.now() / 1000) + 30 * 24 * 60 * 60, // 30 days
  true, // Enforce limits
);

// Get expenses (paginated)
const [expenses, total] = await contract.getExpenses(0, 20);
```

## 📱 Mobile App Integration

### Event Listening

```javascript
// Listen for new expenses
contract.on("ExpenseAdded", (user, expenseId, amount, category, timestamp) => {
  if (user === userAddress) {
    updateExpensesList({ expenseId, amount, category, timestamp });
  }
});

// Listen for budget alerts
contract.on("BudgetLimitExceeded", (user, category, limit, spent) => {
  if (user === userAddress) {
    showBudgetAlert(category, limit, spent);
  }
});
```

### Pagination Pattern

```javascript
async function loadExpenses(page = 0, pageSize = 20) {
  const offset = page * pageSize;
  const [expenses, total] = await contract.getExpenses(offset, pageSize);

  return {
    expenses: expenses.map(formatExpense),
    total,
    hasMore: offset + expenses.length < total,
  };
}
```

## 🔧 API Reference

### Expense Management

#### `addExpense(amount, category, note)`

- Adds a new expense
- Validates budget limits
- Returns expense ID
- Emits `ExpenseAdded` event

#### `updateExpense(expenseId, newAmount, newCategory, newNote)`

- Updates existing expense
- Revalidates budget limits
- Emits `ExpenseUpdated` event

#### `deleteExpense(expenseId)`

- Soft deletes expense
- Updates budget spent amounts
- Emits `ExpenseDeleted` event

#### `getExpenses(offset, limit)`

- Returns paginated expenses (newest first)
- Maximum 100 per request
- Returns `(Expense[] expenses, uint256 total)`

### Budget Management

#### `setBudget(category, limit, startDate, endDate, enforceLimit)`

- Sets category-specific budget
- Recalculates spent amount for period
- Emits `BudgetSet` event

#### `setGlobalBudget(limit, startDate, endDate, enforceLimit)`

- Sets global budget across all categories
- Emits `BudgetSet` event

#### `getRemainingBudget(category)`

- Returns remaining budget and over-budget status
- Returns `(uint256 remaining, bool isOverBudget)`

### Analytics

#### `getTotalExpensesInRange(startTime, endTime)`

- Returns total spending in time range
- Efficient for dashboard summaries

#### `getCategoryTotalInRange(category, startTime, endTime)`

- Returns category spending in time range
- Useful for category breakdowns

#### `getAnalytics()`

- Returns cached total expenses and count
- Gas-efficient for frequent queries

## 🛡️ Security Features

### Access Control

- Each user can only access their own data
- No admin privileges or centralized control
- Fully permissionless operation

### Input Validation

- Amount must be greater than zero
- Category cannot be empty
- Time ranges must be valid
- Expense must exist for updates/deletes

### Budget Enforcement

- Optional budget limit enforcement
- Prevents overspending when enabled
- Separate category and global budgets
- Real-time validation on expense addition

### Gas Optimization

- Packed structs for storage efficiency
- Unchecked arithmetic where overflow is impossible
- Minimal storage reads/writes
- Efficient pagination without full array iteration

## 🌐 Network Compatibility

The contract is compatible with:

- **Ethereum Mainnet**
- **Base** (Recommended for low fees)
- **Optimism**
- **Arbitrum**
- **Polygon**
- All EVM-compatible networks

## 📈 Gas Costs (Approximate)

| Operation           | Gas Cost |
| ------------------- | -------- |
| Add Expense         | ~274,000 |
| Update Expense      | ~299,000 |
| Delete Expense      | ~219,000 |
| Set Budget          | ~121,000 |
| Get Expenses (view) | Free     |
| Analytics (view)    | Free     |

## 🔮 Future Enhancements

- **Subscription Features**: Premium analytics and insights
- **AI Integration**: Spending pattern analysis and recommendations
- **ZK Privacy**: Private financial data with zero-knowledge proofs
- **Cross-chain**: Multi-chain expense synchronization
- **DeFi Integration**: Yield generation on savings
- **Recurring Expenses**: Automated recurring transactions
- **Multi-sig Budgets**: Family/team budget management
- **Price Feeds**: Real-time USD conversion

## 🧪 Testing

```bash
# Run all tests
forge test

# Run with verbosity
forge test -vv

# Run specific test
forge test --match-test testAddExpense

# Generate coverage report
forge coverage
```

## 📄 License

MIT License - see [LICENSE](LICENSE) file for details.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests
4. Ensure all tests pass
5. Submit a pull request

## 📞 Support

For questions or support:

- Create an issue on GitHub
- Review the test files for usage examples
- Check the inline documentation in the contract

---

**Built with ❤️ for the decentralized finance ecosystem**
