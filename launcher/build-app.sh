#!/bin/zsh
# Builds Leyline.app from the Swift package and the leyline CLI.
#   ./build-app.sh            → build/Leyline.app
#   ./build-app.sh --install [folder]  → also copies it to ~/Applications (or the folder, such as /Applications)
#                                         and links `leyline` into ~/.local/bin
#   ./build-app.sh --notarize            → also notarizes and staples it (needs a Developer ID; see below)
#
# Signing: with a "Developer ID Application" certificate in your keychain (or LEYLINE_SIGN_IDENTITY set
# to one), the app is signed with it under the hardened runtime. macOS then knows it as the same app
# from build to build, so the microphone, camera and folder permissions you grant stay granted.
# Without one it's signed ad hoc, and macOS asks again after every build. LEYLINE_SIGN_IDENTITY=-
# forces ad hoc.
# Notarizing: save your credentials once with `xcrun notarytool store-credentials leyline-notary ...`
# (or set LEYLINE_NOTARY_PROFILE to the profile's name).
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail
HERE=${0:A:h}
REPO=${HERE:h}
OUT=$HERE/build/Leyline.app
VERSION=0.3.0
INSTALL="" DEST="" NOTARIZE=""
while (( $# )); do
  case $1 in
    --install) INSTALL=1; if [[ ${2:-} != (|-*) ]]; then DEST=$2; shift; fi ;;
    --notarize) NOTARIZE=1 ;;
    *) echo "build-app: unknown option $1 (use --install [folder], --notarize)" >&2; exit 64 ;;
  esac
  shift
done

cd "$HERE/app"
swift build -c release
BIN=$(swift build -c release --show-bin-path)/Leyline

rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
cp "$BIN" "$OUT/Contents/MacOS/Leyline"
cp "$HERE/cli/leyline" "$OUT/Contents/Resources/leyline"
chmod +x "$OUT/Contents/Resources/leyline"
cp "$HERE/cli/_leyline" "$OUT/Contents/Resources/_leyline"
cp "$HERE/cli/fixes.json" "$OUT/Contents/Resources/fixes.json"
cp "$REPO/brand/icon/Leyline.icns" "$OUT/Contents/Resources/Leyline.icns"
# Translations: the String Catalog compiles to <language>.lproj/Localizable.strings.
xcrun xcstringstool compile "$HERE/app/Localization/Localizable.xcstrings" --output-directory "$OUT/Contents/Resources" >/dev/null
LANGS=$(cd "$OUT/Contents/Resources" && print -l *.lproj(N) | sed 's/\.lproj$//; s|.*|    <string>&</string>|')

cat > "$OUT/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleExecutable</key><string>Leyline</string>
  <key>CFBundleIconFile</key><string>Leyline</string>
  <key>CFBundleIdentifier</key><string>org.leyline.Leyline</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>Leyline</string>
  <key>CFBundleDisplayName</key><string>Leyline</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.games</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSMultipleInstancesProhibited</key><true/>
  <!-- Games launched from Leyline count as Leyline for macOS privacy. Without these strings
       macOS aborts a game the moment it opens the mic (voice chat) or camera, and under Wine
       that abort becomes a freeze. -->
  <key>NSMicrophoneUsageDescription</key><string>Games you play through Leyline use the microphone for voice chat.</string>
  <key>NSCameraUsageDescription</key><string>Games you play through Leyline may use the camera.</string>
  <key>NSAppleEventsUsageDescription</key><string>Leyline asks Finder to move bottles and old versions to the Trash.</string>
  <key>NSHumanReadableCopyright</key><string>Leyline is free software under the GPL-3.0-or-later.</string>
  <key>CFBundleLocalizations</key>
  <array>
    <string>en</string>
