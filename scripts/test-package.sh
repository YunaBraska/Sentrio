#!/bin/sh
set -eu

case "${0##*/}" in
  swift)
    printf 'swift app_store=%s %s\n' "${SENTRIO_APP_STORE:-0}" "$*" >> "${PACKAGE_TEST_LOG}"
    show_bin_path=false
    while [ "$#" -gt 0 ]; do
      if [ "$1" = '--scratch-path' ]; then
        shift
        scratch=$1
      elif [ "$1" = '--show-bin-path' ]; then
        show_bin_path=true
      fi
      shift
    done
    mkdir -p "${scratch}/out/Products/Release/Sentrio_SentrioCore.bundle/Contents/Resources/en.lproj"
    mkdir -p "${scratch}/artifacts/sparkle/Sparkle/bin" "${scratch}/artifacts/sparkle/Sparkle/Sparkle.framework"
    cat > "${scratch}/artifacts/sparkle/Sparkle/bin/generate_appcast" <<'EOF'
#!/bin/sh
set -eu
output=''
while [ "$#" -gt 0 ]; do
  case "$1" in
    -o)
      shift
      output=$1
      ;;
  esac
  shift
done
test -n "${output}"
printf 'appcast %s\n' "${output}" >> "${PACKAGE_TEST_LOG}"
touch "${output}"
EOF
    cat > "${scratch}/artifacts/sparkle/Sparkle/bin/sign_update" <<'EOF'
#!/bin/sh
set -eu
printf 'verify appcast\n' >> "${PACKAGE_TEST_LOG}"
EOF
    chmod +x "${scratch}/artifacts/sparkle/Sparkle/bin/generate_appcast" "${scratch}/artifacts/sparkle/Sparkle/bin/sign_update"
    touch "${scratch}/out/Products/Release/Sentrio" \
      "${scratch}/out/Products/Release/Sentrio_SentrioCore.bundle/Contents/Resources/en.lproj/Localizable.strings" \
      "${scratch}/out/Products/Release/Sentrio_SentrioCore.bundle/Contents/Resources/en.lproj/InfoPlist.strings"
    if [ "${show_bin_path}" = true ]; then
      printf '%s\n' "${scratch}/out/Products/Release"
    fi
    exit
    ;;
  lipo)
    if [ "$1" = '-create' ]; then
      test -f "$4"
      test -f "$5"
      touch "$3"
    fi
    exit
    ;;
  install_name_tool)
    printf 'rpath %s\n' "$*" >> "${PACKAGE_TEST_LOG}"
    exit
    ;;
  iconutil)
    for size in 16 32 128 256 512; do
      test -s "$3/icon_${size}x${size}.png"
      test -s "$3/icon_${size}x${size}@2x.png"
    done
    while [ "$#" -gt 0 ]; do
      if [ "$1" = '-o' ]; then
        shift
        touch "$1"
        break
      fi
      shift
    done
    exit
    ;;
  codesign)
    printf 'codesign %s\n' "$*" >> "${PACKAGE_TEST_LOG}"
    exit
    ;;
  ditto)
    if [ "$#" = 2 ]; then
      mkdir -p "$2"
      exit
    fi
    printf 'zip %s\n' "$6" >> "${PACKAGE_TEST_LOG}"
    touch "$6"
    exit
    ;;
  hdiutil)
    if [ "$1" = 'create' ]; then
      for last do :; done
      touch "${last}"
    fi
    exit
    ;;
  xcrun)
    printf '%s\n' "$*" >> "${PACKAGE_TEST_LOG}"
    if [ "${PACKAGE_TEST_FAIL:-}" = 'true' ] && [ "$1" = 'notarytool' ]; then
      exit 1
    fi
    exit
    ;;
  productbuild)
    for last do :; done
    printf 'productbuild %s\n' "$*" >> "${PACKAGE_TEST_LOG}"
    touch "${last}"
    exit
    ;;
esac

