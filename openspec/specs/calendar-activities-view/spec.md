# Calendar Activities View Specification

## Purpose

Define the calendar screen that visualizes daily activities on an interactive calendar and allows creating, editing, and deleting activities.

## Requirements

### Requirement: Calendar Display

The system MUST render a monthly calendar view. Days with activities MUST be visually marked (e.g., colored dot). Tapping a day MUST show that day's activity list below the calendar.

#### Scenario: Month view with activity markers

- GIVEN activities exist on June 5, June 12, and June 20
- WHEN the calendar screen loads for June
- THEN those 3 dates MUST have visual markers
- AND all other dates MUST NOT have markers

#### Scenario: Tap day shows activities

- GIVEN June 12 has 2 activities: "Math exam" and "Gym"
- WHEN the user taps June 12
- THEN both activities MUST be listed below the calendar

#### Scenario: Tap day with no activities

- GIVEN June 8 has no activities
- WHEN the user taps June 8
- THEN an empty-state message MUST be shown (e.g., "No activities")

### Requirement: Create Activity

The system MUST allow creating an activity with: title (non-empty), activity time, and optional description, location, color, and icon.

#### Scenario: Create activity successfully

- GIVEN the user taps "Add Activity" on June 15
- WHEN the user enters title "Study group", time 14:00, description "Library session"
- THEN an `Activities` row is inserted
- AND June 15 shows a marker on the calendar

#### Scenario: Empty title rejected

- GIVEN the user is on the create activity form
- WHEN the user leaves title empty and taps Save
- THEN a validation error MUST be shown

### Requirement: Edit Activity

The system MUST allow editing an existing activity's fields. Changes MUST be persisted immediately.

#### Scenario: Edit activity title

- GIVEN an activity "Study group" exists on June 15
- WHEN the user edits the title to "Study session" and saves
- THEN the activity list MUST show "Study session"

### Requirement: Delete Activity

The system MUST allow deleting an activity with a confirmation prompt.

#### Scenario: Delete with confirmation

- GIVEN an activity "Gym" exists on June 12
- WHEN the user taps delete and confirms
- THEN the activity MUST be removed from the database
- AND June 12's marker MUST update accordingly

#### Scenario: Delete cancelled

- GIVEN an activity exists
- WHEN the user taps delete but cancels the confirmation
- THEN the activity MUST remain unchanged

### Requirement: Section Header

The calendar screen MUST render a SectionHeader widget with a pink gradient background and the title 'Calendario de Actividades'.

#### Scenario: Render calendar header
- GIVEN the user is on the calendar screen
- WHEN the screen loads
- THEN a SectionHeader MUST render with a pink linear gradient [0xFF3B151E, 0xFF9C3F59]
- AND the header title MUST be 'Calendario de Actividades'
- AND the left glassmorphic button MUST render with an opacity of 0.12

