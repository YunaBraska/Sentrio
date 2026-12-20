#!/bin/sh
set -eu

test "$#" = 1

executable_name='Sentrio'
app_name=${MACOS_APP_NAME:-Sentrio}
version=$1
build_version=${MACOS_BUILD_VERSION:-${version}}
script_dir=$(CDPATH= cd "$(dirname "$0")/.." && pwd)

distribution=${SENTRIO_DISTRIBUTION:-direct}
case "$distribution" in
  app-store)
    sh "$script_dir/scripts/validate-app-store-version.sh" "$version" "$build_version"
    default_dist_dir='dist-app-store'
    build_prefix='.build-app-store-release'
    signing_identity=${MACOS_APP_STORE_APPLICATION_IDENTITY:--}
    entitlements="$script_dir/scripts/Sentrio-AppStore.entitlements"
    export SENTRIO_APP_STORE=1
    ;;
  direct)
    default_dist_dir='dist'
    build_prefix='.build-release'
    signing_identity=${MACOS_SIGNING_IDENTITY:--}
    entitlements="$script_dir/scripts/Sentrio.entitlements"
    ;;
  *)
    printf '%s\n' "Unsupported SENTRIO_DISTRIBUTION: $distribution" >&2
    exit 2
    ;;
esac

dist_dir=${MACOS_DIST_DIR:-${default_dist_dir}}
app_dir="${dist_dir}/${app_name}.app"
contents_dir="${app_dir}/Contents"
bundle_identifier=${MACOS_BUNDLE_IDENTIFIER:-com.sentrio.app}
installer_identity=${MACOS_APP_STORE_INSTALLER_IDENTITY:-}
notary_profile=${MACOS_NOTARY_PROFILE:-}
update_private_key=${MACOS_UPDATE_PRIVATE_KEY:-}
update_public_key=${MACOS_UPDATE_PUBLIC_KEY:-}

run_swift_package_command() {
  if [ "${distribution}" = 'app-store' ]; then
    "${script_dir}/scripts/with-preserved-package-resolution.sh" "$@"
  else
    "$@"
  fi
}

if [ "${distribution}" = 'direct' ] && { [ -n "${update_public_key}" ] || [ -n "${update_private_key}" ]; }; then
  test -n "${update_public_key}"
  test -n "${update_private_key}"
fi

rm -rf "${dist_dir}" "${build_prefix}-arm64" "${build_prefix}-x86_64"
mkdir -p "${contents_dir}/MacOS" "${contents_dir}/Resources"

run_swift_package_command swift build -c release --arch arm64 --product "${executable_name}" --scratch-path "${build_prefix}-arm64"
run_swift_package_command swift build -c release --arch x86_64 --product "${executable_name}" --scratch-path "${build_prefix}-x86_64"
arm64_bin=$(run_swift_package_command swift build -c release --arch arm64 --product "${executable_name}" --scratch-path "${build_prefix}-arm64" --show-bin-path)
x86_64_bin=$(run_swift_package_command swift build -c release --arch x86_64 --product "${executable_name}" --scratch-path "${build_prefix}-x86_64" --show-bin-path)
lipo -create \
  -output "${contents_dir}/MacOS/${executable_name}" \
  "${arm64_bin}/${executable_name}" \
  "${x86_64_bin}/${executable_name}"
lipo -info "${contents_dir}/MacOS/${executable_name}"

if [ "${distribution}" = 'direct' ]; then
  install_name_tool -add_rpath '@executable_path/../Frameworks' "${contents_dir}/MacOS/${executable_name}"
  sparkle_framework=$(find "${build_prefix}-arm64" -type d -name 'Sparkle.framework' -print -quit)
  test -n "${sparkle_framework}"
  mkdir -p "${contents_dir}/Frameworks"
  ditto "${sparkle_framework}" "${contents_dir}/Frameworks/Sparkle.framework"
fi

find "$arm64_bin" -maxdepth 1 -type d -name '*.bundle' -exec cp -R {} "$contents_dir/Resources/" \;
iconset=$(mktemp -d)
trap 'rm -rf "$iconset"' 0 HUP INT TERM
sh "$script_dir/scripts/package-resources.sh" "$contents_dir" "$arm64_bin" "$iconset" \
  "$bundle_identifier" "$version" "$build_version"
info="$contents_dir/Info.plist"
plutil -replace CFBundleName -string "$app_name" "$info"
plutil -replace NSHumanReadableCopyright -string "© $(date +%Y) Yuna Braska" "$info"
plutil -replace NSMicrophoneUsageDescription -string 'Sentrio uses the microphone input level to show a live activity indicator next to your input device.' "$info"
if [ "$distribution" = app-store ]; then
  cp "$script_dir/scripts/container-migration.plist" "$contents_dir/Resources/"
