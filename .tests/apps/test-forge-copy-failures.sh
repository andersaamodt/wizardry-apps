#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
scratch=$(mktemp -d "${TMPDIR:-/tmp}/forge-copy-failures.XXXXXX")
trap 'rm -rf "$scratch"' 0 HUP INT TERM
real_tar=$(command -v tar)
real_mktemp=$(command -v mktemp)
mkdir "$scratch/source" "$scratch/archives"
TMPDIR=$scratch/archives; export TMPDIR
printf 'retained source\n' > "$scratch/source/value"
awk '/^copy_tree_for_bundle\(\) \{/ {copying=1} copying {print} copying && /^\}$/ {exit}' "$root/apps/forge/scripts/forge-backend.sh" > "$scratch/copier"
. "$scratch/copier"
tar() {
  operation=
  for arg in "$@"; do case "$arg" in -cf) operation=create ;; -xf) operation=extract ;; esac; done
  if [ "$operation" = extract ]; then
    printf 'extract\n' >> "$scratch/extractions"
    [ "$fail_extract" = 0 ] || return 19
  fi
  "$real_tar" "$@" || return $?
  [ "$operation:$fail_create" != create:1 ] || return 17
}
mktemp() { [ "$fail_temp" = 0 ] || return 23; "$real_mktemp" "$@"; }
fail_create=1 fail_extract=0 fail_temp=0
if copy_tree_for_bundle "$scratch/source" "$scratch/producer-failure"; then
  printf 'FAIL producer failure was accepted\n' >&2; exit 1
fi
[ ! -e "$scratch/extractions" ] || { printf 'FAIL extraction began after producer failure\n' >&2; exit 1; }
fail_create=0 fail_extract=1
if copy_tree_for_bundle "$scratch/source" "$scratch/consumer-failure"; then
  printf 'FAIL extraction failure was accepted\n' >&2; exit 1
fi
fail_extract=0 fail_temp=1
if copy_tree_for_bundle "$scratch/source" "$scratch/temp-failure"; then
  printf 'FAIL temporary-file failure was accepted\n' >&2; exit 1
fi
fail_temp=0
copy_tree_for_bundle "$scratch/source" "$scratch/success"
cmp "$scratch/source/value" "$scratch/success/value"
[ -z "$(find "$scratch/archives" -type f -print)" ] || { printf 'FAIL temporary archive leaked\n' >&2; exit 1; }
printf 'PASS producer, extraction, temporary-file failures and exact successful copy\n'
# Exercise the portable macOS-copy fallback without invoking installed ditto.
awk '/^copy_macos_bundle_contents\(\) \{/ {copying=1} copying {print} copying && /^\}$/ {exit}' "$root/apps/forge/scripts/forge-backend.sh" > "$scratch/macos-copier"
. "$scratch/macos-copier"
command() {
  if [ "${1-}" = -v ] && [ "${2-}" = ditto ]; then return 1; fi
  command "$@"
}
mkdir "$scratch/macos-dest"
printf 'original destination\n' > "$scratch/macos-dest/retained"
rm -f "$scratch/extractions"
fail_create=1
if copy_macos_bundle_contents "$scratch/source" "$scratch/macos-dest"; then
  printf 'FAIL macOS fallback accepted producer failure\n' >&2; exit 1
fi
[ ! -e "$scratch/extractions" ]
[ "$(cat "$scratch/macos-dest/retained")" = 'original destination' ]
fail_create=0
copy_macos_bundle_contents "$scratch/source" "$scratch/macos-dest"
cmp "$scratch/source/value" "$scratch/macos-dest/value"
[ -z "$(find "$scratch/archives" -type f -print)" ]
printf 'PASS macOS fallback producer status, retained destination and success\n'
