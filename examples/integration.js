/**
 * ExpenseTracker Contract Integration Examples
 *
 * This file demonstrates how to integrate the ExpenseTracker smart contract
 * with a React Native / Expo mobile application using ethers.js
 */

import { ethers } from

// Contract ABI (simplified - include full ABI in production)
const EXPENSE_TRACKER_ABI = [
  "function addExpense(uint256 amount, string category, string note) returns (uint256)",
  "function updateExpense(uint256 expenseId, uint256 newAmount, string newCategory, string newNote)",
  "function deleteExpense(uint256 expenseId)",
  "function getExpenses(uint256 offset, uint256 limit) view returns (tuple(uint256 id, uint256 amount, string category, string note, uint64 timestamp)[] expenses, uint256 total)",
  "function setBudget(string category, uint256 limit, uint64 startDate, uint64 endDate, bool enforceLimit)",
  "function setGlobalBudget(uint256 limit, uint64 startDate, uint64 endDate, bool enforceLimit)",
  "function getRemainingBudget(string category) view returns (uint256 remaining, bool isOverBudget)",
  "function getAnalytics() view returns (uint256 totalExpenses, uint256 expenseCount)",
  "event ExpenseAdded(address indexed user, uint256 indexed expenseId, uint256 amount, string indexed category, uint64 timestamp)",
  "event BudgetLimitExceeded(address indexed user, string indexed category, uint256 limit, uint256 spent, uint64 timestamp)"
];

class ExpenseTrackerService {
  constructor(contractAddress, provider, signer) {
    this.contract = new ethers.Contract(contractAddress, EXPENSE_TRACKER_ABI, signer);
    this.provider = provider;
    this.signer = signer;
  }

  /**
   * Add a new expense
   * @param {string} amount - Amount in ETH (e.g., "0.05")
   * @param {string} category - Expense category
   * @param {string} note - Optional note
   * @returns {Promise<{expenseId: number, txHash: string}>}
   */
  async addExpense(amount, category, note = "") {
    try {
      const amountWei = ethers.parseEther(amount);
      const tx = await this.contract.addExpense(amountWei, category, note);
      const receipt = await tx.wait();

      // Extract expense ID from event
      const event = receipt.logs.find(log =>
        log.topics[0] === ethers.id("ExpenseAdded(address,uint256,uint256,string,uint64)")
      );
      const expenseId = parseInt(event.topics[2], 16);

      return {
        expenseId,
        txHash: receipt.hash
      };
    } catch (error) {
      throw this.handleError(error);
    }
  }

  /**
   * Update an existing expense
   * @param {number} expenseId - Expense ID to update
   * @param {string} amount - New amount in ETH
   * @param {string} category - New category
   * @param {string} note - New note
   * @returns {Promise<{txHash: string}>}
   */
  async updateExpense(expenseId, amount, category, note = "") {
    try {
      const amountWei = ethers.parseEther(amount);
      const tx = await this.contract.updateExpense(expenseId, amountWei, category, note);
      const receipt = await tx.wait();

      return { txHash: receipt.hash };
    } catch (error) {
      throw this.handleError(error);
    }
  }

  /**
   * Delete an expense
   * @param {number} expenseId - Expense ID to delete
   * @returns {Promise<{txHash: string}>}
   */
  async deleteExpense(expenseId) {
    try {
      const tx = await this.contract.deleteExpense(expenseId);
      const receipt = await tx.wait();

      return { txHash: receipt.hash };
    } catch (error) {
      throw this.handleError(error);
    }
  }

  /**
   * Get paginated expenses
   * @param {number} page - Page number (0-based)
   * @param {number} pageSize - Number of expenses per page
   * @returns {Promise<{expenses: Array, total: number, hasMore: boolean}>}
   */
  async getExpenses(page = 0, pageSize = 20) {
    try {
      const offset = page * pageSize;
      const [expenses, total] = await this.contract.getExpenses(offset, pageSize);

      const formattedExpenses = expenses.map(expense => ({
        id: Number(expense.id),
        amount: ethers.formatEther(expense.amount),
        category: expense.category,
        note: expense.note,
        timestamp: Number(expense.timestamp),
        date: new Date(Number(expense.timestamp) * 1000)
      }));

      return {
        expenses: formattedExpenses,
        total: Number(total),
        hasMore: offset + expenses.length < Number(total)
      };
    } catch (error) {
      throw this.handleError(error);
    }
  }

  /**
   * Set a category budget
   * @param {string} category - Budget category
   * @param {string} limit - Budget limit in ETH
   * @param {Date} startDate - Budget start date
   * @param {Date} endDate - Budget end date
   * @param {boolean} enforceLimit - Whether to enforce the limit
   * @returns {Promise<{txHash: string}>}
   */
  async setBudget(category, limit, startDate, endDate, enforceLimit = true) {
    try {
      const limitWei = ethers.parseEther(limit);
      const startTimestamp = Math.floor(startDate.getTime() / 1000);
      const endTimestamp = Math.floor(endDate.getTime() / 1000);

      const tx = await this.contract.setBudget(
        category,
        limitWei,
        startTimestamp,
        endTimestamp,
        enforceLimit
      );
      const receipt = await tx.wait();

      return { txHash: receipt.hash };
    } catch (error) {
      throw this.handleError(error);
    }
  }

