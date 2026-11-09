# Delta for calendar-activities-view

## ADDED Requirements

### Requirement: Section Header

The calendar screen MUST render a SectionHeader widget with a pink gradient background and the title 'Calendario de Actividades'.

#### Scenario: Render calendar header
- GIVEN the user is on the calendar screen
- WHEN the screen loads
- THEN a SectionHeader MUST render with a pink linear gradient [0xFF3B151E, 0xFF9C3F59]
- AND the header title MUST be 'Calendario de Actividades'
- AND the left glassmorphic button MUST render with an opacity of 0.12
