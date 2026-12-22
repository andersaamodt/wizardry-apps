#!/bin/sh
# AppImage requires one root desktop entry and the icon it names.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
app=${1:?provide app slug}
appdir=${2:?provide existing AppDir}
case "$app" in ''|*[!a-z0-9-]*) exit 2 ;; esac
[ -d "$appdir" ] && [ -x "$appdir/AppRun" ]
name=$(sh "$root/tools/release/get-app-name.sh" "$app")
[ -n "$name" ]
icon="$root/apps/$app/assets/icons/linux/256x256/forge-icon.png"
[ -f "$icon" ] || icon="$root/apps/$app/assets/forge-icon.png"
[ -f "$icon" ]
cp "$icon" "$appdir/$app.png"
printf '%s\n' '[Desktop Entry]' 'Type=Application' "Name=$name" 'Exec=AppRun' "Icon=$app" 'Terminal=false' 'Categories=Utility;' > "$appdir/$app.desktop"