  /**
   * Set a global budget
   * @param {string} limit - Budget limit in ETH
   * @param {Date} startDate - Budget start date
   * @param {Date} endDate - Budget end date
   * @param {boolean} enforceLimit - Whether to enforce the limit
   * @returns {Promise<{txHash: string}>}
   */
  async setGlobalBudget(limit, startDate, endDate, enforceLimit = true) {
    try {
      const limitWei = ethers.parseEther(limit);
      const startTimestamp = Math.floor(startDate.getTime() / 1000);
      const endTimestamp = Math.floor(endDate.getTime() / 1000);

      const tx = await this.contract.setGlobalBudget(
        limitWei,
        startTimestamp,
        endTimestamp,
        enforceLimit
      );
      const receipt = await tx.wait();

      return { txHash: receipt.hash };
    } catch (error) {
      throw this.handleError(error);
    }
  }

  /**
   * Get remaining budget for a category
   * @param {string} category - Budget category
   * @returns {Promise<{remaining: string, isOverBudget: boolean}>}
   */
  async getRemainingBudget(category) {
    try {
      const [remaining, isOverBudget] = await this.contract.getRemainingBudget(category);

      return {
        remaining: ethers.formatEther(remaining),
        isOverBudget
      };
    } catch (error) {
      throw this.handleError(error);
    }
  }

  /**
   * Get user analytics
   * @returns {Promise<{totalExpenses: string, expenseCount: number}>}
   */
  async getAnalytics() {
    try {
      const [totalExpenses, expenseCount] = await this.contract.getAnalytics();

      return {
        totalExpenses: ethers.formatEther(totalExpenses),
        expenseCount: Number(expenseCount)
      };
    } catch (error) {
      throw this.handleError(error);
    }
  }

  /**
   * Set up event listeners for real-time updates
   * @param {Object} callbacks - Event callback functions
   */
  setupEventListeners(callbacks = {}) {
    const userAddress = this.signer.address;

    // Listen for new expenses
    if (callbacks.onExpenseAdded) {
      this.contract.on("ExpenseAdded", (user, expenseId, amount, category, timestamp) => {
        if (user.toLowerCase() === userAddress.toLowerCase()) {
          callbacks.onExpenseAdded({
            expenseId: Number(expenseId),
            amount: ethers.formatEther(amount),
            category,
            timestamp: Number(timestamp)
          });
        }
      });
    }

    // Listen for budget exceeded events
    if (callbacks.onBudgetExceeded) {
      this.contract.on("BudgetLimitExceeded", (user, category, limit, spent, timestamp) => {
        if (user.toLowerCase() === userAddress.toLowerCase()) {
          callbacks.onBudgetExceeded({
            category,
            limit: ethers.formatEther(limit),
            spent: ethers.formatEther(spent),
            timestamp: Number(timestamp)
          });
        }
      });
    }
  }

  /**
   * Remove all event listeners
   */
  removeEventListeners() {
    this.contract.removeAllListeners();
  }

  /**
   * Handle contract errors and provide user-friendly messages
   * @param {Error} error - The error to handle
   * @returns {Error} - Formatted error
   */
  handleError(error) {
    if (error.reason) {
      switch (error.reason) {
        case 'InvalidAmount':
          return new Error('Amount must be greater than zero');
        case 'EmptyCategory':
          return new Error('Category cannot be empty');
        case 'ExpenseNotFound':
          return new Error('Expense not found');
        case 'BudgetNotFound':
          return new Error('Budget not found for this category');
        case 'InvalidTimeRange':
          return new Error('Invalid time range for budget');
        default:
          if (error.reason.includes('BudgetExceeded')) {
            return new Error('This expense would exceed your budget limit');
          }
          return new Error(`Contract error: ${error.reason}`);
      }
    }

    if (error.code === 'INSUFFICIENT_FUNDS') {
      return new Error('Insufficient funds for transaction');
    }

    if (error.code === 'USER_REJECTED') {
      return new Error('Transaction was rejected by user');
    }

    return new Error(`Transaction failed: ${error.message}`);
  }
}

// Example usage in a React Native component
export const useExpenseTracker = (contractAddress, provider, signer) => {
  const [service, setService] = useState(null);
  const [expenses, setExpenses] = useState([]);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (contractAddress && provider && signer) {
      const expenseService = new ExpenseTrackerService(contractAddress, provider, signer);
      setService(expenseService);

      // Set up event listeners
      expenseService.setupEventListeners({
        onExpenseAdded: (expense) => {
          console.log('New expense added:', expense);
          // Refresh expenses list
          loadExpenses();
        },
        onBudgetExceeded: (budgetInfo) => {
          console.log('Budget exceeded:', budgetInfo);
          // Show alert to user
          Alert.alert(
            'Budget Exceeded',
            `You've exceeded your ${budgetInfo.category} budget of ${budgetInfo.limit} ETH`
          );
        }
      });

      return () => {
        expenseService.removeEventListeners();
      };
    }
  }, [contractAddress, provider, signer]);

  const loadExpenses = async (page = 0) => {
    if (!service) return;

    setLoading(true);
    try {
      const result = await service.getExpenses(page, 20);
      setExpenses(page === 0 ? result.expenses : [...expenses, ...result.expenses]);
      return result;
    } catch (error) {
      console.error('Failed to load expenses:', error);
      throw error;
    } finally {
      setLoading(false);
    }
  };

  const addExpense = async (amount, category, note) => {
    if (!service) throw new Error('Service not initialized');

    try {
      const result = await service.addExpense(amount, category, note);
      // Expenses will be updated via event listener
      return result;
    } catch (error) {
      console.error('Failed to add expense:', error);
      throw error;
    }
  };

  return {
    service,
    expenses,
    loading,
    loadExpenses,
    addExpense,
    updateExpense: service?.updateExpense.bind(service),
    deleteExpense: service?.deleteExpense.bind(service),
    setBudget: service?.setBudget.bind(service),
    getRemainingBudget: service?.getRemainingBudget.bind(service),
    getAnalytics: service?.getAnalytics.bind(service)
  };
};

export default ExpenseTrackerService;