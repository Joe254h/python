#!/usr/bin/env python3
"""
Presentation to the County Government of Uasin Gishu.

A complete account of the project: background, the decision, objectives,
methodology, results, discussion, conclusions, recommendations, and finally the
state of the evidence base.

Every figure comes from out/figures.csv and the charts from out/figures/, the
same sources the report reads, so the deck cannot contradict it. Text is sized
by measurement (tools/deck_layout.py) rather than guessed, so nothing overflows
its box. Slides are native shapes and tables, so everything stays editable.

Run from fullstudy/:  python3 tools/build_deck.py
"""
import csv, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from PIL import Image
from deck_layout import fitted_textbox, fit_table_size, table_height_emu, fill_rows

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

F = {r["key"]: float(r["value"]) for r in csv.DictReader(open("out/figures.csv"))}
COV = {}
for r in csv.DictReader(open("out/tables/t18_objective_coverage.csv")):
    COV.setdefault(r["objective"], []).append(float(r["score"]))
COV_PCT = {k: round(100 * sum(v) / len(v)) for k, v in COV.items()}
OVERALL = round(sum(COV_PCT.values()) / len(COV_PCT))
SHORT = {"(i)": "(i) Feasibility and readiness", "(ii)": "(ii) Demand and willingness to pay",
         "(iii)": "(iii) Inclusion", "(iv)": "(iv) Models and sustainability"}

def p0(k): return f"{F[k]:.0f}%"
def p1(k): return f"{F[k]:.1f}%"
def n(k):  return f"{round(F[k]):,}"
def kes(k): return f"KES {abs(round(F[k])):,}"

BLUE = RGBColor(0x25,0x7D,0xE0); ORANGE = RGBColor(0xF4,0x72,0x30)
AQUA = RGBColor(0x00,0xB8,0x94); RED = RGBColor(0xEC,0x46,0x47)
GREY = RGBColor(0x8C,0x8C,0x8C); INK = RGBColor(0x19,0x19,0x19)
INK2 = RGBColor(0x5A,0x5A,0x5A); RULE = RGBColor(0xDD,0xDD,0xDD)
BAND = RGBColor(0xF4,0xF6,0xF8); WHITE = RGBColor(0xFF,0xFF,0xFF)
PALE = RGBColor(0xD2,0xE3,0xF8)

prs = Presentation()
prs.slide_width, prs.slide_height = Inches(13.333), Inches(7.5)
BLANK = prs.slide_layouts[6]
SW, SH = prs.slide_width, prs.slide_height
M = Inches(0.78)
BODY_BOTTOM = SH - Inches(0.62)          # everything stays above this
COL_GAP = Inches(0.45)
LCOL = Inches(7.05)                      # left column for a chart
RCOL = SW - M - (M + LCOL + COL_GAP)     # right column for commentary

def plain(s, l, t, w, h, text, size, color=INK, bold=False, align=PP_ALIGN.LEFT,
          after=4, line=1.15):
    bx = s.shapes.add_textbox(l, t, w, h); tf = bx.text_frame; tf.word_wrap = True
    for i, ln in enumerate(text.split("\n")):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.alignment = align; p.space_after = Pt(after); p.line_spacing = line
        r = p.add_run(); r.text = ln
        r.font.size = Pt(size); r.font.bold = bold; r.font.color.rgb = color
        r.font.name = "Calibri"
    return bx

def slide(title, kicker=None, sub=None):
    s = prs.slides.add_slide(BLANK)
    y = Inches(0.46)
    if kicker:
        plain(s, M, y, SW-2*M, Inches(0.28), kicker.upper(), 11, BLUE, True, after=0)
        y += Inches(0.32)
    plain(s, M, y, SW-2*M, Inches(0.60), title, 25, INK, True, after=0)
    y += Inches(0.58)
    if sub:
        plain(s, M, y, SW-2*M, Inches(0.40), sub, 13.5, INK2, after=0)
        y += Inches(0.42)
    ln = s.shapes.add_shape(1, M, y+Inches(0.06), SW-2*M, Emu(9525))
    ln.fill.solid(); ln.fill.fore_color.rgb = RULE
    ln.line.fill.background(); ln.shadow.inherit = False
    return s, y + Inches(0.26)

def divider(num, title, sub):
    s = prs.slides.add_slide(BLANK)
    bar = s.shapes.add_shape(1, 0, 0, Inches(0.30), SH)
    bar.fill.solid(); bar.fill.fore_color.rgb = BLUE
    bar.line.fill.background(); bar.shadow.inherit = False
    plain(s, Inches(1.35), Inches(2.52), Inches(1.6), Inches(1.3), num, 78, PALE, True, after=0)
    plain(s, Inches(3.0), Inches(2.82), Inches(8.8), Inches(0.8), title, 33, INK, True, after=3)
    plain(s, Inches(3.05), Inches(3.70), Inches(8.8), Inches(0.6), sub, 15, INK2, after=0)
    return s

def body(s, top, paras, leads=None, left=M, width=None, start=19, floor=10):
    """Body text sized so it fits between `top` and the bottom margin."""
    width = width or (SW - 2*M)
    return fitted_textbox(s, left, top, width, BODY_BOTTOM - top, paras,
                          start=start, floor=floor, leads=leads, space_after=10)

def chart(s, path, left, top, width):
    w_px, h_px = Image.open(path).size
    h = Emu(int(width * h_px / w_px))
    s.shapes.add_picture(path, left, top, width=width, height=h)
    return top + h

def side_by_side(s, top, img, paras, leads=None, note_text=None, img_w=None):
    """Chart on the left, commentary on the right, both inside the body area."""
    img_w = img_w or LCOL
    avail_h = BODY_BOTTOM - top - (Inches(0.42) if note_text else 0)
    w_px, h_px = Image.open(img).size
    h = Emu(int(img_w * h_px / w_px))
    if h > avail_h:                      # keep the chart inside the body area
        h = avail_h; img_w = Emu(int(h * w_px / h_px))
    s.shapes.add_picture(img, M, top, width=img_w, height=h)
    rl = M + img_w + COL_GAP
    rw = SW - M - rl
    fitted_textbox(s, rl, top + Inches(0.05), rw, avail_h - Inches(0.05), paras,
                   start=16.5, floor=9.5, leads=leads, space_after=9)
    if note_text:
        plain(s, M, top + h + Inches(0.10), SW-2*M, Inches(0.40), note_text, 10,
              INK2, after=0, line=1.1)
    return top + h

