"""Printable speaker notes: each slide image with its script below, built from speaker_notes.py."""
import html, re, sys
from pptx import Presentation
from pptx.enum.shapes import PP_PLACEHOLDER
sys.path.insert(0, ".")
from speaker_notes import NOTES

deck, imgdir, out = sys.argv[1:4]
norm = lambda t: re.sub(r"\s+", " ", t.replace(" ", " ")).strip()
lookup = {norm(k): k for k in NOTES}
e = html.escape
pages = []
for i, slide in enumerate(Presentation(deck).slides, 1):
    t = next(sh for sh in slide.placeholders if sh.placeholder_format.type in (PP_PLACEHOLDER.TITLE, PP_PLACEHOLDER.CENTER_TITLE))
    n = NOTES[lookup[norm(t.text_frame.text)]]
    parts = [f'<section><div class="head"><span class="num">Slide {i}</span><span class="time">{e(n["time"])}</span></div>',
             f'<img src="s-{i:02d}.png" alt="Slide {i}">',
             f'<p class="key"><b>Key point:</b> {e(n["key"])}</p>',
             '<h3>Say</h3>'] + [f'<p>{e(s)}</p>' for s in n["say"]]
    if n["ask"]:
        parts += ['<h3>Ask the room</h3><ul>'] + [f'<li>{e(a)}</li>' for a in n["ask"]] + ['</ul>']
    if n["qa"]:
        parts += ['<h3>If asked</h3>'] + [f'<p class="q"><b>Q: {e(q)}</b><br>A: {e(a)}</p>' for q, a in n["qa"]]
    if n["next"]:
        parts += [f'<p class="next"><b>Next:</b> {e(n["next"])}</p>']
    pages.append("".join(parts) + "</section>")

doc = f"""<!doctype html><html><head><meta charset="utf-8"><title>Speaker notes</title><style>
@page {{ size: A4; margin: 14mm 16mm; }}
body {{ font-family: Carlito, Calibri, Arial, sans-serif; color: #13293D; font-size: 11.5pt; line-height: 1.38; margin: 0; }}
h1 {{ font-size: 18pt; color: #0B3A53; margin: 0 0 2mm; }}
.sub {{ color: #5B7083; margin: 0 0 5mm; }}
section {{ break-before: page; }}
section:first-of-type {{ break-before: auto; }}
.head {{ display: flex; justify-content: space-between; font-weight: bold; color: #0B3A53; border-bottom: 1.5pt solid #0B3A53; padding-bottom: 1.5mm; margin-bottom: 3mm; }}
.time {{ color: #0B6FB8; }}
img {{ width: 100%; border: 0.75pt solid #D5DEE6; border-radius: 2mm; }}
.key {{ background: #FCF0D6; padding: 2.5mm 3mm; border-radius: 2mm; margin: 3mm 0; }}
h3 {{ font-size: 10pt; letter-spacing: 0.06em; text-transform: uppercase; color: #0B6FB8; margin: 3.5mm 0 1mm; }}
p {{ margin: 0 0 2mm; }} ul {{ margin: 0 0 2mm; padding-left: 6mm; }}
.q {{ break-inside: avoid; }} .next {{ color: #2E8B3E; margin-top: 3mm; }}
</style></head><body>
<h1>Speaker notes · Day 2: data quality control, preprocessing, normalization and missing data</h1>
<p class="sub">SEWAA / ACRIFI cGAN workshop · Tuesday 1 December 2026 · 10:30–13:00 · Onomo Hotel, Kigali · Joel Nyongesa</p>
{''.join(pages)}
</body></html>"""
open(out, "w", encoding="utf-8").write(doc)
print("pages:", len(pages))
