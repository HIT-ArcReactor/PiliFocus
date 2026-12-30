import 'dart:async';
import 'dart:io' show Platform;

import 'package:PiliPlus/utils/focus_schedule.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

abstract final class FocusPolicy {
  static bool at(DateTime time) => FocusSchedule.at(time);
  static final active = at(DateTime.now()).obs;
  static final allowSearch = false.obs;
  static bool get canSearch => !active.value || allowSearch.value;

  static const _channel = MethodChannel('com.hitarcreactor.pilifocus/focus');
  static Timer? _timer;
  static AppLifecycleListener? _listener;
  static late final FocusSchedule _schedule;
  static bool _restarting = false;
  static bool _retryOnResume = false;

  static bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  static void start() {
    if (_listener != null) return;
    _schedule = FocusSchedule(DateTime.now());
    _listener = AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  static void _refresh() {
    _timer?.cancel();
    final now = DateTime.now();
    _timer = Timer(FocusSchedule.nextTick(now), _refresh);
    final focus = at(now);
    if (focus && !active.value) allowSearch.value = false;
    active.value = focus;
    if (!focus) _retryOnResume = false;
    final entering = _schedule.takeRestart(now, foreground: _foreground);
    if (!_restarting && (entering || (_retryOnResume && _foreground))) {
      allowSearch.value = false;
      if (Platform.isAndroid) unawaited(_restart());
    }
  }

  static Future<void> _restart() async {
    _restarting = true;
    _retryOnResume = false;
    try {
      await GStorage.flushForRestart().timeout(const Duration(seconds: 2));
    } catch (error) {
      debugPrint('Focus flush: $error');
    }
    try {
      if (!_foreground || !at(DateTime.now())) {
        _retryOnResume = true;
        return;
      }
      final started = await _channel.invokeMethod<bool>('restart');
      _retryOnResume = started != true;
    } catch (error) {
      // The reactive focus layout remains in force even without a native host.
      debugPrint('Focus restart: $error');
    } finally {
      _restarting = false;
    }
  }
}
