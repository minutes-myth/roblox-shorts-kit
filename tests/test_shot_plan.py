import contextlib
import copy
import io
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import shot_plan  # noqa: E402


def narration(n_lines=40, line_s=3.0):
    """n lines of 8 words each, back to back."""
    lines, words = [], []
    step = line_s / 8
    for i in range(n_lines):
        s = i * line_s
        lines.append(dict(n=i + 1, text=f"line {i + 1}", marker="all-lost" if i == 30 else None, s=s, e=s + line_s))
        for k in range(8):
            w = "word," if k == 3 else "word"
            words.append(dict(w=w, s=s + k * step, e=s + (k + 1) * step, i=len(words)))
    return lines, words


def good_plan():
    lines, words = narration(40, 2.0)
    shots = shot_plan.draft(lines, words)
    for i, sh in enumerate(shots):
        sh.update(place=f"place{(i // 4) % 10}", see=f"thing {i}", event=f"event {i}",
                  kind="insert" if i % 6 == 0 else "action",
                  move="pull" if i % 8 == 3 else "push", tone="normal",
                  frame="close" if i % 10 == 5 else "mid", anim="steps in and turns her head",
                  face="eyes widen, then a blink", refs=["walk"])
        if sh["line"] == 31:
            sh["tone"] = "sad"
    return lines, shots


def fails(shots, lines):
    return [m for level, m in shot_plan.check(shots, lines) if level == "FAIL"]


class Draft(unittest.TestCase):
    def test_one_shot_per_sentence_up_to_three_seconds(self):
        lines, words = narration(3, 2.4)
        self.assertEqual([s["line"] for s in shot_plan.draft(lines, words)], [1, 2, 3])

    def test_hook_line_stays_one_shot_and_a_longer_line_is_split(self):
        lines, words = narration(3, 3.2)
        self.assertEqual([s["line"] for s in shot_plan.draft(lines, words)], [1, 2, 2, 3, 3])

    def test_split_prefers_a_sentence_end_over_the_middle(self):
        said = ["a", "b", "c", "d", "e", 'yelled!"', "g", "h", "i", "j", "k", "l", "m", "n"]
        words = [dict(w=w, s=10 + k * 0.3, e=10.3 + k * 0.3) for k, w in enumerate(said)]
        first = [dict(w="hook", s=0.0, e=1.0)]
        lines = [dict(n=1, s=0.0, e=1.0), dict(n=2, s=10.0, e=14.2)]
        shots = shot_plan.draft(lines, first + words)
        self.assertEqual(shots[1]["says"], 'a b c d e yelled!"')

    def test_shots_cover_the_narration_without_gaps(self):
        lines, words = narration(3)
        shots = shot_plan.draft(lines, words)
        self.assertEqual(shots[0]["t"], 0)
        for a, b in zip(shots, shots[1:]):
            self.assertAlmostEqual(a["t"] + a["d"], b["t"], places=2)
        self.assertAlmostEqual(shots[-1]["t"] + shots[-1]["d"], 9.0 + shot_plan.TAIL, places=2)

    def test_every_word_lands_in_exactly_one_shot(self):
        lines, words = narration(4, 4.0)
        said = " ".join(s["says"] for s in shot_plan.draft(lines, words)).split()
        self.assertEqual(len(said), len(words))


