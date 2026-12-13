#!/bin/zsh
# ./build.sh          build + install your own copy (~/Applications/GRE Calculator.app)
# ./build.sh dist     universal "Quant Calculator", signed + notarized if a Developer ID cert exists -> ../dist/Quant-Calculator-Mac.zip
set -e
cd "$(dirname "$0")"
MODE=${1:-local}
if [[ $MODE == dist ]]; then NAME="Quant Calculator"; ID=com.kendallwood.quantcalc; else NAME="GRE Calculator"; ID=com.kendall.grecalc; fi
VERSION=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' ../windows/src-tauri/tauri.conf.json | head -1)
BUILD=build; APP="$BUILD/$NAME.app"
rm -rf "$BUILD"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
if [[ $MODE == dist ]]; then
  swiftc -O -target arm64-apple-macos13 main.swift -o "$BUILD/arm64"
  swiftc -O -target x86_64-apple-macos13 main.swift -o "$BUILD/x86_64"
  lipo -create "$BUILD/arm64" "$BUILD/x86_64" -output "$APP/Contents/MacOS/QuantCalc"
  rm "$BUILD/arm64" "$BUILD/x86_64"
else
  swiftc -O main.swift -o "$APP/Contents/MacOS/QuantCalc"
fi
cp ../calc.html AppIcon.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>QuantCalc</string>
<key>CFBundleIdentifier</key><string>$ID</string>
<key>CFBundleName</key><string>$NAME</string>
<key>CFBundleDisplayName</key><string>$NAME</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>${VERSION:-1.0.0}</string>
<key>CFBundleVersion</key><string>${VERSION:-1.0.0}</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHumanReadableCopyright</key><string>Practice replica of the GRE on-screen calculator. Not affiliated with ETS.</string>
</dict></plist>
P
# Sign: Developer ID if this Mac has it (no warnings for others), else ad-hoc (your own copy).
DEVID=$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application:[^"]*\)".*/\1/p' | head -1)
if [[ $MODE == dist && -n $DEVID ]]; then
  codesign --force --options runtime --timestamp -s "$DEVID" "$APP"
else
  codesign -s - --force --deep "$APP"
fi
if [[ $MODE == dist ]]; then
  mkdir -p ../dist; ZIP=../dist/Quant-Calculator-Mac.zip; rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  if [[ -n $DEVID ]] && xcrun notarytool history --keychain-profile quantcalc >/dev/null 2>&1; then
    # one-time setup: xcrun notarytool store-credentials quantcalc --apple-id <email> --team-id H9RD8ZZXHD
    xcrun notarytool submit "$ZIP" --keychain-profile quantcalc --wait
    xcrun stapler staple "$APP"
    rm -f "$ZIP"; ditto -c -k --keepParent "$APP" "$ZIP"
    spctl -a -vv "$APP"
  else
    echo "NOTE: signed=${DEVID:-no}, but not notarized (no 'quantcalc' notary profile) — downloads will still warn."
  fi
  echo "built $ZIP"
else
  pkill -x GRECalc || true; pkill -x QuantCalc || true
  rm -rf ~/Applications/"$NAME.app"; cp -R "$APP" ~/Applications/
  sleep 1; touch ~/Applications/"$NAME.app"; open ~/Applications/"$NAME.app"
fi
