# focus-sessions-tracker Specification

## Purpose
Define the schema and verification rules for study focus session tracking, logging duration, completion status, and rest periods.

## Requirements
| Requirement ID | Description | Strength |
|---|---|---|
| REQ-FOC-001 | The system MUST define a `focus_sessions` table storing `id` (primary key), `planned_duration_secs` (int), `actual_duration_secs` (int), `rest_duration_secs` (int), `was_completed` (boolean), and `timestamp` (ISO8601 text). | MUST |
| REQ-FOC-002 | The durations (`planned_duration_secs`, `actual_duration_secs`, `rest_duration_secs`) MUST be non-negative integers. | MUST |
| REQ-FOC-003 | The `timestamp` field MUST be stored as a valid ISO8601 text representation. | MUST |

### Requirement: REQ-FOC-002 (Non-Negative Durations)
All duration values recorded for a focus session (planned time, actual time focused, and rest/cooldown time) MUST be zero or greater.

#### Scenario: Log a completed session
- GIVEN study values of `planned_duration_secs = 1800` (30 mins), `actual_duration_secs = 1800`, `rest_duration_secs = 300` (5 mins), and `was_completed = true`
- WHEN the session log is saved
- THEN the record MUST be successfully written to the database.

#### Scenario: Log session with negative duration values
- GIVEN a session log request with `actual_duration_secs = -60`
- WHEN the session log is saved
- THEN the operation MUST fail with validation error
- AND no record is saved to the database.
