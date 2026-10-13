#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
node "$here/test-forge-preference-feedback.mjs"
