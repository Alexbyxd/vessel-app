# personal-diary Specification

## Purpose
Define the schema and validation constraints for the personal diary feature, tracking entries alongside the user's mood.

## Requirements
| Requirement ID | Description | Strength |
|---|---|---|
| REQ-DIR-001 | The system MUST define a `diary_entries` table storing `id` (primary key), `title` (text), `content` (text), `mood` (text), and `date` (ISO8601 text). | MUST |
| REQ-DIR-002 | The fields `title`, `content`, `mood`, and `date` MUST NOT be null or empty. | MUST |
| REQ-DIR-003 | The `mood` value MUST be restricted to one of the following: `happy`, `sad`, `neutral`, `stressed`, `anxious`, `calm`. | MUST |
| REQ-DIR-004 | The `date` field MUST be stored as a valid ISO8601 text representation. | MUST |

### Requirement: REQ-DIR-003 (Mood Enumeration Restriction)
To allow correlation analysis between the user's mood and other metrics (like spending or mental peace), the database layer or repository layer MUST validate that the `mood` string is one of the recognized pre-defined values.

#### Scenario: Add entry with valid mood
- GIVEN a diary entry request with title "A great day", mood "happy", and date "2026-06-21T21:00:00Z"
- WHEN the entry is saved
- THEN the record MUST be successfully written to the database.

#### Scenario: Add entry with invalid mood
- GIVEN a diary entry request with mood "angry"
- WHEN the entry is saved
- THEN the operation MUST fail with validation error
- AND no data is written to the database.
