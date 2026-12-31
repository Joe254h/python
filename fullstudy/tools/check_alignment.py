#!/usr/bin/env python3
"""
Cross-document alignment check.

Every headline figure is computed once in R/00_figures.R and written to
out/figures.csv. This checks that the documents and reports agree with that
file, and with each other.

Two kinds of check:

  VALUE   a claim that should appear with a specific value. The checker finds
          the claim's wording in each document and reads the number next to it.
          A document stating a different number is a contradiction.

  PRESENT a figure that must appear somewhere, so a silent drop is caught.

Run from fullstudy/:  python3 tools/check_alignment.py
Exit status is non-zero when anything contradicts.
"""
import csv, os, re, sys, glob

try:
    from docx import Document
except ImportError:
    print("python-docx is required"); sys.exit(2)
try:
    from pptx import Presentation
except ImportError:
    Presentation = None

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

# ---------------------------------------------------------------- canonical
FIG = {}
with open("out/figures.csv") as fh:
    for r in csv.DictReader(fh):
        FIG[r["key"]] = float(r["value"])

def pct(k, dp=1):  return f"{FIG[k]:.{dp}f}"
def whole(k):      return f"{round(FIG[k]):,}"

# Claims: a regex that locates the statement, and the value that must follow.
# The regex captures the number; comparison is numeric with a tolerance, so
# 85.5 and 85.50 agree and 85.5 and 86.2 do not.
# Each pattern must be specific enough that it can only match the claim named.
# A loose pattern such as r"(\d{3}) respondents" matches every three-digit count
# in the corpus and reports legitimate differences as contradictions.
#
# Tolerance allows for rounding. Percentages carry 0.5, because the deck prints
# them to zero decimals where the reports print one, and 83% and 83.1% are the
# same claim. Counts carry 0, because a count that differs by one is wrong.
CLAIMS = [
    # Child harm. These were literals in the report and the deck until now, and a
    # wrong proportion ("a fifth" for 153 of 351, which is 44%) survived there
    # unnoticed because nothing checked them.
    ("child illness count",  r"(\d{3}) of the \d{3}\s+children had an illness",            FIG["n_child_illness"], 0),
    ("child illness share",  r"(\d{2})% of them fell ill",                                 FIG["pct_child_illness"], 0.5),
    ("child wandered",       r"(\d{1,3}) wandered off",                                    FIG["n_child_wandered"], 0),
    ("child injured",        r"(\d{1,3}) were injured",                                    FIG["n_child_injury"], 0),
    ("child missing",        r"(\d{1,3}) went missing",                                    FIG["n_child_missing"], 0),
    ("total sample",       r"reached\s+(\d{3})\s+traders across",                            FIG["n_respondents"], 0),
    ("export size",        r"export holds\s+(\d{3})\s+submissions",                          FIG["n_respondents"], 0),
    ("revised instrument", r"(\d{3})\s+interviews collected on the final instrument",         FIG["n_revised"], 0),
    ("DCE respondents",    r"choice experiment has\s+(\d+)\s+respondents",                   FIG["dce_respondents"], 0),
    ("DCE model n",        r"from\s+\d+\s+tasks and\s+(\d+)\s+respondents",                 FIG["dce_respondents"], 0),
    ("women share",        r"Respondents are\s+([\d.]+)%\s+women",                           FIG["pct_female"], 0.5),
    ("unmet need",         r"([\d.]+)%\s+have needed childcare in the last month",            FIG["pct_unmet_need"], 0.5),
    ("lost trading days",  r"([\d.]+)%\s+lost trading days because of childcare",             FIG["pct_lost_days"], 0.5),
    ("child at stall",     r"([\d.]+)%\s+of the children listed spend the trading day",       FIG["pct_child_at_stall"], 0.5),
    ("registered daycare", r"([\d.]+)%\s+are in a registered daycare",                        FIG["pct_registered_daycare"], 0.5),
    ("women lost days",    r"([\d.]+)%\s+of women lost trading days to childcare",            FIG["pct_lost_days_women"], 0.5),
    ("men lost days",      r"of women lost trading days to childcare against\s+([\d.]+)%\s+of men", FIG["pct_lost_days_men"], 0.5),
    ("women unmet",        r"([\d.]+)%\s+of women report unmet need",                         FIG["pct_unmet_need_women"], 0.5),
    ("mandate all",        r"([\d.]+)%\s+say every childcare space in county markets",        FIG["pct_mandate_all"], 0.5),
    ("mandate all (alt)",  r"([\d.]+)%\s+would require every market space",                   FIG["pct_mandate_all"], 0.5),
    ("mandate county",     r"([\d.]+)%\s+would require it of county-run spaces only",         FIG["pct_mandate_county"], 0.5),
    ("pay daily",          r"([\d.]+)%\s+of traders want to pay daily",                       FIG["pct_pay_daily"], 0.5),
    ("no advance",         r"([\d.]+)%\s+will not pay in advance",                            FIG["pct_no_advance"], 0.5),
    ("surcharge support",  r"([\d.]+)%\s+of traders support a surcharge",                     FIG["pct_support_surcharge"], 0.5),
    ("wg disability",      r"(\w+)\s+respondents met the Washington Group",                   FIG["n_wg_disability"], 0),
    ("children unscreened",r"(\d+)\s+of the 351 children listed were never screened",         FIG["n_children_unscreened"], 0),
    ("ncpwd",              r"Only\s+(\d+)\s+of 338 traders report any NCPWD",                FIG["n_ncpwd_registered"], 0),
    ("johnson orme",       r"against the\s+(\d+)\s+the Johnson and Orme rule",               FIG["johnson_orme_min"], 0),
    ("opt-out share",      r"Opt-out share\s+([\d.]+)%",                                      FIG["opt_out_share"], 0.5),
    ("McFadden",           r"McFadden.{0,20}?R-squared is\s+([\d.]+)",                        FIG["mcfadden_r2"], 0.005),
    # Deck stat tiles
    ("deck women",         r"([\d.]+)%\nwomen",                                                FIG["pct_female"], 0.5),
    ("deck unmet",         r"([\d.]+)%\nneeded childcare last month",                          FIG["pct_unmet_need"], 0.5),
    ("deck lost days",     r"([\d.]+)%\nlost trading days to childcare",                       FIG["pct_lost_days"], 0.5),
    ("deck stall",         r"([\d.]+)%\nof children spend the trading day",                    FIG["pct_child_at_stall"], 0.5),
    ("deck surcharge",     r"([\d.]+)%\nsupport a market-wide surcharge",                      FIG["pct_support_surcharge"], 0.5),
    ("deck DCE n",         r"([\d,]+)\nin the choice experiment",                              FIG["dce_respondents"], 0),
    ("deck tasks",         r"([\d,]+)\nchoice tasks analysed",                                 FIG["dce_tasks"], 0),
    ("deck sample",        r"([\d,]+)\ntraders interviewed",                                   FIG["n_respondents"], 0),
]
WORDS = {"four": 4, "five": 5, "three": 3, "two": 2, "one": 1, "eight": 8}

