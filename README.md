# Later

A small macOS side drawer for text you want to use in a moment.

![The drawer in light and dark mode](docs/preview.png)

## Why I made this

While a chat is still working, more points for the next prompt come to mind. Put them in Later, let the
current reply finish, then click a line to copy it and paste it in.

Requires macOS 14 or later. Builds for Apple Silicon and Intel.

## Install

### From a DMG

Download `Later.dmg` from the [latest release](https://github.com/OmSDeshmukh/later/releases/latest) and follow
[Support/README-install.txt](Support/README-install.txt), which is also in the DMG as "Read me first". The app is not
notarized by Apple, so macOS blocks the first launch until you approve it.

### From source

Needs Xcode or the free Command Line Tools (`xcode-select --install`).

```bash
./build.sh install
```

This builds the app, **replaces** `/Applications/Later.app` and opens it. `./build.sh` only builds, and
`./build.sh dmg` makes `dist/Later.dmg`.

With only the Command Line Tools, the build uses the macOS 26 SDK if it is installed: from the macOS 27 SDK on,
SwiftUI needs a macro plugin that is not in those tools.

To start Later with the Mac: open the drawer > ... > Open at login.

## Use

| To | Do |
|---|---|
| Open or close | Click the tab on the right screen edge, or press Control+Option+Space |
| Add | Type, then press Enter (Shift+Enter for a new line) |
| Pick up | Click a line: it is copied and the drawer closes |
| Tidy up | x deletes one line, Clear used removes the copied ones |

## Your text

It stays on your Mac, in one text file: `~/Library/Application Support/Later/later.txt`.

## Remove

Drawer > ... > Quit Later, then delete `Later.app` and the folder above.

## License

[MIT](LICENSE)
