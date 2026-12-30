#!/usr/bin/env bash
# Run from a clean checkout. No push, dependency installation or build here.
set -euo pipefail
export LC_ALL=C
[[ "$GITHUB_SHA" =~ ^[0-9a-f]{40}$ && "$TARGET" =~ ^[0-9a-f]{40}$ ]]
[[ "$STAMP" =~ ^[0-9]{10}$ ]]
test "$(git rev-parse HEAD)" = "$GITHUB_SHA"
test -z "$(git status --porcelain)"
base=$(cat .github/focus-base)
[[ "$base" =~ ^[0-9a-f]{40}$ ]]
git merge-base --is-ancestor "$base" HEAD
if ! git cat-file -e "$TARGET^{commit}" 2>/dev/null; then
  git fetch --no-tags https://github.com/sodaa-l/PiliPlus.git "$TARGET"
fi
if ! git merge-base --is-ancestor "$base" "$TARGET"; then
  echo "Refusing a rollback or rewritten upstream history. Review the release manually." >&2
  exit 1
fi

if [[ "$base" != "$TARGET" ]]; then
  export GIT_AUTHOR_NAME='github-actions[bot]' GIT_COMMITTER_NAME='github-actions[bot]'
  export GIT_AUTHOR_EMAIL='41898282+github-actions[bot]@users.noreply.github.com'
  export GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
  export GIT_AUTHOR_DATE="@$STAMP +0000" GIT_COMMITTER_DATE="@$STAMP +0000"
  # Use Git ancestry for subsequent updates. Only fork-owned files win automatically.
  git merge --no-ff --no-commit "$TARGET" || {
    test "$(git rev-parse --verify MERGE_HEAD)" = "$TARGET"
    test -n "$(git ls-files -u)"
  }
  git restore --source="$GITHUB_SHA" --staged --worktree -- .github README.md
  if [[ -n "$(git ls-files -u)" ]]; then
    echo "Unresolved upstream changes. No push or release." >&2
    git diff --name-only --diff-filter=U >&2
    exit 1
  fi
  git diff --cached --quiet "$GITHUB_SHA" -- .github README.md
  printf '%s\n' "$TARGET" > .github/focus-base
  git add .github/focus-base
  # A second clean runner must independently compute this exact commit.
  candidate=$(git commit-tree "$(git write-tree)" -p "$GITHUB_SHA" -p "$TARGET" \
    -m "Merge PiliPlus release $TARGET into PiliFocus")
  git merge --quit
  git checkout --detach "$candidate"
fi

# Inspect tracked content only, without running any code from the release.
require() { git grep -Fq -e "$2" HEAD -- "$1" || { echo "Missing customization in $1" >&2; exit 1; }; }
require lib/main.dart 'FocusPolicy.start()'
require lib/utils/focus_schedule.dart 'minute >= 30 && minute < 21 * 60 + 30'
require lib/utils/focus_policy.dart '_schedule.takeRestart('
require lib/utils/focus_policy.dart "invokeMethod<bool>('restart')"
require android/app/src/main/AndroidManifest.xml 'android:name=".FocusRestartActivity"'
for key in showHotRcmd showRelatedVideo navBarSort tabBarSort; do
  require lib/utils/storage.dart "remove(SettingBoxKey.$key)"
done
if git grep -E '显示热门推荐|showHotRcmd|_buildEntranceItem' HEAD -- \
  lib/pages/setting/models/extra_settings.dart lib/pages/hot/view.dart lib/utils/storage_pref.dart; then
  echo 'Hot recommendations were reintroduced.' >&2
  exit 1
fi
awk '/FocusPolicy.start\(\)/ {started=1} /if \(Pref.enableLog\)/ {exit !started}' lib/main.dart
require lib/utils/focus_policy.dart 'allowSearch = false.obs'
require lib/utils/focus_policy.dart '!active.value || allowSearch.value'
require lib/pages/main/view.dart 'if (FocusPolicy.active.value)'
require lib/pages/main/view.dart 'NavigationBarType.mine.page'
require lib/pages/main/controller.dart 'navigationBars = NavigationBarType.values;'
require lib/pages/home/controller.dart 'tabs = const [HomeTabType.hot];'
require lib/pages/mine/view.dart 'FocusPolicy.canSearch'
require lib/pages/setting/models/style_settings.dart 'FocusPolicy.allowSearch.toggle()'
require lib/router/app_pages.dart 'FocusPolicy.canSearch'
require lib/plugin/pl_player/controller.dart 'showRelatedVideo => !FocusPolicy.active.value'
require lib/pages/video/view.dart 'videoDetailController.showRelatedVideo'
require lib/common/constants.dart 'https://github.com/HIT-ArcReactor/PiliFocus'
require lib/http/api.dart 'https://api.github.com/repos/HIT-ArcReactor/PiliFocus/releases'
require lib/utils/update.dart 'newest > BuildConfig.versionCode'
require android/app/build.gradle.kts 'applicationId = "com.hitarcreactor.pilifocus"'
if git grep -E 'Navbar编辑|首页标签页|SettingBoxKey\.(navBarSort|tabBarSort)|Pref.showRelatedVideo' HEAD -- \
  lib/pages/setting/models/style_settings.dart lib/pages/main/controller.dart \
  lib/pages/home/controller.dart lib/plugin/pl_player/controller.dart; then
  echo 'A conflicting preference was reintroduced.' >&2
  exit 1
fi
git merge-base --is-ancestor "$TARGET" HEAD
test "$(git show HEAD:.github/focus-base)" = "$TARGET"
test -z "$(git status --porcelain)"
echo "candidate=$(git rev-parse HEAD)" >> "$GITHUB_OUTPUT"