root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.device.audio-input' "${root}/scripts/Sentrio.entitlements")" = true
test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.device.camera' "${root}/scripts/Sentrio.entitlements")" = true
test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.app-sandbox' "${root}/scripts/Sentrio-AppStore.entitlements")" = true
test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.device.audio-input' "${root}/scripts/Sentrio-AppStore.entitlements")" = true
test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.device.camera' "${root}/scripts/Sentrio-AppStore.entitlements")" = true
test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.device.bluetooth' "${root}/scripts/Sentrio-AppStore.entitlements")" = true
test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.device.usb' "${root}/scripts/Sentrio-AppStore.entitlements")" = true
test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.files.user-selected.read-write' "${root}/scripts/Sentrio-AppStore.entitlements")" = true
test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.network.server' "${root}/scripts/Sentrio-AppStore.entitlements")" = true
tmp=$(mktemp -d)
trap 'rm -rf "${tmp}"' 0 HUP INT TERM
mkdir -p "${tmp}/bin" "${tmp}/work"
for command in swift lipo install_name_tool iconutil codesign ditto hdiutil xcrun productbuild; do
  ln -s "${root}/scripts/test-package.sh" "${tmp}/bin/${command}"
done
export PACKAGE_TEST_LOG="${tmp}/events"
export PATH="${tmp}/bin:${PATH}"

cd "${tmp}/work"
export MACOS_SIGNING_IDENTITY='-'
sh "${root}/scripts/package.sh" 2026.11.12-SNAPSHOT
test -f dist/Sentrio-2026.11.12-SNAPSHOT.zip
info=dist/Sentrio.app/Contents/Info.plist
test "$(plutil -extract CFBundleShortVersionString raw -o - "$info")" = 2026.11.12-SNAPSHOT
test "$(plutil -extract CFBundleIdentifier raw -o - "$info")" = com.sentrio.app
test "$(plutil -extract CFBundleURLTypes.0.CFBundleURLName raw -o - "$info")" = com.sentrio.app.busylight
: > "${PACKAGE_TEST_LOG}"
unset MACOS_SIGNING_IDENTITY

export SENTRIO_DISTRIBUTION='app-store'
if sh "${root}/scripts/package.sh" 1.2; then
  printf '%s\n' 'App Store packaging accepted an invalid marketing version.' >&2
  exit 1
fi
MACOS_BUILD_VERSION='1.2.3.4'
export MACOS_BUILD_VERSION
if sh "${root}/scripts/package.sh" 1.2.3; then
  printf '%s\n' 'App Store packaging accepted an invalid build version.' >&2
  exit 1
fi
unset MACOS_BUILD_VERSION SENTRIO_DISTRIBUTION

export MACOS_SIGNING_IDENTITY='test identity'
export MACOS_NOTARY_PROFILE='test profile'
export MACOS_SIGNING_KEYCHAIN="$tmp/job signing.keychain-db"
export MACOS_UPDATE_PRIVATE_KEY='AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA='
export MACOS_UPDATE_PUBLIC_KEY='AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA='
sh "${root}/scripts/package.sh" 1.2.3

