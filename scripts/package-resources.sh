#!/bin/sh
set -eu

root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
resources="$1/Resources"
binary_dir=$2
icons="$3/AppIcon.iconset"

for metadata in "$binary_dir"/*.appintents/Metadata.appintents; do
  [ -d "$metadata" ] || continue
  cp -R "$metadata" "$resources/"
done
for strings in "$resources"/*.bundle/Contents/Resources/*.lproj/InfoPlist.strings; do
  [ -f "$strings" ] || continue
  locale=${strings%/*}
  mkdir -p "$resources/${locale##*/}"
  cp "$strings" "$resources/${locale##*/}/"
done
cp "$root/scripts/PrivacyInfo.xcprivacy" "$resources/"
printf 'APPL????' > "$1/PkgInfo"

source_dir="$root/Assets.xcassets/AppIcon.appiconset"
mkdir -p "$icons"
for size in 16 32 128 256 512; do
  cp "$source_dir/$size-mac.png" "$icons/icon_${size}x${size}.png"
  cp "$source_dir/$((size * 2))-mac.png" "$icons/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$icons" -o "$resources/AppIcon.icns"

info="$1/Info.plist"
cp "$root/scripts/Sentrio-AppStore-Info.plist" "$info"
plutil -replace CFBundleIdentifier -string "$4" "$info"
plutil -replace CFBundleURLTypes.0.CFBundleURLName -string "$4.busylight" "$info"
plutil -replace CFBundleShortVersionString -string "$5" "$info"
plutil -replace CFBundleVersion -string "$6" "$info"
