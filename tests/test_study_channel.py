import subprocess, sys, tempfile, unittest
from pathlib import Path
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import study_channel as S


class TestPick(unittest.TestCase):
    def test_best_and_worst_are_measured_against_the_channels_own_middle(self):
        v = [dict(id=str(i), title="t", views=n, duration=40) for i, n in enumerate([10, 100, 1000, 50, 200])]
        best, worst, median = S.pick(v, 2)
        self.assertEqual(([x["id"] for x in best], [x["id"] for x in worst], median), (["2", "4"], ["0", "3"], 100))

    def test_videos_without_a_view_count_are_left_out(self):
        self.assertEqual(S.pick([dict(id="a", title="t", views=None, duration=1), dict(id="b", title="t", views=5, duration=1)], 3)[2], 5)


class TestCounts(unittest.TestCase):
    def rows(self, *views):
        return [dict(id=str(i), title="t", views=v, duration=None) for i, v in enumerate(views)]

    def test_missing_view_counts_are_asked_for_the_newest_videos_only(self):
        asked = []
        got = S.fill(self.rows(None, None, None), lambda ids: asked.extend(ids) or {"0": (70, 40), "1": (None, 9)}, newest=2)
        self.assertEqual(asked, ["0", "1"])
        self.assertEqual([(v["id"], v["views"], v["duration"]) for v in got], [("0", 70, 40), ("1", None, 9)])

    def test_nothing_is_asked_when_the_list_has_the_counts(self):
        rows = self.rows(5, 6)
        self.assertEqual(S.fill(rows, lambda ids: self.fail("asked")), rows)


class TestLink(unittest.TestCase):
    def test_channel_links_open_the_shorts_list(self):
        self.assertEqual(S.shorts_url("@Some.Name"), "https://www.youtube.com/@Some.Name/shorts")
        self.assertEqual(S.shorts_url("https://www.youtube.com/@Some_Name/videos"), "https://www.youtube.com/@Some_Name/shorts")
        self.assertEqual(S.shorts_url("https://www.youtube.com/channel/UCabc-123?x=1"), "https://www.youtube.com/channel/UCabc-123/shorts")

    def test_other_links_are_refused(self):
        for bad in ("https://evil.example/@a", "--exec=rm", "file:///etc/passwd"):
            with self.assertRaises(SystemExit):
                S.shorts_url(bad)


class TestWords(unittest.TestCase):
    def test_automatic_captions_become_one_clean_line_each(self):
        vtt = """WEBVTT

00:00:00.080 --> 00:00:01.500 align:start position:0%
 
my<00:00:00.300><c> dog</c><00:00:00.500><c> can</c>

00:00:01.500 --> 00:00:01.510 align:start position:0%
my dog can
 

00:00:01.510 --> 00:00:03.000 align:start position:0%
my dog can
fly<00:00:01.800><c> now</c>
"""
        self.assertEqual(S.words_of(vtt), [(0.08, "my dog can"), (1.51, "fly now")])


class TestShots(unittest.TestCase):
    def test_shot_numbers(self):
        n = S.shot_numbers([2.0, 3.0, 11.0], 13.0)
        self.assertEqual((n["shots"], n["median"], n["first10"]), (4, 2.0, 3))

    def test_cuts_are_found_and_the_sheet_shows_every_shot(self):
        d = Path(tempfile.mkdtemp())
        subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "color=red:s=180x320:d=1:r=30", "-f", "lavfi", "-i", "color=blue:s=180x320:d=1:r=30",
                        "-filter_complex", "[0][1]concat=n=2:v=1:a=0", str(d / "v.mp4")], check=True)
        cuts = S.cuts(d / "v.mp4")
        self.assertEqual([round(c, 1) for c in cuts], [1.0])
        S.sheet(d / "v.mp4", cuts, 2.0, d / "s.jpg")
        im = Image.open(d / "s.jpg").convert("RGB")
        self.assertGreater(im.getpixel((60, 100))[0], 200)
        self.assertGreater(im.getpixel((S.TILE + 60, 100))[2], 200)


if __name__ == "__main__":
    unittest.main()
