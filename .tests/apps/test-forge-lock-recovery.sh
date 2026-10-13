#!/bin/sh
# Extract actual helpers/caller; all process queries/builds/waits are inert functions.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
source=${1:-$root/apps/forge/scripts/forge-backend.sh}
scratch=$(mktemp -d "${TMPDIR:-/tmp}/forge-lock-recovery.XXXXXX")
trap 'rm -rf "$scratch"' 0 HUP INT TERM
awk '/^clear_stale_swiftpm_lock\(\) \{/ {p=1} /^launch_macos_bundle_async\(\) \{/ {p=0} p {print}' "$source" > "$scratch/functions"
awk '/^      clear_stale_swiftpm_lock "\$build_dir"/ {p=1} p {print} p && /^      : >"\$build_log"/ {exit}' "$source" > "$scratch/caller"
[ -s "$scratch/caller" ]
. "$scratch/functions"
ps() {
  case "$observation" in
    denied) return 1 ;;
    partial) printf '1\n23456\n'; return 7 ;;
    empty) return 0 ;;
    malformed) printf 'PID\nnot-a-pid\n'; return 0 ;;
    active) printf '1\n23456\n'; return 0 ;;
    stale) printf '1\n34567\n'; return 0 ;;
    changed) printf '34567\n' > "$scratch/build/.lock"; printf '1\n'; return 0 ;;
  esac
}
# If old code queries -p, fake return codes retain its unavailable/absent ambiguity.
swift() { printf 'called\n' >> "$scratch/swift"; printf 'Operation not permitted\n'; return 1; }
sleep() { :; }
failures=0
for observation in denied partial empty malformed active stale changed invalid linked; do
  mkdir -p "$scratch/build"; rm -f "$scratch/build/.lock"; printf '23456\n' > "$scratch/build/.lock"
  if [ "$observation" = invalid ]; then printf 'pid=23456\n' > "$scratch/build/.lock"; fi
  if [ "$observation" = linked ]; then rm "$scratch/build/.lock"; printf '23456\n' > "$scratch/target"; ln -s "$scratch/target" "$scratch/build/.lock"; fi
  if clear_stale_swiftpm_lock "$scratch/build" >"$scratch/log" 2>&1; then status=0; else status=$?; fi
  if (
    if [ "$observation" = stale ]; then [ "$status" -eq 0 ] && [ ! -e "$scratch/build/.lock" ]
    else [ "$status" -ne 0 ] && [ -f "$scratch/build/.lock" ]; fi
  ); then printf 'PASS lock %s\n' "$observation"; else printf 'FAIL lock %s status=%s\n' "$observation" "$status"; failures=$((failures+1)); fi
done
rm -f "$scratch/build/.lock"
if clear_stale_swiftpm_lock "$scratch/build"; then printf 'PASS missing lock\n'; else failures=$((failures+1)); fi
observation=denied
printf '23456\n' > "$scratch/build/.lock"; : > "$scratch/swift"
if FORGE_SWIFT_BUILD_ATTEMPTS=3 run_swift_build_with_retry /fixture "$scratch/build" "$scratch/build-log"; then status=0; else status=$?; fi
if [ "$status" -ne 0 ] && [ "$(wc -l < "$scratch/swift" | tr -d ' ')" = 1 ] && [ -f "$scratch/build/.lock" ]; then printf 'PASS retry stops on uncertain lock\n'; else printf 'FAIL retry stops on uncertain lock\n'; failures=$((failures+1)); fi
printf '23456\n' > "$scratch/build/.lock"; printf 'preserve\n' > "$scratch/build-log"
if (clear_stale_swiftpm_module_cache() { touch "$scratch/cache-deleted"; }; build_dir=$scratch/build; build_log=$scratch/build-log; . "$scratch/caller"); then status=0; else status=$?; fi
if [ "$status" -ne 0 ] && [ ! -e "$scratch/cache-deleted" ] && [ "$(cat "$scratch/build-log")" = preserve ]; then printf 'PASS caller preserves cache and log\n'; else printf 'FAIL caller preserves cache and log\n'; failures=$((failures+1)); fi
[ "$failures" -eq 0 ]
