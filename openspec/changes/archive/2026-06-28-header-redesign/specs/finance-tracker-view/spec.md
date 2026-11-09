# Delta for finance-tracker-view

## ADDED Requirements

### Requirement: Section Header

The finance screen MUST render a SectionHeader widget with a teal gradient background and the title 'Gestor de Finanzas'.

#### Scenario: Render finance header
- GIVEN the user is on the finance screen
- WHEN the screen loads
- THEN a SectionHeader MUST render with a teal linear gradient [0xFF102E2E, 0xFF2A6767]
- AND the header title MUST be 'Gestor de Finanzas'
- AND the left glassmorphic button MUST render with an opacity of 0.12
