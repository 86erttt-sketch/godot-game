#!/usr/bin/env bash
set -euo pipefail
: "${PREFIX:?Run from Termux}"
root="$(cd "$(dirname "$0")/.." && pwd -P)"
git -C "$root" rev-parse --show-toplevel >/dev/null || { echo "Initialize separate Git repo first"; exit 1; }
[[ "$(git -C "$root" rev-parse --show-toplevel)" == "$root" ]] || { echo "Kit must be repo root"; exit 1; }
[[ "$root" != "$HOME/drift" && "$root" != "$HOME/drift/"* ]] || { echo "Refusing old drift project"; exit 1; }
config="$HOME/.config/gudk"
mkdir -p "$config"
if [[ -e "$config/project" && "$(cat "$config/project")" != "$root" ]]; then
  echo "Existing GUDK project differs; inspect $config/project first"; exit 1
fi
for name in gup gpush gbuild ginstall glogs gstatus grollback; do
  path="$PREFIX/bin/$name"
  if [[ -e "$path" ]] && ! grep -q '^# GUDK v1 wrapper$' "$path"; then
    echo "Refusing to overwrite $path"; exit 1
  fi
done
printf '%s\n' "$root" > "$config/project"
for name in gup gpush gbuild ginstall glogs gstatus grollback; do
  cat > "$PREFIX/bin/$name" <<'WRAPPER'
#!/usr/bin/env bash
# GUDK v1 wrapper
set -euo pipefail
root="$(cat "$HOME/.config/gudk/project")"
exec bash "$root/tools/gudk.sh" "$(basename "$0")" "$@"
WRAPPER
  chmod 755 "$PREFIX/bin/$name"
done
echo "Installed GUDK commands for $root; old up untouched."
