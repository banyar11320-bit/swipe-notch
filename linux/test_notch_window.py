"""Unit tests for notch_window's pure positioning logic."""

import unittest

from notch_window import top_center_x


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
