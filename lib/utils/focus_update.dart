final class FocusRelease {
  FocusRelease._(this.data, this.build, this.downloadUrl);

  static const repositoryUrl = 'https://github.com/HIT-ArcReactor/PiliFocus';
  static const apiUrl = 'https://api.github.com/repos/HIT-ArcReactor/PiliFocus/releases';
  static final _tagPattern = RegExp(r'^pilifocus-[0-9a-f]{12}-[0-9a-f]{12}$');
  static final _assetPattern = RegExp(r'^PiliFocus-([1-9]\d*)-arm64-v8a\.apk$');

  final Map<String, dynamic> data;
  final int build;
  final String downloadUrl;

  String get releaseUrl => '$repositoryUrl/releases/tag/${data['tag_name']}';

  static FocusRelease? newest(Object? response) {
    if (response is! List) throw const FormatException('Invalid releases response');
    FocusRelease? newest;
    for (final release in response) {
      if (release is! Map<String, dynamic> ||
          release['draft'] != false || release['prerelease'] != false) {
        continue;
      }
      final tag = release['tag_name'];
      final assets = release['assets'];
      if (tag is! String || !_tagPattern.hasMatch(tag) || assets is! List) continue;
      for (final asset in assets) {
        if (asset is! Map || asset['state'] != 'uploaded') continue;
        final name = asset['name'];
        if (name is! String) continue;
        final match = _assetPattern.firstMatch(name);
        final build = int.tryParse(match?.group(1) ?? '');
        final url = '$repositoryUrl/releases/download/$tag/$name';
        if (build == null || asset['browser_download_url'] != url) continue;
        if (newest == null || build > newest.build) {
          newest = FocusRelease._(release, build, url);
        }
      }
    }
    return newest;
  }
}
