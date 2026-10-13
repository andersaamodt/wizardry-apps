#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
scratch=$(mktemp -d "${TMPDIR:-/tmp}/local-template-copy.XXXXXX")
trap 'rm -rf "$scratch"' 0 HUP INT TERM
real_tar=$(command -v tar)
mkdir -p "$scratch/template" "$scratch/bin" "$scratch/home" "$scratch/tmp"
printf 'fixture content\n' > "$scratch/template/index.html"
printf ':\n' > "$scratch/bin/env-clear"
for name in step info warn config-set; do printf '#!/bin/sh\nexit 0\n' > "$scratch/bin/$name"; done
printf '#!/bin/sh\nprintf "success\\n" >> "$FIXTURE_SUCCESS"\n' > "$scratch/bin/success"
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >&2\nexit 1\n' > "$scratch/bin/die"
cat > "$scratch/bin/tar" <<'TAR'
#!/bin/sh
set -eu
operation=
for arg in "$@"; do case "$arg" in -cf) operation=create ;; -xf) operation=extract ;; esac; done
if [ "$operation:$FIXTURE_FAIL" = extract:extract ]; then exit 19; fi
"$FIXTURE_REAL_TAR" "$@"
[ "$operation:$FIXTURE_FAIL" != create:create ] || exit 17
TAR
chmod +x "$scratch/bin/"*
for failure in create extract; do
  if HOME="$scratch/home" TMPDIR="$scratch/tmp" PATH="$scratch/bin:$PATH" WEB_WIZARDRY_ROOT="$scratch/sites" WIZARDRY_TEST_HELPERS_ONLY=1 FIXTURE_REAL_TAR="$real_tar" FIXTURE_FAIL="$failure" FIXTURE_SUCCESS="$scratch/success" sh "$root/spells/web/create-from-local-template" "$failure" "$scratch/template"; then
    printf 'FAIL template archive failure accepted: %s\n' "$failure" >&2; exit 1
  fi
  [ ! -e "$scratch/success" ]
done
HOME="$scratch/home" TMPDIR="$scratch/tmp" PATH="$scratch/bin:$PATH" WEB_WIZARDRY_ROOT="$scratch/sites" WIZARDRY_TEST_HELPERS_ONLY=1 FIXTURE_REAL_TAR="$real_tar" FIXTURE_FAIL=none FIXTURE_SUCCESS="$scratch/success" sh "$root/spells/web/create-from-local-template" success "$scratch/template"
[ -f "$scratch/success" ]
cmp "$scratch/template/index.html" "$scratch/sites/success/index.html"
[ -z "$(find "$scratch/tmp" -type f -print)" ]
printf 'PASS template producer/extraction status and successful private copy; security helper not run\n'
