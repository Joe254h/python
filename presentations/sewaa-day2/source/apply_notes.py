"""Write the speaker notes into the deck's notes pages, matched to each slide by its title."""
import re, sys
from pptx import Presentation
from pptx.util import Pt
from pptx.enum.shapes import PP_PLACEHOLDER
sys.path.insert(0, ".")
from speaker_notes import NOTES

def norm(t):
    return re.sub(r"\s+", " ", t.replace(" ", " ")).strip()

src, out = sys.argv[1], sys.argv[2]
prs = Presentation(src)
lookup = {norm(k): k for k in NOTES}
used = set()

def para(tf, first, parts, size=12, space_after=4):
    p = tf.paragraphs[0] if first else tf.add_paragraph()
    for text, bold in parts:
        r = p.add_run(); r.text = text; r.font.bold = bold; r.font.size = Pt(size)
    p.space_after = Pt(space_after)
    return p

for i, slide in enumerate(prs.slides, 1):
    title = next((sh for sh in slide.placeholders if sh.placeholder_format.type in (PP_PLACEHOLDER.TITLE, PP_PLACEHOLDER.CENTER_TITLE)), None)
    assert title is not None, f"slide {i} has no title placeholder"
    key = lookup.get(norm(title.text_frame.text))
    assert key, f"slide {i}: no note for title {title.text_frame.text!r}"
    used.add(key)
    n = NOTES[key]
    tf = slide.notes_slide.notes_text_frame
    tf.clear()
    para(tf, True, [(n["time"], True)])
    para(tf, False, [("KEY POINT: ", True), (n["key"], False)], space_after=8)
    para(tf, False, [("SAY", True)])
    for s in n["say"]:
        para(tf, False, [(s, False)], space_after=6)
    if n["ask"]:
        para(tf, False, [("ASK THE ROOM", True)])
        for a in n["ask"]:
            para(tf, False, [("– " + a, False)])
    if n["qa"]:
        para(tf, False, [("IF ASKED", True)])
        for q, a in n["qa"]:
            para(tf, False, [("Q: " + q, True)], space_after=0)
            para(tf, False, [("A: " + a, False)], space_after=6)
    if n["next"]:
        para(tf, False, [("NEXT: ", True), (n["next"], False)])

unused = set(NOTES) - used
assert not unused, f"notes never used: {unused}"
prs.save(out)
print(f"notes written to {len(prs.slides)} slides")
