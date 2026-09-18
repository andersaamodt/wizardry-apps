#!/bin/sh

case "${1-}" in
--help|--usage|-h)
  cat <<'USAGE'
Usage: generate-platform-icons.sh INPUT_IMAGE PROJECT_DIR [--squircle|--plain]

Generates normalized icon assets for Forge across supported platforms.
Android includes legacy PNGs and unmasked adaptive resources (API 26+).
USAGE
  exit 0
  ;;
esac

set -eu

input_image=${1-}
project_dir=${2-}
shape_flag=${3---squircle}

if [ -z "$input_image" ] || [ -z "$project_dir" ]; then
  printf '%s\n' "generate-platform-icons: INPUT_IMAGE and PROJECT_DIR are required" >&2
  exit 2
fi

has_line_break() {
  value=${1-}
  nl_char=$(printf '\nX')
  nl_char=${nl_char%X}
  cr_char=$(printf '\r')
  case "$value" in *"$nl_char"*|*"$cr_char"*) return 0 ;; esac
  return 1
}

valid_original_ext() {
  case "${1-}" in ""|*[!a-z0-9]*) return 1 ;; esac
}

if has_line_break "$input_image"; then
  printf '%s\n' "generate-platform-icons: input image path must not contain line breaks" >&2
  exit 2
fi

if has_line_break "$project_dir"; then
  printf '%s\n' "generate-platform-icons: project directory must not contain line breaks" >&2
  exit 2
fi

[ -f "$input_image" ] || {
  printf '%s\n' "generate-platform-icons: input image not found: $input_image" >&2
  exit 1
}

[ -d "$project_dir" ] || {
  printf '%s\n' "generate-platform-icons: project directory not found: $project_dir" >&2
  exit 1
}

command -v magick >/dev/null 2>&1 || {
  printf '%s\n' "generate-platform-icons: ImageMagick (magick) is required" >&2
  exit 1
}

use_squircle=1
case "$shape_flag" in
  --squircle|'') use_squircle=1 ;;
  --plain) use_squircle=0 ;;
  *)
    printf '%s\n' "generate-platform-icons: unknown option: $shape_flag" >&2
    exit 2
    ;;
esac

input_name=$(basename "$input_image")
case "$input_name" in
  *.*) original_ext=${input_name##*.} ;;
  *) original_ext=png ;;
esac
original_ext=$(printf '%s' "$original_ext" | tr '[:upper:]' '[:lower:]')
valid_original_ext "$original_ext" || {
  printf '%s\n' "generate-platform-icons: invalid input image extension" >&2
  exit 2
}

tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/wizardry-icon-pipeline.XXXXXX")
trap 'rm -rf "$tmp_dir"' EXIT HUP INT TERM

canonical_path() {
  target_path=$1
  if [ -z "$target_path" ]; then
    return 1
  fi
  target_dir=$(dirname "$target_path")
  target_name=$(basename "$target_path")
  (
    CDPATH= cd -- "$target_dir" 2>/dev/null &&
      printf '%s/%s\n' "$(pwd -P)" "$target_name"
  )
}

assets_dir="$project_dir/assets"
icons_dir="$assets_dir/icons"
macos_dir="$icons_dir/macos"
linux_dir="$icons_dir/linux"
android_dir="$icons_dir/android"
ios_dir="$icons_dir/ios/AppIcon.appiconset"
web_dir="$icons_dir/web"
meta_dir="$icons_dir/meta"

mkdir -p "$assets_dir" "$macos_dir" "$linux_dir" "$android_dir" "$ios_dir" "$web_dir" "$meta_dir"

stored_original="$meta_dir/original-source.$original_ext"
stored_original_rel="assets/icons/meta/original-source.$original_ext"

plain_master="$tmp_dir/plain-master.png"
territory_master="$tmp_dir/territory-master.png"
apple_base="$tmp_dir/apple-base.png"
apple_source="$tmp_dir/apple-source.png"
apple_mask="$tmp_dir/apple-mask.png"
apple_alpha="$tmp_dir/apple-alpha.png"
apple_mask_source="$tmp_dir/apple-mask-source.png"
apple_mask_alpha="$tmp_dir/apple-mask-alpha.png"
primary_master="$tmp_dir/primary-master.png"
trimmed_source="$tmp_dir/trimmed-source.png"
full_bleed_source="$tmp_dir/full-bleed-source.png"
subject_master="$tmp_dir/subject-master.png"
subject_canvas="$tmp_dir/subject-canvas.png"
shadow_master="$tmp_dir/shadow-master.png"
shadow_alpha="$tmp_dir/shadow-alpha.png"
subject_size=820
full_bleed_subject_size=944
apple_full_bleed_subject_size=904
apple_superellipse_exponent=5
apple_mask_canvas_size=4096
apple_mask_canvas_center=2048
apple_mask_canvas_radius=1872
full_bleed_mode=0

