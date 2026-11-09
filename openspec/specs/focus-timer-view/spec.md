# Focus Timer View Specification

## Purpose

Define the Pomodoro-style focus timer that alternates study and rest phases, records sessions to the database, and provides session history.

## Requirements

### Requirement: Timer Configuration

The system MUST allow the user to set study duration and rest duration in minutes before starting. Default values SHOULD be 25 min study / 5 min rest.

#### Scenario: Custom durations

- GIVEN the user is on the focus screen with no active session
- WHEN the user sets study = 45 min, rest = 10 min and taps Start
- THEN the countdown MUST begin at 45:00

#### Scenario: Default durations

- GIVEN the user opens the focus screen
- WHEN the user taps Start without changing defaults
- THEN the countdown MUST begin at 25:00

### Requirement: Timer Lifecycle

The system MUST count down the study phase, then automatically switch to the rest phase. The user MAY pause or cancel the session at any time. Cancelling MUST persist the session as incomplete.

#### Scenario: Full session completion

- GIVEN a study timer of 1 min and rest timer of 1 min (for testability)
- WHEN both phases elapse
- THEN a `FocusSessions` row is inserted with `wasCompleted = true`
- AND `actualDurationSecs` equals `plannedDurationSecs`

#### Scenario: User cancels mid-study

- GIVEN the study timer is running at 15:32 remaining (of 25:00)
- WHEN the user taps Cancel
- THEN a `FocusSessions` row is inserted with `wasCompleted = false`
- AND `actualDurationSecs` reflects elapsed time

#### Scenario: Pause and resume

- GIVEN the study timer is running
- WHEN the user taps Pause, waits, then taps Resume
- THEN the countdown MUST continue from where it paused

### Requirement: Session History

The system MUST display a list of past focus sessions showing date, planned vs. actual duration, and completion status.

#### Scenario: History populated

- GIVEN 3 focus sessions exist in the database
- WHEN the user views session history
- THEN all 3 sessions MUST be listed in reverse chronological order
- AND each entry shows duration and a completed/incomplete indicator

### Requirement: Avatar Placeholder

The system SHOULD display a static avatar placeholder area during active sessions. This area MAY be replaced with animated pixel art in a future release.

#### Scenario: Placeholder visible

- GIVEN a session is active
- WHEN the timer screen is displayed
- THEN a placeholder widget MUST be rendered in the avatar area

### Requirement: Section Header

The focus timer screen MUST render a SectionHeader widget with a pink gradient background and the title 'Focus Timer'.

#### Scenario: Render focus header
- GIVEN the user is on the focus timer screen
- WHEN the screen loads
- THEN a SectionHeader MUST render with a pink linear gradient [0xFF3B151E, 0xFF9C3F59]
- AND the header title MUST be 'Focus Timer'
- AND the left glassmorphic button MUST render with an opacity of 0.12