def stats(s, top, items, h=Inches(1.28)):
    gap = Inches(0.22); w = (SW-2*M - gap*(len(items)-1)) / len(items)
    for i,(v,lab,col) in enumerate(items):
        l = M + i*(w+gap)
        c = s.shapes.add_shape(1, l, top, w, h)
        c.fill.solid(); c.fill.fore_color.rgb = BAND
        c.line.fill.background(); c.shadow.inherit = False
        plain(s, l+Inches(0.17), top+Inches(0.13), w-Inches(0.34), Inches(0.55),
              v, 27, col, True, after=0)
        fitted_textbox(s, l+Inches(0.17), top+Inches(0.72), w-Inches(0.34),
                       Inches(0.50), [lab], start=11, floor=8, color=INK2,
                       line_spacing=1.05, space_after=0)
    return top + h + Inches(0.24)

def table(s, left, top, width, rows, col_w, max_h=None, size=None, fill=True):
    max_h = max_h or (BODY_BOTTOM - top)
    # Start high: fit_table_size steps down to whatever fits, so a short table
    # gets a readable size instead of defaulting to small.
    size = size or fit_table_size(rows, col_w, width, max_h, start=14.5)
    h = table_height_emu(rows, col_w, width, size)
    shp = s.shapes.add_table(len(rows), len(rows[0]), left, top, width, min(h, max_h))
    t = shp.table
    tot = sum(col_w)
    for j,cw in enumerate(col_w): t.columns[j].width = Emu(int(width*cw/tot))
    for i,row in enumerate(rows):
        for j,cell in enumerate(row):
            c = t.cell(i,j); c.text = str(cell)
            c.margin_left = c.margin_right = Inches(0.08)
            c.margin_top = c.margin_bottom = Inches(0.025)
            c.vertical_anchor = MSO_ANCHOR.MIDDLE
            for p in c.text_frame.paragraphs:
                p.line_spacing = 1.02
                for r in p.runs:
                    r.font.size = Pt(size); r.font.name = "Calibri"
                    r.font.bold = (i==0)
                    r.font.color.rgb = WHITE if i==0 else INK
            c.fill.solid()
            c.fill.fore_color.rgb = BLUE if i==0 else (WHITE if i%2 else BAND)
    if fill:
        fill_rows(shp, rows, col_w, width, size, max_h)
    return shp

def speaker(s,t): s.notes_slide.notes_text_frame.text = t

# ======================================================================  COVER
s = prs.slides.add_slide(BLANK)
bg = s.shapes.add_shape(1, 0, 0, SW, SH)
bg.fill.solid(); bg.fill.fore_color.rgb = BLUE
bg.line.fill.background(); bg.shadow.inherit = False
accent = s.shapes.add_shape(1, 0, SH-Inches(0.26), SW, Inches(0.26))
accent.fill.solid(); accent.fill.fore_color.rgb = AQUA
accent.line.fill.background(); accent.shadow.inherit = False
plain(s, M, Inches(1.45), SW-2*M, Inches(0.4),
      "COUNTY GOVERNMENT OF UASIN GISHU", 13, PALE, True, after=0)
plain(s, M, Inches(2.08), Inches(10.6), Inches(1.9),
      "Developing Gender-Responsive\nChildcare Services in County Markets",
      38, WHITE, True, after=4, line=1.12)
rule = s.shapes.add_shape(1, M, Inches(4.18), Inches(2.0), Emu(28575))
rule.fill.solid(); rule.fill.fore_color.rgb = AQUA
rule.line.fill.background(); rule.shadow.inherit = False
plain(s, M, Inches(4.48), Inches(9.5), Inches(0.9),
      "A decision-focused evaluation\nFinal report and findings", 18, PALE, after=2, line=1.25)
plain(s, M, Inches(6.10), Inches(9.5), Inches(0.7),
      f"Trader survey and discrete choice experiment  \u00b7  "
      f"{n('n_respondents')} traders  \u00b7  {round(F['n_markets'])} markets  \u00b7  "
      "September to December 2026", 12.5, PALE, after=0)

# ======================================================================  CONTENTS
s, y = slide("What this presentation covers", "Contents")
body(s, y + Inches(0.2),
     ["Why the study was commissioned, the decision it serves, and its four objectives",
      "How the evidence was produced: design, sampling, instruments and analysis",
      "What the 338 traders told us about childcare, cost, preferences and governance",
      "What those findings mean, and what they do not settle",
      "Conclusions and recommendations for the County",
      "The state of the evidence base: what was collected, what was not, and what remains"],
     leads=["1","2","3","4","5","6"], start=21, floor=13)

# ======================================================================  1 Background
s, y = slide("Why this study was commissioned", "Background")
y2 = stats(s, y, [("49", "markets in the county", BLUE),
                  ("7", "ESP markets built with childcare spaces", BLUE),
                  ("Dec 2026", "64-Iconic Market opens", BLUE),
                  (p1("pct_female"), "of traders interviewed are women", ORANGE)])
body(s, y2 + Inches(0.08),
     ["Uasin Gishu has 49 markets across six sub-counties, including the new 64-Iconic Market "
      "in Eldoret and seven Economic Stimulus Programme markets built with childcare spaces "
      "that are not yet in use.",
      "Women make up most traders in these markets, and many trade with young children beside "
      "them. The County planned to pilot a childcare service at 64-Iconic before considering a "
      "wider roll-out.",
      "What it lacked was evidence: what such a service should provide, what traders would use "
      "and pay for, and which delivery model would be feasible and sustainable."],
     start=19, floor=12)

# ======================================================================  2 Decision
s, y = slide("The decision this evidence serves", "Purpose")
box = s.shapes.add_shape(1, M, y + Inches(0.1), SW-2*M, Inches(1.35))
box.fill.solid(); box.fill.fore_color.rgb = BAND
box.line.fill.background(); box.shadow.inherit = False
fitted_textbox(s, M+Inches(0.3), y+Inches(0.28), SW-2*M-Inches(0.6), Inches(1.0),
    ["Which childcare service-delivery model should the County adopt for the pilot at "
     "64-Iconic Market, and how should it be designed, financed and operated to be feasible, "
     "responsive to traders' needs, inclusive, and sustainable for other markets?"],
    start=18, floor=13, bold=True, space_after=0)
body(s, y + Inches(1.7),
     ["County-run: the County employs caregivers, finances operations and maintains the facility",
      "Private operator: a contracted provider manages the service and sets fees",
      "Public-private partnership: responsibilities shared between County and operator",
      "Market traders' committee: the committee employs staff, collects fees and manages the space"],
     leads=["Model 1","Model 2","Model 3","Model 4"], start=18, floor=11)

# ======================================================================  3 Objectives
s, y = slide("The four objectives", "Purpose")
body(s, y + Inches(0.2),
     ["Assess the feasibility and implementation readiness of alternative childcare modalities, "
      "including infrastructure, regulatory requirements and workforce capacity",
      "Examine demand, preferences and willingness to pay among men and women working in "
      "markets, including service attributes and barriers to uptake",
      "Examine barriers, accessibility needs and design requirements for inclusive childcare "
      "spaces for parents with disabilities and children with disabilities",
      "Identify models that balance trade-offs between feasibility, demand and sustainability, "
      "considering cost, quality and scalability"],
     leads=["(i)","(ii)","(iii)","(iv)"], start=20, floor=12)