magick "$input_image" \
  -auto-orient \
  -background none \
  -alpha on \
  -trim +repage \
  "$trimmed_source"

if [ ! -s "$trimmed_source" ]; then
  cp "$input_image" "$trimmed_source"
fi

set -- $(magick identify -format '%w %h %[opaque]' "$input_image")
input_w=${1-0}
input_h=${2-0}
input_opaque=${3-false}

set -- $(magick identify -format '%w %h' "$trimmed_source")
trimmed_w=${1-0}
trimmed_h=${2-0}

if [ "$trimmed_w" -le 1 ] || [ "$trimmed_h" -le 1 ]; then
  cp "$input_image" "$trimmed_source"
  set -- $(magick identify -format '%w %h' "$trimmed_source")
  trimmed_w=${1-0}
  trimmed_h=${2-0}
fi

input_max=$input_w
input_min=$input_w
if [ "$input_h" -gt "$input_max" ]; then
  input_max=$input_h
fi
if [ "$input_h" -lt "$input_min" ]; then
  input_min=$input_h
fi

input_square_pct=0
if [ "$input_max" -gt 0 ]; then
  input_square_pct=$((input_min * 100 / input_max))
fi

case "$input_opaque" in
  true|True)
    if [ "$input_square_pct" -ge 96 ]; then
      full_bleed_mode=1
      # An opaque square is already composed. Preserve intentional flat margins
      # rather than letting -trim enlarge its subject or discard the background.
      magick "$input_image" -auto-orient "$trimmed_source"
    fi
    ;;
esac

if [ "$full_bleed_mode" -eq 1 ]; then
  magick "$trimmed_source" \
    -background none \
    -alpha on \
    -resize "${apple_full_bleed_subject_size}x${apple_full_bleed_subject_size}" \
    -gravity center \
    -extent 1024x1024 \
    "$territory_master"
  magick "$trimmed_source" \
    -background none \
    -alpha on \
    -resize "${full_bleed_subject_size}x${full_bleed_subject_size}" \
    -gravity center \
    -extent 1024x1024 \
    -sharpen 0x0.4 \
    -contrast-stretch 1%x1% \
    "$full_bleed_source"
  cp "$full_bleed_source" "$plain_master"
else
  magick "$trimmed_source" \
    -background none \
    -alpha on \
    -resize "${subject_size}x${subject_size}" \
    -gravity center \
    "$subject_master"

  magick "$subject_master" \
    -background none \
    -gravity center \
    -extent 1024x1024 \
    "$subject_canvas"
  cp "$subject_canvas" "$territory_master"

  magick "$subject_master" \
    -alpha extract \
    -blur 0x10 \
    -level 0,45% \
    "$shadow_alpha"

  magick -size 1024x1024 xc:none \
    \( "$shadow_alpha" -background none -gravity center -extent 1024x1024 \) \
    -compose CopyOpacity -composite \
    "$shadow_master"

  magick "$shadow_master" \
    -fill "rgba(0,0,0,0.22)" -colorize 100 \
    "$shadow_master"

  magick "$subject_canvas" \
    "$shadow_master" \
    -compose DstOver -composite \
    -sharpen 0x0.6 \
    -contrast-stretch 2%x2% \
    -gravity center \
    "$plain_master"
fi

cp "$territory_master" "$apple_source"

