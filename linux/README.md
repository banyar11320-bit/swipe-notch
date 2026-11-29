# Swipe Notch for Linux

Swipe Notch is a GTK3 + VTE panel for Linux. A four-finger pull-down on the
touchpad shows or hides it. It runs an installed AI agent CLI in a real
terminal, with buttons to switch between installed agents. Each agent keeps
its own session while the panel is hidden or another agent is selected.
Ctrl+Shift+W or the Close button hides the panel. If no agent is installed,
it runs `$SHELL`.

Supported agents: Codex, Claude Code, OpenCode, Pi, GitHub Copilot, Cursor,
Gemini CLI, Antigravity, Cline, Kiro, and Amp.

Tested on Ubuntu 22.04, GNOME, Wayland session. The app runs through XWayland
via `GDK_BACKEND=x11` so the window can be placed at the top center. Not
tested on other distros or desktops.

## Requirements

Debian/Ubuntu: `sudo apt install python3-gi gir1.2-gtk-3.0 gir1.2-vte-2.91 libinput-tools`.

## Run

From the repository root:

```sh
cd linux
python3 swipe_notch_app.py
```

Add `--debug` to log gestures to stderr. Run the tests from the repository
root with `python3 -m unittest discover -s linux -v`.

## Use

Pull down with four fingers to show or hide the panel. When agents are
installed, a row of buttons above the terminal switches between them. Each
agent keeps its own terminal session while hidden or switched. Ctrl+Shift+W
or the Close button hides the panel. With no installed agent, the terminal
runs `$SHELL`.

In the terminal, Ctrl+Shift+C or Ctrl+Insert copies the selection, and
Ctrl+Shift+V or Shift+Insert pastes. Esc is passed through to the agent, so
agent prompts that use Esc keep working.

The pull-down is decided on total unaccelerated vertical distance
(`THRESHOLD_UDY` in `swipe_recognizer.py`, default `120`). Unaccelerated
values are used because libinput's accelerated values grow with swipe speed.
Other touchpads may need a different threshold.

The reader runs `libinput debug-events` through `stdbuf -oL` when available,
so libinput output is line-buffered instead of block-buffered.

## Permissions and privacy

Gestures are read from `libinput debug-events`, which needs access to
`/dev/input`. Add yourself to the `input` group with
`sudo usermod -aG input $USER`, then log out and back in. The `input` group
can read all input devices, so only add yourself if you are comfortable with
that.

libinput masks key codes as `***` in `debug-events` output. This app only
parses the swipe lines and ignores everything else. It stores and sends
nothing.

## Known limits

Wayland GNOME has no layer-shell, so "always on top" depends on XWayland.
Four-finger gestures may conflict with the desktop's own gestures.

## Not yet supported

These macOS features are not yet ported: project folders per agent, activity
badge, agent usage panel, live pull-down preview animation, keyboard shortcut
to toggle without a touchpad, and gesture onboarding.
