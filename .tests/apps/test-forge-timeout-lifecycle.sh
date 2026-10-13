#!/bin/sh
set -eu
test_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
node "$test_dir/test-forge-timeout-lifecycle.mjs"
