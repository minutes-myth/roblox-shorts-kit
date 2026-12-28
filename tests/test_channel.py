import json, sys, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import channel


class TestChannel(unittest.TestCase):
    def setUp(self):
        self.f = Path(tempfile.mkdtemp()) / "channel.json"

    def test_without_a_file_everything_has_a_default(self):
        c = channel.load(self.f)
        self.assertEqual((c["voice"], c["watermark"]), ("", ""))
        self.assertLess(c["seconds"][0], c["seconds"][1])

    def test_the_file_wins_and_the_rest_keeps_its_default(self):
        self.f.write_text(json.dumps({"name": "Frog TV", "seconds": [30, 45]}))
        c = channel.load(self.f)
        self.assertEqual((c["name"], c["seconds"]), ("Frog TV", [30, 45]))
        self.assertEqual(c["words_per_minute"], channel.DEFAULTS["words_per_minute"])

    def test_a_misspelled_setting_is_named(self):
        self.f.write_text(json.dumps({"voise": "x"}))
        with self.assertRaisesRegex(SystemExit, "voise"):
            channel.load(self.f)

    def test_word_budget_comes_from_the_length_and_the_reading_speed(self):
        self.assertEqual(channel.word_budget({"seconds": [30, 60], "words_per_minute": 200}), (100, 200))

    def test_a_file_setting_is_a_path_in_the_repo_or_nothing(self):
        self.assertIsNone(channel.path_of({"music": ""}, "music"))
        self.assertEqual(channel.path_of({"music": "assets/x.mp3"}, "music"), ROOT / "assets/x.mp3")

    def test_the_shipped_file_has_no_voice_and_its_files_exist(self):
        c = channel.load()
        for k in ("music", "subscribe"):
            self.assertTrue(channel.path_of(c, k).exists(), k)


if __name__ == "__main__":
    unittest.main()
