# mental-peace-budget Specification

## Purpose
Define the schema for monthly budget limits and requirements for calculating the dynamic "Mental Peace" percentage based on income and expense transactions.

## Requirements
| Requirement ID | Description | Strength |
|---|---|---|
| REQ-MPB-001 | The system MUST define a `monthly_budgets` table with `id`, `limit_amount` (double), `year` (int), and `month` (int). | MUST |
| REQ-MPB-002 | The database MUST enforce uniqueness for the combination of `year` and `month` in `monthly_budgets`. | MUST |
| REQ-MPB-003 | The `limit_amount` MUST be strictly greater than `0`. | MUST |
| REQ-MPB-004 | The system MUST calculate the Mental Peace Score using the formula: `((limit_amount - expenses_total + incomes_total) / limit_amount) * 100`. | MUST |
| REQ-MPB-005 | The transactions included in `expenses_total` and `incomes_total` MUST match the budget's target `year` and `month`. | MUST |

### Requirement: REQ-MPB-004 (Mental Peace Score Calculation)
The Mental Peace Score represents financial stability for a given month. The calculation determines the percentage of budget remaining relative to the limit. 
Formula: `Mental Peace % = ((limit_amount - expenses_total + incomes_total) / limit_amount) * 100`.

#### Scenario: Normal expenses within budget
- GIVEN a budget limit of `500.00` for month `6` and year `2026`
- AND `expenses_total = 100.00` and `incomes_total = 0.00` for that same month/year
- WHEN the Mental Peace Score is requested
- THEN the score returned MUST be `80.0` (which is `((500.00 - 100.00 + 0) / 500.00) * 100`).

#### Scenario: Income added and expenses exceeding original budget limit
- GIVEN a budget limit of `500.00` for month `6` and year `2026`
- AND `expenses_total = 600.00` and `incomes_total = 300.00`
- WHEN the Mental Peace Score is requested
- THEN the score returned MUST be `40.0` (which is `((500.00 - 600.00 + 300.00) / 500.00) * 100`).