if [ "$use_squircle" -eq 1 ]; then
  magick -size "${apple_mask_canvas_size}x${apple_mask_canvas_size}" xc:white \
    -alpha set -channel alpha \
    -fx "pow(abs(((i+0.5)-${apple_mask_canvas_center})/${apple_mask_canvas_radius}),${apple_superellipse_exponent}) + pow(abs(((j+0.5)-${apple_mask_canvas_center})/${apple_mask_canvas_radius}),${apple_superellipse_exponent}) <= 1 ? 1 : 0" \
    +channel \
    "$apple_mask_source"
  magick "$apple_mask_source" \
    -filter Lanczos \
    -resize 1024x1024 \
    "$apple_mask"
  magick "$apple_source" -alpha set -alpha extract "$apple_alpha"
  magick "$apple_mask" -alpha extract "$apple_mask_alpha"
  magick "$apple_alpha" "$apple_mask_alpha" \
    -compose Multiply -composite \
    "$apple_alpha"
  magick "$apple_source" "$apple_alpha" \
    -alpha off -compose CopyOpacity -composite \
    "$apple_base"
  cp "$apple_base" "$primary_master"
else
  cp "$territory_master" "$apple_base"
  cp "$territory_master" "$primary_master"
fi

cp "$primary_master" "$assets_dir/forge-icon.png"
cp "$territory_master" "$meta_dir/territory-master.png"
cp "$plain_master" "$meta_dir/plain-master.png"
cp "$apple_base" "$meta_dir/apple-master.png"
for existing_original in "$meta_dir"/original-source.*; do
  [ -f "$existing_original" ] || continue
  [ "$existing_original" = "$stored_original" ] || rm -f "$existing_original"
done
input_canonical=$(canonical_path "$input_image" || true)
stored_canonical=$(canonical_path "$stored_original" || true)
if [ "$input_canonical" != "$stored_canonical" ]; then
  cp "$input_image" "$stored_original"
fi

rm -rf "$macos_dir/iconset.iconset"
iconset_dir="$macos_dir/iconset.iconset"
mkdir -p "$iconset_dir"
for size in 16 32 64 128 256 512; do
  # macOS now visibly jails square icon masters inside the appplate, so keep
  # the platform-specific iconset on the composed Apple-ready master.
  magick "$apple_base" -resize "${size}x${size}" "$iconset_dir/icon_${size}x${size}.png"
  magick "$apple_base" -resize "$((size * 2))x$((size * 2))" "$iconset_dir/icon_${size}x${size}@2x.png"
done
if command -v iconutil >/dev/null 2>&1; then
  iconutil -c icns "$iconset_dir" -o "$macos_dir/forge.icns" >/dev/null 2>&1 || true
fi

for size in 16 32 48 64 128 256 512; do
  out_dir="$linux_dir/${size}x${size}"
  mkdir -p "$out_dir"
  magick "$plain_master" -resize "${size}x${size}" "$out_dir/forge-icon.png"
done

android_resize() {
  size=$1
  folder=$2
  mkdir -p "$android_dir/$folder"
  magick "$primary_master" -resize "${size}x${size}" "$android_dir/$folder/ic_launcher.png"
  magick "$primary_master" -resize "${size}x${size}" "$android_dir/$folder/ic_launcher_round.png"
}

android_resize 48 mipmap-mdpi
android_resize 72 mipmap-hdpi
android_resize 96 mipmap-xhdpi
android_resize 144 mipmap-xxhdpi
android_resize 192 mipmap-xxxhdpi

# Keep the artwork unmasked: Android owns the launcher shape. Map the square
# into the central 72dp viewport of its 108dp adaptive layer.
mkdir -p "$android_dir/drawable-nodpi" "$android_dir/drawable" "$android_dir/mipmap-anydpi-v26"
magick "$input_image" -auto-orient -background none -alpha on \
  -resize 1024x1024 -gravity center -extent 1024x1024 \
  "$android_dir/drawable-nodpi/ic_launcher_artwork.png"
android_background='#FFFFFF'
if [ "$full_bleed_mode" -eq 1 ]; then
  android_background=$(magick "$input_image" -auto-orient -alpha off -depth 8 \
    -format '#%[hex:p{0,0}]' info:)
fi
cat > "$android_dir/drawable/ic_launcher_background.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
  <solid android:color="$android_background" />
</shape>
XML
cat > "$android_dir/drawable/ic_launcher_foreground.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<inset xmlns:android="http://schemas.android.com/apk/res/android" android:inset="16.666667%">
  <bitmap android:src="@drawable/ic_launcher_artwork" android:gravity="fill" android:filter="true" />
</inset>
XML
cat > "$android_dir/mipmap-anydpi-v26/ic_launcher.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
  <background android:drawable="@drawable/ic_launcher_background" />
  <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
