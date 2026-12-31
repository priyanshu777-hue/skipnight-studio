"""img/badge/<name>.webp (640 px) and <name>-s.webp (168 px) from the pictures medals.py made."""
import os
from PIL import Image
os.chdir(os.path.dirname(os.path.abspath(__file__)))
for a, b in dict(join="join", pearl="pearl", sapphire="sapphire", emerald="emerald", diamond="diamond", invite="houses", champ="crown", own="link").items():
    im = Image.open(f"out/{a}.png").convert("RGBA")
    im.resize((640, 640), Image.LANCZOS).save(f"../../img/badge/{b}.webp", quality=84, alpha_quality=90, method=6)
    im.resize((168, 168), Image.LANCZOS).save(f"../../img/badge/{b}-s.webp", quality=86, alpha_quality=92, method=6)
