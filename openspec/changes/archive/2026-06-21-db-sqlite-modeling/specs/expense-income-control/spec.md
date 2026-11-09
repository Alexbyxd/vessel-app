# expense-income-control Specification

## Purpose
Define the tables and behaviors for expense and income categorizations and logs, ensuring automatic balance updates for each transaction.

## Requirements
| Requirement ID | Description | Strength |
|---|---|---|
| REQ-EXP-001 | The system MUST define a `categories` table with `id`, `name` (text), `color` (integer/text), `icon` (text), and `type` (text: expense/income). | MUST |
| REQ-EXP-002 | The system MUST define a `transactions` table with `id`, `category_id` (foreign key), `amount` (double), `type` (expense/income), `description` (text, nullable), `payment_method` (cash/card), and `timestamp` (ISO8601 text). | MUST |
| REQ-EXP-003 | The `category_id` in `transactions` MUST reference a valid category in `categories`. | MUST |
| REQ-EXP-004 | The transaction `amount` MUST be greater than `0`. | MUST |
| REQ-EXP-005 | Recording a transaction MUST update the user balance atomically based on type: reduce balance for expense, increase balance for income. | MUST |

### Requirement: REQ-EXP-005 (Atomic Transaction Balance Update)
When a transaction is successfully written, the system MUST modify the appropriate balance (`cash_balance` or `card_balance` in the `balances` table) depending on the transaction's `payment_method` and `type` in a single transaction.

#### Scenario: Successfully create an expense transaction
- GIVEN a balance of `card_balance = 300.00` and a valid category ID `5` (type: expense)
- WHEN a new transaction is recorded with category `5`, amount `50.00`, type `expense`, payment_method `card`
- THEN the transaction record MUST be created
- AND the `card_balance` in `balances` MUST be updated to `250.00` in the same DB transaction.

#### Scenario: Create transaction with non-existent category
- GIVEN a transaction request with a non-existent category ID `999`
- WHEN the insert operation is performed
- THEN the write operation MUST fail due to foreign key violation.
