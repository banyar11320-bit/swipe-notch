"""Unit tests for notch_window's pure positioning logic."""

import unittest

from notch_window import SessionSpec, build_session_specs, top_center_x


class BuildSessionSpecsTests(unittest.TestCase):
    def test_installed_agents_become_sessions_in_order(self):
        specs = build_session_specs(
            [
                ("Codex", "/opt/bin/codex"),
                ("Claude Code", "/opt/bin/claude"),
            ],
            "/bin/bash",
        )

        self.assertEqual(
            specs,
            [
                SessionSpec("Codex", ("/opt/bin/codex",)),
                SessionSpec("Claude Code", ("/opt/bin/claude",)),
            ],
        )

    def test_no_agents_falls_back_to_shell(self):
        specs = build_session_specs([], "/bin/zsh")

        self.assertEqual(specs, [SessionSpec("Shell", ("/bin/zsh",))])


class TopCenterXTests(unittest.TestCase):
    def test_centers_window(self):
        self.assertEqual(top_center_x(1920, 800), 560)

    def test_odd_remainder_rounds_down(self):
        self.assertEqual(top_center_x(1366, 800), 283)

    def test_exact_fit_uses_zero(self):
        self.assertEqual(top_center_x(800, 800), 0)

    def test_window_wider_than_screen_is_clamped(self):
        self.assertEqual(top_center_x(600, 800), 0)


if __name__ == "__main__":
    unittest.main()
