"""Retention matched to narration lines: see where viewers leave."""
import sys, unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import retention as R

LINES = [dict(text="hook", marker="hook", s=0.0), dict(text="intro", marker=None, s=2.0), dict(text="ask", marker="ask", s=8.0)]
CURVE = [(0.0, 1.0), (0.2, 0.9), (0.8, 0.45), (1.0, 0.36)]


class TestDrops(unittest.TestCase):
    def test_each_line_gets_the_share_of_viewers_lost_while_it_plays(self):
        d = R.line_drops(LINES, CURVE, 10.0)
        self.assertEqual([round(x["lost"]) for x in d], [10, 50, 20])       # % of the viewers still there when the line starts

    def test_rate_is_per_second_so_long_lines_are_not_blamed(self):
        d = R.line_drops(LINES, CURVE, 10.0)
        self.assertAlmostEqual(d[1]["rate"], 50 / 6, places=2)

    def test_value_between_two_points_is_interpolated(self):
        self.assertAlmostEqual(R.at(CURVE, 0.5), 0.675)

    def test_no_curve_gives_no_rows(self):
        self.assertEqual(R.line_drops(LINES, [], 10.0), [])


if __name__ == "__main__":
    unittest.main()
