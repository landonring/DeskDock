#!/usr/bin/env bash
# DeskDock installer, updater and uninstaller.
#   curl -fsSL https://raw.githubusercontent.com/landonring/DeskDock/main/install.sh | bash
set -euo pipefail

SCRIPT_VERSION="1.0.0"
APP_NAME="DeskDock"
EXECUTABLE="DeskDock"
BUNDLE_ID="com.landonring.deskedock"
DEFAULT_BASE_URL="https://github.com/landonring/DeskDock/releases/latest/download"

DATA_DIR="$HOME/Library/Application Support/$APP_NAME"
LOGIN_ITEM="$HOME/Library/LaunchAgents/$BUNDLE_ID.loginitem.plist"

BASE_URL="${DESKDOCK_BASE_URL:-${STANDBY_BASE_URL:-$DEFAULT_BASE_URL}}"
SOURCE=""
PREFIX="/Applications"
PREFIX_EXPLICIT=0
DO_UNINSTALL=0
DO_PURGE=0
DO_LAUNCH=1
SKIP_CHECKSUM=0
CHECKSUM=""

TEMP_DIR=""
ZIP_PATH=""
ZIP_NAME=""
SUMS_PATH=""
SOURCE_APP=""

die() { printf '\033[31mError:\033[0m %s\n' "$*" >&2; exit 1; }
info() { printf '  %s\n' "$*"; }
step() { printf '\n==> %s\n' "$*"; }

cleanup() {
    if [ -n "$TEMP_DIR" ] && [ -d "$TEMP_DIR" ]; then
        rm -rf "$TEMP_DIR"
    fi
}
trap cleanup EXIT

usage() {
    cat <<EOF
$APP_NAME installer $SCRIPT_VERSION

Usage:
  install.sh [path-or-url] [options]

  path-or-url          A release zip, a .app you built, or a URL to a zip.
                       With no argument the latest release is downloaded.

Options:
  --prefix DIR         Install into DIR instead of /Applications.
  --uninstall          Quit and remove the app (settings are kept).
  --purge              With --uninstall, also remove saved settings.
  --no-launch          Install without opening the app.
  --skip-checksum      Install even when no SHA-256 is available.
  --checksum SHA       Verify against this SHA-256 instead of SHA256SUMS.
  -h, --help           Show this help.
  --version            Show the installer version.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --prefix)
            [ $# -ge 2 ] || die "--prefix needs a directory"
            PREFIX="$2"
            PREFIX_EXPLICIT=1
            shift 2
            ;;
        --uninstall) DO_UNINSTALL=1; shift ;;
        --purge) DO_PURGE=1; shift ;;
        --no-launch) DO_LAUNCH=0; shift ;;
        --skip-checksum) SKIP_CHECKSUM=1; shift ;;
        --checksum)
            [ $# -ge 2 ] || die "--checksum needs a value"
            CHECKSUM="$2"
            shift 2
            ;;
        -h|--help) usage; exit 0 ;;
        --version) echo "$APP_NAME installer $SCRIPT_VERSION"; exit 0 ;;
        -*)
            die "Unknown option: $1 (try --help)"
            ;;
        *)
            [ -z "$SOURCE" ] || die "Only one path or URL can be given"
            SOURCE="$1"
            shift
            ;;
    esac
done

[ "$(uname -s)" = "Darwin" ] || die "DeskDock only runs on macOS"

if [ "$PREFIX_EXPLICIT" = 0 ] && [ ! -w "/Applications" ]; then
    PREFIX="$HOME/Applications"
fi

ARCH="$(uname -m)"
OS_VERSION="$(sw_vers -productVersion 2>/dev/null || echo 'unknown')"

quit_app() {
    if pgrep -x "$EXECUTABLE" >/dev/null 2>&1; then
        step "Quitting $APP_NAME"
        osascript -e "tell application \"$APP_NAME\" to quit" >/dev/null 2>&1 || true
        for _ in 1 2 3 4 5 6 7 8 9 10; do
            pgrep -x "$EXECUTABLE" >/dev/null 2>&1 || break
            sleep 0.2
        done
        if pgrep -x "$EXECUTABLE" >/dev/null 2>&1; then
            pkill -x "$EXECUTABLE" || true
            sleep 0.5
        fi
    fi
}

find_installed_app() {
    for candidate in "$PREFIX/$APP_NAME.app" "/Applications/$APP_NAME.app" "$HOME/Applications/$APP_NAME.app"; do
        if [ -d "$candidate" ]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done
    return 1
}

if [ "$DO_UNINSTALL" = 1 ]; then
    step "Uninstalling $APP_NAME"
    quit_app

    if installed="$(find_installed_app)"; then
        rm -rf "$installed"
        info "removed $installed"
    else
        info "no installed copy found"
    fi

    if [ -f "$LOGIN_ITEM" ]; then
        rm -f "$LOGIN_ITEM"
        info "removed the login item"
    fi

    if [ "$DO_PURGE" = 1 ]; then
        rm -rf "$DATA_DIR"
        info "removed $DATA_DIR"
    else
        info "settings kept in $DATA_DIR (use --purge to remove)"
    fi

    printf '\n%s is uninstalled.\n' "$APP_NAME"
    printf 'macOS may still list it under System Settings > General > Login Items until the next sign-in.\n'
    exit 0
fi

TEMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/deskdock-install.XXXXXX")"

