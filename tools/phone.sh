#!/bin/bash
# Build and sign a CLove game for a physical iOS device.
#
#   tools/phone.sh GAME_DIR [SETTINGS_FILE]
#   tools/phone.sh --install GAME_DIR [SETTINGS_FILE]
#
# The second command installs over the app with the same bundle ID, keeping
# its data. It does not uninstall or launch the app. A new device must already
# be ready for development in Xcode. The first command only builds and signs.
#
# Settings default to GAME_DIR/tools/phone.settings. Keep this file local.
# Use plain KEY=value lines with no quotes or shell syntax. Values can include
# spaces. Comments start with # on their own lines. Supply:
#
#   ENGINE_REPO     Path to a local CLove git repository, relative to GAME_DIR
#                   or absolute. The checkout is read only.
#   ENGINE_COMMIT   The game's CLove commit as a full or unique short hash.
#   APP_NAME        Executable name using letters, digits, dot, _ or -.
#   DISPLAY_NAME    Home screen name (optional, defaults to APP_NAME).
#   BUNDLE_ID       The game's existing bundle identifier.
#   TEAM_ID         Development team ID from Xcode.
#   VERSION         The game's version.
#   BUILD_NUMBER    The game's build number.
#   DEVICE_ID       Physical device identifier (required for --install).
#
# Output goes under GAME_DIR/.engine/ios-device/<engine commit>. The local
# settings file and .engine directory are excluded from the staged game.
set -euo pipefail

fail() { printf 'phone.sh: %s\n' "$1" >&2; exit 1; }

install=false
if [ "${1:-}" = "--install" ]; then
    install=true
    shift
fi
case "${1:-}" in
    -h|--help)
        sed -n '2,/^set -euo pipefail/{ /^set -euo pipefail/d; s/^# *//; p; }' "$0"
        exit 0 ;;
    -*|'') fail "usage: tools/phone.sh [--install] GAME_DIR [SETTINGS_FILE]" ;;
esac
[ "$#" -le 2 ] || fail "usage: tools/phone.sh [--install] GAME_DIR [SETTINGS_FILE]"
game=$(cd -- "$1" && pwd -P) || fail "cannot read the game directory"
[ -f "$game/main.fh" ] || fail "the game directory needs main.fh"
settings=${2:-"$game/tools/phone.settings"}
settings_dir=$(cd -- "$(dirname -- "$settings")" && pwd -P) || fail "cannot read the settings directory"
settings="$settings_dir/$(basename -- "$settings")"
[ -f "$settings" ] && [ -r "$settings" ] || fail "cannot read the game's phone settings file"

ENGINE_REPO= ENGINE_COMMIT= APP_NAME= DISPLAY_NAME= BUNDLE_ID= TEAM_ID= VERSION= BUILD_NUMBER= DEVICE_ID=
seen=":"
while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    case "$line" in
        ''|'#'*) continue ;;
        *=*) key=${line%%=*}; value=${line#*=} ;;
        *) fail "expected a KEY=value line in the phone settings" ;;
    esac
    case "$key" in
        ENGINE_REPO|ENGINE_COMMIT|APP_NAME|DISPLAY_NAME|BUNDLE_ID|TEAM_ID|VERSION|BUILD_NUMBER|DEVICE_ID) ;;
        *) fail "unknown key in the phone settings" ;;
    esac
    [[ "$seen" != *":$key:"* ]] || fail "duplicate setting $key"
    seen="$seen$key:"
    printf -v "$key" '%s' "$value"
done < "$settings"

for key in ENGINE_REPO ENGINE_COMMIT APP_NAME BUNDLE_ID TEAM_ID VERSION BUILD_NUMBER; do
    [[ "${!key}" =~ [^[:space:]] ]] || fail "missing setting $key"
done
[[ "$ENGINE_COMMIT" =~ ^[0-9a-fA-F]{7,64}$ ]] || fail "ENGINE_COMMIT must be a git commit hash"
[[ "$APP_NAME" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]] || fail "APP_NAME must be a valid executable name"
[[ "$BUNDLE_ID" =~ ^[a-zA-Z0-9-]+([.][a-zA-Z0-9-]+)+$ ]] || fail "BUNDLE_ID must be a dotted bundle identifier"
[[ "$TEAM_ID" =~ ^[A-Z0-9]{10}$ ]] || fail "TEAM_ID must be a 10-character development team ID"
[[ "$VERSION" =~ ^[0-9]+([.][0-9]+){0,2}$ ]] || fail "VERSION must contain up to three numeric components"
[[ "$BUILD_NUMBER" =~ ^[0-9]+([.][0-9]+){0,2}$ ]] || fail "BUILD_NUMBER must contain up to three numeric components"
if $install; then
    [[ -n "$DEVICE_ID" ]] || fail "missing setting DEVICE_ID for --install"
    [[ "$DEVICE_ID" =~ ^[a-zA-Z0-9][a-zA-Z0-9-]*$ ]] || fail "DEVICE_ID must be a physical device identifier"
fi

case "$ENGINE_REPO" in
    /*) repo=$ENGINE_REPO ;;
    *) repo="$game/$ENGINE_REPO" ;;
esac
pin=$(git -C "$repo" rev-parse --verify --quiet "$ENGINE_COMMIT^{commit}") ||
    fail "the engine pin is unavailable in the configured repository"
script=platform/ios/build_ios.sh
git -C "$repo" cat-file -e "$pin:$script" || fail "the pinned engine has no iOS build script"

cache="$game/.engine/ios-device/$pin"
source="$cache/src"
build="$cache/build"
lock="$cache/.lock"
mkdir -p "$cache"
mkdir "$lock" 2>/dev/null || fail "this build directory is already in use"
scratch=
cleanup() {
    if [ -n "$scratch" ]; then rm -rf -- "$scratch"; fi
    rmdir "$lock"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
scratch=$(mktemp -d "$cache/work.XXXXXX")

if [ ! -f "$source/$script" ]; then
    mkdir "$scratch/src"
    git -C "$repo" archive "$pin" | tar -xf - -C "$scratch/src"
    mv "$scratch/src" "$source"
fi

stage="$scratch/game"
mkdir "$stage"
rsync -a --exclude=/.engine/ --exclude=/.git \
    --exclude=/tools/phone.settings -- "$game/" "$stage/"
case "$settings" in
    "$game/"*) rm -f -- "$stage/${settings#"$game/"}" ;;
esac

bash "$source/$script" --sdk iphoneos --team "$TEAM_ID" --no-run \
    --game "$stage" --name "$APP_NAME" --display-name "${DISPLAY_NAME:-$APP_NAME}" \
    --bundle-id "$BUNDLE_ID" --version "$VERSION" --build-number "$BUILD_NUMBER" \
    --build-dir "$build"

app="$build/Release-iphoneos/$APP_NAME.app"
[ -d "$app" ] || fail "the pinned engine did not produce the configured app"
codesign --verify --strict "$app"
if $install; then
    xcrun devicectl device install app --device "$DEVICE_ID" "$app"
fi
printf 'Signed app: %s\n' "$app"
