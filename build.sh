#!/usr/bin/env bash
# Builds DeskDock.app, signs it, and packages the release zip + checksums.
set -euo pipefail

APP_NAME="DeskDock"
EXECUTABLE="DeskDock"
BUNDLE_ID="com.landonring.deskedock"
VERSION="${VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-$(date +%Y%m%d%H%M)}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

DIST="$ROOT/dist"
APP="$DIST/$APP_NAME.app"
ZIP="$DIST/$APP_NAME-$VERSION.zip"
ICON_PNG="$ROOT/Sources/DeskDock/Resources/icon-1024.png"

echo "==> Building $APP_NAME $VERSION ($BUILD_NUMBER)"

mkdir -p "$DIST"

# MARK: - Binary (universal when both slices build)

BIN=""
if swift build -c release --product "$EXECUTABLE" --arch arm64 --scratch-path .build/arm64 >/dev/null 2>&1 \
   && swift build -c release --product "$EXECUTABLE" --arch x86_64 --scratch-path .build/x86_64 >/dev/null 2>&1; then
    BIN="$ROOT/.build/$EXECUTABLE-universal"
    lipo -create ".build/arm64/release/$EXECUTABLE" ".build/x86_64/release/$EXECUTABLE" -output "$BIN"
    echo "    universal binary ($(lipo -archs "$BIN"))"
else
    echo "    one architecture failed to build, falling back to a native build"
    swift build -c release --product "$EXECUTABLE"
    BIN="$ROOT/.build/release/$EXECUTABLE"
    echo "    native binary ($(lipo -archs "$BIN"))"
fi

# MARK: - App icon

"$BIN" --make-icon --out "$ICON_PNG" >/dev/null

ICONSET="$ROOT/.build/AppIcon.iconset"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$ICON_PNG" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size * 2))" "$((size * 2))" "$ICON_PNG" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done

# MARK: - Bundle

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN" "$APP/Contents/MacOS/$EXECUTABLE"
chmod +x "$APP/Contents/MacOS/$EXECUTABLE"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"

/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$APP/Contents/Info.plist"

iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET"

# MARK: - Signing

IDENTITY="${CODESIGN_IDENTITY:-}"
if [ -z "$IDENTITY" ]; then
    IDENTITY="$(security find-identity -p codesigning -v 2>/dev/null | awk -F'"' '/Developer ID Application/{print $2; exit}')" || true
fi
if [ -z "$IDENTITY" ]; then
    IDENTITY="$(security find-identity -p codesigning -v 2>/dev/null | awk -F'"' '/Apple Development/{print $2; exit}')" || true
fi

if [ -n "$IDENTITY" ]; then
    codesign --force --deep --sign "$IDENTITY" "$APP" >/dev/null
    echo "    signed with $IDENTITY"
else
    codesign --force --deep --sign - "$APP" >/dev/null
    echo "    signed ad-hoc (no signing certificate found)"
fi

codesign --verify --deep --strict "$APP"
echo "    signature verified"

if [ -n "${NOTARY_PROFILE:-}" ] && [[ "${IDENTITY:-}" == *"Developer ID Application"* ]]; then
    echo "==> Notarizing"
    ditto -c -k --sequesterRsrc --keepParent "$APP" "$DIST/$APP_NAME-notarize.zip"
    xcrun notarytool submit "$DIST/$APP_NAME-notarize.zip" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$APP"
    rm -f "$DIST/$APP_NAME-notarize.zip"
else
    echo "    notarization skipped (set NOTARY_PROFILE with a Developer ID to enable)"
fi

# MARK: - Package

rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"
(
    cd "$DIST"
    shasum -a 256 "$(basename "$ZIP")" > SHA256SUMS
)
cp "$ROOT/install.sh" "$DIST/install.sh"
chmod +x "$DIST/install.sh"

echo ""
echo "Built $APP_NAME $VERSION"
echo "    $APP"
echo "    $ZIP"
echo "    $DIST/SHA256SUMS"
echo "    $DIST/install.sh"
echo ""
echo "Publish these three files on the GitHub release: install.sh, $(basename "$ZIP"), SHA256SUMS"
