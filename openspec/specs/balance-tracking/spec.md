# balance-tracking Specification

## Purpose
Define the database schema and atomic management rules for user balances, tracking cash and card balances in a unified table.

## Requirements
| Requirement ID | Description | Strength |
|---|---|---|
| REQ-BAL-001 | The system MUST store `id`, `cash_balance` (double), and `card_balance` (double). | MUST |
| REQ-BAL-002 | The system SHALL enforce that there is exactly one row in the `balances` table representing the user's balances. | SHALL |
| REQ-BAL-003 | Any balance updates MUST occur atomically inside a database transaction when transactions or savings allocations are executed. | MUST |

### Requirement: REQ-BAL-003 (Atomic Balance Updates)
When a transaction (expense or income) or a savings allocation occurs, the database MUST update the corresponding balance (`cash_balance` or `card_balance`) atomically inside a database transaction to prevent race conditions or partial state updates.

#### Scenario: Balance update on expense transaction
- GIVEN a balance record exists with `cash_balance = 100.00` and `card_balance = 500.00`
- WHEN an expense transaction of `20.00` is recorded with `payment_method = 'cash'`
- THEN the transaction and the balance update MUST run in a single DB transaction
- AND the new cash balance MUST be `80.00`.

#### Scenario: Balance update on income transaction
- GIVEN a balance record exists with `cash_balance = 100.00` and `card_balance = 500.00`
- WHEN an income transaction of `150.00` is recorded with `payment_method = 'card'`
- THEN the transaction and the balance update MUST run in a single DB transaction
- AND the new card balance MUST be `650.00`.
