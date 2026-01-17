// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console2} from "forge-std/Test.sol";
import {ExpenseTracker} from "../src/ExpenseTracker.sol";

contract ExpenseTrackerTest is Test {
    ExpenseTracker public tracker;

    address public user1 = address(0x1);
    address public user2 = address(0x2);

    uint256 constant INITIAL_BALANCE = 100 ether;

    event ExpenseAdded(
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

    function setUp() public {
        tracker = new ExpenseTracker();

        // Fund test accounts
        vm.deal(user1, INITIAL_BALANCE);
        vm.deal(user2, INITIAL_BALANCE);
    }

    /*//////////////////////////////////////////////////////////////
                            EXPENSE TESTS
    //////////////////////////////////////////////////////////////*/

    function testAddExpense() public {
        vm.startPrank(user1);

        uint256 amount = 0.1 ether;
        string memory category = "Food";
        string memory note = "Lunch";

        vm.expectEmit(true, true, true, true);
        emit ExpenseAdded(user1, 0, amount, category, uint64(block.timestamp));

        uint256 expenseId = tracker.addExpense(amount, category, note);

        assertEq(expenseId, 0);

        ExpenseTracker.Expense memory expense = tracker.getExpense(expenseId);
        assertEq(expense.id, expenseId);
        assertEq(expense.amount, amount);
        assertEq(expense.category, category);
        assertEq(expense.note, note);
        assertEq(expense.timestamp, block.timestamp);

        vm.stopPrank();
    }

    function testUpdateExpense() public {
        vm.startPrank(user1);

        // Add initial expense
        uint256 expenseId = tracker.addExpense(0.1 ether, "Food", "Lunch");

        // Update expense
        uint256 newAmount = 0.15 ether;
        string memory newCategory = "Transport";
        string memory newNote = "Taxi";

        tracker.updateExpense(expenseId, newAmount, newCategory, newNote);

        ExpenseTracker.Expense memory expense = tracker.getExpense(expenseId);
        assertEq(expense.amount, newAmount);
        assertEq(expense.category, newCategory);
        assertEq(expense.note, newNote);

        vm.stopPrank();
    }

    function testDeleteExpense() public {
        vm.startPrank(user1);

        // Add expense
        uint256 expenseId = tracker.addExpense(0.1 ether, "Food", "Lunch");

        // Delete expense
        tracker.deleteExpense(expenseId);

        // Should revert when trying to get deleted expense
        vm.expectRevert(ExpenseTracker.ExpenseNotFound.selector);
        tracker.getExpense(expenseId);

        vm.stopPrank();
    }

    function testGetExpensesPagination() public {
        vm.startPrank(user1);

        // Add multiple expenses
        for (uint256 i = 0; i < 5; i++) {
            tracker.addExpense(0.1 ether, "Food", "Expense");
        }

        // Test pagination
        (ExpenseTracker.Expense[] memory expenses, uint256 total) = tracker.getExpenses(0, 3);

        assertEq(total, 5);
        assertEq(expenses.length, 3);

        // Test second page
        (expenses, total) = tracker.getExpenses(3, 3);
        assertEq(total, 5);
        assertEq(expenses.length, 2);

        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                            BUDGET TESTS
    //////////////////////////////////////////////////////////////*/

    function testSetBudget() public {
        vm.startPrank(user1);

        string memory category = "Food";
        uint256 limit = 1 ether;
        uint64 startDate = uint64(block.timestamp);
        uint64 endDate = startDate + 30 days;

        vm.expectEmit(true, true, false, true);
        emit BudgetSet(user1, category, limit, startDate, endDate, true);

        tracker.setBudget(category, limit, startDate, endDate, true);

        ExpenseTracker.Budget memory budget = tracker.getBudget(category);
        assertEq(budget.limit, limit);
        assertEq(budget.startDate, startDate);
        assertEq(budget.endDate, endDate);
        assertTrue(budget.enforceLimit);

        vm.stopPrank();
    }

    function testBudgetEnforcement() public {
        vm.startPrank(user1);

        // Set budget
        string memory category = "Food";
        uint256 limit = 0.5 ether;
        uint64 startDate = uint64(block.timestamp);
        uint64 endDate = startDate + 30 days;

        tracker.setBudget(category, limit, startDate, endDate, true);

        // Add expense within budget
        tracker.addExpense(0.3 ether, category, "Within budget");

        // Try to add expense that exceeds budget
        vm.expectRevert(
            abi.encodeWithSelector(
                ExpenseTracker.BudgetExceeded.selector,
                category,
                limit,
                0.3 ether + 0.3 ether
            )
        );
        tracker.addExpense(0.3 ether, category, "Exceeds budget");

        vm.stopPrank();
    }

    function testGlobalBudget() public {
        vm.startPrank(user1);

        uint256 globalLimit = 1 ether;
        uint64 startDate = uint64(block.timestamp);
        uint64 endDate = startDate + 30 days;

        tracker.setGlobalBudget(globalLimit, startDate, endDate, true);

        // Add expenses in different categories
        tracker.addExpense(0.4 ether, "Food", "Expense 1");
        tracker.addExpense(0.4 ether, "Transport", "Expense 2");

        // Try to exceed global budget
        vm.expectRevert(
            abi.encodeWithSelector(
                ExpenseTracker.ExpenseExceedsGlobalBudget.selector,
                globalLimit,
                0.8 ether + 0.3 ether
            )
        );
        tracker.addExpense(0.3 ether, "Entertainment", "Exceeds global");

        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                            ANALYTICS TESTS
    //////////////////////////////////////////////////////////////*/

    function testAnalytics() public {
        vm.startPrank(user1);

        // Add expenses
        tracker.addExpense(0.1 ether, "Food", "Expense 1");
        tracker.addExpense(0.2 ether, "Food", "Expense 2");
        tracker.addExpense(0.15 ether, "Transport", "Expense 3");

        // Check total analytics
        (uint256 totalExpenses, uint256 expenseCount) = tracker.getAnalytics();
        assertEq(totalExpenses, 0.45 ether);
        assertEq(expenseCount, 3);

        // Check category analytics
        (uint256 foodTotal, uint256 foodCount) = tracker.getCategoryAnalytics("Food");
        assertEq(foodTotal, 0.3 ether);
        assertEq(foodCount, 2);

        (uint256 transportTotal, uint256 transportCount) = tracker.getCategoryAnalytics("Transport");
        assertEq(transportTotal, 0.15 ether);
        assertEq(transportCount, 1);

        vm.stopPrank();
    }

    function testTimeRangeAnalytics() public {
        vm.startPrank(user1);

        uint64 startTime = uint64(block.timestamp);

        // Add expense at current time
        tracker.addExpense(0.1 ether, "Food", "Expense 1");

        // Move time forward
        vm.warp(block.timestamp + 1 days);

        // Add another expense
        tracker.addExpense(0.2 ether, "Food", "Expense 2");

        uint64 endTime = uint64(block.timestamp);

        // Check total in range (should include both)
        uint256 totalInRange = tracker.getTotalExpensesInRange(startTime, endTime);
        assertEq(totalInRange, 0.3 ether);

        // Check category total in range
        uint256 categoryTotal = tracker.getCategoryTotalInRange("Food", startTime, endTime);
        assertEq(categoryTotal, 0.3 ether);

        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                            ERROR TESTS
    //////////////////////////////////////////////////////////////*/

    function testInvalidAmount() public {
        vm.startPrank(user1);

        vm.expectRevert(ExpenseTracker.InvalidAmount.selector);
        tracker.addExpense(0, "Food", "Invalid");

        vm.stopPrank();
    }

    function testEmptyCategory() public {
        vm.startPrank(user1);

        vm.expectRevert(ExpenseTracker.EmptyCategory.selector);
        tracker.addExpense(0.1 ether, "", "Empty category");

        vm.stopPrank();
    }

    function testExpenseNotFound() public {
        vm.startPrank(user1);

        vm.expectRevert(ExpenseTracker.ExpenseNotFound.selector);
        tracker.getExpense(999);

        vm.stopPrank();
    }

    function testUserIsolation() public {
        // User1 adds expense
        vm.prank(user1);
        uint256 expenseId = tracker.addExpense(0.1 ether, "Food", "User1 expense");

        // User2 cannot access User1's expense
        vm.prank(user2);
        vm.expectRevert(ExpenseTracker.ExpenseNotFound.selector);
        tracker.getExpense(expenseId);

        // User2 can add their own expense with same ID
        vm.prank(user2);
        uint256 user2ExpenseId = tracker.addExpense(0.2 ether, "Transport", "User2 expense");
        assertEq(user2ExpenseId, 0); // Same ID but different user
    }

    /*//////////////////////////////////////////////////////////////
                            INTEGRATION TESTS
    //////////////////////////////////////////////////////////////*/

    function testCompleteWorkflow() public {
        vm.startPrank(user1);

        // 1. Set budgets
        uint64 startDate = uint64(block.timestamp);
        uint64 endDate = startDate + 30 days;

        tracker.setBudget("Food", 1 ether, startDate, endDate, false);
        tracker.setBudget("Transport", 0.5 ether, startDate, endDate, true);
        tracker.setGlobalBudget(2 ether, startDate, endDate, false);

        // 2. Add expenses
        tracker.addExpense(0.3 ether, "Food", "Groceries");
        tracker.addExpense(0.2 ether, "Transport", "Bus fare");
        tracker.addExpense(0.1 ether, "Food", "Coffee");

        // 3. Check analytics
        (uint256 totalExpenses, uint256 expenseCount) = tracker.getAnalytics();
        assertEq(totalExpenses, 0.6 ether);
        assertEq(expenseCount, 3);

        // 4. Check budget status
        (uint256 foodRemaining,) = tracker.getRemainingBudget("Food");
        assertEq(foodRemaining, 0.6 ether); // 1 - 0.4 = 0.6

        (uint256 transportRemaining,) = tracker.getRemainingBudget("Transport");
        assertEq(transportRemaining, 0.3 ether); // 0.5 - 0.2 = 0.3

        // 5. Get paginated expenses
        (ExpenseTracker.Expense[] memory expenses, uint256 total) = tracker.getExpenses(0, 10);
        assertEq(total, 3);
        assertEq(expenses.length, 3);

        vm.stopPrank();
    }
}