# User Onboarding Specification

## Purpose

Define the first-run setup wizard that collects essential user data and seeds the database before the main application becomes usable.

## Requirements

### Requirement: Profile Collection

The system MUST present a multi-step wizard on first launch that collects the user's full name, age, and birthday. The system MUST NOT allow the user to proceed past the wizard until all required fields are valid.

#### Scenario: Successful profile submission

- GIVEN the app launches for the first time with no `UserProfile` row
- WHEN the user enters a valid name ("Sam"), age (22), and birthday (2004-03-15)
- THEN a `UserProfile` row is inserted with `id = 1`
- AND the wizard advances to the balance step

#### Scenario: Empty name rejected

- GIVEN the user is on the profile step
- WHEN the user leaves the name field empty and taps Next
- THEN a validation error MUST be shown
- AND navigation MUST NOT advance

#### Scenario: Negative age rejected

- GIVEN the user is on the profile step
- WHEN the user enters age -1
- THEN a validation error MUST be shown

### Requirement: Balance Initialization

The system MUST collect initial cash and card balances (defaulting to 0.00) and persist them as a single `Balances` row with `id = 1`.

#### Scenario: Custom balances saved

- GIVEN the user is on the balance step
- WHEN the user enters cash = 500.00 and card = 1200.00 and taps Next
- THEN a `Balances` row is inserted with `cashBalance = 500.00`, `cardBalance = 1200.00`

#### Scenario: Default zero balances

- GIVEN the user is on the balance step
- WHEN the user taps Next without changing defaults
- THEN a `Balances` row is inserted with `cashBalance = 0.00`, `cardBalance = 0.00`

### Requirement: Default Category Seeding

The system MUST insert a predefined set of default expense and income categories upon completing the wizard.

#### Scenario: Categories populated

- GIVEN the wizard completes successfully
- WHEN the final step is confirmed
- THEN at least 5 expense categories (e.g., Food, Transport, Entertainment, Utilities, Health) and 2 income categories (e.g., Salary, Freelance) MUST exist in the `Categories` table

### Requirement: Wizard Skip on Returning User

The system MUST bypass the wizard if a `UserProfile` row already exists.

#### Scenario: Returning user goes straight to dashboard

- GIVEN a `UserProfile` row with `id = 1` exists
- WHEN the app launches
- THEN the dashboard screen MUST be shown directly