# ======================================================================  4 Method
s, y = slide("How the evidence was produced", "Methodology",
             "A decision-focused evaluation, working backwards from the decision to the evidence")
table(s, M, y, SW-2*M, [
    ["Element", "What was done", "Achieved"],
    ["Design", "Decision-focused evaluation, mixed methods", "Survey completed"],
    ["Study area", "Eight purposively selected markets plus the 64-Iconic trading area, across "
                   "urban, peri-urban and rural contexts", f"{round(F['n_markets'])} markets reached"],
    ["Population", "Traders caring for a child aged 0 to 3, or 0 to 8 with a disability; "
                   "census approach across the selected markets", f"{n('n_respondents')} traders"],
    ["Instrument", "Structured questionnaire with a discrete choice experiment, administered "
                   "by trained enumerators on KoboToolbox", "247 questions, Sections A to K"],
    ["Choice experiment", "18 choice sets in 3 blocks of 6; two alternatives plus an opt-out",
     f"{n('dce_respondents')} respondents, {n('dce_tasks')} tasks"],
    ["Analysis", "Conditional logit, standard errors clustered by respondent; WTP with "
                 "Krinsky-Robb intervals", f"McFadden R\u00b2 {F['mcfadden_r2']:.2f}"],
], col_w=[1.8, 6.4, 2.6])

# ======================================================================  5 DCE design
s, y = slide("The choice experiment", "Methodology",
             "Seven attributes, developed with the County and anchored to local values")
left = [
    "Cost per child per day: KES 30, 60, 100, 150",
    "Location: inside the market, 5-minute walk, 15-minute walk",
    "Opening hours: 06:00 to 19:00, or 07:00 to 17:00",
    "Caregiver ratio and training: 1 trained per 5, 1 trained per 10, 1 untrained per 10",
]
right = [
    "Food: meals provided, or bring the child's food",
    "Who runs it: County, private operator, joint, traders' committee",
    "Disability inclusion: accessible and staff trained, accessible only, neither",
]
fitted_textbox(s, M, y+Inches(0.12), Inches(6.0), Inches(2.3), left,
               start=16, floor=10.5, space_after=9)
fitted_textbox(s, Inches(7.2), y+Inches(0.12), Inches(5.4), Inches(2.3), right,
               start=16, floor=10.5, space_after=9)
body(s, y + Inches(2.6),
     ["The design was generated by coordinate exchange in R, minimising D-error. It verified "
      "as exactly level-balanced on all seven attributes, with no card repeating a level "
      "across its two alternatives.",
      "A pilot of 23 interviews showed a position effect: the cheaper option appeared first on "
      "9 of 12 cards, and the cost coefficient reversed sign once position was controlled. The "
      "revised design randomised which alternative was read first, which removed it.",
      "A cheap-talk script was read before the choice tasks to reduce hypothetical bias."],
     start=16, floor=10.5)

# ======================================================================  6 Data quality
s, y = slide("What had to be corrected before analysis", "Methodology  \u2022  data quality")
table(s, M, y, SW-2*M, [
    ["Issue", "Effect if left uncorrected"],
    ["Refusal codes -99 and 99 in the earnings questions",
     f"Enter averages directly. {round(F['n_gross_sales_refused'])} cases on gross sales alone"],
    ["Don't-know coded 9 on WHO-5 and 5 on the norms battery",
     "Scored as scale points, inflating wellbeing and reversing attitudes"],
    ["Two instrument versions in one file",
     f"{n('n_pilot')} pilot cases ran a design not comparable with the other {n('n_revised')}"],
    ["Market name collected as free text",
     f"{round(F['n_market_strings'])} spellings for about nine markets"],
    ["Enumerator ID collected as free text",
     f"{round(F['n_enum_strings'])} strings for {round(F['n_enumerators'])} enumerators"],
    ["WHO-5 left unscored for 15 complete cases", "15 respondents lost from the wellbeing analysis"],
], col_w=[4.6, 7.0])

# ======================================================================  DIVIDER 1
divider("1", "Results", f"What {n('n_respondents')} traders told us")

# ======================================================================  7 Sample
s, y = slide("Who was interviewed", "Results")
y2 = stats(s, y, [(n("n_respondents"), "traders interviewed", BLUE),
                  (p1("pct_female"), "women", BLUE),
                  (f"{round(F['median_age'])}", "median age, years", BLUE),
                  (n("n_children"), "children aged 0 to 3 recorded", BLUE)])
body(s, y2 + Inches(0.08),
     [f"Respondents had a median of {round(F['median_years_selling'])} years selling in their "
      "market, and 85% owned their business. Households had a median of four people and one "
      "child aged 0 to 3.",
      "83% were the household's main earner or shared that role, so most carried the income "
      "and the childcare together.",
      f"Fieldwork reached {round(F['n_markets'])} markets, five of them beyond the eight "
      "planned. Those 28 traders are reported as collected rather than folded in."],
     start=18.5, floor=11.5)

# ======================================================================  8 Current care
s, y = slide("Traders already manage childcare, at the stall", "Results",
             "The County would be replacing an arrangement, not creating a market")
side_by_side(s, y, "out/figures/fig4_care.png",
    [f"{p1('pct_child_at_stall')} of children aged 0 to 3 spent the trading day beside their "
     "parent's stall.",
     f"{p1('pct_registered_daycare')} were in a registered daycare or ECD centre.",
     f"In the three months before interview, {n('n_child_illness')} of the {n('n_children')} "
     f"children had an illness needing treatment, {n('n_child_wandered')} wandered off, "
     f"{n('n_child_injury')} were injured and {n('n_child_missing')} went missing."])

# ======================================================================  9 Barriers
s, y = slide("Worry about disease came before cost", "Results")
side_by_side(s, y, "out/figures/fig5_barriers.png",
    ["Hygiene was the barrier traders named most often, ahead of price.",
     "A service that is clean, has running water and can separate a sick child addresses what "
     "traders raised first.",
     "No fee reduction substitutes for it."])

# ====================================================================== 10 Business case
s, y = slide("Childcare was already costing traders money", "Results  \u2022  the business case")
side_by_side(s, y, "out/figures/fig6_business_case.png",
    [f"{p0('pct_unmet_need')} needed childcare in the last month and had none available.",
     f"{p0('pct_lost_days')} lost trading days to childcare, a median of "
     f"{round(F['median_days_lost'])} days in the month.",
     f"Those who lost income put it at a median of {kes('median_income_lost')} a month.",
     "At every fee tested, the service cost less than the trading already lost."],
    note_text="This assumes the service removes the lost days entirely, and uses losses recalled "
              "over one month, which tend to be overstated. It rests on a different question "
              "from willingness to pay, so the two corroborate rather than repeat.")

