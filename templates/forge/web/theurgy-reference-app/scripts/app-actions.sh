#!/bin/sh
# Emission material notice:
# Repo-internal Wizardry use follows OWL 3.1.
# Generated blank projects may use this file under AGPL-3.0-or-later with the Wizardry Addendum.
# Fixed app-owned adapter. The backend remains the sole action/argument owner.
set -eu
script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
exec /bin/sh "$script_dir/__APP_SLUG__-backend.sh" "$@"
