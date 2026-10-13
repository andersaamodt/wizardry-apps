#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
exec node "$root/test-builtin-package-inputs.mjs"
