import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

/// Outcome of [ensureCalendarAlarmPermissions].
enum AlarmPermissionOutcome {
  /// All needed permissions granted (or not applicable on this platform).
  granted,

  /// The caller should still save the activity, but must warn the user that
  /// the alarm may not sound until permissions are granted in Settings.
  deniedButSaved,
}

/// Best-effort runtime permission check for calendar alarms.
///
/// - Android 13+: `POST_NOTIFICATIONS` (`Permission.notification`).
/// - Android 12+: exact-alarm scheduling (`Permission.scheduleExactAlarm`,
///   declared in the manifest as `SCHEDULE_EXACT_ALARM`).
/// - iOS: notification permission.
///
/// Never throws: any platform error degrades to [AlarmPermissionOutcome.granted]
/// so a missing plugin never blocks saving user data.
Future<AlarmPermissionOutcome> ensureCalendarAlarmPermissions() async {
  try {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return AlarmPermissionOutcome.granted;
    }

    var notification = await Permission.notification.status;
    if (notification.isDenied) {
      notification = await Permission.notification.request();
    }
    if (notification.isPermanentlyDenied ||
        notification.isRestricted ||
        (!notification.isGranted && !notification.isLimited)) {
      return AlarmPermissionOutcome.deniedButSaved;
    }

    if (Platform.isAndroid) {
      var exactAlarm = await Permission.scheduleExactAlarm.status;
      if (exactAlarm.isDenied) {
        exactAlarm = await Permission.scheduleExactAlarm.request();
      }
      if (!exactAlarm.isGranted) {
        return AlarmPermissionOutcome.deniedButSaved;
      }
    }

    return AlarmPermissionOutcome.granted;
  } catch (_) {
    return AlarmPermissionOutcome.granted;
  }
}
