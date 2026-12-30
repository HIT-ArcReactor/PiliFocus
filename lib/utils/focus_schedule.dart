/// All dates are local wall-clock dates. A new process starts in the right
/// mode immediately, without requesting another restart.
final class FocusSchedule {
  FocusSchedule(DateTime now) : _session = _sessionAt(now);

  static bool at(DateTime time) {
    final minute = time.hour * 60 + time.minute;
    return minute >= 30 && minute < 21 * 60 + 30;
  }

  static int? _sessionAt(DateTime now) =>
      at(now) ? now.year * 10000 + now.month * 100 + now.day : null;

  int? _session;
  bool _pending = false;

  bool takeRestart(DateTime now, {required bool foreground}) {
    final session = _sessionAt(now);
    if (session != _session) {
      _session = session;
      _pending = session != null;
    }
    if (!foreground || !_pending) return false;
    _pending = false;
    return true;
  }

  static Duration nextTick(DateTime now) => Duration(
    microseconds: Duration.microsecondsPerMinute -
        now.microsecondsSinceEpoch % Duration.microsecondsPerMinute,
  );
}
