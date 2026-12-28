import json, re, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import assemble as A


def ff(*args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *map(str, args)], check=True)


def probe(f, entries):
    return subprocess.check_output(["ffprobe", "-v", "error", *entries, "-of", "json", str(f)]).decode()


def duration(f):
    return float(json.loads(probe(f, ["-show_entries", "format=duration"]))["format"]["duration"])


def peak_db(f, start=None, length=None):
    cut = (["-ss", str(start), "-t", str(length)] if start is not None else [])
    r = subprocess.run(["ffmpeg", "-v", "info", *cut, "-i", str(f), "-af", "astats=measure_overall=Peak_level:measure_perchannel=0", "-f", "null", "-"],
                       capture_output=True, text=True)
    m = re.findall(r"Peak level dB: (-?[\d.]+|-inf)", r.stderr)
    return float(m[-1]) if m and m[-1] != "-inf" else -200.0


class AssembleCase(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = Path(tempfile.mkdtemp())
        d = cls.tmp / "story"
        (d / "sfx").mkdir(parents=True)
        ff("-f", "lavfi", "-i", "color=c=blue:s=1080x1440:d=4:r=30", "-c:v", "libx264", "-pix_fmt", "yuv420p", d / "video.mp4")
        ff("-f", "lavfi", "-i", "anullsrc=r=44100:cl=mono", "-t", "4", d / "voice.wav")           # silent narration
        ff("-f", "lavfi", "-i", "sine=frequency=880:duration=1.5", "-af", "volume=0dB", d / "sfx/beep.wav")  # loud SFX
        ff("-f", "lavfi", "-i", "sine=frequency=440:duration=1", "-af", "volume=18dB", d / "sfx/loud.wav")   # ~0 dBFS
        cls.d = d
        cls._music = A.MUSIC
        A.MUSIC = None  # these tests measure SFX/narration alone

    @classmethod
    def tearDownClass(cls):
        A.MUSIC = cls._music
        shutil.rmtree(cls.tmp)

    def run_with(self, items):
        (self.d / "sfx.json").write_text(json.dumps({"items": items}))
        return A.assemble(self.d)


class TestAssemble(AssembleCase):
    def test_no_sfx_still_builds_with_audio_and_size(self):
        rep = self.run_with([])
        self.assertEqual(rep["state"], "done", rep)
        info = json.loads(probe(self.d / "final.mp4", ["-show_entries", "stream=codec_type,width,height,sample_rate"]))
        kinds = {s["codec_type"]: s for s in info["streams"]}
        self.assertEqual((kinds["video"]["width"], kinds["video"]["height"]), (1080, 1440))
        self.assertEqual(kinds["audio"]["sample_rate"], "48000")

    def test_sfx_lands_at_its_time(self):
        self.run_with([{"t": 2.0, "file": "sfx/beep.wav", "vol": 1.0}])
        self.assertLess(peak_db(self.d / "final.mp4", 0.5, 1.2), -60)    # silence before
        self.assertGreater(peak_db(self.d / "final.mp4", 2.1, 0.5), -30)   # the beep is there (the mix is loudness-levelled, so no fixed level)

    def test_sfx_past_the_end_never_lengthens_the_video(self):
        self.run_with([{"t": 3.8, "file": "sfx/beep.wav", "vol": 1.0}])
        self.assertAlmostEqual(duration(self.d / "final.mp4"), 4.0, delta=0.08)

    def test_200_percent_never_clips(self):
        self.run_with([{"t": 1.0, "file": "sfx/loud.wav", "vol": 2.0}, {"t": 1.0, "file": "sfx/loud.wav", "vol": 2.0}])  # +12 dB over full scale
        self.assertLessEqual(peak_db(self.d / "final.mp4"), 0.0)

    def test_report_written(self):
        self.run_with([{"t": 1.0, "file": "sfx/beep.wav", "vol": 1.0}])
        rep = json.loads((self.d / "assemble.json").read_text())
        self.assertEqual((rep["state"], rep["sfx"]), ("done", 1))


class TestMusic(unittest.TestCase):
    """background music: looped to the video length, under narration + SFX"""
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        d = self.tmp / "story"
        d.mkdir()
        ff("-f", "lavfi", "-i", "color=c=blue:s=1080x1440:d=4:r=30", "-c:v", "libx264", "-pix_fmt", "yuv420p", d / "video.mp4")
        ff("-f", "lavfi", "-i", "anullsrc=r=44100:cl=mono", "-t", "4", d / "voice.wav")
        self.song = self.tmp / "song.wav"
        ff("-f", "lavfi", "-i", "sine=frequency=330:duration=1.5", self.song)   # -18 dBFS, shorter than the video
        self.d, self._m, self._v = d, A.MUSIC, A.MUSIC_VOL
        A.MUSIC, A.MUSIC_VOL = self.song, 0.15
        (d / "music.json").write_text(json.dumps({"vol": 0.15}))

    def tearDown(self):
        A.MUSIC, A.MUSIC_VOL = self._m, self._v
        shutil.rmtree(self.tmp)

    def test_music_is_in_the_mix(self):
        rep = A.assemble(self.d)
        self.assertEqual(rep["state"], "done", rep)
        self.assertGreater(peak_db(self.d / "final.mp4", 0.3, 0.8), -45)
        self.assertEqual(rep["music"], {"file": "song.wav", "vol": 0.15})

    def test_music_loops_to_the_video_length(self):
        A.assemble(self.d)
        self.assertGreater(peak_db(self.d / "final.mp4", 2.0, 0.4), -45)   # past the song's own 1.5 s
        self.assertAlmostEqual(duration(self.d / "final.mp4"), 4.0, delta=0.08)

    def test_music_fades_out_at_the_end(self):
        A.assemble(self.d)
        self.assertLess(peak_db(self.d / "final.mp4", 3.85, 0.12), peak_db(self.d / "final.mp4", 1.0, 0.4) - 10)

    def test_story_can_turn_music_off(self):
        (self.d / "music.json").write_text(json.dumps({"file": None}))
        A.assemble(self.d)
        self.assertLess(peak_db(self.d / "final.mp4"), -60)
        self.assertEqual(json.loads((self.d / "assemble.json").read_text())["music"], None)


def ymax(f, t, crop):
    """peak luma of the frame at time t (selected by timestamp: input -ss + signalstats reports a different frame)"""
    r = subprocess.run(["ffmpeg", "-v", "info", "-i", str(f), "-an", "-vf", f"select='gte(t,{t})',crop={crop},signalstats,metadata=print",
                        "-frames:v", "1", "-f", "null", "-"], capture_output=True, text=True)
    return float(re.findall(r"lavfi.signalstats.YMAX=([\d.]+)", r.stderr)[0])


class TestStudioPipeline(unittest.TestCase):
    """SFX can be played in Studio and recorded in video.mp4's own audio track; captions burned from captions.ass;
    a test take may have no narration yet"""
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        d = self.tmp / "story"
        d.mkdir()
        # blue video whose own audio track is the Studio SFX: a beep from 1.0 to 2.0 s
        ff("-f", "lavfi", "-i", "color=c=blue:s=1080x1440:d=4:r=30", "-f", "lavfi", "-i",
           "sine=frequency=660:duration=4", "-af", "volume='if(between(t,1,2),1,0)':eval=frame",
           "-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac", "-shortest", d / "video.mp4")
        self.d, self._m = d, A.MUSIC
        A.MUSIC = None

    def tearDown(self):
        A.MUSIC = self._m
        shutil.rmtree(self.tmp)

    def test_builds_without_narration(self):
        rep = A.assemble(self.d)
        self.assertEqual(rep["state"], "done", rep)

    def test_studio_sfx_track_is_mixed_at_its_time(self):
        A.assemble(self.d)
        self.assertLess(peak_db(self.d / "final.mp4", 0.2, 0.6), -60)
        self.assertGreater(peak_db(self.d / "final.mp4", 1.2, 0.6), -30)

    def test_captions_are_burned_in(self):
        import captions
        (self.d / "captions.ass").write_text(captions.to_ass([("NINJA", 0.5)], end=2.0))
        A.assemble(self.d)
        top = "600:160:240:110"   # the caption band, centred at y=190
        self.assertGreater(ymax(self.d / "final.mp4", 0.8, top), ymax(self.d / "final.mp4", 3.0, top) + 100)


def mean_rgb(f, t, crop):
    """mean (r, g, b) of a crop 'w:h:x:y' of the frame at t seconds"""
    import numpy as np
    w, h = map(int, crop.split(":")[:2])
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(t), "-i", str(f), "-frames:v", "1", "-vf", f"crop={crop}",
                          "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(h, w, 3).reshape(-1, 3).mean(axis=0)


class TestSubscribeButton(AssembleCase):
    def test_subscribe_button_covers_the_roblox_topbar(self):
        # the Roblox menu buttons (top left of the portrait window) are covered by the button
        self.run_with([])
        x, y, w, h = A.TOPBAR_BOX
        r, g, b = mean_rgb(self.d / "final.mp4", 1.0, f"{w}:{h}:{x}:{y}")
        self.assertGreater(r, 150)   # red button over the blue test video
        self.assertLess(b, 140)
        r, g, b = mean_rgb(self.d / "final.mp4", 3.5, f"{w}:{h}:{x}:{y}")
        self.assertGreater(r, 150)   # on screen the whole video

    def test_watermark_moves_below_the_button(self):
        self.assertGreater(A.WM_Y, A.SUB_Y + A.SUB_H)


class TestFailures(unittest.TestCase):
    def test_missing_video_fails_clearly(self):
        with tempfile.TemporaryDirectory() as t:
            rep = A.assemble(Path(t))
            self.assertEqual(rep["state"], "failed")
            self.assertIn("video.mp4", rep["error"])




class TestMarks(AssembleCase):
    """watermark and subscribe button are the channel's own choice"""
    def tearDown(self):
        A.WATERMARK, A.SUBSCRIBE = None, ROOT / "assets/subscribe.png"

    def test_no_marks_leaves_the_picture_alone(self):
        A.WATERMARK = A.SUBSCRIBE = None
        rep = self.run_with([])
        self.assertEqual(rep["state"], "done", rep)
        r, g, b = mean_rgb(self.d / "final.mp4", 1.0, "300:100:10:10")
        self.assertLess(r, 30)
        self.assertGreater(b, 200)

    def test_a_watermark_without_the_button_sits_at_the_top(self):
        ff("-f", "lavfi", "-i", "color=c=white:s=200x200", "-frames:v", "1", self.d / "wm.png")
        A.WATERMARK, A.SUBSCRIBE = self.d / "wm.png", None
        self.run_with([])
        self.assertGreater(mean_rgb(self.d / "final.mp4", 1.0, "100:100:34:34")[0], 40)

    def test_music_still_plays_with_and_without_marks(self):
        ff("-f", "lavfi", "-i", "sine=frequency=330:duration=2", self.d / "song.wav")
        (self.d / "music.json").write_text(json.dumps({"file": "song.wav", "vol": 0.3}))
        try:
            for sub in (None, ROOT / "assets/subscribe.png"):
                A.WATERMARK, A.SUBSCRIBE = None, sub
                self.assertEqual(self.run_with([])["state"], "done")
                self.assertGreater(peak_db(self.d / "final.mp4", 1.0, 1.0), -45)
        finally:
            (self.d / "music.json").unlink()


if __name__ == "__main__":
    unittest.main()
