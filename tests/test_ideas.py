import contextlib, io, sys, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import ideas

E = dict(id="couch-eats-bored-kids", title="The Couch That Eats Bored Kids", logline="Saying I'm bored gets you eaten by the couch",
         kind="comedy", mc="Max, boy 8", premise="if you say you're bored the couch eats you", twist="the couches are cousins",
         ending="callback never say bored")


class TestScore(unittest.TestCase):
    def test_identical_text_is_duplicate(self):
        best = ideas.score(ideas.text_of(E), [E])[0]
        self.assertEqual(ideas.verdict(best[0]), "DUPLICATE")

    def test_unrelated_is_ok(self):
        best = ideas.score("A pilot finds a lost penguin on the runway at midnight", [E])[0]
        self.assertEqual(ideas.verdict(best[0]), "OK")

    def test_thresholds(self):
        self.assertEqual(ideas.verdict(0.78), "DUPLICATE")
        self.assertEqual(ideas.verdict(0.68), "SIMILAR")
        self.assertEqual(ideas.verdict(0.67), "OK")

    def test_empty_ledger_scores_nothing(self):
        self.assertEqual(ideas.score("anything", []), [])

    def test_a_reference_video_blocks_its_remake(self):
        led = [dict(E, id="ref", title="Our principal banned laughing", status="reference")]
        self.assertEqual(ideas.verdict(ideas.score("Our principal banned laughing", led)[0][0]), "DUPLICATE")


class TestLedgerEdits(unittest.TestCase):
    def test_add_twice_same_id_fails(self):
        led = []
        ideas.add(led, **E)
        with self.assertRaises(ValueError):
            ideas.add(led, **E)
        self.assertEqual(led[0]["status"], "idea")

    def test_bad_status_fails(self):
        led = []
        ideas.add(led, **E)
        with self.assertRaises(ValueError):
            ideas.set_status(led, E["id"], "finished")
        ideas.set_status(led, E["id"], "approved", note="liked it")
        self.assertEqual(led[0]["status"], "approved")
        self.assertEqual(led[0]["note"], "liked it")

    def test_unknown_id_fails(self):
        with self.assertRaises(KeyError):
            ideas.set_status([], "nope", "idea")

    def test_save_load_roundtrip(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "ledger.json"
            ideas.save([E], p)
            self.assertEqual(ideas.load(p), [E])
            self.assertEqual(ideas.load(Path(d) / "missing.json"), [])

    def test_check_exits_2_on_a_duplicate_and_0_on_an_empty_ledger(self):
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(ideas.cmd_check(E["title"], [dict(E, status="published")]), 2)
            self.assertEqual(ideas.cmd_check(E["title"], []), 0)


if __name__ == "__main__":
    unittest.main()
