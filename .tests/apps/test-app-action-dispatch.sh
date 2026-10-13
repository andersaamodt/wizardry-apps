#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
work=$(mktemp -d "${TMPDIR:-/tmp}/wizardry-action-dispatch.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
native_host=$(sh "$root/.tests/apps/prepare-app-action-fixture.sh")
node "$root/.tests/apps/test-app-action-dispatch.mjs" "$native_host" "$work"
