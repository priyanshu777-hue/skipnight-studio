"""Copies tools/shared/join.js into the guest page and the host page, between the two marks.
Run it after every change to join.js:  python3 tools/shared/sync.py   (--check only says if a page is behind)"""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
A, B = "/* shared: start. Change tools/shared/join.js, then run tools/shared/sync.py */\n", "/* shared: end */\n"
src, late = (R / "tools/shared/join.js").read_text(), []
for p in ("index.html", "host/index.html"):
    s = (R / p).read_text(); i, j = s.index(A) + len(A), s.index(B)
    if s[i:j] != src:
        late.append(p)
        if "--check" not in sys.argv: (R / p).write_text(s[:i] + src + s[j:])
print("up to date" if not late else ("behind: " if "--check" in sys.argv else "updated: ") + ", ".join(late))
sys.exit(1 if late and "--check" in sys.argv else 0)
