#!/usr/bin/env python3
"""Undecorated GTK3 + VTE terminal panel for Ubuntu 22.04."""

from __future__ import annotations

import os
import sys

# GTK3 cannot position top-level windows under native Wayland; the compositor
# owns placement. Force X11 so move() works, which means XWayland on a Wayland
# session. This must be set before importing Gtk.
os.environ["GDK_BACKEND"] = "x11"

import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
gi.require_version("Vte", "2.91")

from gi.repository import Gdk, Gio, GLib, Gtk, Vte

WINDOW_WIDTH = 800
WINDOW_HEIGHT = 400


def top_center_x(screen_width: int, window_width: int) -> int:
    """Return the left edge that centers a window on a screen."""
    return max(0, (screen_width - window_width) // 2)


class NotchWindow(Gtk.Window):
    """Terminal panel anchored to the top center of the primary monitor."""

    def __init__(self) -> None:
        super().__init__(title="Swipe Notch")
        self._destroyed = False

        self.set_default_size(WINDOW_WIDTH, WINDOW_HEIGHT)
        self.set_resizable(False)
        self.set_decorated(False)
        self.set_keep_above(True)
        self.set_skip_taskbar_hint(True)
        self.set_skip_pager_hint(True)
        self.set_position(Gtk.WindowPosition.NONE)

        self.terminal = Vte.Terminal()
        self.terminal.set_hexpand(True)
        self.terminal.set_vexpand(True)
        self.terminal.connect("child-exited", self._on_child_exited)
        self.terminal.connect("key-press-event", self._on_key_press)

        top_bar = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        top_bar.set_margin_top(6)
        top_bar.set_margin_bottom(6)
        top_bar.set_margin_start(8)
        top_bar.set_margin_end(8)

        title = Gtk.Label(label="Swipe Notch")
        title.set_xalign(0.0)

        close_button = Gtk.Button(label="Close")
        close_button.set_relief(Gtk.ReliefStyle.NONE)
        close_button.connect("clicked", self._on_close_clicked)

        top_bar.pack_start(title, True, True, 0)
        top_bar.pack_end(close_button, False, False, 0)

        layout = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        layout.pack_start(top_bar, False, False, 0)
        layout.pack_start(
            Gtk.Separator(orientation=Gtk.Orientation.HORIZONTAL),
            False,
            False,
            0,
        )
        layout.pack_start(self.terminal, True, True, 0)
        self.add(layout)

        self.connect("key-press-event", self._on_key_press)
        self.connect("destroy", self._on_destroy)

        self._spawn_shell()

    def show_panel(self) -> None:
        """Show, raise, and focus the panel."""
        self.show_all()
        self._place_top_center()
        self.present()
        self.terminal.grab_focus()

    def hide_panel(self) -> None:
        """Hide the panel without stopping the shell."""
        self.hide()

    def toggle_panel(self) -> None:
        """Hide the panel if visible, otherwise show it."""
        if self.get_visible():
            self.hide_panel()
        else:
            self.show_panel()

    def _place_top_center(self) -> None:
        display = Gdk.Display.get_default()
        if display is None:
            return

        monitor = display.get_primary_monitor() or display.get_monitor(0)
        if monitor is None:
            return

        geometry = monitor.get_geometry()
        window_width = self.get_size()[0] or WINDOW_WIDTH
        x = geometry.x + top_center_x(geometry.width, window_width)
        self.move(x, geometry.y)

    def _spawn_shell(self) -> bool:
        if self._destroyed:
            return False

        shell = os.environ.get("SHELL") or "/bin/bash"
        home = os.path.expanduser("~")
        envv = [f"{key}={value}" for key, value in os.environ.items()]

        self.terminal.spawn_async(
            Vte.PtyFlags.DEFAULT,
            home,
            [shell],
            envv,
            GLib.SpawnFlags.DEFAULT,
            None,
            None,
            -1,
            Gio.Cancellable(),
            self._on_spawn_complete,
        )
        return False

    def _on_spawn_complete(self, terminal, pid, error, user_data=None) -> None:
        if error is not None:
            print(f"Could not start shell: {error.message}", file=sys.stderr)

    def _on_child_exited(self, terminal, status) -> None:
        if not self._destroyed:
            GLib.idle_add(self._spawn_shell)

    def _on_close_clicked(self, button) -> None:
        self.hide_panel()

    def _on_key_press(self, widget, event) -> bool:
        if event.keyval == Gdk.KEY_Escape:
            self.hide_panel()
            return True
        return False

    def _on_destroy(self, widget) -> None:
        self._destroyed = True


def main() -> int:
    Gtk.init()
    window = NotchWindow()
    window.connect("destroy", lambda *_: Gtk.main_quit())
    window.show_panel()
    Gtk.main()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
