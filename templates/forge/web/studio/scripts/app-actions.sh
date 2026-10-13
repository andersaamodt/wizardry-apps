#!/bin/sh
# Emission material: AGPL-3.0-or-later with the Wizardry Addendum; internal OWL 3.1.
set -eu
[ "$#" = 1 ] || { printf "%s\n" "Expected one starter action" >&2; exit 64; }
case "$1" in
  sample-1) printf '%s\n' 'Sample starter response (no build, publish or export performed)'; printf "simulation: ok\nselection: Transform" ;;
  sample-2) printf '%s\n' 'Sample starter response (no build, publish or export performed)'; printf "export: preview-package.zip" ;;
  *) printf "%s\n" "Unknown starter action" >&2; exit 64 ;;
esac
