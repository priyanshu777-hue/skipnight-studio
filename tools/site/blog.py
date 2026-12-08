# Builds /blog/index.html and /blog/<slug>.html from posts/*.md
# Post format: "key: value" lines (title, date, desc, cover), then "---", then the text.
# Text: blank line = new paragraph, "## " = heading, "- " = list item, **bold**, [text](link).
import os, re, html, glob
def md(t):
    t = html.escape(t, quote=False)
    t = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", t)
    return re.sub(r"\[(.+?)\]\((.+?)\)", r'<a href="\2">\1</a>', t)
def render(body):
    out, lst = [], []
    def flush():
        if lst: out.append("<ul>" + "".join(f"<li>{md(x)}</li>" for x in lst) + "</ul>"); lst.clear()
    for block in body.strip().split("\n\n"):
        for line in block.split("\n"):
            if line.startswith("- "): lst.append(line[2:]); continue
            flush()
            if line.startswith("## "): out.append(f"<h2>{md(line[3:])}</h2>")
            elif line.strip(): out.append(f"<p>{md(line)}</p>")
        flush()
    return "".join(out)
def load(folder):
    posts = []
    for f in glob.glob(os.path.join(folder, "*.md")):
        head, body = open(f, encoding="utf-8").read().split("\n---\n", 1)
        meta = dict(l.split(": ", 1) for l in head.strip().split("\n"))
        meta["slug"] = os.path.basename(f)[:-3]; meta["html"] = render(body)
        meta["mins"] = max(1, round(len(body.split()) / 200))
        posts.append(meta)
    return sorted(posts, key=lambda p: p["date"], reverse=True)
