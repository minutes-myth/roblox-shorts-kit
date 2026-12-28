import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
from cut_jumps import jumps


class Jumps(unittest.TestCase):
    def test_clean_cut_has_one_jump(self):
        self.assertEqual(jumps([1, 1, 60, 1, 1.2, 1, 1]), [])

    def test_frame_of_the_old_room_after_the_cut_is_found(self):
        self.assertEqual(jumps([1, 1, 60, 40, 1.2, 1, 1]), [3])


if __name__ == "__main__":
    unittest.main()
