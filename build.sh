#!/bin/zsh
# ./build.sh          build into ./build/Later.app
# ./build.sh install  build, copy to /Applications and open it
set -euo pipefail
cd "$(dirname "$0")"
APP=build/Later.app
# From the macOS 27 SDK on, SwiftUI's @State needs a macro plugin that is not in the command
# line tools. Without Xcode, build against the newest macOS 26 SDK instead.
if [[ -z "${SDKROOT:-}" && "$(xcode-select -p)" == */CommandLineTools ]]; then
  sdks=(/Library/Developer/CommandLineTools/SDKs/MacOSX26*.sdk(Nn))
  (( ${#sdks} )) && export SDKROOT="${sdks[-1]}"
fi
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/"
swiftc -O -swift-version 5 -target arm64-apple-macosx14.0 main.swift App.swift Store.swift Views.swift -o "$APP/Contents/MacOS/Later"
codesign --force --sign - "$APP"
if [[ "${1:-}" == install ]]; then
  pkill -x Later 2>/dev/null && sleep 0.5 || true
  rm -rf /Applications/Later.app
  cp -R "$APP" /Applications/
  open /Applications/Later.app
fi
echo "done"