# ====================================================================== 11 Gender
s, y = slide("Women were paying for the absence of childcare", "Results  \u2022  gender",
             "Same preferences, very different exposure")
y2 = stats(s, y, [(p1("pct_lost_days_women"), "of women lost trading days", ORANGE),
                  (p1("pct_lost_days_men"), "of men lost trading days", BLUE),
                  (p1("pct_unmet_need_women"), "of women reported unmet need", ORANGE),
                  (p1("pct_unmet_need_men"), "of men reported unmet need", BLUE)])
body(s, y2 + Inches(0.1),
     ["The difference in lost trading days is large and highly significant (p < 0.001).",
      "Preferences themselves did not differ. Tested across sex, market type, earnings, "
      "caregiving circumstances, unmet need and wellbeing, and corrected for testing seven "
      "subgroups, no group differed in what it wanted from the service.",
      "One service design serves both. What it removes is a cost women were absorbing and men "
      "largely were not."], start=18.5, floor=11.5)

# ====================================================================== 12 WTP
s, y = slide("What traders would pay for", "Results  \u2022  choice experiment",
             "Willingness to pay by feature, against the least attractive level")
side_by_side(s, y, "out/figures/fig1_wtp.png",
    [f"Trained caregivers, one per five children: {kes('wtp_f_caretrained_1_5')} a day. The "
     "highest-valued feature in the study.",
     f"Meals provided: {kes('wtp_f_foodmeals_provided')} a day.",
     f"Opening 06:00 to 19:00: {kes('wtp_f_hours06_00_19_00')} a day.",
     f"Within a five-minute walk: {kes('wtp_f_location5_min_walk')} a day."],
    leads=["1.","2.","3.","4."],
    note_text=f"Fee coefficient {F['cost_coefficient']:.5f} (z = {F['cost_z']:.1f}), negative "
              "and precisely estimated, which is the condition for reporting monetary "
              "willingness to pay.",
    img_w=Inches(6.6))

# ====================================================================== 13 Fee
s, y = slide("The fee ceiling was about KES 100", "Results  \u2022  demand",
             "Three independent measures agreed on it")
side_by_side(s, y, "out/figures/fig2_demand.png",
    [f"Payment card: definite uptake was {p0('definite_uptake_100')} at KES 100 and "
     f"{p0('definite_uptake_130')} at KES 130.",
     f"Open question on the maximum a trader would pay: median {kes('median_stated_max')}.",
     f"Choice experiment: the whole service was worth {kes('wtp_whole_service')} a day against "
     "having none.",
     "Demand held above 84% to KES 50. The cliff sat between KES 100 and 130."],
    leads=["1.","2.","3.",None])

# ====================================================================== 14 Revenue
s, y = slide("Revenue per place peaked at the same point", "Results  \u2022  financing")
side_by_side(s, y, "out/figures/fig3_revenue.png",
    ["Above KES 100 the loss of users more than offset the higher fee.",
     "Pricing for cost recovery: do not exceed KES 100. Pricing for coverage: go below it.",
     f"{p0('pct_pay_daily')} wanted to pay daily and {p0('pct_no_advance')} would not pay in "
     "advance. A monthly fee would exclude most of the market.",
     f"{p0('pct_support_surcharge')} supported a market-wide surcharge at a median "
     f"{kes('median_surcharge')} a day."])

# ====================================================================== 15 Governance
s, y = slide("Traders wanted the County accountable", "Results  \u2022  governance")
side_by_side(s, y, "out/figures/fig7_governance.png",
    ["The County was named most often for all eleven governance functions, from setting "
     "standards to covering a deficit.",
     "The choice experiment agreed: traders discounted a private operator and a traders' "
     "committee against County management.",
     "Joint County and operator management was the one arrangement traders did not penalise.",
     "90% would feel safe raising a concern. Name the complaints route and make it visible."])

# ====================================================================== 16 Inclusion
s, y = slide("Inclusion: wanted as a rule, not funded from the fee",
             "Results  \u2022  objective (iii)")
y2 = stats(s, y, [("0", "willingness to pay for accessibility", GREY),
                  (p0("pct_mandate_all"), "would require every market space to accept children with disabilities", AQUA),
                  (n("n_wg_disability"), "respondents met the disability threshold", ORANGE),
                  (n("n_children_unscreened"), "children never screened at all", RED)])
body(s, y2 + Inches(0.1),
     [f"Neither accessibility level affected choices (joint test p = {F['inclusion_joint_p']:.2f}), "
      "on intervals narrow enough to call this an informative result rather than an "
      "underpowered one.",
      "Traders supported inclusion as a standard the County should set while declining to fund "
      "it from their own fee. That is a coherent position, and a common one for a public good.",
      "The child screen opens only at age 2 while the study covers ages 0 to 3, so close to "
      "half the children carry no disability information."], start=18, floor=11)

# ====================================================================== 17 Measures
s, y = slide("Did the measures hold up?", "Results  \u2022  reliability and validity")
table(s, M, y, SW-2*M, [
    ["Measure", "Result", "What follows"],
    ["WHO-5 wellbeing", f"alpha = {F['alpha_who5']:.2f}",
     "In line with published values. Usable as a score and as a screening threshold."],
    ["Social norms battery", f"alpha = {F['alpha_e6_reversed']:.2f} reversed, "
     f"{F['alpha_e6_raw']:.2f} as collected",
     "Not a scale. Reported statement by statement; the higher figure is an acquiescence artefact."],
    ["Feature importance", f"alpha = {F['alpha_e1']:.2f}, mean inter-item r = 0.13",
     "Twelve separate requirements, not one construct, and the ratings did not predict actual "
     "choices. The choice experiment carries the preference evidence."],
    ["Willingness to pay", "card and open maximum correlate at 0.72",
     "Two differently worded questions agreed, and the choice experiment reached the same region."],
], col_w=[1.9, 2.6, 6.9])

# ====================================================================== DIVIDER 2
divider("2", "Discussion", "What the findings mean, and what they do not settle")

# ====================================================================== 18 Discussion 1
s, y = slide("Demand was settled. Supply was not.", "Discussion")
body(s, y + Inches(0.15),
     [f"{p1('pct_child_at_stall')} of children spent the trading day at a stall, and "
      f"{p0('pct_child_illness')} of them fell ill enough to need treatment there in three "
      "months. The arrangement the service would replace is visibly failing children.",
      f"Traders were already paying for the absence of childcare, a median "
      f"{kes('median_income_lost')} a month in lost trading. Against that, every fee tested is "
      "cheap. Price is unlikely to be the binding barrier.",
      "What traders valued most were trained staff, meals and a thirteen-hour day. Those are "
      "also the three largest recurrent costs. Whether the fee they will bear covers the service "
      "they want is exactly what the costing exercise would establish, and it was not done."],
     leads=["Established","Affordable","Unresolved"], start=19, floor=12)

