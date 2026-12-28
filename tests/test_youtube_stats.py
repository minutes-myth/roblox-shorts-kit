"""YouTube Analytics -> stories/performance.json. The HTTP layer is injected, so no test touches the network."""
import sys, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import perf_log as P
import youtube_stats as Y

LEDGER = [
    {"id": "shock-girl", "title": "This girl SHOCKS everyone she touches... except me!"},
    {"id": "mom-banned-snacks", "title": "Mom BANNED Snacks After 8 PM!"},
    {"id": "fake-boyfriend", "title": "This girl made me her FAKE boyfriend..."},
]
COLS = ["views", "likes", "comments", "shares", "subscribersGained", "estimatedMinutesWatched", "averageViewDuration", "averageViewPercentage"]


def report(rows, dims=("video",), cols=COLS):
    return {"columnHeaders": [{"name": n, "columnType": "DIMENSION"} for n in dims] + [{"name": n, "columnType": "METRIC"} for n in cols], "rows": rows}


class Parse(unittest.TestCase):
    def test_report_rows_become_dicts_by_column_name(self):
        r = Y.parse_report(report([["V1", 5421, 51, 1, 4, 17, 2700, 46, 66.96]]))
        self.assertEqual(r, [{"video": "V1", "views": 5421, "likes": 51, "comments": 1, "shares": 4, "subscribersGained": 17,
                              "estimatedMinutesWatched": 2700, "averageViewDuration": 46, "averageViewPercentage": 66.96}])

    def test_empty_report_is_an_empty_list(self):
        self.assertEqual(Y.parse_report({"columnHeaders": []}), [])


class Fields(unittest.TestCase):
    ROW = {"video": "V1", "views": 5421, "likes": 51, "comments": 1, "shares": 4, "subscribersGained": 17,
           "estimatedMinutesWatched": 2700, "averageViewDuration": 46, "averageViewPercentage": 66.96}

    def test_metrics_map_to_log_fields(self):
        f = Y.log_fields(self.ROW, engaged=3003)
        self.assertEqual((f["views"], f["likes"], f["comments"], f["shares"], f["subs"], f["engaged"]), (5421, 51, 1, 4, 17, 3003))
        self.assertEqual(f["watch_hours"], 45.0)
        self.assertEqual(f["avg_viewed"], 66.96)
        self.assertEqual(f["avg_view_s"], 46)

    def test_length_is_estimated_from_duration_and_percentage(self):
        self.assertEqual(Y.log_fields(self.ROW)["length_s"], 69)      # 46 s / 0.6696

    def test_no_percentage_means_no_length(self):
        self.assertNotIn("length_s", Y.log_fields({**self.ROW, "averageViewPercentage": 0}))

    def test_curve_start_and_end_in_percent(self):
        rows = [{"elapsedVideoTimeRatio": 0.01, "audienceWatchRatio": 1.45}, {"elapsedVideoTimeRatio": 0.5, "audienceWatchRatio": 0.62},
                {"elapsedVideoTimeRatio": 0.99, "audienceWatchRatio": 0.5}]
        self.assertEqual(Y.curve_ends(rows), (145, 50))

    def test_no_curve_is_none(self):
        self.assertEqual(Y.curve_ends([]), (None, None))


class Matching(unittest.TestCase):
    def test_youtube_title_is_a_cut_version_of_the_story_title(self):
        self.assertEqual(Y.match_slug("This girl SHOCKS everyone she touches...", LEDGER), "shock-girl")

    def test_emoji_and_case_do_not_matter(self):
        self.assertEqual(Y.match_slug("Mom BANNED Snacks After 8 PM! 🍩🚫", LEDGER), "mom-banned-snacks")

    def test_hook_with_dots_matches(self):
        self.assertEqual(Y.match_slug("This girl made me her FAKE boyfriend...", LEDGER), "fake-boyfriend")

    def test_unknown_title_has_no_slug(self):
        self.assertIsNone(Y.match_slug("Something we never made", LEDGER))

    def test_a_short_generic_title_does_not_match_by_accident(self):
        self.assertIsNone(Y.match_slug("This girl...", LEDGER))


