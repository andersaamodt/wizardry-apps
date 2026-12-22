#!/bin/sh
# Build a private runtime outside the source trees. Never fetch or import.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
core=${1:?provide a Wizardry Git checkout}
out=${2:?provide a new staging path}
pin=$(cat "$root/tools/release/wizardry-revision")
case "$pin" in *[!0-9a-f]*|'') exit 2 ;; esac
[ "${#pin}" = 40 ]
[ "$(git -C "$core" rev-parse --verify "$pin^{commit}")" = "$pin" ]
mkdir "$out"
trap 'rm -rf "$out"' EXIT
git -C "$core" archive "$pin" LICENSE spells/web spells/.arcana/web-wizardry spells/.imps spells/cantrips spells/menu > "$out/core.tar"
tar xf "$out/core.tar" -C "$out"
rm "$out/core.tar"
[ -z "$(find "$out" -type l -print)" ]
# Apps owns the template adapters, local projects and installer extensions.
for entry in web/create-from-template web/update-from-template web/blog-nostr-mirror \
  web/create-from-local-template web/create-from-local-template-prompt \
  .arcana/web-wizardry/install-openssl .arcana/web-wizardry/install-pandoc \
  .arcana/web-wizardry/uninstall-openssl .arcana/web-wizardry/uninstall-pandoc; do
  cp -P "$root/spells/$entry" "$out/spells/$entry"
done
mkdir "$out/templates"
cp -R "$root/templates/web" "$out/templates/"
[ -z "$(find "$out" -type l -print)" ]
for entry in web/build web/web-wizardry web/create-from-template web/update-from-template .imps/sys/env-clear; do
  [ -x "$out/spells/$entry" ] || exit 1
done
printf '%s\n' "$pin" > "$out/CORE_REVISION"
(
  cd "$out"
  find LICENSE CORE_REVISION spells templates -type f | LC_ALL=C sort > .files
  while IFS= read -r file; do
    printf '%s\0' "$file"
  done < .files | xargs -0 shasum -a 256 > SHA256SUMS
  rm .files
)
trap - EXIT