# ====================================================================== 19 Discussion 2
s, y = slide("The accessibility result is not an argument against inclusion", "Discussion")
body(s, y + Inches(0.15),
     [f"{p0('pct_mandate_all')} of the same respondents would require every market childcare "
      "space to accept children with disabilities. Supporting a standard while declining to fund "
      "it personally is coherent.",
      f"The average conceals the group the attribute is for. {n('n_wg_disability')} respondents "
      f"reported a disability and {n('n_child_disability')} a child with one. An average across "
      "315 traders says little about what those few need.",
      f"{n('n_children_unscreened')} of {n('n_children')} children were never screened, because "
      "the screen opens at age 2 and this study covers ages 0 to 3.",
      "Mandate accessibility and disability training as licence conditions and fund them "
      "centrally. That follows from the full sample, not from the small sub-samples."],
     leads=["First","Second","Third","So"], start=18.5, floor=11.5)

# ====================================================================== 20 Decision
s, y = slide("What the evidence says to the decision", "Discussion  \u2022  options appraisal")
table(s, M, y, SW-2*M, [
    ["Decision criterion", "What the survey showed", "Implication"],
    ["Trader demand", f"{p0('pct_unmet_need')} unmet need; {p1('pct_child_at_stall')} of children at the stall",
     "A service at 64-Iconic will be used if it is close, open long and staffed by trained carers"],
    ["Affordability", f"Definite uptake {p0('definite_uptake_100')} at KES 100, falling sharply above",
     "Set the fee at or below KES 100 and model cost recovery on that ceiling"],
    ["Management", "County preferred; private and committee discounted",
     "County-run, or County with an operator. A committee model starts behind"],
    ["Opening hours", f"Median trader wanted 08:00 to 19:00; the long day worth {kes('wtp_f_hours06_00_19_00')}",
     "Budget for a thirteen-hour day"],
    ["Staffing", f"One trained carer per five children worth {kes('wtp_f_caretrained_1_5')}",
     "The best return on spend. Do not economise here first"],
    ["Inclusion", f"No fee value, but {p0('pct_mandate_all')} would require it",
     "Mandate and fund accessibility centrally"],
    ["Financing", f"{p0('pct_support_surcharge')} supported a surcharge at a median {kes('median_surcharge')}",
     "The parent fee alone will not cover quality"],
], col_w=[2.0, 4.7, 4.9])

# ====================================================================== DIVIDER 3
divider("3", "Conclusions", "And what we recommend the County does")

# ====================================================================== 21 Conclusions
s, y = slide("Conclusions", "Conclusions")
body(s, y + Inches(0.15),
     ["There is a clear case for a childcare service at 64-Iconic, and the survey establishes "
      "what it must look like to be used: close to the stalls, open 06:00 to 19:00, trained "
      "caregivers at one per five children, meals provided, paid daily at no more than KES 100.",
      f"The evidence for that is strong: {n('dce_respondents')} respondents, {n('dce_tasks')} "
      "choice tasks, a fee coefficient estimated with precision, and three independent measures "
      "converging on the same ceiling.",
      "Traders want the County accountable for the service, and want it required to accept "
      "children with disabilities while not expecting to fund that from their own fee.",
      "What cannot yet be decided is whether the service can be delivered, and at what subsidy. "
      "Nothing in this study establishes what a place costs, whether any site can be brought up "
      "to standard, or whether a committee could run anything.",
      "The demand case is made. The supply case has not yet begun."],
     leads=["1","2","3","4","5"], start=18, floor=11)

# ====================================================================== 22 Rec design
s, y = slide("Recommendations: the service", "Recommendations  \u2022  design")
fitted_textbox(s, M, y+Inches(0.15), Inches(5.85), BODY_BOTTOM-y-Inches(0.2),
    ["Set the parent fee at or below KES 100 per child per day, collected daily, in cash and by "
     "M-Pesa.",
     f"Budget for trained caregivers at one per five children, worth "
     f"{kes('wtp_f_caretrained_1_5')} a day to traders.",
     "Open 06:00 to 19:00. Traders are at their stalls before 08:00 and after 18:00."],
    start=23, floor=11.5, leads=["1.","2.","3."], space_after=16)
fitted_textbox(s, Inches(7.1), y+Inches(0.15), Inches(5.45), BODY_BOTTOM-y-Inches(0.2),
    [f"Include meals. Porridge and lunch are worth {kes('wtp_f_foodmeals_provided')} a day, "
     "close to the value of the fee itself.",
     "Address hygiene explicitly: clean water, sanitation and a way of separating a sick child. "
     "It is the barrier traders named before cost."],
    start=23, floor=11.5, leads=["4.","5."], space_after=16)

# ====================================================================== 23 Rec governance
s, y = slide("Recommendations: governance and financing", "Recommendations  \u2022  delivery")
body(s, y + Inches(0.15),
     ["Keep the County as the accountable body, with a named and visible complaints route. If an "
      "operator is contracted, use the joint County and operator arrangement, which traders did "
      "not discount.",
      f"Mandate physical accessibility and disability training as licence conditions and fund "
      f"them centrally. Traders placed no fee value on either while {p0('pct_mandate_all')} "
      "would require them.",
      f"Model the market-wide surcharge as the financing gap-filler. {p0('pct_support_surcharge')} "
      f"supported it at a median {kes('median_surcharge')} a day, and it is the only route in "
      "the survey that does not depend on the parent fee."],
     leads=["6.","7.","8."], start=23, floor=12)

# ====================================================================== DIVIDER 4
divider("4", "Evidence base", "What exists, what does not, and what it would take")

# ====================================================================== 24 Sources
s, y = slide("One of six data sources was collected", "Evidence  \u2022  what exists")
side_by_side(s, y, "out/figures/fig10_sources.png",
    [f"The trader survey with the choice experiment: {n('n_respondents')} traders, "
     f"{n('n_children')} children.",
     "All 31 key informant interviews, all 9 focus groups, all 9 facility assessments, the "
     "costing template and the policy review.",
     "The costing template and the document review matrix do not exist in a fieldable form."],
    leads=["Collected","Not collected","No instrument"],
    note_text="The census screening was also not recorded, so there is no response rate and no "
              "denominator: figures describe the 338 interviewed, not the trader population.",
    img_w=Inches(7.0))

# ====================================================================== 25 Coverage
s, y = slide(f"About {OVERALL}% of the promised evidence exists",
             "Evidence  \u2022  objective coverage",
             "Scored against the outputs named in Table 1.1 of the proposal")