# Figures that must appear somewhere across the document set.
MUST_APPEAR = [
    ("cost coefficient sign", r"-0\.0127"),
    ("WTP trained 1:5",       r"KES 48"),
    ("WTP meals",             r"KES 43"),
    ("fee ceiling",           r"KES 100"),
    ("median income lost",    r"KES 4,000"),
]

# ---------------------------------------------------------------- documents
def read_docx(p):
    d = Document(p); out = []
    for par in d.paragraphs: out.append(par.text)
    for t in d.tables:
        for row in t.rows:
            out.append(" ".join(c.text for c in row.cells))
    return "\n".join(out)

DOCS = {}
for p in sorted(glob.glob("out/*.docx")) + sorted(glob.glob("out/reports/*.docx")):
    try: DOCS[p] = read_docx(p)
    except Exception as e: print(f"  could not read {p}: {e}")
for p in sorted(glob.glob("out/*.txt")):
    DOCS[p] = open(p, encoding="utf-8", errors="replace").read()

# The deck quotes the same figures and must not drift from the reports.
def read_pptx(p):
    prs = Presentation(p); out = []
    for sl in prs.slides:
        for sh in sl.shapes:
            if sh.has_text_frame: out.append(sh.text_frame.text)
            if sh.has_table:
                for row in sh.table.rows:
                    out.append(" ".join(c.text for c in row.cells))
        if sl.has_notes_slide:
            out.append(sl.notes_slide.notes_text_frame.text)
    return "\n".join(out)

