"""
Layout helpers for the presentation.

python-pptx does not measure text, so a box can silently overflow. These
helpers estimate the height a block of text needs at a given size and shrink
the size until it fits the space allowed. Estimates come from Calibri's average
advance width, about 0.48 of the font size, with a wrap penalty for the ragged
right edge. They are deliberately slightly pessimistic, so a block that the
estimate says fits will fit when rendered.
"""
from math import ceil
from pptx.util import Pt, Emu, Inches
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN

EMU_PER_PT = 12700
AVG_CHAR = 0.48      # Calibri average advance, as a fraction of font size
WRAP_SLACK = 0.94    # a ragged right edge wastes a little of each line

def _lines_for(text, width_pt, size):
    """Lines a single paragraph needs at this size."""
    if not text:
        return 1
    cpl = max(8, int((width_pt * WRAP_SLACK) / (AVG_CHAR * size)))
    return max(1, ceil(len(text) / cpl))

def text_height_pt(paras, width_emu, size, line_spacing=1.15, space_after=8):
    """Height a list of paragraphs needs, in points."""
    width_pt = width_emu / EMU_PER_PT
    total = 0.0
    for t in paras:
        total += _lines_for(t, width_pt, size) * size * line_spacing + space_after
    return total

def fit_size(paras, width_emu, height_emu, start=16, floor=9.5,
             line_spacing=1.15, space_after=8):
    """Largest size from start down to floor whose text fits the box."""
    avail_pt = height_emu / EMU_PER_PT
    size = start
    while size > floor:
        if text_height_pt(paras, width_emu, size, line_spacing, space_after) <= avail_pt:
            return size
        size -= 0.5
    return floor

def fitted_textbox(slide, left, top, width, height, paras, start=16, floor=9.5,
                   color=RGBColor(0x19, 0x19, 0x19), bold=False, leads=None,
                   lead_color=RGBColor(0x25, 0x7D, 0xE0), line_spacing=1.15,
                   space_after=8, align=PP_ALIGN.LEFT, font="Calibri"):
    """
    Add a text box whose font size is chosen so the content fits `height`.
    `leads` optionally gives a short bold lead-in per paragraph.
    """
    if isinstance(paras, str):
        paras = [paras]
    measured = [((leads[i] + "   ") if leads and leads[i] else "") + p
                for i, p in enumerate(paras)]
    size = fit_size(measured, width, height, start, floor, line_spacing, space_after)
    box = slide.shapes.add_textbox(left, top, width, height)
    tf = box.text_frame
    tf.word_wrap = True
    for i, t in enumerate(paras):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.alignment = align
        p.space_after = Pt(space_after)
        p.line_spacing = line_spacing
        if leads and leads[i]:
            r = p.add_run(); r.text = leads[i] + "   "
            r.font.size = Pt(size); r.font.bold = True
            r.font.color.rgb = lead_color; r.font.name = font
        r = p.add_run(); r.text = t
        r.font.size = Pt(size); r.font.bold = bold
        r.font.color.rgb = color; r.font.name = font
    return box, size

def table_height_emu(rows, col_w, width_emu, size=11, pad_pt=7, min_row_pt=22):
    """Height a table needs, allowing for cells that wrap."""
    total = sum(col_w)
    h = 0.0
    for row in rows:
        tallest = min_row_pt
        for j, cell in enumerate(row):
            cw = width_emu * col_w[j] / total
            inner = cw - Inches(0.18)
            lines = _lines_for(str(cell), inner / EMU_PER_PT, size)
            tallest = max(tallest, lines * size * 1.12 + pad_pt)
        h += tallest
    return Emu(int(h * EMU_PER_PT))

def fit_table_size(rows, col_w, width_emu, height_emu, start=11.5, floor=8.0):
    """Largest table font size whose rows fit the space allowed."""
    size = start
    while size > floor:
        if table_height_emu(rows, col_w, width_emu, size) <= height_emu:
            return size
        size -= 0.5
    return floor


def fill_rows(table_shape, rows, col_w, width_emu, size, target_h):
    """
    Spread a table down to `target_h`.

    A table whose content is short otherwise sits in the top third of the
    slide with empty space under it. PowerPoint treats a row height as a
    minimum, so scaling each row up by the same factor fills the area without
    squashing a row whose text wraps.
    """
    natural = [0.0] * len(rows)
    for i, row in enumerate(rows):
        tallest = 22.0
        for j, cell in enumerate(row):
            cw = width_emu * col_w[j] / sum(col_w)
            lines = _lines_for(str(cell), (cw - Inches(0.18)) / EMU_PER_PT, size)
            tallest = max(tallest, lines * size * 1.12 + 7)
        natural[i] = tallest
    total = sum(natural)
    if total <= 0:
        return
    scale = (target_h / EMU_PER_PT) / total
    if scale <= 1.0:
        return
    scale = min(scale, 2.4)          # beyond this the rows look stretched
    for i, h in enumerate(natural):
        table_shape.table.rows[i].height = Emu(int(h * scale * EMU_PER_PT))