elif [ -n "$update_public_key" ]; then
  plutil -insert SUFeedURL -string "https://github.com/YunaBraska/Sentrio/releases/latest/download/appcast${MACOS_UPDATE_BRIDGE_SIGNER:+-v2}.xml" "$info"
  plutil -insert SUPublicEDKey -string "$update_public_key" "$info"
  plutil -insert SUEnableAutomaticChecks -bool true "$info"
  plutil -insert SUAutomaticallyUpdate -bool false "$info"
  plutil -insert SUVerifyUpdateBeforeExtraction -bool true "$info"
  plutil -insert SURequireSignedFeed -bool true "$info"
fi


if [ "${signing_identity}" = '-' ]; then
  codesign --force --deep --entitlements "${entitlements}" --sign - --timestamp=none "${app_dir}"
elif [ "${distribution}" = 'app-store' ]; then
  codesign --force --entitlements "${entitlements}" ${MACOS_SIGNING_KEYCHAIN:+--keychain "$MACOS_SIGNING_KEYCHAIN"} --sign "${signing_identity}" --timestamp "${app_dir}"
else
  codesign --force --deep --entitlements "${entitlements}" --options runtime ${MACOS_SIGNING_KEYCHAIN:+--keychain "$MACOS_SIGNING_KEYCHAIN"} --sign "${signing_identity}" --timestamp "${app_dir}"
fi
codesign --verify --deep --verbose=2 "${app_dir}"

if [ "${distribution}" = 'app-store' ]; then
  if [ -n "${installer_identity}" ]; then
    productbuild \
      --component "${app_dir}" /Applications \
      ${MACOS_SIGNING_KEYCHAIN:+--keychain "$MACOS_SIGNING_KEYCHAIN"} --sign "${installer_identity}" \
      "${dist_dir}/${app_name}-${version}.pkg"
  fi
  exit 0
fi

if [ -n "${notary_profile}" ]; then
  ditto -c -k --sequesterRsrc --keepParent "${app_dir}" "${iconset}/${app_name}-notary.zip"
  xcrun notarytool submit "${iconset}/${app_name}-notary.zip" ${MACOS_SIGNING_KEYCHAIN:+--keychain "$MACOS_SIGNING_KEYCHAIN"} --keychain-profile "${notary_profile}" --wait --timeout 90m
  xcrun stapler staple "${app_dir}"
  xcrun stapler validate "${app_dir}"
fi

ditto -c -k --sequesterRsrc --keepParent "${app_dir}" "${dist_dir}/${app_name}-${version}.zip"
dmg_stage=$(mktemp -d)
trap 'rm -rf "${iconset}" "${dmg_stage}"' 0 HUP INT TERM
cp -R "${app_dir}" "${dmg_stage}/"
ln -s /Applications "${dmg_stage}/Applications"
dmg="${dist_dir}/${app_name}-${version}.dmg"
hdiutil create -volname "${app_name}" -srcfolder "${dmg_stage}" -ov -format UDZO "$dmg"
hdiutil verify "$dmg"
if [ "$signing_identity" != '-' ]; then
  # Sparkle verifies the disk image itself before extraction during key rotation.
  codesign --force ${MACOS_SIGNING_KEYCHAIN:+--keychain "$MACOS_SIGNING_KEYCHAIN"} --sign "$signing_identity" --timestamp "$dmg"
  codesign --verify --strict "$dmg"
fi
if [ -n "${notary_profile}" ]; then
  xcrun notarytool submit "$dmg" ${MACOS_SIGNING_KEYCHAIN:+--keychain "$MACOS_SIGNING_KEYCHAIN"} --keychain-profile "${notary_profile}" --wait --timeout 90m
  xcrun stapler staple "$dmg"
  xcrun stapler validate "$dmg"
fi

if [ -n "${update_public_key}" ]; then
  update_stage=$(mktemp -d)
  update_key="${update_stage}/private-key"
  trap 'rm -rf "${iconset}" "${dmg_stage}" "${update_stage}"' 0 HUP INT TERM
  (umask 077; printf '%s' "${update_private_key}" > "${update_key}")
  generate_appcast=$(find "${build_prefix}-arm64" -type f -name generate_appcast -print -quit)
  sign_update=$(find "${build_prefix}-arm64" -type f -name sign_update -print -quit)
  test -n "${generate_appcast}"
  test -n "${sign_update}"
  cp "$dmg" "${update_stage}/"
  "${generate_appcast}" --ed-key-file "${update_key}" --download-url-prefix "${MACOS_UPDATE_DOWNLOAD_URL_PREFIX:-https://github.com/YunaBraska/Sentrio/releases/download/${version}/}" --maximum-versions 1 --disable-signing-warning -o "${dist_dir}/appcast.xml" "${update_stage}"
  "${sign_update}" --ed-key-file "${update_key}" "${dist_dir}/appcast.xml" --disable-signing-warning
  "${sign_update}" --ed-key-file "${update_key}" --verify "${dist_dir}/appcast.xml"
  if [ -n "${MACOS_UPDATE_BRIDGE_SIGNER:-}" ]; then
    cp "$sign_update" "$MACOS_UPDATE_BRIDGE_SIGNER"
  fi
fi
