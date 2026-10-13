#!/bin/sh
# Run the actual picker functions with a private named capability; no native UI.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
work=$(mktemp -d "${TMPDIR:-/tmp}/picker-results.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir -p "$work/theurgy/spells"
cat > "$work/theurgy/spells/macos-ui" <<'STUB'
#!/bin/sh
case "$MOCK_MODE" in
 success) printf '%s\n' '/fixture path;literal';;
 cancel) exit 0;;
 failure) printf 'permission denied\n' >&2; exit 77;;
esac
STUB
chmod +x "$work/theurgy/spells/macos-ui"
export THEURGY_HOME="$work/theurgy" MOCK_MODE=success
uname() { printf 'Darwin\n'; }
os_id() { printf 'darwin\n'; }
expand_user_path() { printf '%s\n' "$1"; }
backend="$root/apps/forge/scripts/forge-backend.sh"
for name in pick_directory_under_workspace; do
  awk -v name="$name" '$0 == name "() {" {copy=1} copy {print} copy && /^}$/ {exit}' "$backend" > "$work/function"
  [ -s "$work/function" ]
  . "$work/function"
  for mode in success cancel failure; do
    MOCK_MODE=$mode
    code=0
    # A conditional caller deliberately disables errexit: explicit results matter.
    if "$name" '/fixture start' prompt > "$work/out" 2> "$work/error"; then :; else code=$?; fi
    if [ "$mode" = failure ]; then
      [ "$code" = 77 ] || { printf '%s masked failure (%s)\n' "$name" "$code" >&2; exit 1; }
      if grep -E '^status=(ok|cancel)$|^path=' "$work/out" >/dev/null; then exit 1; fi
    else
      [ "$code" = 0 ]
      if [ "$mode" = success ]; then
        grep -F '/fixture path;literal' "$work/out" >/dev/null
      else
        [ ! -s "$work/out" ]
      fi
    fi
  done
  printf 'PASS %s success/cancel/failure under conditional caller\n' "$name"
done