grep -F -- "--keychain $MACOS_SIGNING_KEYCHAIN " "$PACKAGE_TEST_LOG" | grep -q '^codesign '
test "$(grep -F -- "--keychain $MACOS_SIGNING_KEYCHAIN " "$PACKAGE_TEST_LOG" | grep -c '^notarytool submit ')" = 2
grep -q '^codesign .*--entitlements .*Sentrio.entitlements ' "${PACKAGE_TEST_LOG}"
grep -q '^rpath -add_rpath @executable_path/../Frameworks ' "${PACKAGE_TEST_LOG}"
grep -q '^notarytool submit .*\.zip .* --timeout 90m$' "${PACKAGE_TEST_LOG}"
grep -q '^notarytool submit .*\.dmg .* --timeout 90m$' "${PACKAGE_TEST_LOG}"
app_submission=$(grep -n '^notarytool submit .*\.zip ' "${PACKAGE_TEST_LOG}" | cut -d: -f1)
app_staple=$(grep -n '^stapler staple .*\.app$' "${PACKAGE_TEST_LOG}" | cut -d: -f1)
release_zip=$(grep -nF 'zip dist/Sentrio-1.2.3.zip' "${PACKAGE_TEST_LOG}" | cut -d: -f1)
dmg_sign=$(grep -nF "codesign --force --keychain $MACOS_SIGNING_KEYCHAIN --sign $MACOS_SIGNING_IDENTITY --timestamp dist/Sentrio-1.2.3.dmg" "$PACKAGE_TEST_LOG" | cut -d: -f1)
dmg_verify=$(grep -nF 'codesign --verify --strict dist/Sentrio-1.2.3.dmg' "$PACKAGE_TEST_LOG" | cut -d: -f1)
dmg_submission=$(grep -n '^notarytool submit .*\.dmg ' "${PACKAGE_TEST_LOG}" | cut -d: -f1)
dmg_staple=$(grep -n '^stapler staple .*\.dmg$' "${PACKAGE_TEST_LOG}" | cut -d: -f1)
test -n "${app_submission}"
test -n "${app_staple}"
test -n "${release_zip}"
test -n "$dmg_sign"
test -n "$dmg_verify"
test -n "${dmg_submission}"
test -n "${dmg_staple}"
test "${app_submission}" -lt "${app_staple}"
test "${app_staple}" -lt "${release_zip}"
test "$release_zip" -lt "$dmg_sign"
test "$dmg_sign" -lt "$dmg_verify"
test "$dmg_verify" -lt "$dmg_submission"
test "${dmg_submission}" -lt "${dmg_staple}"
grep -q '^stapler validate .*\.app$' "${PACKAGE_TEST_LOG}"
grep -q '^stapler validate .*\.dmg$' "${PACKAGE_TEST_LOG}"
test -f dist/Sentrio-1.2.3.zip
test -f dist/Sentrio-1.2.3.dmg
test -f dist/appcast.xml
test -d dist/Sentrio.app/Contents/Frameworks/Sparkle.framework
test -f dist/Sentrio.app/Contents/Resources/PrivacyInfo.xcprivacy
test ! -e dist/Sentrio.app/Contents/Resources/container-migration.plist
test -f dist/Sentrio.app/Contents/Resources/Sentrio_SentrioCore.bundle/Contents/Resources/en.lproj/Localizable.strings
test -f dist/Sentrio.app/Contents/Resources/en.lproj/InfoPlist.strings
grep -q '<string>public.app-category.utilities</string>' dist/Sentrio.app/Contents/Info.plist
grep -q '<key>SUFeedURL</key>' dist/Sentrio.app/Contents/Info.plist
grep -q '<string>AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=</string>' dist/Sentrio.app/Contents/Info.plist
grep -q '^appcast dist/appcast.xml$' "${PACKAGE_TEST_LOG}"
grep -q '^verify appcast$' "${PACKAGE_TEST_LOG}"
test "$(plutil -extract SUFeedURL raw -o - "$info")" = 'https://github.com/YunaBraska/Sentrio/releases/latest/download/appcast.xml'
MACOS_UPDATE_BRIDGE_SIGNER="$tmp/sign_update" sh "${root}/scripts/package.sh" 1.2.3
test -x "$tmp/sign_update"
test "$(plutil -extract SUFeedURL raw -o - "$info")" = 'https://github.com/YunaBraska/Sentrio/releases/latest/download/appcast-v2.xml'

: > "${PACKAGE_TEST_LOG}"
export PACKAGE_TEST_FAIL=true
if sh "${root}/scripts/package.sh" 1.2.3; then
  printf '%s\n' 'Packaging continued after notarization failed.' >&2
  exit 1
fi
test ! -f dist/Sentrio-1.2.3.zip
test ! -f dist/Sentrio-1.2.3.dmg
test ! -f dist/appcast.xml

