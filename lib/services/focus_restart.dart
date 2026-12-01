import 'dart:async';

import 'package:PiliPlus/utils/focus_schedule.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

enum FocusRestartStatus { idle, restarting, failed }

class FocusRestart with WidgetsBindingObserver {
  FocusRestart._();

  static final instance = FocusRestart._();
  static const _channel = MethodChannel('piliplus/focus_restart');

  final status = ValueNotifier(FocusRestartStatus.idle);
  bool openedAfterRestart = false;
  late final FocusSchedule _initialSchedule;
  Timer? _timer;
  bool _preparingRestart = false;
  bool _restartRequested = false;

  Future<void> start() async {
    try {
      openedAfterRestart =
          await _channel.invokeMethod<bool>('consumeFocusRestart') ?? false;
    } on PlatformException catch (error) {
      debugPrint('Could not read focus restart status: $error');
    } on MissingPluginException catch (error) {
      debugPrint('Could not read focus restart status: $error');
    }

    _initialSchedule = FocusSchedule.current;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'clockChanged') check();
    });
    WidgetsBinding.instance.addObserver(this);
    check();
  }

  bool get _isResumed =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    check();
  }

  void check() {
    _timer?.cancel();
    if (!_isResumed || _restartRequested) return;

    final now = DateTime.now();
    if (FocusSchedule.at(now) != _initialSchedule) {
      unawaited(_restart());
      return;
    }

    status.value = FocusRestartStatus.idle;
    _timer = Timer(FocusSchedule.nextTransition(now).difference(now), check);
  }

  Future<void> _restart() async {
    if (_preparingRestart) return;
    _preparingRestart = true;
    status.value = FocusRestartStatus.restarting;
    try {
      await GStorage.flushForRestart();
      if (!_isResumed) return;
      if (FocusSchedule.current == _initialSchedule) {
        check();
        return;
      }

      _restartRequested = true;
      await _channel.invokeMethod<void>('restart');
    } catch (error) {
      _restartRequested = false;
      status.value = FocusRestartStatus.failed;
      debugPrint('Could not restart PiliPlus for focus schedule: $error');
    } finally {
      _preparingRestart = false;
    }
  }
}