def fake_get(uploads, per_video, engaged, curves):
    def get(url, **q):
        if url.endswith("/channels"):
            return {"items": [{"contentDetails": {"relatedPlaylists": {"uploads": "UP"}}}]}
        if url.endswith("/playlistItems"):
            return {"items": [{"contentDetails": {"videoId": v, "videoPublishedAt": d}, "snippet": {"title": t}} for v, t, d in uploads]}
        if q.get("dimensions") == "video" and "sort" not in q:      # real API rule: a per-video report must be sorted (found 2026-12-18)
            raise AssertionError("YouTube Analytics 400: per-video report needs sort=")
        if "elapsedVideoTimeRatio" in q.get("dimensions", ""):
            return curves[q["filters"].split("==")[1]]
        if "engagedViews" in q["metrics"]:
            return engaged
        return per_video
    return get


class Sync(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = Path(self.tmp.name) / "performance.json"
        self.get = fake_get(
            uploads=[("V1", "This girl SHOCKS everyone she touches...", "2026-12-12T11:28:47Z"), ("V2", "Totally new title", "2026-12-14T00:00:00Z")],
            per_video=report([["V1", 5421, 51, 1, 4, 17, 2700, 46, 66.96], ["V2", 100, 2, 0, 0, 0, 40, 20, 50.0]]),
            engaged=report([["V1", 5421, 3003], ["V2", 100, 40]], cols=["views", "engagedViews"]),
            curves={"V1": report([[0.01, 1.45], [0.99, 0.5]], dims=("elapsedVideoTimeRatio",), cols=["audienceWatchRatio"]),
                    "V2": report([], dims=("elapsedVideoTimeRatio",), cols=["audienceWatchRatio"])})

    def tearDown(self):
        self.tmp.cleanup()

    def test_sync_fills_the_log_under_the_story_slug(self):
        Y.sync(self.path, self.get, ledger=LEDGER, today="2026-12-18")
        row = next(r for r in P.load(self.path) if r["slug"] == "shock-girl")
        self.assertEqual((row["video_id"], row["views"], row["engaged"], row["subs"], row["curve_start"], row["curve_end"]), ("V1", 5421, 3003, 17, 145, 50))
        self.assertEqual(row["published"], "2026-12-12")

    def test_unknown_title_is_kept_under_a_yt_slug(self):
        Y.sync(self.path, self.get, ledger=LEDGER, today="2026-12-18")
        self.assertIn("yt-V2", [r["slug"] for r in P.load(self.path)])

    def test_sync_keeps_the_numbers_we_typed_by_hand(self):
        P.upsert(self.path, "shock-girl", stayed=78.7, changed="baseline")
        Y.sync(self.path, self.get, ledger=LEDGER, today="2026-12-18")
        row = next(r for r in P.load(self.path) if r["slug"] == "shock-girl")
        self.assertEqual((row["stayed"], row["changed"]), (78.7, "baseline"))

    def test_a_known_video_id_wins_over_the_title(self):
        P.upsert(self.path, "my-own-slug", video_id="V2")
        Y.sync(self.path, self.get, ledger=LEDGER, today="2026-12-18")
        slugs = [r["slug"] for r in P.load(self.path)]
        self.assertIn("my-own-slug", slugs)
        self.assertNotIn("yt-V2", slugs)

    def test_second_sync_does_not_duplicate_rows(self):
        Y.sync(self.path, self.get, ledger=LEDGER, today="2026-12-18")
        Y.sync(self.path, self.get, ledger=LEDGER, today="2026-12-18")
        self.assertEqual(len(P.load(self.path)), 2)


if __name__ == "__main__":
    unittest.main()
