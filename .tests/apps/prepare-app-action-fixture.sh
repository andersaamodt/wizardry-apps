#!/bin/sh
# Stable external executable path avoids repeated macOS launch assessment.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
scratch_root=${WIZARDRY_APPS_TEST_SCRATCH_ROOT:-${XDG_STATE_HOME:-$HOME/.local/state}/wizardry-apps/test-scratch}
fixture_dir="$scratch_root/app-action-native"
mkdir -p "$fixture_dir"
source_file="$root/.tests/apps/app-action-fixture.c"
header="$root/apps/.host/shared/app-action.h"
input_hash=$({ cat "$source_file" "$header" "$0"; uname -sm; } | cksum)
old_hash=''
[ ! -f "$fixture_dir/input.cksum" ] || old_hash=$(cat "$fixture_dir/input.cksum")
if [ ! -x "$fixture_dir/host" ] || [ "$input_hash" != "$old_hash" ]; then
  cc -std=c99 -D_DARWIN_C_SOURCE -D_XOPEN_SOURCE=700 -Wall -Wextra -Werror "$source_file" -o "$fixture_dir/host"
  # Cold executable startup is distinct from each action's 3s test budget.
  # A missing app binding exits 69 before any script can execute.
  node - "$fixture_dir/host" "$fixture_dir/missing-app" <<'JS'
const {spawnSync}=require('node:child_process');
const result=spawnSync(process.argv[2],[process.argv[3]],{encoding:'utf8',timeout:10000});
if(result.status!==69){console.error('Native fixture startup failed:',result);process.exit(1);}
JS
  printf '%s\n' "$input_hash" > "$fixture_dir/input.cksum"
fi
printf '%s\n' "$fixture_dir/host"
