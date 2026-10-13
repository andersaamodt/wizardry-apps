#!/bin/sh
# Private exact-function fixture; elevated operations are inert shell calls.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
work=$(mktemp -d "${TMPDIR:-/tmp}/forge-owner.XXXXXX")
trap 'rm -rf "$work"' 0
for kind in backend installer elevated;do
 subject=$root/apps/forge/scripts/forge-backend.sh
 [ "$kind" = backend ] || subject=$root/tools/forge/install-forge.sh
 awk '/^forge_replace_bundle\(\) / {copy=1} copy {print} copy && /^\)$/ {copy=0}' "$subject" > "$work/function"
 . "$work/function"
 for mode in success competing existing-lock copy-interrupted swap-interrupted committed-interrupted backup-exists rollback-failed symlink hardlink;do
  d="$work/$kind-$mode";mkdir -p "$d/installed" "$d/source";printf old > "$d/installed/payload";printf new > "$d/source/payload"
  lock="$d/.installed.forge-lock"
  chmod 640 "$d/installed/payload"
  case "$mode" in symlink)mv "$d/installed" "$d/real";ln -s "$d/real" "$d/installed";;hardlink)ln "$d/installed/payload" "$d/alias";;existing-lock)mkdir "$lock";printf owner > "$lock/owner";;backup-exists)mkdir "$d/installed.previous";printf recovery > "$d/installed.previous/keep";;esac
  code=0
  (
   copy_macos_bundle_contents() {
    [ "$mode" != copy-interrupted ] || exit 77
    if [ "$mode" = competing ] && [ ! -e "$d/attempted" ];then
     touch "$d/attempted"
     inner=0;forge_replace_bundle "$d/source" "$d/installed" "$priv" > "$d/competing" 2>&1 || inner=$?
     printf '%s\n' "$inner" > "$d/competing-code"
    fi
    cp -pR "$1" "$2"
   }
   ensure_macos_bundle_signature() { :; }
   macos_bundle_launch_policy_usable() { [ "$mode" != committed-interrupted ] || [ "$1" != "$d/installed" ] || exit 77; }
   mv() {
    if [ "$2" = "$d/installed" ];then
     [ "$mode" != swap-interrupted ] || exit 77
     [ "$mode" != rollback-failed ] || return 71
    fi
    command mv "$@"
   }
   sudo() { case "$1" in test|mkdir|mktemp|ditto|env|mv|rm|rmdir) "$@";;*)return 97;;esac; }
   ditto() { while [ "$#" -gt 2 ];do shift;done;copy_macos_bundle_contents "$1" "$2"; }
   priv=0;[ "$kind" != elevated ] || priv=1
   forge_replace_bundle "$d/source" "$d/installed" "$priv"
  ) > "$d/output" 2>&1 || code=$?
  case "$mode" in
   success|competing|hardlink)
    [ "$code" = 0 ] && [ "$(cat "$d/installed/payload")" = new ] && [ "$(cat "$d/installed.previous/payload")" = old ] && [ ! -e "$lock" ]
    [ "$(ls -l "$d/installed.previous/payload" | cut -c1-10)" = '-rw-r-----' ]
    [ "$mode" != hardlink ] || [ "$(cat "$d/alias")" = old ]
    if [ "$mode" = competing ];then [ "$(cat "$d/competing-code")" != 0 ] && grep -q 'reason=install_locked' "$d/competing";fi;;
   symlink)[ "$code" != 0 ] && [ -L "$d/installed" ] && [ "$(cat "$d/real/payload")" = old ] && [ ! -e "$lock" ];;
   existing-lock)[ "$code" != 0 ] && [ "$(cat "$lock/owner")" = owner ] && [ "$(cat "$d/installed/payload")" = old ];;
   backup-exists)[ "$code" != 0 ] && [ "$(cat "$d/installed.previous/keep")" = recovery ] && [ ! -e "$lock" ];;
   *)
    [ "$code" != 0 ] && [ -d "$lock" ]
    case "$mode" in
     copy-interrupted)[ "$(cat "$d/installed/payload")" = old ];;
     swap-interrupted|rollback-failed)[ ! -e "$d/installed" ] && [ "$(cat "$d/installed.previous/payload")" = old ];;
     committed-interrupted)[ "$(cat "$d/installed/payload")" = new ] && [ "$(cat "$d/installed.previous/payload")" = old ];;
    esac;;
  esac || { cat "$d/output";printf 'FAIL %s %s\n' "$kind" "$mode";exit 1; }
  printf 'PASS %s %s\n' "$kind" "$mode"
 done
done
