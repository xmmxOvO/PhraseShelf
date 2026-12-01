#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
bundle="${1:?usage: PhraseShelf/build.sh /path/to/常用话术.app}"
mkdir -p "$bundle/Contents/MacOS"
swiftc -swift-version 6 -O Maccy/Views/PhraseLibrary.swift Maccy/Views/ClipboardHistoryTab.swift PhraseShelf/main.swift -o "$bundle/Contents/MacOS/PhraseShelf"
cat > "$bundle/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.maccy.phraseshelf</string>
<key>CFBundleName</key><string>常用话术</string>
<key>CFBundleExecutable</key><string>PhraseShelf</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$bundle"
