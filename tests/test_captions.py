import unittest
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import captions  # noqa: E402


class CaptionsTest(unittest.TestCase):
    WORDS = [("My", 0.05), ("little", 0.25), ("brother", 0.48)]

    def test_one_event_per_word_shown_until_the_next_word(self):
        ev = captions.events(self.WORDS, end=1.0)
        self.assertEqual([e["text"] for e in ev], ["MY", "LITTLE", "BROTHER"])
        self.assertEqual((ev[0]["start"], ev[0]["end"]), (0.05, 0.25))
        self.assertEqual((ev[1]["start"], ev[1]["end"]), (0.25, 0.48))

    def test_last_word_is_capped_so_it_never_lingers(self):
        ev = captions.events(self.WORDS, end=5.0)
        self.assertAlmostEqual(ev[-1]["end"], 0.48 + captions.MAX_HOLD)

    def test_ass_time_format(self):
        self.assertEqual(captions.ass_time(61.234), "0:01:01.23")

    def test_ass_file_has_a_dialogue_line_per_word_with_pop_in(self):
        ass = captions.to_ass(self.WORDS, end=1.0)
        lines = [l for l in ass.splitlines() if l.startswith("Dialogue:")]
        self.assertEqual(len(lines), 3)
        self.assertIn("\\fscx", lines[0])  # scale pop like the reference captions
        self.assertIn("PlayResX: 1080", ass)
        self.assertIn("PlayResY: 1440", ass)


if __name__ == "__main__":
    unittest.main()


class LoadWordsTest(unittest.TestCase):
    def test_reads_narration_words_json_with_start_times(self):
        import json, tempfile
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
            json.dump([{"w": "Mom", "s": 0.05, "e": 0.27, "i": 0}, {"w": "banned", "s": 0.27, "e": 0.49, "i": 1}], f)
        self.assertEqual(captions.load_words(f.name), [("Mom", 0.05), ("banned", 0.27)])


if __name__ == "__main__":
    unittest.main()
