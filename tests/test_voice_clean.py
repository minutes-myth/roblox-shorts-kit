import sys, pathlib, unittest
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "scripts"))
import voice_clean as V

SR = 44100


def level(x):
    return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)


class VoiceClean(unittest.TestCase):
    def setUp(self):
        rng = np.random.default_rng(1)
        t = np.arange(SR * 3) / SR
        self.word = ((t > .5) & (t < 1.0)) | ((t > 2.0) & (t < 2.5))
        self.x = rng.normal(0, 10 ** (-62 / 20), t.size) + self.word * 0.2 * np.sin(2 * np.pi * 220 * t)
        self.y = V.clean(self.x, SR)

    def test_pause_is_silent(self):
        self.assertLess(level(self.y[int(1.3 * SR):int(1.9 * SR)]), -95)

    def test_words_are_untouched(self):
        np.testing.assert_array_equal(self.y[self.word], self.x[self.word])

    def test_length_is_unchanged(self):
        self.assertEqual(self.x.size, self.y.size)

    def test_soft_word_ending_is_kept(self):
        t = np.arange(SR) / SR
        x = 0.2 * np.sin(2 * np.pi * 220 * t) * np.exp(-t * 12)     # fades from -17 dB
        y = V.clean(x, SR)
        loud = slice(0, int(.25 * SR))                               # down to about -43 dB
        np.testing.assert_array_equal(y[loud], x[loud])


if __name__ == "__main__":
    unittest.main()
