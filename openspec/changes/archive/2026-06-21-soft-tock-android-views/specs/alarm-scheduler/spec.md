# Alarm Scheduler Specification

## Purpose

Define the alarm scheduling system that allows users to set repetitive alarms that fire reliably even when the app is in the background or the device is idle.

## Requirements

### Requirement: Alarm Creation

The system MUST allow creating an alarm with: a target time, repeat interval (daily, weekdays, weekends, custom days), and an alarm sound. The alarm MUST use the `alarm` Flutter plugin for background execution.

#### Scenario: Create daily alarm

- GIVEN the user navigates to alarm settings
- WHEN the user sets an alarm for 07:00 with repeat "daily"
- THEN the alarm MUST be scheduled through the alarm plugin
- AND it MUST fire at 07:00 every day

#### Scenario: Create weekday-only alarm

- GIVEN the user sets an alarm for 06:30 with repeat "weekdays"
- WHEN Saturday arrives
- THEN the alarm MUST NOT fire
- AND on Monday it MUST fire at 06:30

### Requirement: Background Alarm Execution

The system MUST fire alarms even when the app is not in the foreground. The Android manifest MUST declare required permissions (SCHEDULE_EXACT_ALARM, RECEIVE_BOOT_COMPLETED, WAKE_LOCK).

#### Scenario: Alarm fires in background

- GIVEN an alarm is set for 08:00 and the app is backgrounded
- WHEN 08:00 arrives
- THEN the alarm sound MUST play
- AND a notification MUST be displayed

#### Scenario: Alarm survives device reboot

- GIVEN an alarm is scheduled
- WHEN the device reboots
- THEN the alarm MUST be re-registered on boot via RECEIVE_BOOT_COMPLETED

### Requirement: Alarm Cancellation

The system MUST allow the user to cancel or disable any active alarm.

#### Scenario: Cancel alarm

- GIVEN an active daily alarm at 07:00
- WHEN the user taps "Cancel" on that alarm
- THEN the alarm MUST be unscheduled
- AND it MUST NOT fire the next day

### Requirement: Alarm List Display

The system MUST display all configured alarms with their time, repeat pattern, and enabled/disabled status.

#### Scenario: List alarms

- GIVEN 2 alarms exist: 07:00 daily and 22:00 weekdays
- WHEN the alarm list screen loads
- THEN both alarms MUST be displayed with time and repeat labels

#### Scenario: Toggle alarm on/off

- GIVEN an enabled alarm at 07:00
- WHEN the user toggles it off
- THEN the alarm MUST be unscheduled but remain in the list as disabled
- AND toggling it back on MUST re-schedule it

### Requirement: Permission Handling

The system MUST request exact alarm permission on Android 12+ (API 31+). If denied, the system SHOULD show an explanatory message and gracefully degrade.

#### Scenario: Permission granted

- GIVEN the app runs on Android 12+
- WHEN exact alarm permission is granted
- THEN alarms MUST be scheduled normally

#### Scenario: Permission denied

- GIVEN the user denies exact alarm permission
- WHEN the user attempts to create an alarm
- THEN an informational message MUST explain why the permission is needed
- AND the alarm MUST NOT be scheduled
