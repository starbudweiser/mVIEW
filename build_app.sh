#!/bin/zsh
# Construit mVIEW.app, la signe (certificat local stable) puis l'installe dans ~/Applications/Applications Personnelles.
# DEV=1 : version de développement (fr.stephan.mview.dev, « mVIEW Dev »), construite dans build/ sans installation.
# NO_INSTALL=1 : ne pas installer ; NO_OPEN=1 : ne pas lancer.
set -euo pipefail
cd "$(dirname "$0")"
DEST="$HOME/Applications/Applications Personnelles"
if [ -n "${DEV:-}" ]; then APP="build/mVIEW Dev.app"; else APP="mVIEW.app"; fi
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build
for a in arm64 x86_64; do swiftc -O -swift-version 5 -parse-as-library -target $a-apple-macos13 -o build/mVIEW-$a Sources/*.swift 2>&1 | grep -E "error" && exit 1 || true; done
lipo -create build/mVIEW-arm64 build/mVIEW-x86_64 -output "$APP/Contents/MacOS/mVIEW" 2>/dev/null || cp build/mVIEW-arm64 "$APP/Contents/MacOS/mVIEW"
rm -f build/mVIEW-arm64 build/mVIEW-x86_64
cp assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Resources/Info.plist "$APP/Contents/Info.plist"
for l in fr en es it; do mkdir -p "$APP/Contents/Resources/$l.lproj"; cp "Resources/$l.lproj/InfoPlist.strings" "$APP/Contents/Resources/$l.lproj/"; done
if [ -n "${DEV:-}" ]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier fr.stephan.mview.dev" -c "Set :CFBundleName mVIEW Dev" -c "Set :CFBundleDisplayName mVIEW Dev" "$APP/Contents/Info.plist"
  for l in fr en es it; do echo 'CFBundleDisplayName = "mVIEW Dev";' > "$APP/Contents/Resources/$l.lproj/InfoPlist.strings"; done
fi
SIGN="/Volumes/SKYRIM/TOOLS/MAC/_tools/sign_app.sh"
if [ -x "$SIGN" ]; then "$SIGN" "$APP"; else codesign --force --deep -s - "$APP"; fi
if [ -z "${NO_INSTALL:-}" ] && [ -z "${DEV:-}" ]; then
  mkdir -p "$DEST"; pkill -x mVIEW 2>/dev/null || true
  rm -rf "$DEST/mVIEW.app"; cp -R "$APP" "$DEST/mVIEW.app"; echo "Installée : $DEST/mVIEW.app"
fi
echo "OK : $APP"
