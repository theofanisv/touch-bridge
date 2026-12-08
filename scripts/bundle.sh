#!/bin/zsh
# Builds TouchBridge.app into ./build and signs it: one app for Apple silicon and Intel Macs, macOS 11 and later.
# Signing with a stable identity keeps macOS privacy grants (Accessibility, Input Monitoring) across rebuilds;
# ad-hoc signing works but macOS forgets the grants after every build.
set -euo pipefail

cd "${0:A:h}/.."
IDENTITY="${TOUCHBRIDGE_SIGN_IDENTITY:-TouchBridge Dev}"
APP="build/TouchBridge.app"
EXE="$APP/Contents/MacOS/TouchBridge"

# Each architecture is built on its own and the two are joined. This Mac's own goes last, so .build/release
# keeps pointing at it; each slice is taken from its own folder.
HOST_ARCH=$(uname -m)
OTHER_TRIPLE="$([[ $HOST_ARCH == arm64 ]] && echo x86_64 || echo arm64)-apple-macosx"
swift build -c release --product TouchBridgeApp --triple "$OTHER_TRIPLE"
swift build -c release --product TouchBridgeApp
OTHER_BIN="$(swift build -c release --triple "$OTHER_TRIPLE" --show-bin-path)/TouchBridgeApp"
HOST_BIN="$(swift build -c release --show-bin-path)/TouchBridgeApp"

# macOS 11 has no Swift concurrency library (macOS 12 and later do), so the app carries Apple's back-deployment
# copy from the toolchain. dyld looks in /usr/lib/swift first, so the copy is used only where the system has none.
CONCURRENCY="$(dirname "$(dirname "$(xcrun --find swift)")")/lib/swift-5.5/macosx/libswift_Concurrency.dylib"
[[ -f $CONCURRENCY ]] || { echo "Swift concurrency back-deployment library not found: $CONCURRENCY" >&2; exit 1; }

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
lipo -create "$HOST_BIN" "$OTHER_BIN" -output "$EXE"
cp "$CONCURRENCY" "$APP/Contents/Frameworks/"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
mkdir -p "$APP/Contents/Library/LaunchAgents"
cp Resources/com.theofanis.touchbridge.plist "$APP/Contents/Library/LaunchAgents/"

# The linker also searches this Mac's toolchain, which another Mac must never load from: keep only the system's
# path (first) and relative ones, then add the bundle's own Frameworks folder (last). Editing them voids the
# linker's provisional signature, as the tool warns; the app is signed below.
rpaths() { install_name_tool "$@" 2> >(grep -v "will invalidate the code signature" >&2) }
otool -l "$EXE" | sed -n 's/^ *path \(.*\) (offset [0-9]*)$/\1/p' | sort -u | while IFS= read -r rpath; do
    [[ $rpath == /usr/lib/swift || $rpath == @* ]] || rpaths -delete_rpath "$rpath" "$EXE"
done
rpaths -add_rpath @executable_path/../Frameworks "$EXE"

SIGN_AS="$IDENTITY"
if ! security find-identity -p codesigning | grep -qF "\"$IDENTITY\""; then
    SIGN_AS="-"
    echo "WARNING: signing identity \"$IDENTITY\" not found; signing ad-hoc. Privacy grants will reset on every build."
fi
# The library first, then the app, whose signature seals it.
codesign --force --sign "$SIGN_AS" "$APP/Contents/Frameworks/libswift_Concurrency.dylib"
codesign --force --sign "$SIGN_AS" "$APP"
[[ $SIGN_AS == - ]] || echo "Signed with \"$IDENTITY\"."

codesign --verify --deep --strict --verbose=1 "$APP"
echo "Built $PWD/$APP ($(lipo -archs "$EXE"))"
