#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
backend=${1:-$root/apps/forge/scripts/forge-backend.sh}
installer=${2:-$root/tools/forge/install-forge.sh}
work=$(mktemp -d "${TMPDIR:-/tmp}/forge-rollback.XXXXXX")
trap 'rm -rf "$work"' 0 HUP INT TERM
for kind in backend installer elevated;do
 subject=$backend;[ "$kind" = backend ] || subject=$installer
 awk '/^(forge_replace_bundle|install_macos_bundle)\(\) / {copying=1} copying {print} copying && /^[})]$/ {copying=0}' "$subject" > "$work/functions"
 for mode in restore-failed commit-failed backup-failed copy-failed verify-failed backup-exists success fresh;do
  d="$work/$kind-$mode";mkdir -p "$d/old/Contents" "$d/new/Contents" "$d/tools/forge" "$d/scratch"
  printf old > "$d/old/Contents/payload";printf new > "$d/new/Contents/payload";chmod 640 "$d/old/Contents/payload"
  if [ "$mode" = fresh ];then rm -rf "$d/old";fi
  if [ "$mode" = backup-exists ];then mkdir "$d/old.previous";printf retained > "$d/old.previous/keep";fi
  cat > "$d/tools/forge/build-forge-macos-app.sh" <<'BUILD'
#!/bin/sh
set -eu
while [ "$#" -gt 0 ];do if [ "$1" = --out ];then cp -pR "$CASE/new" "$2";exit;fi;shift;done
exit 97
BUILD
  cat > "$work/run" <<'RUN'
#!/bin/sh
set -eu
. "$FUNCTIONS"
root=$CASE
forge_install_staging_root() { printf '%s\n' "$CASE/scratch"; }
validate_macos_app_bundle_name() { :; }
macos_bundle_same_install_identity() { return 1; }
scrub_macos_bundle_launch_metadata() { :; }
ensure_macos_bundle_signature() { :; }
macos_bundle_launch_policy_usable() { [ "$MODE" != verify-failed ] || [ "$1" != "$CASE/old" ]; }
copy_macos_bundle_contents() {
 if [ "$MODE" = copy-failed ];then mkdir -p "$2";printf partial > "$2/partial";return 71;fi
 cp -pR "$1" "$2"
}
mv() {
 if [ "$1" = "$CASE/old" ] && [ "$MODE" = backup-failed ];then return 72;fi
 if [ "$2" = "$CASE/old" ];then
  case "$1" in *previous) [ "$MODE" != restore-failed ] || return 73 ;; *) case "$MODE" in commit-failed|restore-failed) return 74 ;; esac ;; esac
 fi
 command mv "$@"
}
sudo() {
 [ "$KIND" = elevated ] || return 97
 case "$1" in test|mkdir|mktemp|ditto|env|mv|rm|rmdir) ;; *) return 97 ;; esac
 "$@"
}
ditto() { while [ "$#" -gt 2 ];do shift;done;copy_macos_bundle_contents "$1" "$2"; }
codesign() { return 97; };spctl() { return 97; };ps() { return 97; };kill() { return 97; };open() { return 97; }
if [ "$KIND" = backend ];then install_macos_bundle "$CASE/new" "$CASE/old";elif [ "$KIND" = elevated ];then forge_replace_bundle "$CASE/new" "$CASE/old" 1;else install_macos_bundle "$CASE/old";fi
RUN
  status=0
  CASE="$d" MODE="$mode" KIND="$kind" FUNCTIONS="$work/functions" sh "$work/run" > "$d/output" 2>&1 || status=$?
  preserved="$d/old"
  case "$mode" in
   success|fresh) [ "$status" = 0 ];[ "$(cat "$d/old/Contents/payload")" = new ];preserved="$d/old.previous" ;;
   restore-failed) [ "$status" != 0 ];grep -q 'reason=rollback_failed' "$d/output" || { cat "$d/output";exit 1; };preserved="$d/old.previous" ;;
   commit-failed|verify-failed) [ "$status" != 0 ];grep -q 'reason=.*_restored' "$d/output" || { cat "$d/output";exit 1; } ;;
   backup-exists) [ "$status" != 0 ];[ "$(cat "$d/old.previous/keep")" = retained ] ;;
   *) [ "$status" != 0 ] ;;
  esac
  if [ "$mode" != fresh ];then [ "$(cat "$preserved/Contents/payload")" = old ];[ "$(ls -l "$preserved/Contents/payload" | cut -c1-10)" = '-rw-r-----' ];fi
  [ -z "$(find "$d" -name '.forge-install.*' -print)" ]
  printf 'PASS %s %s\n' "$kind" "$mode"
 done
done
