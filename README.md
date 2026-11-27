# Swipe Notch

Pull down with four fingers to open a real terminal from your Mac’s notch. Pull down again to tuck it away. Codex starts by default, and you can launch Claude Code, OpenCode, or Pi from the menu bar. Each agent keeps its own terminal session while you switch agents or hide the panel.

## Get started

You’ll need macOS 14 or later, Swift 6, and the command-line tools for the agents you want to use. A Mac trackpad enables the gesture. The menu bar and keyboard shortcut also work on displays without a physical notch.

```sh
git clone https://github.com/thelapyae/swipe-notch.git
cd swipe-notch
./script/build_and_run.sh
```

The script creates and launches an ad-hoc-signed `dist/Swipe Notch.app`. Use **Control–Option–Space** if your trackpad gesture is unavailable. If macOS also acts on a downward swipe, disable its conflicting four-finger gesture under **System Settings → Trackpad → More Gestures**.

## Use it

- **Four-finger pull down** opens or hides the panel. A short pull springs back. Swipe up remains available to macOS.
- **Open Agent** in the menu bar launches an agent or returns to its existing session.
- **Agent Usage** shows reported remaining quota, reset times, and credits. Agents without reported quota or credits are omitted. Pi usage is attributed to its configured provider and, where supported, shows that provider’s CLI account.
- **Activity** shows a small badge near the notch while a terminal launched by Swipe Notch is working, waiting for input, or has just finished. Click it to reopen that agent. Support depends on the CLI’s local status protocol or hooks.

## Develop

The unit tests require full Xcode for XCTest.

```sh
swift test --build-system native
./script/build_and_run.sh --build-only
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the code layout and manual checks.

## Platform and privacy

Swipe Notch reads trackpad contacts with macOS’s private MultitouchSupport framework. A macOS update can break gesture detection. The keyboard shortcut and menu bar remain available independently.

Activity comes from terminal status messages and launch-scoped hooks. Swipe Notch keeps the activity state local and does not collect prompt or tool text for its badge. The usage collector uses existing CLI sign-ins to query each supported provider for limits. Access depends on that CLI’s credential store, your plan, and the provider’s current usage API.

## Credits

Swipe Notch uses [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm) for the embedded terminal. The usage menu is inspired by [Omarchy’s Agents panel](https://github.com/omacom/omarchy/tree/main/shell/plugins/agents). The notch and activity interactions draw inspiration from [AppGram’s AgentNotch](https://github.com/appgram/agentnotch) and [ykushch’s NotchAgent](https://github.com/ykushch/notchagent).

Released under the [MIT License](LICENSE).
