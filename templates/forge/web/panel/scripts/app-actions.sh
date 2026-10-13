#!/bin/sh
# Emission material: AGPL-3.0-or-later with the Wizardry Addendum; internal OWL 3.1.
set -eu
[ "$#" = 1 ] || { printf "%s\n" "Expected one starter action" >&2; exit 64; }
case "$1" in
  sample-1) printf '%s\n' 'Sample starter response (no build, publish or export performed)'; printf "status: ok\nqueue: idle" ;;
  sample-2) printf '%s\n' 'Sample starter response (no build, publish or export performed)'; printf "build: complete\nartifact: dist/app" ;;
  sample-3) printf '%s\n' 'Sample starter response (no build, publish or export performed)'; printf "publish: dry-run\nchannel: preview" ;;
  sample-4) printf '%s\n' 'Sample starter response (no build, publish or export performed)'; printf "logs: no entries yet" ;;
  *) printf "%s\n" "Unknown starter action" >&2; exit 64 ;;
esac
