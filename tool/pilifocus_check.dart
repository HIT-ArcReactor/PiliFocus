import 'dart:io';

import '../lib/utils/focus_schedule.dart';
import '../lib/utils/focus_update.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void main() {
  final date = DateTime(2026, 12, 1);
  const boundaries = [30, 480, 660, 780, 1290, 1470];
  for (var minute = 0; minute < 1440; minute++) {
    final time = date.add(Duration(minutes: minute));
    final state = FocusSchedule.at(time);
    final focus = minute >= 30 && minute < 1290;
    final dynamics =
        (minute >= 480 && minute < 660) ||
        (minute >= 780 && minute < 1290);
    check(state.isActive == focus && state.hidesHome == focus, 'Focus at $time');
    check(state.hidesDynamics == dynamics, 'Dynamics at $time');
    final nextMinute = boundaries.firstWhere((boundary) => boundary > minute);
    check(
      FocusSchedule.nextTransition(time) == date.add(Duration(minutes: nextMinute)),
      'Next transition at $time',
    );
  }

  const tag = 'pilifocus-0123456789ab-cdef01234567';
  Map<String, dynamic> release(
    int number, {
    String owner = FocusRelease.repositoryUrl,
    bool draft = false,
    bool preview = false,
    String state = 'uploaded',
  }) {
    final name = 'PiliFocus-$number-arm64-v8a.apk';
    return {
      'tag_name': tag,
      'draft': draft,
      'prerelease': preview,
      'assets': [
        {
          'name': name,
          'state': state,
          'browser_download_url': '$owner/releases/download/$tag/$name',
        },
      ],
    };
  }

  final newest = FocusRelease.newest([
    release(9999, owner: 'https://github.com/other/PiliFocus'),
    release(9000, draft: true),
    release(8000, preview: true),
    release(7000, state: 'new'),
    release(5552),
    release(5551),
  ]);
  check(
    newest?.build == 5552 &&
        newest?.downloadUrl.endsWith('/PiliFocus-5552-arm64-v8a.apk') == true,
    'Newest valid focus release',
  );
  check(FocusRelease.newest([]) == null, 'Empty release list');

  const requiredHooks = {
    'lib/pages/main/controller.dart': ['_isAllowed', 'FocusSchedule.current'],
    'lib/pages/setting/models/style_settings.dart': ['FocusSchedule.current.isActive'],
    'lib/pages/setting/pages/bar_set.dart': ['if (_isLocked) return;'],
    'lib/pages/setting/widgets/switch_item.dart': ['if (_isFocusLocked) return;'],
    'lib/pages/setting/pages/color_select.dart': ['FocusSchedule.current.hidesHome'],
    'lib/pages/mine/view.dart': ["onPressed: () => Get.toNamed('/search')"],
    'lib/pages/main/view.dart': ["onPressed: () => Get.toNamed('/search')"],
    'lib/router/app_pages.dart': [
      'FocusSchedule.current.hidesHome',
      'FocusSchedule.current.hidesDynamics',
      "GetPage(name: '/search', page: () => const SearchPage())",
      "GetPage(name: '/searchResult', page: () => const SearchResultPage())",
      "GetPage(name: '/searchTrending', page: () => const SearchTrendingPage())",
    ],
    'lib/plugin/pl_player/controller.dart': ['!FocusSchedule.current.isActive'],
    'lib/pages/video/related/controller.dart': ['FocusSchedule.current.isActive'],
    'lib/pages/video/introduction/ugc/controller.dart': ['isClosed || !videoDetailCtr.plPlayerController.showRelatedVideo'],
    'android/app/src/main/AndroidManifest.xml': ['.FocusRestartActivity', ':focus_restart'],
  };
  for (final entry in requiredHooks.entries) {
    final source = File(entry.key).readAsStringSync();
    for (final hook in entry.value) {
      check(source.contains(hook), 'Missing focus hook in ${entry.key}: $hook');
    }
  }
  print('PiliFocus schedule, release selection and integration checks passed.');
}
