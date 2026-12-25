"""Copies tools/shared/join.js and tools/shared/ids.js into the guest page and the host page, each between its two marks.
Run it after every change to one of them:  python3 tools/shared/sync.py   (--check only says if a page is behind)"""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
END, late = "/* shared: end */\n", []
for p in ("index.html", "host/index.html"):
    s = old = (R / p).read_text()
    for n in ("join", "ids"):
        a = f"/* shared: start. Change tools/shared/{n}.js, then run tools/shared/sync.py */\n"
        i = s.index(a) + len(a)
        s = s[:i] + (R / f"tools/shared/{n}.js").read_text() + s[s.index(END, i):]
    if s != old:
        late.append(p)
        if "--check" not in sys.argv: (R / p).write_text(s)
print("up to date" if not late else ("behind: " if "--check" in sys.argv else "updated: ") + ", ".join(late))
sys.exit(1 if late and "--check" in sys.argv else 0)
