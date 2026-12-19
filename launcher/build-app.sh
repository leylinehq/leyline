#!/bin/zsh
# Builds Leyline.app from the Swift package and the leyline CLI.
#   ./build-app.sh            → build/Leyline.app
#   ./build-app.sh --install  → also copies it to ~/Applications and links `leyline` into ~/.local/bin
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail
HERE=${0:A:h}
REPO=${HERE:h}
OUT=$HERE/build/Leyline.app
VERSION=0.3.0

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

codesign --force --sign - "$OUT/Contents/Resources/leyline" 2>/dev/null || true
codesign --force --sign - "$OUT"
echo "built: $OUT"

if [[ ${1:-} == --install ]]; then
  mkdir -p "$HOME/Applications"
  rm -rf "$HOME/Applications/Leyline.app"
  cp -R "$OUT" "$HOME/Applications/Leyline.app"
  echo "installed: $HOME/Applications/Leyline.app"
  # Put the command on your PATH (add ~/.local/bin to PATH if it isn't there) and its completion in place.
  mkdir -p "$HOME/.local/bin" "$HOME/.local/share/zsh/site-functions"
  ln -sfn "$HOME/Applications/Leyline.app/Contents/Resources/leyline" "$HOME/.local/bin/leyline"
  ln -sfn "$HOME/Applications/Leyline.app/Contents/Resources/_leyline" "$HOME/.local/share/zsh/site-functions/_leyline"
  echo "command: $HOME/.local/bin/leyline"
fi
