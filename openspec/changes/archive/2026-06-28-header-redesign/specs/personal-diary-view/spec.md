# Delta for personal-diary-view

## ADDED Requirements

### Requirement: Section Header with TabBar

The diary screen MUST render a SectionHeader widget with a teal gradient background, the title 'Bitácora de Viaje', and the screen's TabBar integrated into its bottom widget slot.

#### Scenario: Render diary header with TabBar
- GIVEN the user is on the diary screen
- WHEN the screen loads
- THEN a SectionHeader MUST render with a teal linear gradient [0xFF102E2E, 0xFF2A6767]
- AND the header title MUST be 'Bitácora de Viaje'
- AND the TabBar MUST be integrated as the bottom widget of the SectionHeader
- AND the left glassmorphic button MUST render with an opacity of 0.12
