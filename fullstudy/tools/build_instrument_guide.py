#!/usr/bin/env python3
"""
A readable Word version of the four new instruments, so the fieldwork team can
review and brief from them without opening an XLSForm.

Run from fullstudy/:  python3 tools/build_instrument_guide.py
"""
import glob, os
from openpyxl import load_workbook
from docx import Document
from docx.shared import Pt, Inches, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

ORDER = [
    ("kii_dept_finance",        "Schedule this one first. The fee ceiling and the market-wide "
                                "surcharge are both Finance decisions, and no other interview "
                                "in the study asks about either."),
    ("kii_dept_education",      "Holds ECDE, and therefore caregiver qualification standards "
                                "and any posting of county staff. Caregiver training and ratio "
                                "is the most valued feature in the whole study."),
    ("kii_development_partner", "The parent fee will not fund the service traders describe. "
                                "This is the interview that tests whether anyone else could "
                                "close the gap."),
    ("fgd_men_traders",         "The survey reached 48 men out of 338, so almost everything it "
                                "records about men's attitudes was reported by women. This "
                                "group asks men directly."),
]

doc = Document()
st = doc.styles["Normal"]; st.font.name = "Times New Roman"; st.font.size = Pt(11)

doc.add_heading("Four new instruments for the qualitative fieldwork", level=1)
doc.add_heading("Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets",
                level=2)
doc.add_paragraph(
    "The readiness audit of the deployed instruments found four groups in the sampling plan "
    "with no instrument at all. These are those four. Each follows the structure of the guides "
    "already deployed: session details, a note reminding the interviewer that hints are probes "
    "and are not read out, consent with a stop rule, a recording file reference, substantive "
    "sections tagged to the study objectives, and a close that records which sections were not "
    "covered and why.")
doc.add_paragraph(
    "Probes are written against what the trader survey found, so each interview tests those "
    "findings rather than restating them. Where a probe quotes a figure, the interviewer should "
    "ask for the respondent's own answer before offering it.")
doc.add_paragraph(
    "The matching XLSForms are in out/instruments/ and upload to KoboToolbox as they are. "
    "Deploy each as a separate asset rather than a new version of an existing form.")

for idstr, why in ORDER:
    path = f"out/instruments/{idstr}.xlsx"
    wb = load_workbook(path)
    sv, stt = wb["survey"], wb["settings"]
    hdr = [c.value for c in sv[1]]
    rows = [dict(zip(hdr, [c.value for c in r])) for r in sv.iter_rows(min_row=2)]
    title = stt["A2"].value

    doc.add_page_break()
    doc.add_heading(title, level=1)
    p = doc.add_paragraph(); r = p.add_run("Why this interview: "); r.bold = True
    p.add_run(why)
    nq = sum(1 for x in rows if (x["type"] or "").split(" ")[0] in
             ("text", "integer", "decimal", "select_one", "select_multiple", "date", "time"))
    nsec = sum(1 for x in rows if (x["type"] or "") == "begin_group"
               and not (x["name"] or "").startswith("grp_"))
    p = doc.add_paragraph()
    p.add_run(f"{nq} questions across {nsec} substantive sections. Form id: {idstr}.").italic = True

    skip_groups = {"grp_intro", "grp_consent", "grp_close", "grp_participants",
                   "grp_summary"}
    show, first = False, True
    for x in rows:
        t, nm, lab, hint = (x["type"] or ""), (x["name"] or ""), (x["label"] or ""), (x["hint"] or "")
        if t == "begin_group":
            show = nm not in skip_groups
            if show:
                doc.add_heading(lab, level=2)
            continue
        if t in ("end_group", "begin_repeat", "end_repeat", "calculate"):
            continue
        if not show or not lab:
            continue
        if t == "note":
            p = doc.add_paragraph(); p.add_run(lab).italic = True
            continue
        p = doc.add_paragraph(lab)
        p.paragraph_format.space_after = Pt(2)
        if t.startswith(("select_one", "select_multiple")):
            lname = t.split(" ", 1)[1]
            opts = [c[2].value for c in wb["choices"].iter_rows(min_row=2) if c[0].value == lname]
            q = doc.add_paragraph()
            q.paragraph_format.left_indent = Inches(0.3)
            q.paragraph_format.space_after = Pt(2)
            rr = q.add_run("Record: " + "; ".join(opts)); rr.italic = True
            rr.font.size = Pt(9.5); rr.font.color.rgb = RGBColor(0x44, 0x44, 0x44)
        if hint:
            q = doc.add_paragraph()
            q.paragraph_format.left_indent = Inches(0.3)
            q.paragraph_format.space_after = Pt(8)
            rr = q.add_run("Probe (do not read out): " + hint)
            rr.italic = True; rr.font.size = Pt(9.5)
            rr.font.color.rgb = RGBColor(0x66, 0x66, 0x66)

doc.add_page_break()
doc.add_heading("Before fieldwork", level=1)
for i, t in enumerate([
    "Upload each XLSForm to KoboToolbox as a separate asset. Do not add them as versions of an "
    "existing form: the trader questionnaire already carries five deployed versions, and the "
    "harmonisation that caused is documented in the data quality report.",
    "Brief interviewers that hints are probes and are not read out. Several probes quote survey "
    "figures, and offering those before the respondent has answered will anchor them.",
    "Confirm the consent form and the information sheet cover these four groups. The focus "
    "group with men traders needs group consent, the three interviews need individual consent.",
    "Populate the recording file reference in every session. It is the only link between the "
    "Kobo record and the transcript, and the analysis depends on it.",
    "Schedule Finance first, then Education, then the development partner. The men's focus "
    "groups can run alongside the women's, in the same markets, with a different facilitator.",
], 1):
    doc.add_paragraph(f"{i}. {t}")

out = "out/Four_New_Instruments.docx"
doc.save(out)
print(f"Written: {out}")
