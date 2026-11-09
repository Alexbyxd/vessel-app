# Dashboard View Specification

## Purpose

Define the main landing screen that surfaces the user's "Paz Mental" wellness status and aggregates today's key metrics across finance, focus, diary, and calendar features.

## Requirements

### Requirement: Paz Mental Status Gauge

The system MUST display a visual gauge reflecting the user's overall "Paz Mental" score (0–100). The score SHOULD be derived from: budget adherence (30%), focus session completion rate (30%), diary consistency (20%), and activity completion (20%).

#### Scenario: Balanced day shows high score

- GIVEN the user has stayed within monthly budget, completed 2/2 focus sessions, written a diary entry today, and has no overdue activities
- WHEN the dashboard loads
- THEN the Paz Mental gauge MUST display a score ≥ 80

#### Scenario: No data shows neutral score

- GIVEN the user just completed onboarding with no transactions, sessions, diary entries, or activities
- WHEN the dashboard loads
- THEN the Paz Mental gauge MUST display a score of 50 (neutral baseline)

### Requirement: Today's Summary Cards

The system MUST display summary cards showing: today's total spending, active focus session count, mood from latest diary entry (if any), and number of today's calendar activities.

#### Scenario: Summary populated with data

- GIVEN the user has 3 transactions totaling $45 today, 1 completed focus session, a diary entry with mood "happy", and 2 activities scheduled
- WHEN the dashboard loads
- THEN the spending card shows "$45.00"
- AND the focus card shows "1 session"
- AND the mood card shows "happy"
- AND the activities card shows "2 activities"

#### Scenario: Summary with no diary entry

- GIVEN no diary entries exist for today
- WHEN the dashboard loads
- THEN the mood card MUST show a placeholder (e.g., "No entry yet")

### Requirement: Bottom Navigation Integration

The system MUST render a Salomon bottom navigation bar with tabs: Home (active), Finance, Focus, Diary, Calendar. Tapping a tab MUST navigate to the corresponding screen.

#### Scenario: Tab navigation

- GIVEN the user is on the dashboard
- WHEN the user taps the "Finance" tab
- THEN the Finance Tracker screen MUST be displayed
- AND the "Finance" tab MUST be visually active

#### Scenario: Home tab returns to dashboard

- GIVEN the user is on any non-Home tab
- WHEN the user taps "Home"
- THEN the dashboard MUST be displayed
