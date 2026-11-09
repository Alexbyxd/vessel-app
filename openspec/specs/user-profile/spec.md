# user-profile Specification

## Purpose
Define the schema and behavior of the user profile store, enforcing a singleton constraint to ensure only one user profile exists locally.

## Requirements
| Requirement ID | Description | Strength |
|---|---|---|
| REQ-UP-001 | The system MUST store `id`, `fullName`, `age`, and `birthday` for the user profile. | MUST |
| REQ-UP-002 | The table `user_profile` SHALL enforce a singleton pattern by restricting the primary key `id` to the value `1`. | SHALL |
| REQ-UP-003 | The `birthday` field MUST be stored as a valid ISO8601 text representation. | MUST |
| REQ-UP-004 | The system MUST validate that `age` is a non-negative integer. | MUST |

### Requirement: REQ-UP-002 (Singleton Enforcement)
To prevent duplicate profile creations, any insertion attempt where the `id` is not `1` MUST be rejected. An upsert behavior (update existing if present) MUST be utilized for save operations.

#### Scenario: Creating a profile when none exists
- GIVEN the `user_profile` table is empty
- WHEN a profile is saved with name "John Doe", age 30, and birthday "1996-06-21"
- THEN a record is inserted into the database with `id = 1`
- AND the retrieved profile reflects the saved details.

#### Scenario: Attempting to insert a second profile record
- GIVEN the `user_profile` table contains a record with `id = 1`
- WHEN the system attempts to insert a new profile with a different `id` or a new insert operation
- THEN the operation MUST fail or overwrite the existing row with `id = 1`
- AND the table row count MUST remain exactly `1`.