printf '%s installer %s\n' "$APP_NAME" "$SCRIPT_VERSION"
printf 'macOS %s · %s\n' "$OS_VERSION" "$ARCH"

step "Preparing the download"

if [ -n "$SOURCE" ] && [[ "$SOURCE" =~ ^https?:// ]]; then
    ZIP_NAME="$(basename "${SOURCE%%\?*}")"
    ZIP_PATH="$TEMP_DIR/$ZIP_NAME"
    SUMS_PATH="$TEMP_DIR/SHA256SUMS"
    BASE_OF_SOURCE="$(dirname "$SOURCE")"
    curl -fL --retry 3 --progress-bar "$BASE_OF_SOURCE/SHA256SUMS" -o "$SUMS_PATH" \
        || die "Could not download SHA256SUMS next to $SOURCE"
    curl -fL --retry 3 --progress-bar "$SOURCE" -o "$ZIP_PATH" \
        || die "Could not download $SOURCE"
elif [ -n "$SOURCE" ]; then
    case "$SOURCE" in
        *.app)
            [ -d "$SOURCE" ] || die "No such app: $SOURCE"
            SOURCE_APP="$(cd "$(dirname "$SOURCE")" && pwd)/$(basename "$SOURCE")"
            ;;
        *.zip)
            [ -f "$SOURCE" ] || die "No such file: $SOURCE"
            ZIP_PATH="$(cd "$(dirname "$SOURCE")" && pwd)/$(basename "$SOURCE")"
            ZIP_NAME="$(basename "$ZIP_PATH")"
            SUMS_PATH="$(dirname "$ZIP_PATH")/SHA256SUMS"
            ;;
        *)
            die "Expected a .zip, a .app, or an https URL"
            ;;
    esac
else
    SUMS_PATH="$TEMP_DIR/SHA256SUMS"
    curl -fsSL --retry 3 "$BASE_URL/SHA256SUMS" -o "$SUMS_PATH" \
        || die "Could not fetch $BASE_URL/SHA256SUMS"
    ZIP_NAME="$(awk '{print $2}' "$SUMS_PATH" | grep -E '\.zip$' | head -n 1)"
    [ -n "$ZIP_NAME" ] || die "SHA256SUMS does not name a zip"
    ZIP_PATH="$TEMP_DIR/$ZIP_NAME"
    curl -fL --retry 3 --progress-bar "$BASE_URL/$ZIP_NAME" -o "$ZIP_PATH" \
        || die "Could not download $BASE_URL/$ZIP_NAME"
fi

step "Verifying the download"

if [ -n "$ZIP_PATH" ]; then
    if [ "$SKIP_CHECKSUM" = 1 ]; then
        info "checksum skipped"
    else
        expected="$CHECKSUM"
        if [ -z "$expected" ] && [ -f "$SUMS_PATH" ]; then
            expected="$(awk -v name="$ZIP_NAME" '$2 == name { print $1 }' "$SUMS_PATH" | head -n 1)"
        fi
        [ -n "$expected" ] || die "No SHA-256 for $ZIP_NAME; pass --checksum or --skip-checksum"
        actual="$(shasum -a 256 "$ZIP_PATH" | awk '{print $1}')"
        [ "$actual" = "$expected" ] || die "SHA-256 mismatch. Expected $expected but got $actual"
        info "SHA-256 verified"
    fi

    step "Unpacking"
    mkdir -p "$TEMP_DIR/unpack"
    ditto -x -k "$ZIP_PATH" "$TEMP_DIR/unpack"
    SOURCE_APP="$(find "$TEMP_DIR/unpack" -maxdepth 2 -type d -name "$APP_NAME.app" | head -n 1)"
    [ -n "$SOURCE_APP" ] || die "The archive does not contain $APP_NAME.app"

    if codesign --verify --deep --strict "$SOURCE_APP" 2>/dev/null; then
        info "signature verified"
    else
        info "warning: signature could not be verified; installing anyway"
    fi
fi

quit_app

step "Installing into $PREFIX"
mkdir -p "$PREFIX"
rm -rf "$PREFIX/$APP_NAME.app"
ditto "$SOURCE_APP" "$PREFIX/$APP_NAME.app"
xattr -dr com.apple.quarantine "$PREFIX/$APP_NAME.app" >/dev/null 2>&1 || true

INSTALLED_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' \
    "$PREFIX/$APP_NAME.app/Contents/Info.plist" 2>/dev/null || echo "$SCRIPT_VERSION")"

if [ "$DO_LAUNCH" = 1 ]; then
    open "$PREFIX/$APP_NAME.app"
fi

printf '\n%s %s is installed.\n' "$APP_NAME" "$INSTALLED_VERSION"
printf '  Location    %s\n' "$PREFIX/$APP_NAME.app"
printf '  Settings    %s\n' "$DATA_DIR"
printf '  Shortcut    Control-Option-Command-S by default (change it in Settings)\n'
printf '\n'
printf 'It opens in a borderless window and also lives in the menu bar. Double-click the top\n'
printf 'strip to fill the desktop. Press the shortcut any time to see the clock face; it also\n'
printf 'appears on its own when the Mac is idle.\n'
printf '\n'
printf 'First launch: macOS may ask for permission to control login items. DeskDock needs no\n'
printf 'accessibility, screen recording, or network access.\n'
printf '\n'
printf 'Update:    re-run this script (or download the latest release by hand)\n'
printf 'Uninstall: re-run this script with --uninstall (add --purge to remove settings)\n'