if Presentation:
    for p in sorted(glob.glob("out/*.pptx")):
        try: DOCS[p] = read_pptx(p)
        except Exception as e: print(f"  could not read {p}: {e}")

print(f"Checking {len(DOCS)} documents against {len(FIG)} canonical figures.\n")

problems = []

# ---------------------------------------------------------------- VALUE
print("VALUE CHECKS")
print("-" * 78)
for label, pattern, expected, tol in CLAIMS:
    hits = []
    for path, text in DOCS.items():
        for m in re.finditer(pattern, text):
            raw = m.group(1)
            val = WORDS.get(raw.lower(), None)
            if val is None:
                # A figure ending a sentence captures its full stop, which would
                # otherwise fail to parse and be skipped silently.
                cleaned = raw.replace(",", "").rstrip(".")
                try: val = float(cleaned)
                except ValueError:
                    print(f"      could not parse {raw!r} in {path}")
                    continue
            hits.append((path, val))
    if not hits:
        print(f"  {label:24s} not stated in any document")
        continue
    bad = [(p, v) for p, v in hits if abs(v - expected) > tol]
    if bad:
        print(f"  {label:24s} MISMATCH  expected {expected:g}")
        for p, v in bad:
            print(f"      {v:g} in {p}")
            problems.append(f"{label}: {v:g} in {p}, expected {expected:g}")
    else:
        where = len(set(p for p, _ in hits))
        print(f"  {label:24s} ok        {expected:g}  ({len(hits)} mentions in {where} docs)")

# ---------------------------------------------------------------- PRESENT
print("\nPRESENCE CHECKS")
print("-" * 78)
for label, pattern in MUST_APPEAR:
    n = sum(1 for t in DOCS.values() if re.search(pattern, t))
    if n == 0:
        print(f"  {label:24s} MISSING from every document")
        problems.append(f"{label}: missing everywhere")
    else:
        print(f"  {label:24s} ok        appears in {n} document(s)")

# ------------------------------------------------- internal contradictions
print("\nCONTRADICTION SCAN")
print("-" * 78)
# The same labelled quantity stated with two different values anywhere.
# The study legitimately reports several different counts: 338 interviewed, 315
# on the final instrument, 351 children, and various subgroup denominators. A
# bare count is therefore not comparable across documents. What is checked
# instead is that each document naming a total names the same one.
TOTALS = [
    ("total interviewed",  r"\b338\b",  r"\b(?:33[0-79]|34\d)\s+(?:traders|interviews|respondents|submissions)\b"),
    ("final instrument",   r"\b315\b",  r"\b(?:31[0-46-9])\s+(?:respondents|interviews)\b"),
]
# Real figures in the same numeric range as a total, which the near-miss scan
# would otherwise report. 333 is the number of interviews conducted by the three
# busiest enumerators, not a mistyped 338.
KNOWN_GOOD = [r"conducted\s+333\s+interviews", r"333\s+of\s+338"]
for label, good, wrong in TOTALS:
    bad_docs = []
    for path, text in DOCS.items():
        for m in re.finditer(wrong, text):
            ctx = text[max(0, m.start() - 40): m.end() + 10]
            if any(re.search(kg, ctx) for kg in KNOWN_GOOD):
                continue
            bad_docs.append((path, m.group(0)))
    if bad_docs:
        print(f"  {label:24s} near-miss value(s) found:")
        for p_, g_ in bad_docs[:6]:
            print(f"      {g_!r} in {p_}")
            problems.append(f"{label}: {g_!r} in {p_}")
    else:
        n = sum(1 for t in DOCS.values() if re.search(good, t))
        print(f"  {label:24s} ok        consistent across {n} document(s)")

# ---------------------------------------------------------------- summary
print("\n" + "=" * 78)
if problems:
    print(f"{len(problems)} contradiction(s) found:")
    for p in problems: print("  - " + p)
    sys.exit(1)
print("No contradictions. Every checked figure agrees across all documents.")
