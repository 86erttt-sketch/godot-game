#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version="$(cat .godot-version)"
[[ "$version" =~ ^4\.[0-9]+(\.[0-9]+)?-stable$ ]] || { echo "Invalid Godot pin"; exit 1; }
base="https://github.com/godotengine/godot-builds/releases/download/$version"
archive="Godot_v${version}_linux.x86_64.zip"
dir="${RUNNER_TEMP:?}/gudk-godot"
mkdir -p "$dir"
curl --fail --show-error --location --retry 3 "$base/$archive" -o "$dir/$archive"
unzip -q -o "$dir/$archive" -d "$dir"
install -m 755 "$dir/Godot_v${version}_linux.x86_64" "$dir/godot"
echo "$dir" >> "${GITHUB_PATH:?}"
if [[ "${1:-}" == templates ]]; then
  archive="Godot_v${version}_export_templates.tpz"
  curl --fail --show-error --location --retry 3 "$base/$archive" -o "$dir/$archive"
  unzip -q -o "$dir/$archive" -d "$dir/export"
  template_dir="$HOME/.local/share/godot/export_templates/${version/-stable/.stable}"
  mkdir -p "$template_dir"
  cp -a "$dir/export/templates/." "$template_dir/"
  test -f "$template_dir/android_debug.apk"
fi
