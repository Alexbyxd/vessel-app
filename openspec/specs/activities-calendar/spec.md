# activities-calendar Specification

## Purpose
Define the database schema and behavior for storing calendar activities/events.

## Requirements
| Requirement ID | Description | Strength |
|---|---|---|
| REQ-ACT-001 | The system MUST store `id` (primary key), `title` (text), `description` (text), `activity_time` (ISO8601 text), `location` (text), `color` (integer/text), and `icon` (text). | MUST |
| REQ-ACT-002 | The fields `title` and `activity_time` MUST NOT be null or empty. | MUST |
| REQ-ACT-003 | The `activity_time` MUST be a valid ISO8601 date-time string. | MUST |

### Requirement: REQ-ACT-002 (Mandatory Fields validation)
The calendar activities require at least a title and a scheduled date-time. Empty strings or null values for these properties MUST trigger validation errors and prevent database write.

#### Scenario: Insert activity with valid details
- GIVEN a request to create a new activity with title "Exam", time "2026-06-22T09:00:00Z", location "Room 3", color 4280352512, and icon "school"
- WHEN the insert operation is performed
- THEN the activity MUST be successfully persisted with a unique auto-incremented ID.

#### Scenario: Insert activity with empty title
- GIVEN a request to create a new activity with an empty title
- WHEN the insert operation is attempted
- THEN the operation MUST fail with a validation exception
- AND no new record is written to the database.
