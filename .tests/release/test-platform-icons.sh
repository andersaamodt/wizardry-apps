#!/bin/sh
# Exercise real image generation and platform staging with opaque and alpha inputs.
set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
scratch=$(mktemp -d "${TMPDIR:-/tmp}/forge-icon-test.XXXXXX")
trap 'rm -rf "$scratch"' EXIT HUP INT TERM

for mode in opaque transparent; do
  project="$scratch/$mode"
  mkdir -p "$project"
  background='#FDF7E5'
  shape=--squircle
  if [ "$mode" = transparent ]; then
    background=none
    shape=--plain
  fi
  magick -size 128x128 "xc:$background" -fill '#B83024' \
    -draw 'rectangle 32,32 96,96' "$scratch/$mode.png"
  sh "$root/tools/icons/generate-platform-icons.sh" "$scratch/$mode.png" "$project" "$shape" >/dev/null
  icons="$project/assets/icons"
  cmp "$scratch/$mode.png" "$icons/meta/original-source.png"
  test "$(magick identify -format '%wx%h' "$icons/android/mipmap-xxxhdpi/ic_launcher.png")" = 192x192
  test "$(magick identify -format '%wx%h' "$icons/android/mipmap-mdpi/ic_launcher.png")" = 48x48
  test "$(magick identify -format '%wx%h' "$icons/android/drawable-nodpi/ic_launcher_artwork.png")" = 1024x1024
  # iOS must not inherit the transparent macOS margin or baked-in corner mask.
  test "$(magick identify -format '%[opaque]' "$icons/ios/AppIcon.appiconset/icon-1024.png")" = True
  test "$(magick identify -format '%wx%h' "$icons/ios/AppIcon.appiconset/icon-60@3x.png")" = 180x180
  if [ "$mode" = opaque ]; then
    grep -F '#FDF7E5' "$icons/android/drawable/ic_launcher_background.xml" >/dev/null
    test "$(magick "$icons/android/drawable-nodpi/ic_launcher_artwork.png" -alpha on -format '%[fx:p{0,0}.a]' info:)" = 1
    test "$(magick "$icons/macos/iconset.iconset/icon_512x512.png" -alpha on -format '%[fx:p{0,0}.a]' info:)" = 0
  else
    grep -F '#FFFFFF' "$icons/android/drawable/ic_launcher_background.xml" >/dev/null
    test "$(magick "$icons/android/drawable-nodpi/ic_launcher_artwork.png" -alpha on -format '%[fx:p{0,0}.a]' info:)" = 0
  fi
  xmllint --noout "$icons/android/drawable/"*.xml "$icons/android/mipmap-anydpi-v26/"*.xml
  test "$(xmllint --xpath 'name(/*)' "$icons/android/mipmap-anydpi-v26/ic_launcher.xml")" = adaptive-icon
  sh "$root/tools/icons/stage-android-launcher-icons.sh" "$project" "$scratch/res-$mode"
  diff -r "$icons/android" "$scratch/res-$mode"
done
printf 'platform-icons=passed\n'
