#!/bin/zsh
# Builds Later for Apple Silicon and Intel. Needs Xcode or its command line tools.
#
#   ./build.sh          build into ./build/Later.app
#   ./build.sh install  build, copy to /Applications and open it
#   ./build.sh dmg      build, then make dist/Later.dmg to share
set -euo pipefail
cd "$(dirname "$0")"
APP=build/Later.app
# From the macOS 27 SDK on, SwiftUI's @State needs a macro plugin that is not in the command
# line tools. Without Xcode, build against the newest macOS 26 SDK instead.
if [[ -z "${SDKROOT:-}" && "$(xcode-select -p)" == */CommandLineTools ]]; then
  sdks=(/Library/Developer/CommandLineTools/SDKs/MacOSX26*.sdk(Nn))
  (( ${#sdks} )) && export SDKROOT="${sdks[-1]}"
fi
rm -rf "$APP" build/obj; mkdir -p "$APP/Contents/MacOS" build/obj
cp Info.plist "$APP/Contents/"
jobs=()
for arch in arm64 x86_64; do
  swiftc -O -swift-version 5 -target $arch-apple-macosx14.0 main.swift App.swift Store.swift Views.swift -o build/obj/Later-$arch & jobs+=($!)
done
for job in $jobs; do wait $job; done
lipo -create build/obj/Later-* -output "$APP/Contents/MacOS/Later"
codesign --force --sign - "$APP"

case "${1:-}" in
  install)
    pkill -x Later 2>/dev/null && sleep 0.5 || true
    rm -rf /Applications/Later.app
    cp -R "$APP" /Applications/
    open /Applications/Later.app
    ;;
  dmg)
    STAGE=build/dmg
    rm -rf "$STAGE" dist/Later.dmg
    mkdir -p "$STAGE" dist
    cp -R "$APP" "$STAGE/"
    ln -s /Applications "$STAGE/Applications"
    cp Support/README-install.txt "$STAGE/Read me first.txt"
    hdiutil create -volname "Later" -srcfolder "$STAGE" -ov -format UDZO dist/Later.dmg >/dev/null
    echo "dist/Later.dmg"
    ;;
esac
echo "done"
