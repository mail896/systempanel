#!/bin/bash
# Baut Systempanel.app für Apple Silicon in ./build. Braucht die Xcode Command Line Tools.
set -e; cd "$(dirname "$0")"; B=build/Systempanel.app
[ "$(uname -m)" = arm64 ] || { echo "Das Panel läuft nur auf Macs mit Apple-Chip."; exit 1; }
xcrun --find swiftc >/dev/null 2>&1 || { echo "Es fehlen die Xcode Command Line Tools. Einrichten mit: xcode-select --install"; exit 1; }
rm -rf build; mkdir -p $B/Contents/MacOS $B/Contents/Resources build/s.iconset
clang -O2 -w -c -mmacosx-version-min=14.0 sensoren.c -o build/sensoren.o
swiftc -O -parse-as-library -target arm64-apple-macosx14.0 -import-objc-header sensoren.h Sprache.swift Laberdeck.swift Messen.swift Bedienen.swift Optionen.swift Fern.swift Panel.swift build/sensoren.o -framework IOKit -framework SystemConfiguration -o $B/Contents/MacOS/Systempanel
cp laberpapa.png fern.html sprache.txt $B/Contents/Resources/
$B/Contents/MacOS/Systempanel --symbol build/s.png
for g in 16 32 128 256 512; do
  sips -z $g $g build/s.png --out build/s.iconset/icon_${g}x$g.png >/dev/null
  sips -z $((g * 2)) $((g * 2)) build/s.png --out build/s.iconset/icon_${g}x$g@2x.png >/dev/null
done
iconutil -c icns build/s.iconset -o $B/Contents/Resources/Systempanel.icns
cat > $B/Contents/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>de.laberpapa.systempanel</string>
<key>CFBundleName</key><string>Systempanel</string>
<key>CFBundleExecutable</key><string>Systempanel</string>
<key>CFBundleIconFile</key><string>Systempanel</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>2.3.0</string>
<key>CFBundleVersion</key><string>9</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSLocalNetworkUsageDescription</key><string>Misst die Antwortzeit deines Routers und zeigt auf Wunsch andere Panels im eigenen Netz.</string>
</dict></plist>
P
codesign --force --sign - $B; echo "Gebaut: $PWD/$B"
