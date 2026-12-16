set -eu
cd "$(dirname "$0")"
app="${1:-build/TwinDock.app}"
temp=$(mktemp -d)
trap 'rm -r "$temp"' EXIT
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
mkdir "$temp/AppIcon.iconset"
sips -Z 900 Assets/TwinDock.png --out "$temp/tile.png" >/dev/null
sips --padToHeightWidth 1024 1024 "$temp/tile.png" --out "$temp/master.png" >/dev/null
for size in 16 32 128 256 512; do
    dest="$temp/AppIcon.iconset/icon_${size}x${size}"
    sips -Z "$size" "$temp/master.png" --out "$dest.png" >/dev/null
    sips -Z "$((size * 2))" "$temp/master.png" --out "$dest@2x.png" >/dev/null
done
iconutil -c icns "$temp/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
cp Info.plist "$app/Contents/Info.plist"
cp LICENSE "$app/Contents/Resources/LICENSE"
for arch in arm64 x86_64; do
    swiftc -O -target "$arch-apple-macos26.0" Dock.swift Panels.swift main.swift -o "$temp/$arch"
done
lipo -create "$temp/arm64" "$temp/x86_64" -output "$app/Contents/MacOS/TwinDock"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
