#!/bin/bash
# ---------------------------------------------------------------------------
# Builds "Stem Splitter.app" from app/*.swift + engine/.
# Needs Xcode or just the Command Line Tools (xcode-select --install).
#
#   ./build.sh             build into ./build/
#   ./build.sh --install   also copy the app into ~/Applications
#
# The Python with audio-separator + demucs and the UVR_Models folder next to
# this one are detected now and baked in as defaults; both can be changed later
# in the app's Settings. Override the Python with STEM_PYTHON=/path/to/python.
# ---------------------------------------------------------------------------
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$HERE")"
NAME="Stem Splitter"
BUILD="$HERE/build"
APP="$BUILD/$NAME.app"
C="$APP/Contents"

echo "▸ Looking for a Python with audio-separator + demucs…"
PY=""
for c in "${STEM_PYTHON:-}" /opt/homebrew/opt/python@3.11/bin/python3.11 "$HOME/uvr-env-311/bin/python" \
         /opt/homebrew/bin/python3.11 /usr/local/bin/python3.11 /opt/homebrew/bin/python3; do
    [ -n "$c" ] && [ -x "$c" ] || continue
    if "$c" -c "import importlib.util as u, sys; sys.exit(0 if u.find_spec('audio_separator') and u.find_spec('demucs') else 1)" 2>/dev/null; then
        PY="$c"; break
    fi
done
if [ -n "$PY" ]; then echo "  $PY"; else echo "  none found - pick one in Settings after launching"; fi

MODELS="$REPO/UVR_Models"
[ -d "$MODELS" ] || MODELS=""
echo "  models: ${MODELS:-(app default: ~/Library/Application Support/Stem Splitter/Models)}"

if [ ! -f "$HERE/app/AppIcon.icns" ]; then
    echo "▸ Drawing the app icon…"
    T="$BUILD/icon"
    rm -rf "$T"; mkdir -p "$T/AppIcon.iconset"
    swiftc -O "$HERE/app/tools/make_icon.swift" -o "$T/make_icon"
    "$T/make_icon" "$T/icon_1024.png"
    for s in 16 32 128 256 512; do
        sips -z $s $s "$T/icon_1024.png" --out "$T/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
        d=$((s * 2))
        sips -z $d $d "$T/icon_1024.png" --out "$T/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
    done
    iconutil -c icns "$T/AppIcon.iconset" -o "$HERE/app/AppIcon.icns"
fi

echo "▸ Compiling (the first build takes a couple of minutes)…"
rm -rf "$APP"
mkdir -p "$C/MacOS" "$C/Resources/engine"
swiftc -O -parse-as-library -swift-version 5 \
    -target "$(uname -m)-apple-macos14.0" \
    "$HERE"/app/*.swift -o "$C/MacOS/$NAME"

cp "$HERE/engine/stem_engine.py" "$HERE/engine/dsp_processors.py" "$HERE/engine/pipelines.json" "$C/Resources/engine/"
cp "$HERE/app/AppIcon.icns" "$C/Resources/"

esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
{
    printf '{'
    sep=""
    if [ -n "$PY" ]; then printf '"pythonPath": "%s"' "$(esc "$PY")"; sep=", "; fi
    if [ -n "$MODELS" ]; then printf '%s"modelDir": "%s"' "$sep" "$(esc "$MODELS")"; fi
    printf '}\n'
} > "$C/Resources/defaults.json"

cat > "$C/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>                <string>$NAME</string>
    <key>CFBundleDisplayName</key>         <string>$NAME</string>
    <key>CFBundleExecutable</key>          <string>$NAME</string>
    <key>CFBundleIdentifier</key>          <string>local.stem-splitter</string>
    <key>CFBundlePackageType</key>         <string>APPL</string>
    <key>CFBundleShortVersionString</key>  <string>1.0</string>
    <key>CFBundleVersion</key>             <string>1</string>
    <key>CFBundleIconFile</key>            <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>      <string>14.0</string>
    <key>LSApplicationCategoryType</key>   <string>public.app-category.music</string>
    <key>NSHighResolutionCapable</key>     <true/>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key>    <string>Audio</string>
            <key>CFBundleTypeRole</key>    <string>Viewer</string>
            <key>LSHandlerRank</key>       <string>Alternate</string>
            <key>LSItemContentTypes</key>
            <array><string>public.audio</string><string>public.folder</string></array>
        </dict>
    </array>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP" >/dev/null 2>&1 || echo "  (ad-hoc codesign skipped)"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP" || true

if [ "${1:-}" = "--install" ]; then
    mkdir -p "$HOME/Applications"
    rm -rf "$HOME/Applications/$NAME.app"
    ditto "$APP" "$HOME/Applications/$NAME.app"
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$HOME/Applications/$NAME.app" || true
    echo "✓ Installed to ~/Applications/$NAME.app"
else
    echo "✓ Built $APP"
fi
