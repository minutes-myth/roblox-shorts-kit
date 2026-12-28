import json, subprocess, sys, tempfile, unittest
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import narrate as N
import story_format as F

GOOD = (ROOT / "tests/fixtures/good.md").read_text()


class TestText(unittest.TestCase):
    def test_tags_go_before_their_line_only(self):
        t = N.request_text(F.parse(GOOD), {"1": "[shocked]"})
        self.assertTrue(t.startswith("[shocked] My umbrella"))
        self.assertEqual(t.count("["), 1)

    def test_a_tag_for_a_missing_line_is_refused(self):
        with self.assertRaises(ValueError):
            N.request_text(F.parse(GOOD), {"99": "[sad]"})

    def test_words_the_voice_misreads_are_respelled(self):
        self.assertEqual(N.speakable("Shh! See you TUESDAY."), "Shushhh! See you Tuesday.")


class TestAlign(unittest.TestCase):
    def test_numbers_and_missing_words(self):
        rows, miss, extra = N.align("I ate 20 huge cakes".split(), [("I", 0, .1), ("ate", .1, .3), ("twenty", .3, .6), ("cakes.", 1.0, 1.4)])
        self.assertEqual((miss, extra), (["huge"], []))
        self.assertEqual((rows[2]["s"], rows[4]["s"]), (0.3, 1.0))
        self.assertTrue(0.6 <= rows[3]["s"] <= 1.0)

    def test_line_times_come_from_the_words(self):
        s = F.parse(GOOD)
        rows = [dict(w=w, s=i * .3, e=i * .3 + .2, i=i) for i, w in enumerate(F.spoken(s).split())]
        lines = N.line_spans(s, rows)
        self.assertEqual((lines[0]["s"], lines[0]["marker"], len(lines)), (0.0, "hook", 16))
        self.assertGreater(lines[1]["s"], lines[0]["e"])


class TestRequest(unittest.TestCase):
    def test_no_voice_chosen_says_what_to_do(self):
        with self.assertRaisesRegex(SystemExit, "channel.json"):
            N.fish("hello", {"voice": "", "fish_model": "m"}, keys=["k"])

    def test_the_next_key_is_used_when_one_is_empty(self):
        class R:
            def __init__(self, code): self.status_code, self.content, self.text = code, b"wav", ""
        used = []

        def post(url, headers, json, timeout):
            used.append(headers["Authorization"])
            return R(402 if len(used) == 1 else 200)
        self.assertEqual(N.fish("hello", {"voice": "v", "fish_model": "m"}, keys=["a", "b"], post=post), b"wav")
        self.assertEqual(used, ["Bearer a", "Bearer b"])


class TestFinish(unittest.TestCase):
    """any audio works, also a person's own voice: it is trimmed, levelled and timed word by word"""
    def test_own_recording_becomes_the_story_voice(self):
        d = Path(tempfile.mkdtemp())
        (d / "story.md").write_text(GOOD)
        src = d / "me.wav"
        subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "anullsrc=r=44100:cl=mono:d=1", "-f", "lavfi", "-i", "sine=frequency=300:duration=3",
                        "-filter_complex", "[0][1]concat=n=2:v=0:a=1", str(src)], check=True)
        words = F.spoken(F.parse(GOOD)).split()
        heard = lambda _: [(w, i * .02, i * .02 + .015) for i, w in enumerate(words)]
        info = N.finish(d, F.parse(GOOD), src, {"seconds": [1, 9], "voice": ""}, transcribe=heard)
        self.assertEqual(info["not_heard"], [])
        self.assertLess(info["seconds"], 3.4)          # the silent second at the start is gone
        for f in ("voice.wav", "words.json", "lines.json", "narration.json"):
            self.assertTrue((d / f).exists(), f)
        self.assertEqual(len(json.loads((d / "words.json").read_text())), len(words))


if __name__ == "__main__":
    unittest.main()
