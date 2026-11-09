# Finance Tracker View Specification

## Purpose

Define the finance screen that displays cash/card balances, categorized transactions, and savings goals, allowing the user to record income and expenses.

## Requirements

### Requirement: Balance Display

The system MUST display current cash and card balances from the `Balances` table. Balances MUST update reactively when a transaction is added.

#### Scenario: Balances shown on load

- GIVEN `Balances` row has `cashBalance = 500.00`, `cardBalance = 1200.00`
- WHEN the finance screen loads
- THEN "Cash: $500.00" and "Card: $1,200.00" MUST be visible

#### Scenario: Balance updates after expense

- GIVEN `cashBalance = 500.00`
- WHEN the user adds a $50 cash expense
- THEN `cashBalance` MUST display $450.00

### Requirement: Transaction Entry

The system MUST allow adding transactions with: category, amount (> 0), type (expense/income), payment method (cash/card), and optional description. The corresponding balance MUST be updated atomically.

#### Scenario: Add cash expense

- GIVEN the user taps "Add Transaction"
- WHEN the user selects category "Food", enters amount 25.00, type "expense", method "cash"
- THEN a `Transactions` row is inserted
- AND `cashBalance` decreases by 25.00

#### Scenario: Reject zero amount

- GIVEN the user is on the add transaction form
- WHEN the user enters amount 0
- THEN a validation error MUST be shown
- AND no transaction is saved

### Requirement: Transaction Log

The system MUST display a scrollable, date-grouped list of transactions showing category icon/color, amount, type, and payment method.

#### Scenario: Transactions grouped by date

- GIVEN 3 transactions exist: 2 from today, 1 from yesterday
- WHEN the finance screen loads
- THEN transactions MUST be grouped under date headers in descending order

### Requirement: Savings Goals

The system MUST display savings goals with progress bars showing `savedAmount / targetAmount`. The user MUST be able to allocate funds from cash or card balance toward a goal.

#### Scenario: Allocate to savings goal

- GIVEN a savings goal "Laptop" with target $1000, saved $200, and `cashBalance = 500`
- WHEN the user allocates $100 from cash to "Laptop"
- THEN `savedAmount` MUST become $300
- AND `cashBalance` MUST become $400

#### Scenario: Allocation exceeds balance

- GIVEN `cardBalance = 30`
- WHEN the user attempts to allocate $50 from card
- THEN the system MUST reject the allocation with an insufficient-funds message

### Requirement: Section Header

The finance screen MUST render a SectionHeader widget with a teal gradient background and the title 'Gestor de Finanzas'.

#### Scenario: Render finance header
- GIVEN the user is on the finance screen
- WHEN the screen loads
- THEN a SectionHeader MUST render with a teal linear gradient [0xFF102E2E, 0xFF2A6767]
- AND the header title MUST be 'Gestor de Finanzas'
- AND the left glassmorphic button MUST render with an opacity of 0.12

