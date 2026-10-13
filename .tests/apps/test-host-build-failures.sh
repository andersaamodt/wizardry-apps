#!/bin/sh
# Exact host helpers, private cache, inert compiler and dependency discovery.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
subject=${FORGE_HOST_BUILD_SOURCE:-$root/apps/forge/scripts/forge-backend.sh}
work=$(mktemp -d "${TMPDIR:-/tmp}/host-build-results.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
for name in ensure_macos_host ensure_linux_host;do
 awk -v name="$name" '$0 == name "() {" {copy=1} copy {print} copy && /^}$/ {exit}' "$subject" >> "$work/functions"
done
. "$work/functions"
require_tool() { [ "$mode" != missing-tool ] || return 69; }
forge_workbench_root() { printf '%s\n' "$work/cache"; }
hash_path_sha256() { [ "$mode" != hash-failed ] || return 73;printf fixture-digest; }
clang() { printf 'clang\n' >> "$work/compiled";[ "$mode" != compiler-failed ] || return 71; }
cc() { printf 'cc\n' >> "$work/compiled";[ "$mode" != compiler-failed ] || return 71; }
mkdir "$work/bin"
cat > "$work/bin/pkg-config" <<'STUB'
#!/bin/sh
printf '%s\n' '-Ifixture'
[ "$mode" != dependency-failed ] || exit 72
STUB
chmod +x "$work/bin/pkg-config"
PATH="$work/bin:$PATH"
export PATH mode
lipo() { printf 'arm64 x86_64\n'; }
mkdir -p "$work/source/apps/.host/macos" "$work/source/apps/.host/shared"
printf fixture > "$work/source/apps/.host/macos/main.m"
for platform in macos linux;do
 for mode in missing-tool compiler-failed dependency-failed hash-failed;do
  case "$platform:$mode" in macos:dependency-failed|linux:hash-failed)continue;;esac
  rm -rf "$work/cache";: > "$work/compiled"
  code=0;if "ensure_${platform}_host" "$work/source" > "$work/out" 2> "$work/error";then :;else code=$?;fi
  case "$mode" in missing-tool)expected=69;;compiler-failed)expected=71;;dependency-failed)expected=72;;hash-failed)expected=73;;esac
  [ "$code" = "$expected" ] || { printf '%s %s falsely returned %s instead of %s\n' "$platform" "$mode" "$code" "$expected" >&2;exit 1; }
  [ ! -s "$work/out" ] && [ ! -e "$work/cache/bin/wizardry-host-macos.flags" ]
  [ "$mode" = compiler-failed ] || [ ! -s "$work/compiled" ]
  printf 'PASS %s %s preserves failure and emits no artifact path\n' "$platform" "$mode"
 done
done
# Guard the actual six build/workspace/publish call sites, not just the helpers.
python3 - "$subject" <<'PY'
from pathlib import Path
import sys,re
rows=re.findall(r'^.*host_bin=\$\(ensure_(?:macos|linux)_host[^\n]*$',Path(sys.argv[1]).read_text(),re.M)
assert len(rows)==6,len(rows)
assert all(row.endswith('|| return $?') for row in rows),rows
print('PASS all six enclosing callers propagate failed host preparation')
PY
