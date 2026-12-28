"""scripts/youtube_auth.py: the sign-in URL and writing the refresh token into .env (never printed)."""
import sys, unittest
from pathlib import Path
from urllib.parse import parse_qs, urlparse

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import youtube_auth


class AuthUrl(unittest.TestCase):
    def setUp(self):
        self.url = youtube_auth.auth_url("cid.apps.googleusercontent.com", "http://127.0.0.1:5555/", "st4te")
        self.q = parse_qs(urlparse(self.url).query)

    def test_goes_to_googles_sign_in_page(self):
        self.assertTrue(self.url.startswith("https://accounts.google.com/o/oauth2/v2/auth?"))

    def test_asks_for_upload_and_read_only_scopes(self):
        # upload + read-only channel data + read-only analytics (for scripts/youtube_stats.py)
        self.assertEqual(self.q["scope"][0].split(), [
            "https://www.googleapis.com/auth/youtube.upload",
            "https://www.googleapis.com/auth/youtube.readonly",
            "https://www.googleapis.com/auth/yt-analytics.readonly"])

    def test_asks_for_a_refresh_token_and_forces_the_consent_screen(self):
        self.assertEqual(self.q["access_type"], ["offline"])
        self.assertEqual(self.q["prompt"], ["consent"])

    def test_carries_client_id_redirect_state_and_code_flow(self):
        self.assertEqual(self.q["client_id"], ["cid.apps.googleusercontent.com"])
        self.assertEqual(self.q["redirect_uri"], ["http://127.0.0.1:5555/"])
        self.assertEqual(self.q["state"], ["st4te"])
        self.assertEqual(self.q["response_type"], ["code"])


class SetEnvValue(unittest.TestCase):
    def test_replaces_an_existing_blank_line(self):
        out = youtube_auth.set_env_value("A=1\nYOUTUBE_REFRESH_TOKEN=\nB=2\n", "YOUTUBE_REFRESH_TOKEN", "tok")
        self.assertEqual(out, "A=1\nYOUTUBE_REFRESH_TOKEN=tok\nB=2\n")

    def test_appends_when_the_key_is_missing(self):
        out = youtube_auth.set_env_value("A=1\n", "YOUTUBE_REFRESH_TOKEN", "tok")
        self.assertEqual(out, "A=1\nYOUTUBE_REFRESH_TOKEN=tok\n")

    def test_appends_on_its_own_line_when_the_file_has_no_final_newline(self):
        out = youtube_auth.set_env_value("A=1", "YOUTUBE_REFRESH_TOKEN", "tok")
        self.assertEqual(out, "A=1\nYOUTUBE_REFRESH_TOKEN=tok\n")


if __name__ == "__main__":
    unittest.main()
