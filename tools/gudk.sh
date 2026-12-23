#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd -P)"
cd "$root"
[[ -f .godot-version && -f project.godot && -f AGENTS.md ]] || { echo "Not GUDK project"; exit 1; }
[[ "$root" != "$HOME/drift" && "$root" != "$HOME/drift/"* ]] || { echo "Refusing drift"; exit 1; }
[[ "$(git rev-parse --show-toplevel)" == "$root" ]] || { echo "Unexpected Git root"; exit 1; }
clean() {
  [[ -z "$(git status --porcelain)" ]] || { echo "Working tree dirty: commit or preserve changes first."; exit 1; }
}
run_id() {
  [[ "${1:-}" =~ ^[0-9]+$ ]] || { echo "Specify numeric Actions run ID (gstatus)" >&2; exit 2; }
}
case "${1:-}" in
  gup) clean; git pull --ff-only ;;
  gpush) clean; git push ;;
  gbuild) clean; branch="$(git symbolic-ref --short HEAD)"; git fetch origin "$branch"
    [[ "$(git rev-parse HEAD)" == "$(git rev-parse FETCH_HEAD)" ]] || { echo "Push/pull first"; exit 1; }
    gh workflow run android.yml --ref "$branch"; echo "Use gstatus to find run ID." ;;
  gstatus) git status -sb; gh run list --workflow android.yml --limit 10 ;;
  glogs) run_id "${2:-}"; gh run view "$2" --log ;;
  ginstall)
    run_id "${2:-}"
    [[ "$(gh run view "$2" --json conclusion --jq .conclusion)" == success ]] || { echo "Run is not successful"; exit 1; }
    dir="$(mktemp -d)"
    trap 'rm -rf "$dir"' EXIT
    gh run download "$2" --name gudk-debug-apk --dir "$dir"
    (cd "$dir" && sha256sum -c SHA256SUMS)
    echo "Commit: $(cat "$dir/commit.txt")"
    download="$HOME/storage/downloads"
    [[ -d "$download" ]] || { echo "Run termux-setup-storage and grant permissions"; exit 1; }
    target="$download/gudk-debug-$2.apk"
    if [[ -e "$target" ]]; then
      cmp -s "$dir/game-debug.apk" "$target" || { echo "Target exists with different content"; exit 1; }
    else
      cp "$dir/game-debug.apk" "$target"
    fi
    termux-open --view "$target"
    echo "Android installer opened; confirm manually." ;;
  grollback)
    clean
    [[ "${2:-}" =~ ^[0-9a-fA-F]{7,40}$ ]] || { echo "Usage: grollback COMMIT_SHA"; exit 2; }
    sha="$(git rev-parse --verify "$2^{commit}")"
    git switch -c "gudk-rollback-${sha:0:12}" "$sha"
    echo "Created separate rollback branch; original branch untouched." ;;
  *) echo "gup | gpush | gbuild | gstatus | glogs RUN_ID | ginstall RUN_ID | grollback SHA"; exit 2 ;;
esac
