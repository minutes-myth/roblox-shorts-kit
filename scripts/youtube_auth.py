"""Sign in to the YouTube channel ONCE and save the refresh token in .env (you run this yourself, never Claude).
    python3 scripts/youtube_auth.py
Needs YOUTUBE_CLIENT_ID and YOUTUBE_CLIENT_SECRET in .env (the Google Cloud OAuth client, type Desktop app).
Opens Google's sign-in page: sign in with your channel's Google account and allow "upload videos". Google then sends the browser to
http://127.0.0.1:<port>/ on this PC (installed-app loopback flow); this script catches it, trades the code for a refresh token and writes
YOUTUBE_REFRESH_TOKEN into .env. The token is never printed. Standard library only. Scopes: youtube.upload, youtube.readonly, yt-analytics.readonly."""
import json, os, secrets, subprocess, sys, urllib.parse, urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent

AUTH_URL = "https://accounts.google.com/o/oauth2/v2/auth"
TOKEN_URL = "https://oauth2.googleapis.com/token"
SCOPE = " ".join([
    "https://www.googleapis.com/auth/youtube.upload",
    "https://www.googleapis.com/auth/youtube.readonly",          # read our video titles / stats
    "https://www.googleapis.com/auth/yt-analytics.readonly",     # YouTube Analytics API (enabled in the Cloud project)
])
PORT = 8776   # Google Cloud client > Authorized redirect URIs must contain http://127.0.0.1:8776/ 


def auth_url(client_id: str, redirect: str, state: str) -> str:
    q = dict(client_id=client_id, redirect_uri=redirect, response_type="code", scope=SCOPE,
             access_type="offline", prompt="consent", state=state)
    return AUTH_URL + "?" + urllib.parse.urlencode(q)


def set_env_value(text: str, key: str, value: str) -> str:
    """text of a .env with KEY=value set (replaces the line, or appends it)."""
    lines, done = text.splitlines(), False
    for i, line in enumerate(lines):
        if line.partition("=")[0].strip() == key:
            lines[i], done = f"{key}={value}", True
            break
    if not done:
        lines.append(f"{key}={value}")
    return "\n".join(lines) + "\n"


def read_env() -> dict:
    env = ROOT / ".env"
    if not env.exists():
        sys.exit(".env is missing: create .env with YOUTUBE_CLIENT_ID and YOUTUBE_CLIENT_SECRET first")
    return {k.strip(): v.strip() for k, _, v in (l.partition("=") for l in env.read_text().splitlines() if "=" in l and not l.startswith("#"))}


def main():
    env = read_env()
    cid, secret = env.get("YOUTUBE_CLIENT_ID", ""), env.get("YOUTUBE_CLIENT_SECRET", "")
    if not cid or not secret:
        sys.exit("YOUTUBE_CLIENT_ID / YOUTUBE_CLIENT_SECRET are blank in .env: add the OAuth client from Google Cloud first")
    state, got = secrets.token_urlsafe(16), {}

    class H(BaseHTTPRequestHandler):
        def do_GET(self):
            q = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
            if "code" not in q and "error" not in q:
                self.send_response(404); self.end_headers(); return
            got.update({k: v[0] for k, v in q.items()})
            self.send_response(200); self.send_header("Content-Type", "text/plain; charset=utf-8"); self.end_headers()
            self.wfile.write("Done. You can close this tab and go back to the terminal.".encode())
        def log_message(self, *a): pass

    srv = HTTPServer(("127.0.0.1", PORT), H)   # fixed port: a Web-type OAuth client must list this exact redirect URI
    redirect = f"http://127.0.0.1:{srv.server_port}/"
    url = auth_url(cid, redirect, state)
    print("Opening Google's sign-in page. Sign in with your channel's Google account and allow uploads.\nIf no browser opens, open this link yourself:\n" + url)
    subprocess.run(["powershell.exe", "-NoProfile", "-Command", f"Start-Process '{url}'"], check=False,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    srv.timeout = 300
    srv.handle_request()
    srv.server_close()
    if got.get("state") != state or "code" not in got:
        sys.exit("Sign-in was not completed (" + got.get("error", "no answer in 5 minutes or wrong state") + "). Run it again.")
    body = urllib.parse.urlencode(dict(code=got["code"], client_id=cid, client_secret=secret, redirect_uri=redirect, grant_type="authorization_code")).encode()
    try:
        tok = json.load(urllib.request.urlopen(urllib.request.Request(TOKEN_URL, data=body), timeout=60))
    except Exception as ex:
        sys.exit(f"Google refused the code ({type(ex).__name__}); run it again.")
    refresh = tok.get("refresh_token")
    if not refresh:
        sys.exit("Google gave no refresh token. Remove this app at https://myaccount.google.com/permissions and run it again.")
    env_file = ROOT / ".env"
    env_file.write_text(set_env_value(env_file.read_text(), "YOUTUBE_REFRESH_TOKEN", refresh))
    os.chmod(env_file, 0o600)
    print("Saved YOUTUBE_REFRESH_TOKEN in .env (not shown).")


if __name__ == "__main__":
    main()
