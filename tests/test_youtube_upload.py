import sys, tempfile, unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import youtube_upload as u


class ThumbnailRequestTest(unittest.TestCase):
    def _file(self, name, data=b"\xff\xd8jpegdata"):
        d = tempfile.mkdtemp()
        p = Path(d) / name
        p.write_bytes(data)
        return p

    def test_jpeg_goes_to_thumbnails_set_for_that_video(self):
        req = u.thumbnail_request("abc123", self._file("thumb.jpg"), "TOK")
        self.assertEqual(req.full_url, "https://www.googleapis.com/upload/youtube/v3/thumbnails/set?videoId=abc123")
        self.assertEqual(req.get_method(), "POST")
        self.assertEqual(req.get_header("Content-type"), "image/jpeg")
        self.assertEqual(req.get_header("Authorization"), "Bearer TOK")
        self.assertEqual(req.data, b"\xff\xd8jpegdata")

    def test_png_gets_png_content_type(self):
        req = u.thumbnail_request("v", self._file("t.png"), "TOK")
        self.assertEqual(req.get_header("Content-type"), "image/png")

    def test_over_2mb_is_refused_before_sending(self):
        with self.assertRaises(ValueError):
            u.thumbnail_request("v", self._file("big.jpg", b"0" * (2 * 1024 * 1024 + 1)), "TOK")


class TestCredit(unittest.TestCase):
    """the music credit of channel.json goes into every description, once"""
    def test_credit_added_once(self):
        d = u.with_credits(u.with_credits("A funny skit.", "Music: X by Y"), "Music: X by Y")
        self.assertTrue(d.startswith("A funny skit."))
        self.assertEqual(d.count("Music: X by Y"), 1)

    def test_no_credit_set_changes_nothing(self):
        self.assertEqual(u.with_credits("A funny skit.", ""), "A funny skit.")


if __name__ == "__main__":
    unittest.main()