class Check(unittest.TestCase):
    def test_good_plan_passes(self):
        lines, shots = good_plan()
        self.assertEqual(fails(shots, lines), [])

    def assertFails(self, mutate, needle):
        lines, shots = good_plan()
        shots = copy.deepcopy(shots)
        mutate(shots)
        got = fails(shots, lines)
        self.assertTrue(any(needle in m for m in got), got)

    def test_unfilled_draft_fails(self):
        self.assertFails(lambda s: s[5].update(see=""), "not filled")

    def test_body_face_and_reference_are_required_per_shot(self):
        for field, empty in (("anim", ""), ("face", ""), ("refs", []), ("frame", "")):
            with self.subTest(field):
                self.assertFails(lambda s: s[5].update({field: empty}), "not filled")

    def test_running_in_the_narration_must_be_a_run_in_the_shot(self):
        for says in ("I chased her down the street.", "We ran back to my porch.", "She RAN!", "They are running from it"):
            with self.subTest(says):
                self.assertFails(lambda s: s[5].update(says=says, anim="walks to the door"), "says running")

    def test_a_planned_run_passes_and_other_meanings_of_run_are_ignored(self):
        lines, shots = good_plan()
        shots[5].update(says="I chased her", anim="both run at full speed, she looks back")
        shots[6].update(says="We ran out of milk", anim="shakes the empty carton")
        shots[7].update(says="Then I ran into her dad", anim="stops dead")
        self.assertEqual(fails(shots, lines), [])

    def test_runs_lists_the_running_shots_for_studio(self):
        shots = [dict(t=0.0, d=2.0, says="Hello."), dict(t=2.0, d=1.5, says="I chased her"), dict(t=3.5, d=2.0, says="We ran out of milk")]
        self.assertEqual(shot_plan.runs(shots), "{{2.0, 3.5}}")

    def test_too_long_shot(self):
        self.assertFails(lambda s: s[5].update(d=3.4), "longer than")

    def test_rushed_shot(self):
        self.assertFails(lambda s: s[5].update(d=1.0), "shorter than")

    def test_reaction_may_be_short(self):
        lines, shots = good_plan()
        shots[5].update(kind="reaction", d=0.6)
        self.assertFalse(any("shorter than" in m for m in fails(shots, lines)))

    def test_hook_may_run_up_to_four_seconds(self):
        lines, shots = good_plan()
        shots[0].update(d=3.6)
        self.assertFalse(any("longer than" in m or "hook" in m for m in fails(shots, lines)))
        self.assertFails(lambda s: s[0].update(d=4.2), "hook")

    def test_hook_line_cut_in_two(self):
        self.assertFails(lambda s: s[1].update(line=1), "hook")

    def test_rushed_pacing(self):
        self.assertFails(lambda s: [x.update(d=1.3) for x in s], "median")

    def test_first_ten_seconds_too_busy_or_too_slow(self):
        self.assertFails(lambda s: [x.update(t=x["t"] * 0.6) for x in s[:10]], "first 10 s")
        self.assertFails(lambda s: [x.update(t=x["t"] * 3) for x in s], "first 10 s")

    def test_too_many_close_ups(self):
        self.assertFails(lambda s: [x.update(frame="close") for x in s[::2]], "close-up")

    def test_gap_in_timeline(self):
        self.assertFails(lambda s: s.pop(7), "gap")

    def test_plan_stops_before_the_narration_ends(self):
        self.assertFails(lambda s: s.__delitem__(slice(-3, None)), "ends at")

    def test_one_place_all_the_way_passes(self):
        lines, shots = good_plan()
        for sh in shots:
            sh["place"] = "elevator"
        self.assertEqual(fails(shots, lines), [])

    def test_neighbours_look_alike(self):
        self.assertFails(lambda s: s[9].update(place=s[8]["place"], see=s[8]["see"], kind=s[8]["kind"]), "look alike")

    def test_too_much_standing_and_talking(self):
        self.assertFails(lambda s: [x.update(kind="talk") for x in s[::2]], "talk")

    def test_too_few_inserts(self):
        self.assertFails(lambda s: [x.update(kind="action") for x in s], "insert")

    def test_locked_camera(self):
        self.assertFails(lambda s: [x.update(move="still") for x in s[::5]], "still")

    def test_no_pull_outs(self):
        self.assertFails(lambda s: [x.update(move="push") for x in s], "pull")

    def test_flashback_keeps_normal_colour(self):
        self.assertFails(lambda s: s[7].update(kind="flashback", tone="normal"), "flashback")

    def test_all_lost_needs_a_colour_change(self):
        self.assertFails(lambda s: [x.update(tone="normal") for x in s], "all-lost")


class Cli(unittest.TestCase):
    def setUp(self):
        quiet = contextlib.redirect_stdout(io.StringIO())
        quiet.__enter__()
        self.addCleanup(quiet.__exit__, None, None, None)

    def folder(self):
        d = Path(tempfile.mkdtemp())
        lines, words = narration(3)
        (d / "lines.json").write_text(json.dumps(lines))
        (d / "words.json").write_text(json.dumps(words))
        return d

    def test_draft_writes_shots_json_and_never_overwrites(self):
        d = self.folder()
        self.assertEqual(shot_plan.main(["draft", str(d)]), 0)
        (d / "shots.json").write_text("[]")
        self.assertEqual(shot_plan.main(["draft", str(d)]), 1)
        self.assertEqual((d / "shots.json").read_text(), "[]")

    def test_check_repeats_the_storys_scene_problems(self):
        d = self.folder()
        shot_plan.main(["draft", str(d)])
        (d / "story.md").write_text("# T\nscenes: hall; roof\n\n## Narration\nOne line.\n")
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(shot_plan.main(["check", str(d)]), 1)
        self.assertIn("'roof' has no move words", out.getvalue())

    def test_check_exit_code_is_1_on_an_unfilled_draft(self):
        d = self.folder()
        shot_plan.main(["draft", str(d)])
        self.assertEqual(shot_plan.main(["check", str(d)]), 1)


if __name__ == "__main__":
    unittest.main()