$LANGS
  </array>
  <!-- Windows programs, installers and shortcuts open in a bottle (leyline start). -->
  <key>CFBundleDocumentTypes</key>
  <array>
    <dict>
      <key>CFBundleTypeName</key><string>Windows program</string>
      <key>CFBundleTypeRole</key><string>Viewer</string>
      <key>LSHandlerRank</key><string>Alternate</string>
      <key>LSItemContentTypes</key>
      <array>
        <string>com.microsoft.windows-executable</string>
        <string>com.microsoft.windows-dynamic-link-library</string>
      </array>
      <key>CFBundleTypeExtensions</key>
      <array><string>exe</string><string>com</string><string>bat</string></array>
    </dict>
    <dict>
      <key>CFBundleTypeName</key><string>Windows installer</string>
      <key>CFBundleTypeRole</key><string>Viewer</string>
      <key>LSHandlerRank</key><string>Alternate</string>
      <key>CFBundleTypeExtensions</key>
      <array><string>msi</string><string>msp</string></array>
    </dict>
    <dict>
      <key>CFBundleTypeName</key><string>Windows shortcut</string>
      <key>CFBundleTypeRole</key><string>Viewer</string>
      <key>LSHandlerRank</key><string>Owner</string>
      <key>CFBundleTypeExtensions</key>
      <array><string>lnk</string></array>
    </dict>
  </array>
</dict>
</plist>
PLIST

IDENTITY=${LEYLINE_SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null |
  awk -F'"' '/Developer ID Application:/ { print $2; exit }')}
if [[ -n $IDENTITY && $IDENTITY != - ]]; then
  codesign --force --timestamp --sign "$IDENTITY" "$OUT/Contents/Resources/leyline"
  codesign --force --timestamp --options runtime --entitlements "$HERE/app/Leyline.entitlements" \
    --sign "$IDENTITY" "$OUT"
  echo "signed: $IDENTITY"
else
  [[ -n $NOTARIZE ]] && { echo "build-app: notarizing needs a Developer ID Application certificate" >&2; exit 1; }
  codesign --force --sign - "$OUT/Contents/Resources/leyline" 2>/dev/null || true
  codesign --force --sign - "$OUT"
  echo "signed ad hoc (no Developer ID certificate found): macOS will ask for permissions again after each build"
fi
codesign --verify --deep --strict "$OUT"
echo "built: $OUT"

if [[ -n $NOTARIZE ]]; then
  PROFILE=${LEYLINE_NOTARY_PROFILE:-leyline-notary}
  ZIP=$HERE/build/Leyline-notarize.zip
  rm -f "$ZIP"
  /usr/bin/ditto -c -k --keepParent "$OUT" "$ZIP"
  echo "notarizing (this takes a few minutes)..."
  xcrun notarytool submit "$ZIP" --keychain-profile "$PROFILE" --wait || {
    echo "build-app: notarizing failed. If the profile isn't saved yet:" >&2
    echo "  xcrun notarytool store-credentials $PROFILE --apple-id <you@example.com> --team-id <TEAM>" >&2
    exit 1; }
  xcrun stapler staple "$OUT"
  rm -f "$ZIP"
  spctl --assess --type execute -vv "$OUT"
  echo "notarized: $OUT"
fi

if [[ -n $INSTALL ]]; then
  DEST=${DEST:-$HOME/Applications}
  mkdir -p "$DEST"
  [[ -w $DEST ]] || { echo "build-app: can't write to $DEST" >&2; exit 1; }
  APP="$DEST/Leyline.app"
  rm -rf "$APP"
  cp -R "$OUT" "$APP"
  echo "installed: $APP"
  # Put the command on your PATH (add ~/.local/bin to PATH if it isn't there) and its completion in place.
  mkdir -p "$HOME/.local/bin" "$HOME/.local/share/zsh/site-functions"
  ln -sfn "$APP/Contents/Resources/leyline" "$HOME/.local/bin/leyline"
  ln -sfn "$APP/Contents/Resources/_leyline" "$HOME/.local/share/zsh/site-functions/_leyline"
  echo "command: $HOME/.local/bin/leyline"
fi
