#!/bin/sh
# Fixed app-owned adapter. The backend remains the sole action/argument owner.
set -eu
script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
exec /bin/sh "$script_dir/wizardry-desktop-backend.sh" "$@"
