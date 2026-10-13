#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
subject=${1:-$root/apps/forge/scripts/forge-backend.sh}
work=$(mktemp -d "${TMPDIR:-/tmp}/shared-theme-stage.XXXXXX")
trap 'rm -rf "$work"' 0 HUP INT TERM
awk '/^(workspace_field|copy_tree_for_bundle|stage_workspace_shared_themes|workspace_shared_theme_fingerprint|hash_path_sha256|hash_file_sha256|hash_stdin_sha256|hash_sha256_output)\(\) / {copying=1} copying {print} copying && /^[})]$/ {copying=0}' "$subject" > "$work/functions"
. "$work/functions"
mkdir -p "$work/source/templates/web/.themes" "$work/workspace/app"
cp "$root/LICENSE" "$work/source/LICENSE"
cp -R "$root/licenses" "$work/source/licenses"
printf 'original project license\n' > "$work/workspace/LICENSE"
printf 'original project readme\n' > "$work/workspace/README.md"
printf 'shared_theme_subpath=app/.themes\n' > "$work/workspace/wizardry.workspace.conf"
printf '<html></html>\n' > "$work/workspace/app/index.html"
printf ':root { --bg: #010203; }\n' > "$work/source/templates/web/.themes/alpha.css"
printf ':root { --bg: #fefdfc; }\n' > "$work/source/templates/web/.themes/zebra.css"
for platform in macos linux;do
 staged="$work/$platform";copy_tree_for_bundle "$work/workspace" "$staged"
 if command -v stage_workspace_shared_themes >/dev/null 2>&1;then stage_workspace_shared_themes "$work/source" "$work/workspace/wizardry.workspace.conf" "$staged";fi
 cmp "$work/source/templates/web/.themes/alpha.css" "$staged/app/.themes/alpha.css"
 cmp "$work/source/templates/web/.themes/zebra.css" "$staged/app/.themes/zebra.css"
 cmp "$root/LICENSE" "$staged/app/.themes/LICENSE"
 for notice in OWL-3.1.txt AGPL-3.0-or-later.txt WIZARDRY_ADDENDUM.md;do cmp "$root/licenses/$notice" "$staged/app/.themes/licenses/$notice";done
 cmp "$work/workspace/LICENSE" "$staged/LICENSE";cmp "$work/workspace/README.md" "$staged/README.md"
 printf 'PASS %s shared catalog bytes staged\n' "$platform"
done
before=$(workspace_shared_theme_fingerprint "$work/workspace/wizardry.workspace.conf" "$work/macos")
printf ':root { --bg: #aabbcc; }\n' > "$work/macos/app/.themes/alpha.css"
after=$(workspace_shared_theme_fingerprint "$work/workspace/wizardry.workspace.conf" "$work/macos")
[ "$before" != "$after" ]
printf 'changed notice\n' >> "$work/macos/app/.themes/LICENSE"
[ "$(workspace_shared_theme_fingerprint "$work/workspace/wizardry.workspace.conf" "$work/macos")" != "$after" ]
if (hash_path_sha256() { return 71; };workspace_shared_theme_fingerprint "$work/workspace/wizardry.workspace.conf" "$work/macos") >/dev/null 2>&1;then exit 1;fi
printf 'PASS packaged theme and notice changes invalidate install identity; hash failure propagates\n'
for mode in missing-source missing-notice traversal linked-parent copy-failed collision opt-out;do
 staged="$work/$mode";mkdir -p "$staged/app";conf="$work/$mode.conf";printf 'shared_theme_subpath=app/.themes\n' > "$conf"
 source="$work/source"
 case "$mode" in
  missing-source) source="$work/no-source" ;;
  missing-notice) source="$work/no-notice";mkdir -p "$source/templates/web/.themes";cp "$work/source/templates/web/.themes/alpha.css" "$source/templates/web/.themes/alpha.css" ;;
  traversal) printf 'shared_theme_subpath=../escape\n' > "$conf" ;;
  linked-parent) rmdir "$staged/app";ln -s "$work/workspace/app" "$staged/app" ;;
  collision) mkdir "$staged/app/.themes";printf retained > "$staged/app/.themes/keep" ;;
  opt-out) : > "$conf" ;;
 esac
 status=0
 (
  cp() { [ "$mode" != copy-failed ] || return 73;command cp "$@"; }
  stage_workspace_shared_themes "$source" "$conf" "$staged"
 ) > "$work/output" 2>&1 || status=$?
 if [ "$mode" = opt-out ];then [ "$status" = 0 ];else [ "$status" != 0 ] || { cat "$work/output";exit 1; };fi
 [ ! -e "$work/escape" ];[ ! -e "$work/workspace/app/.themes" ]
 if [ "$mode" = collision ];then [ "$(cat "$staged/app/.themes/keep")" = retained ];else [ ! -e "$staged/app/.themes" ];fi
 [ -z "$(find "$staged" -name '.shared-themes.*' -print)" ]
 printf 'PASS shared catalog %s\n' "$mode"
done
# Four real workspace-copy callers must propagate staging failure.
python3 - "$subject" <<'PY'
from pathlib import Path
import sys
lines=Path(sys.argv[1]).read_text().splitlines();count=0
for n,line in enumerate(lines):
 if 'copy_tree_for_bundle "$workspace_path"' in line:
  assert 'stage_workspace_shared_themes' in lines[n+1] and '|| return 1' in lines[n+1]
  count+=1
assert count==4,count
print('PASS four actual workspace callers propagate shared-catalog failure')
PY
