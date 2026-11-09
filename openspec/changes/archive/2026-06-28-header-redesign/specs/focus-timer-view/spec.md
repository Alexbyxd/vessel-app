# Delta for focus-timer-view

## ADDED Requirements

### Requirement: Section Header

The focus timer screen MUST render a SectionHeader widget with a pink gradient background and the title 'Focus Timer'.

#### Scenario: Render focus header
- GIVEN the user is on the focus timer screen
- WHEN the screen loads
- THEN a SectionHeader MUST render with a pink linear gradient [0xFF3B151E, 0xFF9C3F59]
- AND the header title MUST be 'Focus Timer'
- AND the left glassmorphic button MUST render with an opacity of 0.12
