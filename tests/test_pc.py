"""scripts/pc.py + setup_pc.py: a fresh clone finds its own recorder, encoder and keys."""
import hashlib
import io
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO / "scripts"))
import pc
import setup_pc


class Base(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory()
        self.addCleanup(t.cleanup)
        self.t = Path(t.name)

    def put(self, p, text="x"):
        f = self.t / p
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(text)
        return f


class Keys(Base):
    def test_missing_keys_are_named_and_blank_counts_as_missing(self):
        f = self.put(".env", "# note\nA=1\nB=\n")
        self.assertEqual(pc.missing_keys(f, ["A", "B", "C"]), ["B", "C"])


class Recorder(Base):
    def test_ffmpeg_is_the_override_or_the_one_in_the_repo(self):
        self.put("repo/tools/ffmpeg/ffmpeg.exe")
        self.assertEqual(pc.ffmpeg_win(self.t / "repo", {}), self.t / "repo/tools/ffmpeg/ffmpeg.exe")
        self.assertEqual(pc.ffmpeg_win(self.t / "repo", {"FFMPEG_WIN": "/x/f.exe"}), Path("/x/f.exe"))

    def test_no_ffmpeg_is_none(self):
        self.assertIsNone(pc.ffmpeg_win(self.t, {}))

    def test_encoder_is_the_first_that_really_encodes(self):
        self.assertEqual(pc.encoder(lambda e: True), "amf")
        self.assertEqual(pc.encoder(lambda e: e == "h264_nvenc"), "nvenc")
        self.assertEqual(pc.encoder(lambda e: e == "h264_qsv"), "qsv")
        self.assertEqual(pc.encoder(lambda e: False), "x264")

    def test_captures_folder_is_found_for_any_windows_user(self):
        self.put("Users/someone/AppData/Local/Roblox/tmp-capture-storage/a")
        self.assertEqual(pc.captures(self.t / "Users").parts[-5], "someone")


class Setup(Base):
    def zipped(self):
        b = io.BytesIO()
        with zipfile.ZipFile(b, "w") as z:
            z.writestr("ffmpeg-9/bin/ffmpeg.exe", "program")
            z.writestr("ffmpeg-9/README.txt", "no")
        return b.getvalue()

    def test_unpack_puts_only_the_program_in_tools(self):
        data = self.zipped()
        out = setup_pc.unpack_ffmpeg(data, hashlib.sha256(data).hexdigest(), self.t)
        self.assertEqual(out.read_text(), "program")
        self.assertEqual([f.name for f in self.t.rglob("*") if f.is_file()], ["ffmpeg.exe"])

    def test_a_changed_download_is_refused(self):
        with self.assertRaises(SystemExit):
            setup_pc.unpack_ffmpeg(self.zipped(), "0" * 64, self.t)
        self.assertEqual(list(self.t.iterdir()), [])

    def test_env_file_is_made_once_and_never_overwritten(self):
        self.put(".env.example", "FISH_API_KEY=\n")
        setup_pc.make_env(self.t)
        self.assertEqual((self.t / ".env").read_text(), "FISH_API_KEY=\n")
        self.put(".env", "FISH_API_KEY=mine\n")
        setup_pc.make_env(self.t)
        self.assertEqual((self.t / ".env").read_text(), "FISH_API_KEY=mine\n")

    def test_report_fails_on_a_needed_part_but_not_on_an_optional_one(self):
        ok, need, later = ("A", True, "", True), ("B", False, "do b", True), ("C", False, "do c", False)
        self.assertEqual(setup_pc.report([ok, later], out=lambda *_: None), 0)
        self.assertEqual(setup_pc.report([ok, need], out=lambda *_: None), 1)


class Repo(unittest.TestCase):
    def test_pc_prints_where_studio_leaves_its_captures(self):
        import subprocess
        out = subprocess.run([sys.executable, str(REPO / "scripts/pc.py"), "captures"], capture_output=True, text=True)
        self.assertEqual((out.returncode, out.stdout.strip()), (0, str(pc.captures())))

    def test_clone_brings_the_studio_connection(self):
        import json
        s = json.loads((REPO / ".mcp.json").read_text())["mcpServers"]["Roblox_Studio"]
        self.assertEqual(s["command"], "cmd.exe")

    def test_example_env_names_every_key_and_holds_no_value(self):
        rows = [l.split("=", 1) for l in (REPO / ".env.example").read_text().splitlines() if "=" in l and not l.startswith("#")]
        self.assertTrue({k for k, _ in rows} >= set(setup_pc.VOICE_KEYS + setup_pc.UPLOAD_KEYS))
        self.assertEqual([k for k, v in rows if v.strip()], [])

    def test_the_kit_holds_no_personal_path(self):
        import subprocess
        files = subprocess.check_output(["git", "-C", str(REPO), "ls-files", "-co", "--exclude-standard"], text=True).splitlines()
        for f in files:
            if Path(f).suffix in (".py", ".sh", ".md", ".luau", ".json", ".ps1") and f != "tests/test_pc.py":
                self.assertNotRegex((REPO / f).read_text(errors="replace"), r"/home/[a-z]+/|/mnt/c/(?!Users)|Users/(?!\*)\w+/", f)


if __name__ == "__main__":
    unittest.main()
