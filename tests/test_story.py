import sys, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import story_check as C
import story_format as F

GOOD = (ROOT / "tests/fixtures/good.md").read_text()
CHANNEL = {"seconds": [40, 70], "words_per_minute": 196}


def levels(text, **kw):
    return {r["id"]: r["level"] for r in C.check(F.parse(text), channel=CHANNEL, **kw)}


class TestFormat(unittest.TestCase):
    def test_reads_the_header_and_the_lines(self):
        s = F.parse(GOOD)
        self.assertEqual(s.errors, [])
        self.assertEqual((s.kind, s.mc["name"], s.cast[0]["name"]), ("comedy", "Sam", "Grandma June"))
        self.assertEqual((s.lines[0].marker, s.lines[0].n, len(s.lines)), ("hook", 1, 16))
        self.assertEqual(s.scenes[1], {"place": "bus stop", "move": "ran to the bus stop"})
        self.assertEqual(s.plants[0]["payoff_line"], 13)

    def test_any_niche_is_accepted(self):
        self.assertEqual(F.parse(GOOD.replace("kind: comedy", "kind: space mystery")).errors, [])

    def test_unknown_jolt_and_missing_header_are_errors(self):
        e = " ".join(F.parse(GOOD.replace("{twist}", "{twizt}").replace("logline:", "log:")).errors)
        self.assertIn("twizt", e)
        self.assertIn("logline", e)

    def test_a_speaker_tag_is_not_spoken(self):
        s = F.parse(GOOD.replace("{twist} The boss", "{twist} JUNE: The boss").replace("Grandma June |", "June |"))
        self.assertEqual([l.speaker for l in s.lines if l.speaker], ["JUNE"])
        self.assertNotIn("JUNE:", F.spoken(s))


class TestCheck(unittest.TestCase):
    def test_a_good_story_has_no_fail_and_no_warning(self):
        bad = {k: v for k, v in levels(GOOD).items() if v != "pass"}
        self.assertEqual(bad, {})

    def assertLevel(self, name, level, text, **kw):
        self.assertEqual(levels(text, **kw)[name], level)

    def test_hook_over_twelve_words(self):
        self.assertLevel("hook", "fail", GOOD.replace("and it's pouring outside!", "and it's pouring very hard outside right now today!"))

    def test_hook_must_be_line_one(self):
        self.assertLevel("hook", "fail", GOOD.replace("{hook} ", ""))

    def test_too_long_for_the_channel(self):
        self.assertEqual({r["id"]: r["level"] for r in C.check(F.parse(GOOD), channel={"seconds": [10, 20], "words_per_minute": 196})}["words"], "fail")

    def test_long_stretch_without_a_change(self):
        self.assertLevel("jolts", "fail", GOOD.replace("{stakes-up} ", "").replace("{gag-return} ", "").replace("{reversal} ", ""))

    def test_sound_words_belong_to_the_effects(self):
        self.assertLevel("sounds", "fail", GOOD.replace("rang at me", "went boing at me"))

    def test_a_scene_nobody_travelled_to(self):
        self.assertLevel("scenes", "fail", GOOD.replace('@ "slid into the office"', '@ "flew to the office"'))

    def test_a_plant_after_its_payoff(self):
        self.assertLevel("plants", "fail", GOOD.replace("plant L3", "plant L14"))

    def test_long_closing_question(self):
        self.assertLevel("ask", "warn", GOOD.replace("Yes or no?", "Tell me yes or no down in the comments please?"))

    def test_an_introduction_that_stops_the_story(self):
        self.assertLevel("intro", "warn", GOOD.replace("A tiny bell on the handle just rang at me.", "My name is Sam. A tiny bell rang."))

    def test_the_same_shape_as_the_last_video(self):
        self.assertLevel("shape", "warn", GOOD, recent=[{"id": "x", "shape": "backfire", "ending": "bad"}])

    def test_a_story_without_a_want_or_a_belief(self):
        got = levels(GOOD.replace("want:", "x:").replace("belief:", "y:"))
        self.assertEqual((got["want"], got["belief"]), ("warn", "warn"))

    def test_an_answer_given_away_too_early(self):
        self.assertLevel("early_answer", "warn", GOOD.replace("{trigger}", "{twist}"))

    def test_scene_list_gives_the_line_of_every_move(self):
        self.assertEqual(C.scene_list(F.parse(GOOD))[0], [("hallway", 1), ("bus stop", 7), ("office", 11)])

    def test_recent_shapes_reads_the_last_stories(self):
        root = Path(tempfile.mkdtemp())
        for n in ("a", "b", "c"):
            (root / n).mkdir()
            (root / n / "story.md").write_text(GOOD.replace("shape: backfire", f"shape: {n}"))
        led = [{"id": n, "status": "published"} for n in "abc"]
        self.assertEqual([r["shape"] for r in C.recent_shapes(led, "c", root=root)], ["a", "b"])


if __name__ == "__main__":
    unittest.main()
