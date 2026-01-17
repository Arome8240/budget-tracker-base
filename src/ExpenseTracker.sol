// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract ExpenseTracker {


    error ExpenseNotFound();
    error BudgetNotFound();
    error BudgetExceeded(string category, uint256 limit, uint256 wouldSpend);
    error InvalidAmount();
    error InvalidTimeRange();
    error InvalidPagination();
    error EmptyCategory();
    error BudgetAlreadyExists();
    error ExpenseExceedsGlobalBudget(uint256 globalLimit, uint256 wouldSpend);

    struct Expense {
        uint256 id;
        uint256 amount;
        string category;
        string note;
        uint64 timestamp;
    }

    struct Budget {
        uint256 limit;
        uint256 spent;
        uint64 startDate;
        uint64 endDate;
        bool enforceLimit;
    }

    struct UserAnalytics {
        uint256 totalExpenses;
        uint256 expenseCount;
        mapping(string => uint256) categoryTotals;
        mapping(string => uint256) categoryCounts;
    }

    /*//////////////////////////////////////////////////////////////
                                STORAGE
    //////////////////////////////////////////////////////////////*/

    mapping(address => mapping(uint256 => Expense)) private userExpenses;
    mapping(address => uint256[]) private userExpenseIds;
    mapping(address => mapping(string => Budget)) private userBudgets;
    mapping(address => Budget) private globalBudgets;
    mapping(address => UserAnalytics) private userAnalytics;
    mapping(address => uint256) private nextExpenseId;
    mapping(address => string[]) private userBudgetCategories;


    event ExpenseAdded(
        address indexed user,
        uint256 indexed expenseId,
        uint256 amount,
        string indexed category,
        uint64 timestamp
    );

    event ExpenseUpdated(
        address indexed user,
        uint256 indexed expenseId,
        uint256 oldAmount,
        uint256 newAmount,
        string indexed category,
        uint64 timestamp
    );

    event ExpenseDeleted(
        address indexed user,
        uint256 indexed expenseId,
        uint256 amount,
        string indexed category,
        uint64 timestamp
    );

    event BudgetSet(
        address indexed user,
        string indexed category,
        uint256 limit,
        uint64 startDate,
        uint64 endDate,
        bool enforceLimit
    );

    event BudgetLimitExceeded(
        address indexed user,
        string indexed category,
        uint256 limit,
        uint256 spent,
        uint64 timestamp
    );


    function addExpense(
        uint256 amount,
        string calldata category,
        string calldata note
    ) external returns (uint256 expenseId) {
        if (amount == 0) revert InvalidAmount();
        if (bytes(category).length == 0) revert EmptyCategory();

        address user = msg.sender;
        expenseId = nextExpenseId[user]++;
        uint64 timestamp = uint64(block.timestamp);

        _validateBudgetLimits(user, category, amount);

        Expense storage expense = userExpenses[user][expenseId];
        expense.id = expenseId;
        expense.amount = amount;
        expense.category = category;
        expense.note = note;
        expense.timestamp = timestamp;

        userExpenseIds[user].push(expenseId);
        _updateBudgetSpent(user, category, amount, true);
        _updateAnalytics(user, category, amount, true);

        emit ExpenseAdded(user, expenseId, amount, category, timestamp);
    }

    function updateExpense(
        uint256 expenseId,
        uint256 newAmount,
        string calldata newCategory,
        string calldata newNote
    ) external {
        if (newAmount == 0) revert InvalidAmount();
        if (bytes(newCategory).length == 0) revert EmptyCategory();

        address user = msg.sender;
        Expense storage expense = userExpenses[user][expenseId];

        if (expense.amount == 0) revert ExpenseNotFound(); // Check if expense exists

        uint256 oldAmount = expense.amount;
        string memory oldCategory = expense.category;

        _updateBudgetSpent(user, oldCategory, oldAmount, false);
        _updateAnalytics(user, oldCategory, oldAmount, false);
        _validateBudgetLimits(user, newCategory, newAmount);

        expense.amount = newAmount;
        expense.category = newCategory;
        expense.note = newNote;

        _updateBudgetSpent(user, newCategory, newAmount, true);
        _updateAnalytics(user, newCategory, newAmount, true);

        emit ExpenseUpdated(
            user,
            expenseId,
            oldAmount,
            newAmount,
            newCategory,
            uint64(block.timestamp)
        );
    }

    function deleteExpense(uint256 expenseId) external {
        address user = msg.sender;
        Expense storage expense = userExpenses[user][expenseId];

        if (expense.amount == 0) revert ExpenseNotFound(); // Check if expense exists

        uint256 amount = expense.amount;
        string memory category = expense.category;

        _updateBudgetSpent(user, category, amount, false);
        _updateAnalytics(user, category, amount, false);

        // Mark as deleted by setting amount to 0
        expense.amount = 0;
        expense.category = "";
        expense.note = "";

        emit ExpenseDeleted(
            user,
            expenseId,
            amount,
            category,
            uint64(block.timestamp)
        );
    }


    function setBudget(
        string calldata category,
        uint256 limit,
        uint64 startDate,
        uint64 endDate,
        bool enforceLimit
    ) external {
        if (bytes(category).length == 0) revert EmptyCategory();
        if (limit == 0) revert InvalidAmount();
        if (startDate >= endDate) revert InvalidTimeRange();

        address user = msg.sender;
        Budget storage budget = userBudgets[user][category];

        if (budget.limit == 0) {
            userBudgetCategories[user].push(category);
        }

        budget.limit = limit;
        budget.startDate = startDate;
        budget.endDate = endDate;
        budget.enforceLimit = enforceLimit;
        budget.spent = _calculateCategorySpentInPeriod(user, category, startDate, endDate);

        emit BudgetSet(user, category, limit, startDate, endDate, enforceLimit);
    }

    function setGlobalBudget(
        uint256 limit,
        uint64 startDate,
        uint64 endDate,
        bool enforceLimit
    ) external {
        if (limit == 0) revert InvalidAmount();
        if (startDate >= endDate) revert InvalidTimeRange();

        address user = msg.sender;
        Budget storage budget = globalBudgets[user];

        budget.limit = limit;
        budget.startDate = startDate;
        budget.endDate = endDate;
        budget.enforceLimit = enforceLimit;
        budget.spent = _calculateTotalSpentInPeriod(user, startDate, endDate);

        emit BudgetSet(user, "", limit, startDate, endDate, enforceLimit);
    }


    function getExpenses(
        uint256 offset,
        uint256 limit
    ) external view returns (Expense[] memory expenses, uint256 total) {
        if (limit == 0 || limit > 100) revert InvalidPagination();

        address user = msg.sender;
        uint256[] memory expenseIds = userExpenseIds[user];

        uint256 validCount = 0;
        for (uint256 i = 0; i < expenseIds.length; i++) {
            if (userExpenses[user][expenseIds[i]].amount != 0) {
                validCount++;
            }
        }

        total = validCount;

        if (offset >= total) {
            return (new Expense[](0), total);
        }

        uint256 resultLength = limit;
        if (offset + limit > total) {
            resultLength = total - offset;
        }

        expenses = new Expense[](resultLength);
        uint256 resultIndex = 0;
        uint256 validIndex = 0;

        for (uint256 i = expenseIds.length; i > 0 && resultIndex < resultLength; i--) {
            uint256 expenseId = expenseIds[i - 1];
            Expense memory expense = userExpenses[user][expenseId];

            if (expense.amount != 0) {
                if (validIndex >= offset) {
                    expenses[resultIndex] = expense;
                    resultIndex++;
                }
                validIndex++;
            }
        }
    }

    function getExpense(uint256 expenseId) external view returns (Expense memory expense) {
        expense = userExpenses[msg.sender][expenseId];
        if (expense.amount == 0) revert ExpenseNotFound();
    }

    function getBudget(string calldata category) external view returns (Budget memory budget) {
        budget = userBudgets[msg.sender][category];
        if (budget.limit == 0) revert BudgetNotFound();
    }

    function getGlobalBudget() external view returns (Budget memory budget) {
        budget = globalBudgets[msg.sender];
        if (budget.limit == 0) revert BudgetNotFound();
    }

    function getBudgetCategories() external view returns (string[] memory categories) {
        return userBudgetCategories[msg.sender];
    }

    function getTotalExpensesInRange(
        uint64 startTime,
        uint64 endTime
    ) external view returns (uint256 total) {
        if (startTime >= endTime) revert InvalidTimeRange();

        address user = msg.sender;
        uint256[] memory expenseIds = userExpenseIds[user];

        for (uint256 i = 0; i < expenseIds.length; i++) {
            Expense memory expense = userExpenses[user][expenseIds[i]];
            if (expense.amount != 0 &&
                expense.timestamp >= startTime &&
                expense.timestamp <= endTime) {
                unchecked {
                    total += expense.amount;
                }
            }
        }
    }

    function getCategoryTotalInRange(
        string calldata category,
        uint64 startTime,
        uint64 endTime
    ) external view returns (uint256 total) {
        if (startTime >= endTime) revert InvalidTimeRange();

        address user = msg.sender;
        uint256[] memory expenseIds = userExpenseIds[user];

        for (uint256 i = 0; i < expenseIds.length; i++) {
            Expense memory expense = userExpenses[user][expenseIds[i]];
            if (expense.amount != 0 &&
                expense.timestamp >= startTime &&
                expense.timestamp <= endTime &&
                keccak256(bytes(expense.category)) == keccak256(bytes(category))) {
                unchecked {
                    total += expense.amount;
                }
            }
        }
    }

    function getRemainingBudget(
        string calldata category
    ) external view returns (uint256 remaining, bool isOverBudget) {
        Budget memory budget = userBudgets[msg.sender][category];
        if (budget.limit == 0) revert BudgetNotFound();

        if (budget.spent >= budget.limit) {
            return (0, true);
        }

        unchecked {
            remaining = budget.limit - budget.spent;
        }
        isOverBudget = false;
    }

    function getRemainingGlobalBudget() external view returns (uint256 remaining, bool isOverBudget) {
        Budget memory budget = globalBudgets[msg.sender];
        if (budget.limit == 0) revert BudgetNotFound();

        if (budget.spent >= budget.limit) {
            return (0, true);
        }

        unchecked {
            remaining = budget.limit - budget.spent;
        }
        isOverBudget = false;
    }

    function getExpenseCount() external view returns (uint256 count) {
        address user = msg.sender;
        uint256[] memory expenseIds = userExpenseIds[user];

        for (uint256 i = 0; i < expenseIds.length; i++) {
            if (userExpenses[user][expenseIds[i]].amount != 0) {
                count++;
            }
        }
    }

    function getAnalytics() external view returns (uint256 totalExpenses, uint256 expenseCount) {
        UserAnalytics storage analytics = userAnalytics[msg.sender];
        return (analytics.totalExpenses, analytics.expenseCount);
    }

    function getCategoryAnalytics(
        string calldata category
    ) external view returns (uint256 total, uint256 count) {
        UserAnalytics storage analytics = userAnalytics[msg.sender];
        return (analytics.categoryTotals[category], analytics.categoryCounts[category]);
    }

    function _validateBudgetLimits(
        address user,
        string memory category,
        uint256 amount
    ) internal view {
        Budget memory categoryBudget = userBudgets[user][category];
        if (categoryBudget.limit > 0 &&
            categoryBudget.enforceLimit &&
            block.timestamp >= categoryBudget.startDate &&
            block.timestamp <= categoryBudget.endDate) {

            uint256 wouldSpend = categoryBudget.spent + amount;
            if (wouldSpend > categoryBudget.limit) {
                revert BudgetExceeded(category, categoryBudget.limit, wouldSpend);
            }
        }

        Budget memory globalBudget = globalBudgets[user];
        if (globalBudget.limit > 0 &&
            globalBudget.enforceLimit &&
            block.timestamp >= globalBudget.startDate &&
            block.timestamp <= globalBudget.endDate) {

            uint256 wouldSpend = globalBudget.spent + amount;
            if (wouldSpend > globalBudget.limit) {
                revert ExpenseExceedsGlobalBudget(globalBudget.limit, wouldSpend);
            }
        }
    }

    function _updateBudgetSpent(
        address user,
        string memory category,
        uint256 amount,
        bool isAddition
    ) internal {
        Budget storage categoryBudget = userBudgets[user][category];
        if (categoryBudget.limit > 0) {
            if (isAddition) {
                unchecked {
                    categoryBudget.spent += amount;
                }
            } else {
                if (categoryBudget.spent >= amount) {
                    unchecked {
                        categoryBudget.spent -= amount;
                    }
                } else {
                    categoryBudget.spent = 0;
                }
            }
        }

        Budget storage globalBudget = globalBudgets[user];
        if (globalBudget.limit > 0) {
            if (isAddition) {
                unchecked {
                    globalBudget.spent += amount;
                }
            } else {
                if (globalBudget.spent >= amount) {
                    unchecked {
                        globalBudget.spent -= amount;
                    }
                } else {
                    globalBudget.spent = 0;
                }
            }
        }
    }

    function _updateAnalytics(
        address user,
        string memory category,
        uint256 amount,
        bool isAddition
    ) internal {
        UserAnalytics storage analytics = userAnalytics[user];

        if (isAddition) {
            unchecked {
                analytics.totalExpenses += amount;
                analytics.expenseCount += 1;
                analytics.categoryTotals[category] += amount;
                analytics.categoryCounts[category] += 1;
            }
        } else {
            if (analytics.totalExpenses >= amount) {
                unchecked {
                    analytics.totalExpenses -= amount;
                }
            } else {
                analytics.totalExpenses = 0;
            }

            if (analytics.expenseCount > 0) {
                unchecked {
                    analytics.expenseCount -= 1;
                }
            }

            if (analytics.categoryTotals[category] >= amount) {
                unchecked {
                    analytics.categoryTotals[category] -= amount;
                }
            } else {
                analytics.categoryTotals[category] = 0;
            }

            if (analytics.categoryCounts[category] > 0) {
                unchecked {
                    analytics.categoryCounts[category] -= 1;
                }
            }
        }
    }

    function _calculateCategorySpentInPeriod(
        address user,
        string memory category,
        uint64 startDate,
        uint64 endDate
    ) internal view returns (uint256 total) {
        uint256[] memory expenseIds = userExpenseIds[user];

        for (uint256 i = 0; i < expenseIds.length; i++) {
            Expense memory expense = userExpenses[user][expenseIds[i]];
            if (expense.amount != 0 &&
                expense.timestamp >= startDate &&
                expense.timestamp <= endDate &&
                keccak256(bytes(expense.category)) == keccak256(bytes(category))) {
                unchecked {
                    total += expense.amount;
                }
            }
        }
    }

    function _calculateTotalSpentInPeriod(
        address user,
        uint64 startDate,
        uint64 endDate
    ) internal view returns (uint256 total) {
        uint256[] memory expenseIds = userExpenseIds[user];

        for (uint256 i = 0; i < expenseIds.length; i++) {
            Expense memory expense = userExpenses[user][expenseIds[i]];
            if (expense.amount != 0 &&
                expense.timestamp >= startDate &&
                expense.timestamp <= endDate) {
                unchecked {
                    total += expense.amount;
                }
            }
        }
    }
}