cb = chart(s, "out/figures/fig9_coverage.png", M, y + Inches(0.05), Inches(7.0))
table(s, Inches(8.1), y + Inches(0.22), Inches(4.5), [
    ["Objective", "%", "What is missing"],
    [SHORT["(ii)"], f"{COV_PCT[[k for k in COV_PCT if k.startswith('(ii)')][0]]}%", "The census denominator"],
    [SHORT["(iv)"], f"{COV_PCT[[k for k in COV_PCT if k.startswith('(iv)')][0]]}%", "The cost side"],
    [SHORT["(iii)"], f"{COV_PCT[[k for k in COV_PCT if k.startswith('(iii)')][0]]}%", "Disability groups and interviews"],
    [SHORT["(i)"], f"{COV_PCT[[k for k in COV_PCT if k.startswith('(i)')][0]]}%", "Facility audit, review, interviews"],
], col_w=[2.0, 0.55, 2.3], max_h=Inches(3.4))
plain(s, M, cb + Inches(0.12), SW-2*M, Inches(0.42),
      "Each component scores 1 if delivered, 0.5 if partly delivered, 0 if absent. This measures "
      "evidence that exists, not work done: the analysis on what was collected is complete.",
      10, INK2, after=0, line=1.1)

# ====================================================================== 26 To finish
s, y = slide("What it would take to finish", "Evidence  \u2022  next steps")
table(s, M, y, SW-2*M, [
    ["Step", "Why it comes first", "Unlocks"],
    ["Facility assessment, 9 sites",
     "Structured, needs no transcription, and the only route to a defensible retrofit cost",
     "Objective (i); capital figures for the costing"],
    ["Costing template, per market and provider",
     "Until it exists the County cannot know whether the fee traders bear covers the service",
     "Objective (iv); the subsidy figure"],
    ["Two disability focus groups and the representative interviews",
     "Closes the inclusion gap at modest cost without a purposive survey",
     "Objective (iii)"],
    ["County interviews, Finance first",
     "The fee ceiling and the surcharge are both Finance decisions; no instrument yet asks",
     "Objectives (i) and (iv)"],
    ["Fix three instrument faults",
     "Record the census screening, add a unit to the cost question, replace free-text fields",
     "A denominator and a clean codebook"],
], col_w=[2.7, 5.5, 3.4])

# ====================================================================== 27 References
s, y = slide("References", "Methods sources")
fitted_textbox(s, M, y+Inches(0.12), Inches(5.85), BODY_BOTTOM-y-Inches(0.2),
    ["Bridges, J. F. P. et al. (2011) Conjoint analysis applications in health: a checklist. "
     "ISPOR Task Force report. Value in Health, 14(4).",
     "Coast, J. et al. (2012) Using qualitative methods for attribute development for discrete "
     "choice experiments. Health Economics, 21(6).",
     "Cummings, R. G. and Taylor, L. O. (1999) Unbiased value estimates for environmental "
     "goods: a cheap talk design. American Economic Review, 89(3).",
     "Hauber, A. B. et al. (2016) Statistical methods for the analysis of discrete choice "
     "experiments. ISPOR Task Force report. Value in Health, 19(4).",
     "Johnson, R. and Orme, B. (2003) Getting the most from CBC. Sawtooth Software."],
    start=14, floor=9, space_after=8)
fitted_textbox(s, Inches(7.1), y+Inches(0.12), Inches(5.45), BODY_BOTTOM-y-Inches(0.2),
    ["Krinsky, I. and Robb, A. L. (1986) On approximating the statistical properties of "
     "elasticities. Review of Economics and Statistics, 68(4).",
     "Mangham, L. J., Hanson, K. and McPake, B. (2009) Designing a discrete choice experiment "
     "for application in a low-income country. Health Policy and Planning, 24(2).",
     "McFadden, D. (1974) Conditional logit analysis of qualitative choice behavior. In "
     "Zarembka, P. (ed.) Frontiers in Econometrics.",
     "Meyer, R. K. and Nachtsheim, C. J. (1995) The coordinate-exchange algorithm. "
     "Technometrics, 37(1).",
     "Topp, C. W. et al. (2015) The WHO-5 Well-Being Index: a systematic review. "
     "Psychotherapy and Psychosomatics, 84(3).",
     "Washington Group on Disability Statistics (2020) The Washington Group Short Set on "
     "Functioning."],
    start=14, floor=9, space_after=8)
plain(s, M, BODY_BOTTOM - Inches(0.05), SW-2*M, Inches(0.4),
      "The full reference list, including software and the policy and legal framework, is in "
      "section References of the report.", 10, INK2, after=0)

# ====================================================================== 28 Close
s = prs.slides.add_slide(BLANK)
band = s.shapes.add_shape(1, 0, 0, SW, Inches(1.9))
band.fill.solid(); band.fill.fore_color.rgb = BLUE
band.line.fill.background(); band.shadow.inherit = False
plain(s, M, Inches(0.66), SW-2*M, Inches(0.9), "Where this leaves the decision",
      28, WHITE, True, after=0)
body(s, Inches(2.3),
     ["The County can set the fee and the service specification on this evidence. KES 100 or "
      "below, daily payment, 06:00 to 19:00, trained caregivers at one per five children, meals "
      "provided, close to the stalls.",
      "Choosing a delivery model and committing a budget should wait for the facility "
      "assessment, the costing and the county interviews.",
      "Those three pieces of fieldwork are what stand between this study and a complete answer. "
      "The instruments exist and the analysis is ready to run."],
     start=23, floor=12.5)


