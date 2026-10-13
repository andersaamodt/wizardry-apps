#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
work=$(mktemp -d "${TMPDIR:-/tmp}/monitor-worker-fixture.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
cc -std=c11 -D_DARWIN_C_SOURCE -D_POSIX_C_SOURCE=200809L -Wall -Wextra -Werror "$root/.tests/host/test-monitor-worker.c" -o "$work/fixture"
for scenario in 0 1 2 3 4 5 6 7; do
  (umask 077; mkdir "$work/job-$scenario")
  printf '%s\n' 'Never executed by the fixture.' >"$work/job-$scenario/command"
  "$work/fixture" "$work/job-$scenario" "$scenario" >"$work/result"
  case "$scenario" in
    0|5) grep -qx 'state=succeeded' "$work/result"; grep -qx 'exit_code=0' "$work/result" ;;
    1) grep -qx 'state=failed' "$work/result"; grep -qx 'exit_code=7' "$work/result" ;;
    2) grep -qx 'state=cancelled' "$work/result"; grep -qx 'exit_code=130' "$work/result" ;;
    3) grep -qx 'state=timed_out' "$work/result"; grep -qx 'exit_code=124' "$work/result" ;;
    4|6|7) grep -qx 'state=unavailable' "$work/result" ;;
  esac
  printf 'PASS inert worker scenario %s\n' "$scenario"
done
