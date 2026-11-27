# Contributing to Swipe Notch

Bug reports and pull requests are welcome. For gesture and layout reports, include your macOS version, Mac or trackpad model, whether the display has a notch, and the steps to reproduce. Remove terminal output, account information, and usage credentials from screenshots and logs.

## Code layout

- `Sources/SwipeNotch/App` owns app startup, panel presentation, geometry, keyboard shortcuts, and the menu bar.
- `Sources/SwipeNotch/Services` handles trackpad contacts, swipe recognition, terminal activity messages, and usage data.
- `Sources/SwipeNotch/Views` hosts the PTY terminal and renders the compact activity badge.
- `Resources` contains the app bundle metadata, usage collector, and session-scoped agent hooks.
- `Tests/SwipeNotchTests` covers gesture recognition, collapse geometry, and split terminal status messages.

## Verify changes

Use full Xcode’s toolchain for the XCTest suite. If your Mac defaults to Command Line Tools, set `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` for the test command.

Run `swift test --build-system native` and `./script/build_and_run.sh --verify` before opening a pull request. For changes to the interface or input, also check these flows on a Mac.

- Pull down twice to open and close the panel. Confirm a short or interrupted pull clears the preview.
- Open the panel from another app and type immediately. When you hide it, confirm the menu bar and previous app return.
- Switch between agents from **Open Agent** and confirm an existing terminal session is reused.
- When changing usage or activity, check both a live account and an unavailable data source or signed-out agent.

Run `./script/build_and_run.sh --logs` for local application diagnostics. Keep fixes focused and add a regression test when changing the recognizer, geometry, or status parser.
