#!/usr/bin/env python3
"""Unpack Studio script dumps into studio/ and check every hash (nothing is written unless size and hash match).
In Studio (execute_luau, Edit) return for each module, joined with newlines, at most ~95,000 characters per call:
  "@@@FILE <Service>/<Name> <#Source> <hash>\\n" .. Source .. "\\n@@@END"     hash: h = (h * 31 + byte) % 1000000007
Claude Code stores a big result in a file; run:  python3 scripts/studio_backup.py <result file> [<result file> ...]"""
import re, sys, pathlib
root = pathlib.Path(__file__).resolve().parent.parent / "studio"
bad = 0
for f in sys.argv[1:]:
    text = pathlib.Path(f).read_bytes().replace(b"\r\n", b"\n")
    for m in re.finditer(rb"@@@FILE (ReplicatedStorage|ServerStorage|ServerScriptService|StarterPlayerScripts)/(\w+) (\d+) (\d+)\n", text):
        where, name, size, want = m[1].decode(), m[2].decode(), int(m[3]), int(m[4])
        src = text[m.end():m.end() + size]
        h = 0
        for b in src: h = (h * 31 + b) % 1000000007
        if len(src) != size or h != want:
            bad += 1; print("NOT SAVED", name, len(src), "of", size); continue
        (root / where).mkdir(parents=True, exist_ok=True)
        ext = ".client.luau" if where == "StarterPlayerScripts" else ".luau"
        (root / where / f"{name}{ext}").write_bytes(src); print("ok", where, name, size)
sys.exit(1 if bad else 0)
