#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
python3 "$root/test-forge-install-caller-status.py" "$@"
