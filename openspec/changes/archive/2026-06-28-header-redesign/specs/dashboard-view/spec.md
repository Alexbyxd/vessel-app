# Delta for dashboard-view

## ADDED Requirements

### Requirement: Section Header

The dashboard screen MUST render a SectionHeader widget with a pink gradient background, the title 'Paz Mental', and a left glassmorphic circular action button.

#### Scenario: Render dashboard header
- GIVEN the user is on the dashboard screen
- WHEN the screen loads
- THEN a SectionHeader MUST render with a pink linear gradient [0xFF3B151E, 0xFF9C3F59]
- AND the header title MUST be 'Paz Mental'
- AND the left glassmorphic button MUST render with an opacity of 0.12

## MODIFIED Requirements

### Requirement: Bottom Navigation Integration

The system MUST render a Salomon bottom navigation bar with tabs: Home, Finance, Focus, Diary, Calendar. Tapping a tab MUST navigate to the corresponding screen, and the active tab's background color MUST match the active section's theme (Pink for Home, Focus, and Calendar; Teal for Finance and Diary).
(Previously: Bottom Navigation Integration required a Salomon bottom navigation bar but did not specify section-matching active tab background colors.)

#### Scenario: Tab navigation

- GIVEN the user is on the dashboard
- WHEN the user taps the "Finance" tab
- THEN the Finance Tracker screen MUST be displayed
- AND the "Finance" tab MUST be visually active

#### Scenario: Home tab returns to dashboard

- GIVEN the user is on any non-Home tab
- WHEN the user taps "Home"
- THEN the dashboard MUST be displayed

#### Scenario: Active tab background matches Pink theme

- GIVEN the active tab is Home (0), Focus (2), or Calendar (4)
- WHEN the bottom bar renders
- THEN the active tab background decoration color MUST match Pink (0xFF9C3F59)

#### Scenario: Active tab background matches Teal theme

- GIVEN the active tab is Finance (1) or Diary (3)
- WHEN the bottom bar renders
- THEN the active tab background decoration color MUST match Teal (0xFF2A6767)
