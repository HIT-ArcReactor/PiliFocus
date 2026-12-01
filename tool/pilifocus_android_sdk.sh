#!/usr/bin/env bash
set -euo pipefail

sdk_root="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$RUNNER_TEMP/android-sdk}}"
tools_dir="$sdk_root/cmdline-tools/pilifocus"
if [[ ! -x "$tools_dir/bin/sdkmanager" ]]; then
  case "$(uname -s):$(uname -m)" in
    Darwin:arm64)
      archive=commandlinetools-mac_arm64-15859902_latest.zip
      digest=835b62a26162b229b441d1f6d4680383815a270809eb33522c0d480fa5002c4e
      ;;
    Linux:x86_64)
      archive=commandlinetools-linux-15859902_latest.zip
      digest=4e4c464f145a7512b57d088ac6c278c03c9eea610886b35a5e0804e74eedf583
      ;;
    *)
      echo "::error::Unsupported Android SDK runner: $(uname -sm)" >&2
      exit 1
      ;;
  esac
  unpacked=$(mktemp -d)
  trap 'rm -rf "$unpacked"' EXIT
  curl --fail --silent --show-error --location --retry 3 \
    "https://dl.google.com/android/repository/$archive" --output "$unpacked/$archive"
  printf '%s  %s\n' "$digest" "$unpacked/$archive" | shasum -a 256 -c
  unzip -q "$unpacked/$archive" -d "$unpacked"
  mkdir -p "$sdk_root/cmdline-tools"
  mv "$unpacked/cmdline-tools" "$tools_dir"
fi

printf 'ANDROID_HOME=%s\nANDROID_SDK_ROOT=%s\n' "$sdk_root" "$sdk_root" >> "$GITHUB_ENV"
printf '%s\n' "$tools_dir/bin" >> "$GITHUB_PATH"
"$tools_dir/bin/sdkmanager" --sdk_root="$sdk_root" --install "$@" < <(yes)
