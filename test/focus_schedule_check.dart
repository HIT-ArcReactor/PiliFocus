import '../lib/utils/focus_schedule.dart';

void main() {
  void check(bool condition, String label) {
    if (!condition) throw StateError(label);
  }

  DateTime time(int hour, int minute, [int day = 1]) =>
      DateTime(2026, 1, day, hour, minute);

  for (var i = 0; i < 1440; i++) {
    final now = time(i ~/ 60, i % 60);
    check(FocusSchedule.at(now) == (i >= 30 && i < 1290), '$now');
  }
  final before = time(0, 30).subtract(const Duration(microseconds: 1));
  check(!FocusSchedule.at(before), 'last instant outside focus');
  check(FocusSchedule.nextTick(before).inMicroseconds == 1, 'timer alignment');
  check(FocusSchedule.nextTick(time(0, 30)).inSeconds == 60, 'no busy loop');

  final open = FocusSchedule(before);
  check(open.takeRestart(time(0, 30), foreground: true), 'foreground entry');
  check(!open.takeRestart(time(0, 30), foreground: true), 'duplicate resume');
  check(!open.takeRestart(time(21, 30), foreground: true), 'quiet exit');
  check(open.takeRestart(time(0, 30, 2), foreground: true), 'next day');

  final background = FocusSchedule(time(23, 30));
  check(!background.takeRestart(time(0, 30, 2), foreground: false), 'hidden');
  check(background.takeRestart(time(9, 0, 2), foreground: true), 'resume');
  final cold = FocusSchedule(time(9, 0));
  check(!cold.takeRestart(time(9, 1), foreground: true), 'no restart loop');
  check(cold.takeRestart(time(9, 1, 2), foreground: true), 'slept a day');
  final missed = FocusSchedule(before);
  check(!missed.takeRestart(time(1, 0), foreground: false), 'defer');
  check(!missed.takeRestart(time(22, 0), foreground: true), 'expired entry');
  print('Focus schedule checks passed');
}