XML
cp "$android_dir/mipmap-anydpi-v26/ic_launcher.xml" "$android_dir/mipmap-anydpi-v26/ic_launcher_round.xml"

# iOS applies its own mask and requires an opaque square, unlike macOS.
ios_master="$tmp_dir/ios-master.png"
if [ "$full_bleed_mode" -eq 1 ]; then
  magick "$input_image" -auto-orient -resize 1024x1024 \
    -background white -gravity center -extent 1024x1024 -alpha remove -alpha off "$ios_master"
else
  magick "$territory_master" -background white -alpha remove -alpha off "$ios_master"
fi

ios_icon() {
  point=$1
  scale=$2
  idiom=$3
  filename=$4
  pixels=$(awk "BEGIN { printf \"%d\", ($point * $scale) + 0.5 }")
  magick "$ios_master" -resize "${pixels}x${pixels}" "$ios_dir/$filename"
  printf '      {\n'
  printf '        "size": "%sx%s",\n' "$point" "$point"
  printf '        "idiom": "%s",\n' "$idiom"
  printf '        "filename": "%s",\n' "$filename"
  printf '        "scale": "%sx"\n' "$scale"
  printf '      }'
}

{
  printf '{\n'
  printf '  "images" : [\n'
  ios_icon 20 2 iphone "icon-20@2x.png"; printf ',\n'
  ios_icon 20 3 iphone "icon-20@3x.png"; printf ',\n'
  ios_icon 29 2 iphone "icon-29@2x.png"; printf ',\n'
  ios_icon 29 3 iphone "icon-29@3x.png"; printf ',\n'
  ios_icon 40 2 iphone "icon-40@2x.png"; printf ',\n'
  ios_icon 40 3 iphone "icon-40@3x.png"; printf ',\n'
  ios_icon 60 2 iphone "icon-60@2x.png"; printf ',\n'
  ios_icon 60 3 iphone "icon-60@3x.png"; printf ',\n'
  ios_icon 20 1 ipad "icon-20@1x-ipad.png"; printf ',\n'
  ios_icon 20 2 ipad "icon-20@2x-ipad.png"; printf ',\n'
  ios_icon 29 1 ipad "icon-29@1x-ipad.png"; printf ',\n'
  ios_icon 29 2 ipad "icon-29@2x-ipad.png"; printf ',\n'
  ios_icon 40 1 ipad "icon-40@1x-ipad.png"; printf ',\n'
  ios_icon 40 2 ipad "icon-40@2x-ipad.png"; printf ',\n'
  ios_icon 76 1 ipad "icon-76@1x-ipad.png"; printf ',\n'
  ios_icon 76 2 ipad "icon-76@2x-ipad.png"; printf ',\n'
  ios_icon 83.5 2 ipad "icon-83.5@2x-ipad.png"; printf ',\n'
  ios_icon 1024 1 ios-marketing "icon-1024.png"; printf '\n'
  printf '  ],\n'
  printf '  "info" : {\n'
  printf '    "author" : "wizardry",\n'
  printf '    "version" : 1\n'
  printf '  }\n'
  printf '}\n'
} > "$ios_dir/Contents.json"

for size in 32 64 180 192 512; do
  magick "$primary_master" -resize "${size}x${size}" "$web_dir/icon-${size}.png"
done
cp "$web_dir/icon-32.png" "$web_dir/favicon.png"
cp "$web_dir/icon-180.png" "$web_dir/apple-touch-icon.png"

cat > "$meta_dir/icon-settings.conf" <<CONF
generator=wizardry-forge-icon-pipeline
squircle=$use_squircle
full_bleed=$full_bleed_mode
master=assets/forge-icon.png
territory_master=assets/icons/meta/territory-master.png
plain_master=assets/icons/meta/plain-master.png
apple_master=assets/icons/meta/apple-master.png
original_source=$stored_original_rel
CONF

printf 'icon=%s\n' "$assets_dir/forge-icon.png"
printf 'status=%s\n' "updated"
printf 'squircle=%s\n' "$use_squircle"
printf 'macos_icns=%s\n' "$macos_dir/forge.icns"
printf 'linux_dir=%s\n' "$linux_dir"
printf 'android_dir=%s\n' "$android_dir"
printf 'ios_dir=%s\n' "$ios_dir"
printf 'web_dir=%s\n' "$web_dir"
