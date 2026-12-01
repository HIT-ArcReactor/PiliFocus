import 'dart:io' show Platform;

enum FocusSchedule {
  inactive,
  home,
  homeAndDynamics;

  bool get hidesHome => this == home || this == homeAndDynamics;
  bool get hidesDynamics => this == homeAndDynamics;
  bool get hidesVideoSearch => hidesDynamics;
  bool get isActive => this != inactive;

  static const _transitions = <(int, FocusSchedule)>[
    (30, home),
    (8 * 60, homeAndDynamics),
    (11 * 60, home),
    (13 * 60, homeAndDynamics),
    (21 * 60 + 30, inactive),
  ];

  static FocusSchedule get current =>
      Platform.isAndroid ? at(DateTime.now()) : inactive;

  static FocusSchedule at(DateTime time) {
    final minuteOfDay = time.hour * 60 + time.minute;
    for (final (minute, restrictions) in _transitions.reversed) {
      if (minute <= minuteOfDay) return restrictions;
    }
    return _transitions.last.$2;
  }

  static DateTime nextTransition(DateTime time) {
    for (final (minute, _) in _transitions) {
      final boundary = DateTime(
        time.year,
        time.month,
        time.day,
        minute ~/ 60,
        minute % 60,
      );
      if (boundary.isAfter(time)) return boundary;
    }

    final firstMinute = _transitions.first.$1;
    return DateTime(
      time.year,
      time.month,
      time.day + 1,
      firstMinute ~/ 60,
      firstMinute % 60,
    );
  }
}
