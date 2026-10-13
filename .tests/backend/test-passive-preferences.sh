#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
backend=${1:-"$root/apps/chatroom/scripts/chatroom-backend.sh"}
work=$(mktemp -d "${TMPDIR:-/tmp}/passive-prefs.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
export HOME="$work/home" XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state" XDG_CACHE_HOME="$work/cache"
mkdir "$HOME"
/bin/sh "$backend" get-ui-prefs >"$work/result"
[ ! -s "$work/result" ]
[ ! -e "$XDG_CONFIG_HOME" ]
[ ! -e "$XDG_STATE_HOME" ]
printf '%s\n' 'PASS absent read is empty, successful and nonmutating'
/bin/sh "$backend" set-ui-pref theme night >"$work/set-result"
/bin/sh "$backend" get-ui-prefs >"$work/result"
grep -qx 'theme=night' "$work/result"
printf '%s\n' 'PASS explicit write creates prefs and roundtrips'
prefs="$XDG_CONFIG_HOME/wizardry-apps/chatroom/config"
cp "$prefs" "$work/before"
/bin/sh "$backend" get-ui-prefs >"$work/result"
cmp "$prefs" "$work/before"
printf '%s\n' 'PASS existing read preserves bytes'
# An existing non-regular destination must not masquerade as absent preferences.
rm "$prefs"
mkdir "$prefs"
if /bin/sh "$backend" get-ui-prefs >"$work/result" 2>"$work/error"; then
  printf '%s\n' 'FAIL directory preference destination accepted as empty' >&2
  exit 1
fi
[ -s "$work/error" ]
printf '%s\n' 'PASS invalid existing destination reports failure'
