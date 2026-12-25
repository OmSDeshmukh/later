# Later

A small macOS side drawer for text you want to use in a moment.

While a chat is still working, more points for the next prompt come to mind. Put them in Later, let the
current reply finish, then click a line to copy it and paste it in.

Needs an Apple Silicon Mac with macOS 14 or newer.

## Install

```bash
./build.sh install
```

This builds the app, copies it to `/Applications` and opens it. It needs Xcode or its command line tools
(`xcode-select --install`). `./build.sh` alone only builds `build/Later.app`.

With the command line tools alone, the build uses the macOS 26 SDK if it is installed: from the macOS 27 SDK on, SwiftUI
needs a macro plugin that is not in those tools.

To start it with the Mac: open the drawer > ... > Open at login.

The app is not notarized, so another Mac may block a copied build the first time. If so: System Settings >
Privacy & Security > Open Anyway.

## Use

| To | Do |
|---|---|
| Open or close | Click the tab on the right screen edge, or press Control+Option+Space |
| Add | Type, then press Enter (Shift+Enter for a new line) |
| Pick up | Click a line: it is copied and the drawer closes |
| Tidy up | x deletes one line, Clear used removes the copied ones |

## Your text

It stays on your Mac, in `~/Library/Application Support/Later/later.txt`.

## Remove

Drawer > ... > Quit Later, then delete `Later.app` and the folder above.
