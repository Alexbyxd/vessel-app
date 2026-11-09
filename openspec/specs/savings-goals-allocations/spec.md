# savings-goals-allocations Specification

## Purpose
Define the tables and behaviors for savings goals and allocations, ensuring that allocating funds update the goals and available balances atomically.

## Requirements
| Requirement ID | Description | Strength |
|---|---|---|
| REQ-SAV-001 | The system MUST define a `savings_goals` table with `id`, `name`, `target_amount` (double), `target_date` (ISO8601 text), and `saved_amount` (double). | MUST |
| REQ-SAV-002 | The system MUST define a `savings_allocations` table with `id`, `goal_id` (foreign key), `amount` (double), `source_balance_type` (cash/card), and `timestamp` (ISO8601 text). | MUST |
| REQ-SAV-003 | Allocation amount MUST be greater than `0`. | MUST |
| REQ-SAV-004 | Creating an allocation MUST deduct the amount from `balances` (`source_balance_type`) and add it to the goal's `saved_amount` atomically inside a database transaction. | MUST |
| REQ-SAV-005 | An allocation amount MUST NOT exceed the current available balance of the source type. | MUST |

### Requirement: REQ-SAV-004 (Atomic Savings Allocation Transaction)
To prevent inconsistent states, adding an allocation record, deducting the allocated amount from the source balance, and increasing the goal's current saved amount MUST execute in a single database transaction.

#### Scenario: Create a valid savings allocation
- GIVEN a balance of `card_balance = 200.00` and a goal "New Phone" with `saved_amount = 50.00`
- WHEN an allocation of `30.00` from `card` is created for this goal
- THEN the allocation record MUST be inserted
- AND `card_balance` in `balances` MUST be updated to `170.00`
- AND the goal's `saved_amount` MUST be updated to `80.00`.

#### Scenario: Attempt allocation with insufficient balance
- GIVEN a balance of `cash_balance = 10.00` and a goal with `saved_amount = 0.00`
- WHEN an allocation of `15.00` from `cash` is requested
- THEN the operation MUST fail
- AND no changes are made to the database.
