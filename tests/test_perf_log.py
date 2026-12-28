"""Learning log: one row per published video so we can see which change moved which number."""
import json, sys, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import perf_log as P


class PerfLog(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = Path(self.tmp.name) / "performance.json"

    def tearDown(self):
        self.tmp.cleanup()

    def test_missing_file_is_an_empty_log(self):
        self.assertEqual(P.load(self.path), [])

    def test_upsert_adds_then_merges_without_duplicates(self):
        P.upsert(self.path, "shock-girl", stayed=78.7, likes=52)
        P.upsert(self.path, "shock-girl", subs=18, likes=55)
        rows = P.load(self.path)
        self.assertEqual(len(rows), 1)
        self.assertEqual((rows[0]["slug"], rows[0]["stayed"], rows[0]["likes"], rows[0]["subs"]), ("shock-girl", 78.7, 55, 18))

    def test_none_does_not_erase_a_known_number(self):
        P.upsert(self.path, "a", stayed=70.0)
        P.upsert(self.path, "a", stayed=None, likes=3)
        self.assertEqual(P.load(self.path)[0]["stayed"], 70.0)

    def test_rates_need_views(self):
        self.assertEqual(P.rates({"slug": "a", "likes": 52}), {"likes_pct": None, "comments_pct": None, "subs_per_1k": None})

    def test_rates_per_view(self):
        r = P.rates({"slug": "a", "views": 4000, "likes": 52, "comments": 2, "subs": 18})
        self.assertAlmostEqual(r["likes_pct"], 1.3)
        self.assertAlmostEqual(r["comments_pct"], 0.05)
        self.assertAlmostEqual(r["subs_per_1k"], 4.5)

    def test_table_lists_every_video_and_dashes_for_unknowns(self):
        P.upsert(self.path, "shock-girl", stayed=78.7, length_s=69)
        P.upsert(self.path, "chat-girl", stayed=71.8)
        out = P.table(P.load(self.path))
        self.assertIn("shock-girl", out)
        self.assertIn("chat-girl", out)
        self.assertIn("78.7", out)
        self.assertIn("-", out)

    def test_unknown_field_is_refused(self):
        with self.assertRaises(ValueError):
            P.upsert(self.path, "a", bogus=1)

    def test_file_stays_valid_json(self):
        P.upsert(self.path, "a", stayed=1.5)
        self.assertEqual(json.loads(self.path.read_text())[0]["slug"], "a")

    def test_cli_add_and_list(self):
        self.assertEqual(P.main(["--file", str(self.path), "add", "a", "--stayed", "70.5", "--views", "1000", "--likes", "12"]), 0)
        self.assertEqual(P.load(self.path)[0]["views"], 1000)
        self.assertEqual(P.main(["--file", str(self.path), "list"]), 0)


if __name__ == "__main__":
    unittest.main()
