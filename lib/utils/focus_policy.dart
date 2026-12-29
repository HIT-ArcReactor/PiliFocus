import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Device-local time and process-local consent. Never stored in preferences.
abstract final class FocusPolicy {
  static bool at(DateTime time) => time.hour >= 9 && time.hour < 21;

  static final active = at(DateTime.now()).obs;
  static final allowSearch = false.obs;
  static bool get canSearch => !active.value || allowSearch.value;

  static Timer? _timer;
  static AppLifecycleListener? _listener;

  static void start() {
    _listener ??= AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  static void _refresh() {
    _timer?.cancel();
    final now = DateTime.now();
    active.value = at(now);
    // Re-align to the wall clock after a time zone or system clock change.
    _timer = Timer(
      Duration(microseconds: Duration.microsecondsPerMinute -
          now.microsecondsSinceEpoch % Duration.microsecondsPerMinute),
      _refresh,
    );
  }
}
