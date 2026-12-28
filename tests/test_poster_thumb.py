"""Shorts thumbnails are always 1080 x 1920."""
import sys, tempfile, unittest
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import poster_thumb as P


class TestPoster(unittest.TestCase):
    def setUp(self):
        self.d = Path(tempfile.mkdtemp())

    def test_title_and_shade_give_9x16(self):
        for n, v in (("s", 120), ("w", 200), ("b", 60)):
            Image.new("RGB", (620, 1104), (v,) * 3).save(self.d / f"{n}.png")
        im = P.shade(*(self.d / f"{n}.png" for n in "swb"), "night")
        self.assertEqual(im.size, (1080, 1920))
        im.save(self.d / "x.png")
        self.assertEqual(P.title(self.d / "x.png", "short", [("WAR!", "purple")]).size, (1080, 1920))

    def test_beside_puts_the_bar_left_and_the_new_one_right(self):
        Image.new("RGB", (50, 90), (0, 0, 255)).save(self.d / "bar.jpg")
        out = P.beside(Image.new("RGB", (108, 192), (255, 0, 0)), self.d / "bar.jpg")
        self.assertEqual(out.size, (216, 192))
        self.assertEqual(out.getpixel((150, 100)), (255, 0, 0))
        self.assertNotEqual(out.getpixel((50, 100)), (255, 0, 0))

    def test_without_a_best_thumbnail_yet_there_is_nothing_to_compare(self):
        self.assertIsNone(P.beside(Image.new("RGB", (108, 192)), self.d / "none.jpg"))

    def test_washed_counts_only_nearly_white_people(self):
        im = np.full((10, 10, 3), 250, np.float32)
        im[:, :5] = (200, 170, 150)
        left = np.zeros((10, 10), bool); left[:, :5] = True
        self.assertEqual(P.washed(im, left), 0.0)
        self.assertEqual(P.washed(im, ~left), 1.0)

    def test_frames_finds_the_three_pictures_inside_the_card(self):
        w = cv2.VideoWriter(str(self.d / "r.avi"), cv2.VideoWriter_fourcc(*"FFV1"), 5, (200, 300))
        def put(color, n):
            f = np.full((300, 200, 3), 30, np.uint8)
            f[50:250, 40:160] = color
            for _ in range(n):
                w.write(f)
        put((9, 9, 9), 10); put((255, 0, 255), 10); put((0, 100, 0), 25); put((220, 220, 220), 16); put((5, 5, 5), 16)
        w.release()
        P.frames(self.d / "r.avi", self.d)
        got = {n: cv2.imread(str(self.d / f"{n}.png")) for n in ("still", "white", "black")}
        self.assertEqual({g.shape for g in got.values()}, {(160, 96, 3)})
        self.assertEqual([int(got[n][5, 5, 1]) for n in ("still", "white", "black")], [100, 220, 5])


if __name__ == "__main__":
    unittest.main()
