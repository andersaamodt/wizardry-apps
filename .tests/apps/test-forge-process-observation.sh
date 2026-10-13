#!/bin/sh
# Function-only fixtures. All observation, signals, app launches and waits are inert.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
scratch=$(mktemp -d "${TMPDIR:-/tmp}/forge-process-test.XXXXXX")
trap 'rm -rf "$scratch"' 0 HUP INT TERM
awk '/^stop_host_instances_for_app\(\) \{/ {copying=1} /^cmd_doctor\(\) \{/ {copying=0} copying {print}' "$root/apps/forge/scripts/forge-backend.sh" > "$scratch/functions"
awk '/^stop_running_macos_forge\(\) \{/ {copying=1} /^refresh_macos_forge_bundle\(\) \{/ {copying=0} copying {print}' "$root/tools/forge/launch-forge.sh" >> "$scratch/functions"
. "$scratch/functions"
ps() {
  n=$(cat "$scratch/count"); n=$((n+1)); printf '%s\n' "$n" > "$scratch/count"
  case "$observation" in
    failed-empty) return 7 ;;
    empty) return 0 ;;
  esac
  printf '23456 /fixture/apps/forge/wizardry-host /App Forge.app/Contents/MacOS/wizardry-host\n34567 unrelated\n'
  case "$observation:$n" in failed-partial:*|second-failed:2|last-failed:21) return 7 ;; esac
}
kill() { printf '%s\n' "$*" >> "$scratch/signals"; }
pkill() { printf '%s\n' "$*" >> "$scratch/pkill"; }
sleep() { :; }
nohup() { touch "$scratch/launched"; }
open() { touch "$scratch/launched"; }
forge_actuator_command() { return 1; }
forge_workbench_root() { printf '/fixture\n'; }
reset() { printf '0\n' > "$scratch/count"; : > "$scratch/signals"; }
expect_status() {
  expected=$1; shift
  if "$@"; then actual=0; else actual=$?; fi
  [ "$actual" = "$expected" ] || { printf 'expected %s, got %s: %s\n' "$expected" "$actual" "$*" >&2; exit 1; }
}
for observation in failed-empty failed-partial; do
  reset; expect_status 2 stop_host_instances_for_app '' /fixture/apps/forge
  [ ! -s "$scratch/signals" ]
  reset; expect_status 2 workspace_host_running_for_app_dir /fixture/apps/forge
  reset; expect_status 2 wait_for_workspace_host_start /fixture/apps/forge 3
  [ "$(cat "$scratch/count")" = 1 ]
  reset; expect_status 2 stop_desktop_instances_for_slug /fixture forge 'App Forge' darwin
  [ ! -s "$scratch/signals" ]
  reset; expect_status 2 stop_running_macos_forge
  [ ! -s "$scratch/signals" ]
  reset; expect_status 2 launch_desktop_host_linux /bin/sh /fixture/apps/forge "$scratch/log"
  reset; expect_status 2 launch_workspace_bundle_macos "$scratch" /bin/sh /fixture/apps/forge
  [ ! -e "$scratch/launched" ]
done
observation=empty
reset; expect_status 0 stop_host_instances_for_app '' /fixture/apps/forge
reset; expect_status 1 workspace_host_running_for_app_dir /fixture/apps/forge
reset; expect_status 1 wait_for_workspace_host_start /fixture/apps/forge 3
[ "$(cat "$scratch/count")" = 3 ]
reset; expect_status 0 stop_desktop_instances_for_slug /fixture forge 'App Forge' darwin
observation=valid
reset; expect_status 0 stop_host_instances_for_app '' /fixture/apps/forge
[ "$(cat "$scratch/signals")" = "$(printf '%s\n' '23456' '-9 23456')" ]
reset; expect_status 0 wait_for_workspace_host_start /fixture/apps/forge 3
[ "$(cat "$scratch/count")" = 2 ]
reset; expect_status 0 stop_running_macos_forge
[ "$(cat "$scratch/signals")" = "$(printf '%s\n' '23456' '-9 23456')" ]
observation=second-failed
reset; expect_status 2 stop_host_instances_for_app '' /fixture/apps/forge
[ "$(cat "$scratch/signals")" = 23456 ]
reset; expect_status 2 stop_running_macos_forge
[ "$(cat "$scratch/signals")" = 23456 ]
observation=last-failed
reset; expect_status 2 stop_desktop_instances_for_slug /fixture forge 'App Forge' darwin
[ "$(cat "$scratch/count")" = 21 ]
[ ! -s "$scratch/signals" ]
printf 'PASS: failed/partial/empty/valid and late-failed snapshots; no derived signals or launches from unavailable observations\n'
