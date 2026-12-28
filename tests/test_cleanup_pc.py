import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
from cleanup_pc import plan


class Cleanup(unittest.TestCase):
    def setUp(self):
        self.r = Path(tempfile.mkdtemp())
        for name, state in (("up", "done"), ("going", "running")):
            for f in ("final.mp4", "video.mp4", "voice.wav", "thumbnail.jpg", "sfx/raw_sfx.wav", "sfx/mix.wav"):
                self.put(f"stories/{name}/{f}")
            (self.r / f"stories/{name}/upload.json").write_text(json.dumps({"state": state}))
            (self.r / f"stories/{name}/sfx.json").write_text('{"items":[{"file":"sfx/mix.wav"}]}')
            self.put(f"outbox/takes/{name}/take1.wav")
        self.put("outbox/takes/not-made/take1.wav")
        self.put("cap/wob-1"), self.put("cap/mine.png"), self.put("cap/mcp/x/a.mp4")

    def put(self, p):
        f = self.r / p
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text("x")

    def names(self, **k):
        return {str(f.relative_to(self.r)) for g in plan(self.r, self.r / "cap", **k).values() for f in g}

    def test_only_leftovers_of_uploaded_videos(self):
        self.assertEqual(self.names(), {"stories/up/sfx/raw_sfx.wav", "outbox/takes/up/take1.wav", "cap/wob-1", "cap/mcp/x/a.mp4"})

    def test_old_takes_only_when_asked_and_uploaded(self):
        self.assertEqual({n for n in self.names(old_takes=True) if "video" in n}, {"stories/up/video.mp4"})


if __name__ == "__main__":
    unittest.main()
