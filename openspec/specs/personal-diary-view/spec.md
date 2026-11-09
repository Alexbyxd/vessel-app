# Personal Diary View Specification

## Purpose

Define the diary screen that lets the user write daily journal entries with mood tagging, browse entries by date, and view entry details.

## Requirements

### Requirement: Create Diary Entry

The system MUST allow creating a diary entry with: title (non-empty), content (non-empty), mood (one of: happy, sad, neutral, stressed, anxious, calm), and date (defaults to today).

#### Scenario: Successful entry creation

- GIVEN the user taps "New Entry"
- WHEN the user fills title "Good day", content "Studied 3 hours", mood "happy", and saves
- THEN a `DiaryEntries` row is inserted with the provided values
- AND the entry appears in the diary list

#### Scenario: Empty title rejected

- GIVEN the user is on the new entry form
- WHEN the user leaves title empty and taps Save
- THEN a validation error MUST be shown
- AND no row is inserted

#### Scenario: Empty content rejected

- GIVEN the user is on the new entry form
- WHEN the user fills title but leaves content empty
- THEN a validation error MUST be shown

### Requirement: Mood Selection

The system MUST present the 6 allowed moods (happy, sad, neutral, stressed, anxious, calm) as selectable options. Exactly one mood MUST be selected before saving.

#### Scenario: Mood visually indicated

- GIVEN the user is creating an entry
- WHEN the user selects "calm"
- THEN the "calm" option MUST be visually highlighted
- AND all other options MUST be deselected

### Requirement: Date-Filtered Entry List

The system MUST display diary entries filterable by date. The default view SHOULD show entries for the current month in reverse chronological order.

#### Scenario: Filter by specific date

- GIVEN 5 entries exist across 3 different dates
- WHEN the user selects a specific date with 2 entries
- THEN only those 2 entries MUST be shown

#### Scenario: No entries for date

- GIVEN no entries exist for 2026-01-15
- WHEN the user filters to that date
- THEN an empty-state message MUST be displayed (e.g., "No entries for this day")

### Requirement: Entry Detail View

The system MUST allow tapping an entry to view its full content, title, mood, and date.

#### Scenario: View entry details

- GIVEN a diary entry exists with title "Rainy day"
- WHEN the user taps on "Rainy day" in the list
- THEN the full content, mood icon, and date MUST be displayed

### Requirement: Section Header with TabBar

The diary screen MUST render a SectionHeader widget with a teal gradient background, the title 'Bitácora de Viaje', and the screen's TabBar integrated into its bottom widget slot.

#### Scenario: Render diary header with TabBar
- GIVEN the user is on the diary screen
- WHEN the screen loads
- THEN a SectionHeader MUST render with a teal linear gradient [0xFF102E2E, 0xFF2A6767]
- AND the header title MUST be 'Bitácora de Viaje'
- AND the TabBar MUST be integrated as the bottom widget of the SectionHeader
- AND the left glassmorphic button MUST render with an opacity of 0.12

