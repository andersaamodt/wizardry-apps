#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
base=${1:-$root/templates/forge/web}
for starter in minimal sidebar topbar dashboard panel studio; do
  html="$base/$starter/index.html"
  if grep -E "\['sh', '-c'" "$html"; then exit 1; fi
  handler="$base/$starter/scripts/app-actions.sh"
  [ -f "$handler" ]
  /bin/sh -n "$handler"
  for action in $(sed -n 's/^  \([a-z0-9-]*\)) .*/\1/p' "$handler"); do
    result=$(/bin/sh "$handler" "$action")
    [ -n "$result" ]
    if [ "$action" != timestamp ]; then
      case "$result" in 'Sample starter response '* ) ;; *) exit 1;; esac
    fi
  done
  if /bin/sh "$handler" 'sh -c echo forbidden' >/dev/null 2>&1; then exit 1; fi
  if /bin/sh "$handler" sample-1 unexpected >/dev/null 2>&1; then exit 1; fi
  printf 'PASS %s explicit actions, sample labeling, rejected unknown/extra args\n' "$starter"
done