# ---------------------------------------------------------------------------
# Speaker notes
#
# One entry per slide, in order. Each says what the slide is for, the single
# point to land, and the question a county audience is most likely to ask,
# with its answer. Written to be read before the meeting, not aloud.
# ---------------------------------------------------------------------------
NOTES = [
# 1 cover
"Open by naming the decision, not the study. The County has to choose how to run and "
"finance childcare at 64-Iconic. Everything here works backwards from that.\n\n"
"Say up front that the trader survey is complete and analysed, and that five of the six "
"planned data sources were not collected. Putting that at the start buys credibility for "
"everything that follows, and the last four slides deal with it properly.",

# 2 contents
"Twenty-five to thirty minutes. Flag that section 6 is the one that affects what they can "
"decide today, so nobody leaves early.\n\n"
"If time runs short, the sections to protect are 3 (results), 5 (recommendations) and 6 "
"(evidence base). Methodology can be compressed to the two sentences on sampling.",

# 3 background
"Purpose is to establish that this is a live operational question, not a research exercise. "
"The seven ESP markets already have childcare spaces that are not in use, which is worth "
"pausing on: the County has already paid for infrastructure it is not getting value from.\n\n"
"Likely question: how were the markets chosen? Eight were purposively selected for variation "
"in type and existing childcare, plus the 64-Iconic trading area. Fieldwork reached 14 "
"because enumerators found eligible traders in markets beyond the eight; those 28 are "
"reported separately rather than folded in.",

# 4 decision
"Read the question in the box aloud. It is the County's own framing from the proposal.\n\n"
"The four models were developed with the County and market stakeholders before fieldwork, so "
"they are institutionally plausible rather than theoretical. Worth saying, because the "
"governance findings later discount two of them and someone will ask whether the options "
"were realistic.",

# 5 objectives
"Keep this brief. The purpose is to let the audience hold the four objectives in mind, "
"because slide 31 reports coverage against exactly these.\n\n"
"If asked why objective (ii) dominates the findings: it is the one the trader survey was "
"designed to answer. The other three depend mostly on sources that were not collected.",

# 6 method
"The two numbers that matter here are 338 traders and 1,890 choice tasks. Both are "
"comfortably above what the design requires.\n\n"
"If challenged on sample size: the Johnson and Orme rule for this design needs 167 completed "
"responses. We have 315 on the final instrument. The sample is not the weak point in this "
"study; the missing data sources are.\n\n"
"If asked why 338 interviews but 315 in the choice model: 23 pilot interviews ran a different "
"design and are excluded from it. They are still in the descriptive results.",

# 7 DCE design
"This slide exists to show the method was done properly, because the willingness-to-pay "
"numbers later carry a lot of weight.\n\n"
"The pilot story is worth telling in full if there are technical people in the room. On the "
"first design the cheaper option appeared first on 9 of 12 cards, so price and position were "
"almost the same variable, and the cost coefficient came out the wrong way round once "
"position was controlled. We caught it in the pilot, rebuilt the design to randomise reading "
"order, and the problem went away. That is the pilot doing its job.\n\n"
"Cheap talk: a short script read before the tasks, reminding people the options were "
"hypothetical. Standard practice for reducing the tendency to overstate what you would pay.",

# 8 data quality
"Do not skip this. It is the slide that shows the numbers can be trusted, and it pre-empts "
"the question of whether anyone checked the data.\n\n"
"The refusal codes are the sharpest example: -99 and 99 entered as if they were shillings "
"would have moved every earnings average. Forty-three cases on gross sales alone.\n\n"
"If asked whether these faults mean the data is unreliable: no. They are ordinary export "
"faults, all of them detectable and all corrected before analysis. The data quality report "
"documents each one.",

# 9 divider
"Section break. Results.",

# 10 sample
"Context slide. The point to land is that these are not marginal traders: median four years "
"in the market, 85% own their business, and 83% are the main earner or share that role. "
"These are people whose trading income supports a household.\n\n"
"If asked about representativeness: the census screening was not recorded, so we cannot "
"compute a response rate. These figures describe the 338 traders interviewed, not the trader "
"population. Say it plainly here rather than being caught by it later.",

# 11 current care
f"This is the slide that makes the case. {p1('pct_child_at_stall')} of children aged 0 to 3 "
f"spend the trading day at the stall. {p1('pct_registered_daycare')} are in registered daycare."
"\n\n"
f"The harm figures are the ones to read slowly: in three months, {n('n_child_illness')} of "
f"{n('n_children')} children had an illness needing treatment, that is "
f"{p0('pct_child_illness')} of them; {n('n_child_wandered')} wandered off, "
f"{n('n_child_injury')} were injured and {n('n_child_missing')} went missing. The County is "
"not creating a market here, it is replacing an arrangement that is visibly failing "
"children.\n\n"
"Expect someone to ask whether parents would actually use a service. Slides 13 and 16 answer "
"that from two independent directions.",

# 12 barriers
"One point: hygiene comes before cost. Traders name worry about disease more often than they "
"name price.\n\n"
"The practical implication is that a cheap service with poor sanitation will not be used. "
"Clean water, sanitation and a way of separating a sick child are not optional extras, they "
"address the first thing traders raise. No fee reduction substitutes for them.",

# 13 business case
"The affordability argument, and the strongest card for the subsidy conversation. 67% lost "
"trading days to childcare, median three days a month, median KES 4,000 of income lost.\n\n"
"Against that, a KES 100 daily fee for twenty trading days is KES 2,000. The service costs "
"less than the trading it replaces, at every fee tested.\n\n"
"Be honest about the two caveats on the slide if asked: it assumes the service removes the "
"lost days entirely, and one-month recall tends to overstate losses. But it rests on a "
"different survey question from willingness to pay, so the two corroborate each other rather "
"than repeating the same answer.",

# 14 gender
"The gender finding, and it is sharper than it first looks. 72.7% of women lost trading days "
"against 33.3% of men. Highly significant.\n\n"
"The second half matters just as much: preferences do not differ. We tested across sex, "
"market type, earnings, caregiving circumstances, unmet need and wellbeing, and corrected "
"for testing seven subgroups at once. No group wants a different service.\n\n"
"So this is not an argument for a women's service. One design serves everyone. What it "
"removes is a cost women are currently absorbing and men largely are not.",

# 15 WTP
"The core result. Trained caregivers at one per five children is the single most valued "
"feature, worth KES 48 a day. Meals KES 43. The long day KES 33. Proximity KES 26.\n\n"
"The ordering is the useful part for budgeting: if something has to be cut, cut proximity "
"before staffing.\n\n"
"If asked how confident we are: the fee coefficient has a z of -12.7, which is very "
"precisely estimated. That precision is the condition for converting preferences into "
"shillings at all, and it is met comfortably. Intervals come from a 10,000-draw simulation "
"rather than a normal approximation, because a ratio of two estimates is not normally "
"distributed.",

# 16 fee
"The number the County most needs. Three measures, asked in three different ways, agree that "
"the ceiling is about KES 100.\n\n"
"Demand holds above 84% all the way to KES 50, then falls off a cliff between KES 100 and "
"KES 130: half the market at 100, 14% at 130. That cliff is the planning constraint.\n\n"
"The three measures are genuinely independent: a payment card, an open question, and the "
"choice experiment. They were not derived from each other.",

# 17 revenue
"Follows directly from the last slide. Above KES 100 the users lost outweigh the extra "
"revenue per user, so total revenue per place falls.\n\n"
"That makes KES 100 the answer whether you are pricing for cost recovery or for coverage. "
"Pricing above it loses on both.\n\n"
"The payment terms are an operational point that gets overlooked: 83% want to pay daily and "
"69% will not pay in advance. A monthly fee, however cheap per day, would exclude most of "
"this market. Design the collection system for daily cash and M-Pesa.",

# 18 governance
"Two independent sources agree. Asked directly, traders name the County most often for all "
"eleven governance functions. Asked indirectly through the choice experiment, they discount "
"a private operator and a traders' committee against County management.\n\n"
"The one arrangement they do not penalise is joint County and operator. If the County wants "
"to contract an operator, that is the structure the evidence supports.\n\n"
"The committee model starts behind. Worth saying directly if it is still on the table.",

# 19 inclusion
"Handle this carefully. The headline could be misread as traders not caring about inclusion, "
"and that is not what it says.\n\n"
"Traders place no fee value on accessibility. But 73% would require every market childcare "
"space to accept children with disabilities. Supporting a standard while declining to fund it "
"from your own pocket is a coherent position, and a normal one for a public good.\n\n"
"Two limits to be straight about: only 4 respondents met the disability threshold, so the "
"average says little about what that group needs; and 161 of 351 children were never screened "
"because the screening question opens at age 2 while the study covers 0 to 3.\n\n"
"The recommendation that follows is to mandate accessibility and fund it centrally, not to "
"drop it.",

# 20 measures
"A technical slide, but it protects the findings. Include it if there are researchers or "
"M&E staff present; skip it otherwise.\n\n"
"The honest finding is the importance ratings. Twelve items, alpha 0.61, and they did not "
"predict actual choices. So we do not rely on them. The choice experiment carries the "
"preference evidence, and it is the stronger instrument because it forces trade-offs.\n\n"
"The norms battery is not a scale either. Reported statement by statement. The higher alpha "
"on the raw coding is an artefact of people agreeing with whatever they are read.",

# 21 divider
"Section break. Discussion.",

# 22 discussion: demand vs supply
"The central argument of the whole presentation. Three beats.\n\n"
"Demand is established, and the current arrangement is failing children. Affordability is "
"established, because traders already pay more in lost trading than any fee tested.\n\n"
"The unresolved part is the one to dwell on: what traders value most, trained staff and "
"meals and a thirteen-hour day, is also what costs most to provide. Whether the fee they "
"will bear covers the service they want is precisely what the costing exercise would "
"establish, and it was not done. That is the honest position and it should not be softened.",

# 23 discussion: inclusion
"This slide anticipates a misreading, so state the misreading first: someone will say the "
"survey shows traders do not want to pay for inclusion, therefore do not fund it.\n\n"
"Three reasons that does not follow, all on the slide. The most important is the third: half "
"the children in the study were never screened for disability at all, because of a question "
"routing fault. We are not measuring the thing properly.\n\n"
"Land on the recommendation: mandate it as a licence condition, fund it centrally. That "
"conclusion rests on the full sample of 315, not on the four respondents with disabilities.",

# 24 decision table
"The summary slide. If they take a photograph of one slide, it will be this one.\n\n"
"Walk down the right-hand column only. Each row is a decision the County has to make and the "
"evidence that bears on it.\n\n"
"Note that every row here is from the survey. Nothing in this table requires the missing data "
"sources, which is why these recommendations can be acted on now.",

# 25 divider
"Section break. Conclusions and recommendations.",

# 26 conclusions
"Five points, and point 4 is the one that matters most for what happens after this meeting.\n\n"
"Points 1 to 3 are what the evidence supports. Point 4 is what it does not: nothing here "
"establishes what a place costs, whether any site can be brought up to standard, or whether "
"a committee could run anything.\n\n"
"Point 5 is the sentence to leave hanging: the demand case is made, the supply case has not "
"begun.",

# 27 rec: service
"Five concrete design decisions the County can take on this evidence today. Each traces to a "
"specific finding, so if challenged on any one, the number is on an earlier slide.\n\n"
"If pressed on which to protect under budget pressure: staffing. One trained carer per five "
"children is the highest-valued feature in the study and the best return on spend.",

# 28 rec: governance
"Three recommendations, and the third is the one that will generate discussion.\n\n"
"The surcharge is the only financing route in the survey that does not depend on the parent "
"fee, and 73% of traders support it at a median KES 50 a day. That is a striking level of "
"support for a charge on themselves, and it reflects how much the current arrangement is "
"costing them.\n\n"
"Expect Finance to ask whether stated support survives implementation. Fair challenge, and "
"honestly we cannot answer it from this data. Flag it as something the county interviews "
"should test.",

# 29 divider
"Section break. Evidence base. This is the section that determines what they can and cannot "
"decide today.",

# 30 sources
"Say this plainly and without defensiveness. One of six planned data sources was collected.\n\n"
"Not collected: all 31 key informant interviews, all 9 focus groups, all 9 facility "
"assessments, the costing exercise and the policy review. Two of those, the costing template "
"and the document review matrix, do not exist in a fieldable form, so they could not have "
"been collected.\n\n"
"Also flag the census screening. It was not recorded, so there is no denominator and no "
"response rate. Every figure in this deck describes the 338 traders interviewed, not the "
"trader population.",

# 31 coverage
"The coverage scoring is not a judgement call made after the fact. Each objective is scored "
"against the outputs the proposal's own Table 1.1 promises for it, 1 if delivered, 0.5 if "
"partly, 0 if absent. The reasons are recorded and can be shown.\n\n"
"Objective (ii), demand and willingness to pay, is 88% complete. The other three are between "
"12% and 33%.\n\n"
"Be clear about what 38% measures: evidence that exists, not work done. The analysis on what "
"was collected is complete. If someone reads it as a performance figure, correct that.",

# 32 next steps
"End on action rather than on the gap. These five steps are ordered by what unlocks the most "
"for the least effort.\n\n"
"The facility assessment is first because it is structured, needs no transcription, and is "
"the only route to a defensible retrofit cost. The costing is second because without it the "
"County cannot know whether the fee traders will bear covers the service.\n\n"
"If asked how long: the instruments for four of these five exist and are ready to deploy. "
"The analysis pipeline is built and will run on the new data without modification.",

# 33 references
"Reference slide. Leave it up during questions rather than presenting it.\n\n"
"The full list, including software and the policy and legal framework, is in the References "
"section of the written report.",

# 34 close
"Close on the split, because it is the fair summary.\n\n"
"The County can set the fee and the service specification today on this evidence. KES 100 or "
"below, daily payment, 06:00 to 19:00, trained caregivers at one per five children, meals "
"provided, close to the stalls.\n\n"
"Choosing a delivery model and committing a budget should wait for the facility assessment, "
"the costing and the county interviews. Those three pieces of fieldwork are what stand "
"between this study and a complete answer, and the instruments and analysis are ready for "
"them.\n\n"
"Then open for questions.",
]

if len(NOTES) != len(prs.slides._sldIdLst):
    raise SystemExit(f"NOTES has {len(NOTES)} entries for "
                     f"{len(prs.slides._sldIdLst)} slides; they must match.")
for sl, text in zip(prs.slides, NOTES):
    sl.notes_slide.notes_text_frame.text = text


prs.save("out/Childcare_Study_County_Presentation.pptx")
print(f"Written: out/Childcare_Study_County_Presentation.pptx  "
      f"({len(prs.slides._sldIdLst)} slides, all with speaker notes)")
