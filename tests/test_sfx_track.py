import sys, unittest
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import sfx_track as T

SR = T.SR


def burst(track, at, length, peak):
    a = int(at * SR)
    t = np.arange(int(length * SR)) / SR
    track[a:a + len(t)] += (np.sin(2 * np.pi * 700 * t) * peak)[:, None]


def capture():
    """silence, the sync smack at 2.0 s, then `pop` 1.5 s and `thud` 2.5 s after it (each slot 1 s)"""
    x = np.zeros((SR * 6, 2), np.float32)
    burst(x, 2.0, 0.1, 0.8); burst(x, 3.5, 0.2, 0.3); burst(x, 4.5, 0.2, 0.5)
    return x


TAPE = {"seconds": 5, "ceil": 0.22, "order": [["pop", 1.0, 0.3], ["thud", 1.0, 0.5]],
        "cues": [dict(t=1.0, name="pop", vol=0.5, dur=0.2, pitch=1, at=0, pan=0),
                 dict(t=3.0, name="thud", vol=1.0, dur=0.2, pitch=1, at=0, pan=0)]}


def peak(track, a, b):
    return float(np.abs(track[int(a * SR):int(b * SR)]).max())


class TestTrack(unittest.TestCase):
    def test_every_sound_lands_on_its_time_at_its_planned_level(self):
        t = T.build([capture()], [TAPE])
        self.assertEqual(len(t), 5 * SR)
        self.assertLess(peak(t, 0, 0.98), 0.001)
        self.assertAlmostEqual(peak(t, 1.0, 1.2), 0.15, delta=0.01)      # vol 0.5 x measured peak 0.3
        self.assertAlmostEqual(peak(t, 3.0, 3.2), 0.22, delta=0.005)     # held under the ceiling

    def test_overlapping_sounds_stay_under_the_ceiling(self):
        both = dict(TAPE, cues=[dict(c, t=1.0) for c in TAPE["cues"]])
        self.assertLessEqual(np.abs(T.build([capture()], [both])).max(), 0.2201)

    def test_a_silent_capture_is_named(self):
        x = capture(); x[int(3.3 * SR):int(4.3 * SR)] = 0
        with self.assertRaisesRegex(SystemExit, "pop"):
            T.build([x], [TAPE])

    def test_the_far_ear_gets_less(self):
        t = T.build([capture()], [dict(TAPE, cues=[dict(TAPE["cues"][0], pan=0.4)])])
        self.assertLess(np.abs(t[:, 0]).max(), np.abs(t[:, 1]).max() * 0.7)


if __name__ == "__main__":
    unittest.main()