: > "${PACKAGE_TEST_LOG}"
unset PACKAGE_TEST_FAIL MACOS_NOTARY_PROFILE MACOS_UPDATE_PRIVATE_KEY MACOS_UPDATE_PUBLIC_KEY
export MACOS_SIGNING_IDENTITY='-'
sh "${root}/scripts/package.sh" 1.2.3
test -f dist/Sentrio-1.2.3.zip
test -f dist/Sentrio-1.2.3.dmg
test ! -f dist/appcast.xml
if grep -q '<key>SUFeedURL</key>' dist/Sentrio.app/Contents/Info.plist; then
  printf '%s\n' 'An ad-hoc build configured automatic updates.' >&2
  exit 1
fi
if grep -Eq '^(notarytool|stapler|codesign .*\.dmg$)' "${PACKAGE_TEST_LOG}"; then
  printf '%s\n' 'An ad-hoc build attempted DMG signing or notarization.' >&2
  exit 1
fi

: > "${PACKAGE_TEST_LOG}"
export SENTRIO_DISTRIBUTION='app-store'
export MACOS_APP_STORE_APPLICATION_IDENTITY='test app store identity'
export MACOS_APP_STORE_INSTALLER_IDENTITY='test installer identity'
export MACOS_BUILD_VERSION='42'
sh "${root}/scripts/package.sh" 1.2.3
test -d dist-app-store/Sentrio.app
test -f dist-app-store/Sentrio-1.2.3.pkg
test -f dist-app-store/Sentrio.app/Contents/Resources/PrivacyInfo.xcprivacy
test -f dist-app-store/Sentrio.app/Contents/Resources/container-migration.plist
test -f dist-app-store/Sentrio.app/Contents/Resources/en.lproj/InfoPlist.strings
test ! -e dist-app-store/Sentrio.app/Contents/Frameworks/Sparkle.framework
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' dist-app-store/Sentrio.app/Contents/Info.plist)" = '1.2.3'
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' dist-app-store/Sentrio.app/Contents/Info.plist)" = '42'
grep -q '^codesign .*--entitlements .*Sentrio-AppStore.entitlements ' "${PACKAGE_TEST_LOG}"
grep -q '^productbuild .*dist-app-store/Sentrio-1.2.3.pkg$' "${PACKAGE_TEST_LOG}"
grep -q '^swift app_store=1 ' "${PACKAGE_TEST_LOG}"
if grep -q '<key>SUFeedURL</key>' dist-app-store/Sentrio.app/Contents/Info.plist; then
  printf '%s\n' 'An App Store build configured Sparkle updates.' >&2
  exit 1
fi
if grep -q '<key>NSAppleScriptEnabled</key>' dist-app-store/Sentrio.app/Contents/Info.plist; then
  printf '%s\n' 'An App Store build enabled unused AppleScript support.' >&2
  exit 1
fi
test "$(/usr/libexec/PlistBuddy -c 'Print :NSPrivacyAccessedAPITypes:0:NSPrivacyAccessedAPIType' dist-app-store/Sentrio.app/Contents/Resources/PrivacyInfo.xcprivacy)" = 'NSPrivacyAccessedAPICategoryUserDefaults'
test "$(/usr/libexec/PlistBuddy -c 'Print :NSPrivacyAccessedAPITypes:0:NSPrivacyAccessedAPITypeReasons:0' dist-app-store/Sentrio.app/Contents/Resources/PrivacyInfo.xcprivacy)" = 'CA92.1'
test "$(/usr/libexec/PlistBuddy -c 'Print :Move:0:0' dist-app-store/Sentrio.app/Contents/Resources/container-migration.plist)" = '${Library}/Preferences/com.sentrio.app.plist'
test "$(/usr/libexec/PlistBuddy -c 'Print :Move:0:1' dist-app-store/Sentrio.app/Contents/Resources/container-migration.plist)" = '${Library}/Preferences/${BundleId}.plist'
if grep -Eq '^(notarytool|stapler|rpath)' "${PACKAGE_TEST_LOG}"; then
  printf '%s\n' 'An App Store build used the direct-distribution pipeline.' >&2
  exit 1
fi
