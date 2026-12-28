"""scripts/rustle_mix.py: cloth sounds made here, so no sound file of somebody else is in the kit."""
import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import rustle_mix as R


class Rustle(unittest.TestCase):
    def test_a_rustle_starts_and_ends_in_silence(self):
        c = R.rustle(0.5, 1)
        self.assertLess(abs(c[0]).max(), 0.02)
        self.assertLess(abs(c[-1]).max(), 0.02)
        self.assertAlmostEqual(float(abs(c).max()), 1, places=2)

    def test_big_moves_last_longer_and_neighbours_differ(self):
        self.assertGreater(len(R.rustle(1, 1)), len(R.rustle(0.2, 1)))
        self.assertFalse(np.array_equal(R.rustle(0.5, 1), R.rustle(0.5, 2)))

    def test_it_lands_at_its_time_quietly_and_never_past_the_end(self):
        track = np.zeros((R.SR, 2), np.float32)
        R.lay(track, [[0.5, 1.0, "A"], [0.98, 0.5, "B"]])
        self.assertEqual(float(abs(track[: R.SR // 2]).max()), 0)
        self.assertGreater(float(abs(track[R.SR // 2:]).max()), 0.05)
        self.assertLess(float(abs(track).max()), 0.2)


if __name__ == "__main__":
    unittest.main()
