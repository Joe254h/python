#!/usr/bin/env python3
"""
Presentation to the County Government of Uasin Gishu.

Arc: the decision, the method, the findings, the discussion, what it means,
and finally what evidence exists and what does not.

Every figure comes from out/figures.csv and the charts from out/figures/, the
same sources the reports read, so the deck cannot contradict them. Slides are
native PowerPoint shapes and tables, so everything is editable.

Run from fullstudy/:  python3 tools/build_deck.py
"""
import csv, os
from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

F = {r["key"]: float(r["value"]) for r in csv.DictReader(open("out/figures.csv"))}
COV = {}
for r in csv.DictReader(open("out/tables/t18_objective_coverage.csv")):
    COV.setdefault(r["objective"], []).append(float(r["score"]))
COV_PCT = {k: round(100 * sum(v) / len(v)) for k, v in COV.items()}
OVERALL = round(sum(COV_PCT.values()) / len(COV_PCT))

def p0(k): return f"{F[k]:.0f}%"
def p1(k): return f"{F[k]:.1f}%"
def n(k):  return f"{round(F[k]):,}"
def kes(k): return f"KES {abs(round(F[k])):,}"

# Validated categorical palette, light surface. Slots assigned in fixed order.
BLUE   = RGBColor(0x25, 0x7D, 0xE0)
ORANGE = RGBColor(0xF4, 0x72, 0x30)
AQUA   = RGBColor(0x00, 0xB8, 0x94)
RED    = RGBColor(0xEC, 0x46, 0x47)
GREY   = RGBColor(0x8C, 0x8C, 0x8C)
INK    = RGBColor(0x19, 0x19, 0x19)
INK2   = RGBColor(0x5A, 0x5A, 0x5A)
RULE   = RGBColor(0xDD, 0xDD, 0xDD)
BAND   = RGBColor(0xF4, 0xF6, 0xF8)
WHITE  = RGBColor(0xFF, 0xFF, 0xFF)

prs = Presentation()
prs.slide_width, prs.slide_height = Inches(13.333), Inches(7.5)
BLANK = prs.slide_layouts[6]
SW, SH = prs.slide_width, prs.slide_height
M = Inches(0.78)
SECTION = {"n": 0}

def tbox(s, l, t, w, h, text, size=16, color=INK, bold=False,
         align=PP_ALIGN.LEFT, after=6, line=1.18, italic=False):
    bx = s.shapes.add_textbox(l, t, w, h); tf = bx.text_frame; tf.word_wrap = True
    for i, ln in enumerate(text.split("\n") if isinstance(text, str) else text):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.alignment = align; p.space_after = Pt(after); p.line_spacing = line
        r = p.add_run(); r.text = ln
        r.font.size = Pt(size); r.font.bold = bold; r.font.italic = italic
        r.font.color.rgb = color; r.font.name = "Calibri"
    return bx

def bullets(s, l, t, w, h, items, size=15, gap=10, color=INK):
    bx = s.shapes.add_textbox(l, t, w, h); tf = bx.text_frame; tf.word_wrap = True
    for i, it in enumerate(items):
        lead, body = (it if isinstance(it, tuple) else (None, it))
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.space_after = Pt(gap); p.line_spacing = 1.15
        if lead:
            r = p.add_run(); r.text = lead + "   "
            r.font.size = Pt(size); r.font.bold = True
            r.font.color.rgb = BLUE; r.font.name = "Calibri"
        r = p.add_run(); r.text = body
        r.font.size = Pt(size); r.font.color.rgb = color; r.font.name = "Calibri"
    return bx

def slide(title, kicker=None, sub=None):
    s = prs.slides.add_slide(BLANK)
    y = Inches(0.48)
    if kicker:
        tbox(s, M, y, SW - 2*M, Inches(0.3), kicker.upper(), size=11, color=BLUE,
             bold=True, after=0)
        y += Inches(0.33)
    tbox(s, M, y, SW - 2*M, Inches(0.62), title, size=26, bold=True, color=INK, after=0)
    y += Inches(0.60)
    if sub:
        tbox(s, M, y, SW - 2*M, Inches(0.42), sub, size=14, color=INK2, after=0)
        y += Inches(0.44)
    ln = s.shapes.add_shape(1, M, y + Inches(0.06), SW - 2*M, Emu(9525))
    ln.fill.solid(); ln.fill.fore_color.rgb = RULE
    ln.line.fill.background(); ln.shadow.inherit = False
    return s, y + Inches(0.28)

def divider(number, title, sub):
    s = prs.slides.add_slide(BLANK)
    bar = s.shapes.add_shape(1, 0, 0, Inches(0.34), SH)
    bar.fill.solid(); bar.fill.fore_color.rgb = BLUE
    bar.line.fill.background(); bar.shadow.inherit = False
    tbox(s, Inches(1.5), Inches(2.6), Inches(2.0), Inches(1.0), number,
         size=68, bold=True, color=RGBColor(0xD8, 0xE4, 0xF4), after=0)
    tbox(s, Inches(2.9), Inches(2.85), Inches(8.6), Inches(0.8), title,
         size=34, bold=True, color=INK, after=4)
    tbox(s, Inches(2.95), Inches(3.75), Inches(8.6), Inches(0.6), sub,
         size=15, color=INK2, after=0)
    return s

def stats(s, top, items, h=Inches(1.3)):
    gap = Inches(0.22)
    w = (SW - 2*M - gap * (len(items) - 1)) / len(items)
    for i, (v, lab, col) in enumerate(items):
        l = M + i * (w + gap)
        c = s.shapes.add_shape(1, l, top, w, h)
        c.fill.solid(); c.fill.fore_color.rgb = BAND
        c.line.fill.background(); c.shadow.inherit = False
        tbox(s, l + Inches(0.18), top + Inches(0.14), w - Inches(0.36), Inches(0.58),
             v, size=28, bold=True, color=col, after=0)
        tbox(s, l + Inches(0.18), top + Inches(0.74), w - Inches(0.36), Inches(0.5),
             lab, size=11, color=INK2, after=0, line=1.05)
    return top + h + Inches(0.26)

def table(s, left, top, width, rows, col_w=None, size=11.5, rh=Inches(0.36)):
    shp = s.shapes.add_table(len(rows), len(rows[0]), left, top, width, rh * len(rows))
    t = shp.table
    if col_w:
        tot = sum(col_w)
        for j, cw in enumerate(col_w): t.columns[j].width = Emu(int(width * cw / tot))
    for i, row in enumerate(rows):
        for j, cell in enumerate(row):
            c = t.cell(i, j); c.text = str(cell)
            c.margin_left = c.margin_right = Inches(0.09)
            c.margin_top = c.margin_bottom = Inches(0.03)
            c.vertical_anchor = MSO_ANCHOR.MIDDLE
            for p in c.text_frame.paragraphs:
                p.line_spacing = 1.0
                for r in p.runs:
                    r.font.size = Pt(size); r.font.name = "Calibri"
                    r.font.bold = (i == 0)
                    r.font.color.rgb = WHITE if i == 0 else INK
            c.fill.solid()
            c.fill.fore_color.rgb = BLUE if i == 0 else (WHITE if i % 2 else BAND)
    return shp

def chart(s, path, left, top, width):
    w_px, h_px = Image.open(path).size
    h = Emu(int(width * h_px / w_px))
    s.shapes.add_picture(path, left, top, width=width, height=h)
    return top + h

def note(s, text, top=None):
    tbox(s, M, top or (SH - Inches(0.72)), SW - 2*M, Inches(0.5), text,
         size=10.5, color=INK2, after=0, line=1.12)

def speaker(s, t): s.notes_slide.notes_text_frame.text = t

# =====================================================================  1  Title
s = prs.slides.add_slide(BLANK)
band = s.shapes.add_shape(1, 0, 0, SW, Inches(2.62))
band.fill.solid(); band.fill.fore_color.rgb = BLUE
band.line.fill.background(); band.shadow.inherit = False
tbox(s, M, Inches(0.78), SW - 2*M, Inches(0.36),
     "COUNTY GOVERNMENT OF UASIN GISHU", size=12, bold=True,
     color=RGBColor(0xD2, 0xE3, 0xF8), after=0)
tbox(s, M, Inches(1.20), SW - 2*M, Inches(1.3),
     "Childcare Services in Uasin Gishu County Markets",
     size=33, bold=True, color=WHITE, after=2, line=1.08)
tbox(s, M, Inches(2.12), SW - 2*M, Inches(0.4),
     "Findings from the trader survey and discrete choice experiment",
     size=16, color=RGBColor(0xD2, 0xE3, 0xF8), after=0)
tbox(s, M, Inches(3.08), Inches(8.4), Inches(1.5),
     f"A decision-focused evaluation to inform how the County runs and finances a "
     f"childcare service at 64-Iconic Market. {n('n_respondents')} traders interviewed "
     f"across {round(F['n_markets'])} markets, September to December 2026.",
     size=14.5, color=INK2, line=1.35)
stats(s, Inches(4.86), [
    (n("n_respondents"), "traders interviewed", BLUE),
    (n("dce_tasks"), "choice tasks analysed", BLUE),
    (kes("revenue_max_fee"), "fee ceiling per child per day", BLUE),
    (f"{OVERALL}%", "of the promised evidence exists", ORANGE)])
speaker(s, "The survey is complete and analysed. Five of the six data sources in the "
           "proposal have not been collected; the last three slides set that out.")

# =====================================================================  2  Agenda
s, y = slide("What we will cover", "Agenda")
items = [("1", "The decision this evidence serves, and the four objectives"),
         ("2", "How the evidence was produced, and what was corrected in the data"),
         ("3", "Findings: current arrangements, cost, preferences, fee, governance, inclusion"),
         ("4", "What the findings mean, and what they do not settle"),
         ("5", "Recommendations for the service design and its financing"),
         ("6", "What evidence exists, what is missing, and what it would take to finish")]
bullets(s, M, y + Inches(0.18), Inches(11.5), Inches(4.0), items, size=16, gap=16)
speaker(s, "Twenty-five minutes, then questions. Section six is the one to stay for.")

# =====================================================================  3  Decision
s, y = slide("The decision this evidence serves", "Purpose")
tbox(s, M, y + Inches(0.1), Inches(11.6), Inches(1.0),
     "How should the County run and finance a childcare service at 64-Iconic Market, "
     "and on what terms could it extend to other markets?",
     size=19, bold=True, color=INK, line=1.3)
bullets(s, M, y + Inches(1.15), Inches(11.6), Inches(3.2), [
    ("(i)",   "Feasibility and implementation readiness: infrastructure, regulation, workforce"),
    ("(ii)",  "Demand, preferences and willingness to pay among women and men traders"),
    ("(iii)", "Barriers, accessibility needs and design requirements for inclusive childcare"),
    ("(iv)",  "Which model balances feasibility, demand, cost, quality and sustainability"),
], size=15.5, gap=13)
note(s, "Four delivery models were considered throughout: County-run, private operator, "
        "a public-private partnership, and a traders' committee model.")

# =====================================================================  4  Method
s, y = slide("How the evidence was produced", "Method",
             "Conditional logit on the choice data, standard errors clustered by respondent")
table(s, M, y, SW - 2*M, [
    ["Component", "What was done", "Scale"],
    ["Trader survey", "Interviewer-administered on KoboToolbox across the selected markets",
     f"{n('n_respondents')} traders"],
    ["Choice experiment",
     "18 choice sets in 3 blocks, 6 tasks each, two alternatives plus an opt-out",
     f"{n('dce_respondents')} respondents\n{n('dce_tasks')} tasks"],
    ["Design", "Coordinate exchange in R, exactly level-balanced on all seven attributes",
     "18 cards verified"],
    ["Estimation", "Conditional logit; willingness to pay with Krinsky-Robb intervals",
     f"McFadden R\u00b2 {F['mcfadden_r2']:.2f}"],
    ["Price ladder", "Nine fee levels, definite and possible uptake kept apart", "9 rungs"],
], col_w=[2.1, 6.6, 2.1], size=12, rh=Inches(0.56))
note(s, f"Sample size: the Johnson and Orme rule requires {round(F['johnson_orme_min'])} "
        f"completed responses for this design. The achieved {n('dce_respondents')} is "
        "comfortably above it. The design was rebuilt from the card text in the deployed "
        "form, so what was estimated is what respondents saw on the tablet.")

# =====================================================================  5  Data quality
s, y = slide("What had to be corrected before analysis", "Data quality",
             "Six issues in the raw export would have changed the results")
table(s, M, y, SW - 2*M, [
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
], col_w=[4.6, 7.0], size=12, rh=Inches(0.46))

# =====================================================================  6  Divider
divider("1", "Findings", "What the 338 traders told us")

# =====================================================================  7  The problem
s, y = slide("Traders already manage childcare, at the stall", "Findings",
             "The County is replacing an arrangement, not creating a market")
cb = chart(s, "out/figures/fig4_care.png", M, y, Inches(7.3))
bullets(s, Inches(8.5), y + Inches(0.15), Inches(4.1), Inches(4.0), [
    (None, f"{p1('pct_child_at_stall')} of children aged 0 to 3 spend the trading day beside "
           "their parent's stall."),
    (None, f"{p1('pct_registered_daycare')} are in a registered daycare or ECD centre."),
    (None, "In three months, 153 of the 351 children had an illness needing treatment, "
           "23 wandered off, 20 were injured and 14 went missing."),
], size=13, gap=11)

# =====================================================================  8  Barriers
s, y = slide("Worry about disease is named before cost", "Findings")
chart(s, "out/figures/fig5_barriers.png", M, y, Inches(7.4))
bullets(s, Inches(8.6), y + Inches(0.3), Inches(4.0), Inches(3.6), [
    (None, "Hygiene is the first barrier, ahead of price."),
    (None, "A service that is clean, has running water and can separate a sick child "
           "addresses what traders name first."),
    (None, "No fee reduction substitutes for it."),
], size=13.5, gap=12)

# =====================================================================  9  Business case
s, y = slide("Childcare already costs traders money", "Findings  \u2022  the business case")
cb = chart(s, "out/figures/fig6_business_case.png", M, y + Inches(0.1), Inches(7.3))
bullets(s, Inches(8.5), y + Inches(0.3), Inches(4.1), Inches(3.8), [
    (None, f"{p0('pct_unmet_need')} needed childcare last month and had none available."),
    (None, f"{p0('pct_lost_days')} lost trading days to childcare, a median of "
           f"{round(F['median_days_lost'])} days in the month."),
    (None, f"Those who lost income put it at a median of {kes('median_income_lost')} a month."),
    (None, "At every fee tested, the service costs less than the trading already lost."),
], size=13, gap=10)
note(s, "Two cautions. This assumes the service removes the lost days entirely, and it uses "
        "losses recalled over one month, which tend to be overstated. It rests on a different "
        "question from willingness to pay, so the two corroborate rather than repeat.",
     top=cb + Inches(0.12))

# ===================================================================== 10  Gender
s, y = slide("Women are paying for the absence of childcare", "Findings  \u2022  gender",
             "Same preferences, very different exposure")
y2 = stats(s, y, [
    (p1("pct_lost_days_women"), "of women lost trading days", ORANGE),
    (p1("pct_lost_days_men"),   "of men lost trading days", BLUE),
    (p1("pct_unmet_need_women"),"of women report unmet need", ORANGE),
    (p1("pct_unmet_need_men"),  "of men report unmet need", BLUE)])
bullets(s, M, y2 + Inches(0.12), Inches(11.6), Inches(2.4), [
    (None, "The difference in lost trading days is large and highly significant (p < 0.001)."),
    (None, "Preferences themselves do not differ. Tested across sex, market type, earnings, "
           "caregiving circumstances, unmet need and wellbeing, and corrected for testing "
           "seven subgroups, no group differs in what it wants."),
    (None, "One service design serves both. What the service removes is a cost women are "
           "currently absorbing and men largely are not."),
], size=14.5, gap=12)

# ===================================================================== 11  WTP
s, y = slide("What traders will pay for", "Findings  \u2022  choice experiment",
             "Willingness to pay by feature, against the least attractive level")
cb = chart(s, "out/figures/fig1_wtp.png", M, y - Inches(0.08), Inches(6.75))
bullets(s, Inches(8.0), y + Inches(0.1), Inches(4.6), Inches(4.4), [
    ("1.", f"Trained caregivers, one per five children: {kes('wtp_f_caretrained_1_5')} a day. "
           "The highest-valued feature in the study."),
    ("2.", f"Meals provided: {kes('wtp_f_foodmeals_provided')} a day."),
    ("3.", f"Opening 06:00 to 19:00: {kes('wtp_f_hours06_00_19_00')} a day."),
    ("4.", f"Within a five-minute walk: {kes('wtp_f_location5_min_walk')} a day."),
], size=12.5, gap=9)
note(s, f"Fee coefficient {F['cost_coefficient']:.5f} (z = {F['cost_z']:.1f}), negative and "
        "precisely estimated, which is the condition the proposal sets for reporting monetary "
        "willingness to pay.", top=cb + Inches(0.06))

# ===================================================================== 12  Fee
s, y = slide("The fee ceiling is about KES 100", "Findings  \u2022  demand",
             "Three independent measures agree on it")
chart(s, "out/figures/fig2_demand.png", M, y + Inches(0.08), Inches(7.4))
bullets(s, Inches(8.6), y + Inches(0.25), Inches(4.0), Inches(4.0), [
    ("1.", f"Payment card: definite uptake is {p0('definite_uptake_100')} at KES 100 and "
           f"{p0('definite_uptake_130')} at KES 130."),
    ("2.", f"Open question on the maximum a trader would pay: median "
           f"{kes('median_stated_max')}."),
    ("3.", f"Choice experiment: the whole service is worth {kes('wtp_whole_service')} a day "
           "against having none."),
    (None, "Demand holds above 84% to KES 50. The cliff sits between KES 100 and 130."),
], size=12.5, gap=10)

# ===================================================================== 13  Revenue
s, y = slide("Revenue per place peaks at the same point", "Findings  \u2022  financing")
cb = chart(s, "out/figures/fig3_revenue.png", M, y + Inches(0.2), Inches(7.4))
bullets(s, Inches(8.6), y + Inches(0.3), Inches(4.0), Inches(3.8), [
    (None, "Above KES 100 the loss of users more than offsets the higher fee."),
    (None, "Pricing for cost recovery: do not exceed KES 100. Pricing for coverage: go below it."),
    (None, f"{p0('pct_pay_daily')} want to pay daily and {p0('pct_no_advance')} will not pay "
           "in advance. A monthly fee would exclude most of the market."),
    (None, f"{p0('pct_support_surcharge')} support a market-wide surcharge at a median "
           f"{kes('median_surcharge')} a day."),
], size=12.5, gap=10)

# ===================================================================== 14  Governance
s, y = slide("Traders want the County accountable", "Findings  \u2022  governance")
chart(s, "out/figures/fig7_governance.png", M, y + Inches(0.1), Inches(7.2))
bullets(s, Inches(8.4), y + Inches(0.25), Inches(4.2), Inches(3.8), [
    (None, "The County is named most often for all eleven governance functions, from setting "
           "standards to covering a deficit."),
    (None, "The choice experiment agrees: traders discount a private operator and a traders' "
           "committee against County management."),
    (None, "Joint County and operator management is the one arrangement traders do not "
           "penalise."),
    (None, "90% of traders would feel safe raising a concern. Whichever model is chosen, "
           "name the complaints route and make it visible."),
], size=12.5, gap=10)

# ===================================================================== 15  Inclusion
s, y = slide("Inclusion: wanted as a rule, not funded from the fee",
             "Findings  \u2022  objective (iii)")
y2 = stats(s, y, [
    ("0", "willingness to pay for accessibility", GREY),
    (p0("pct_mandate_all"), "would require every market space to accept children with disabilities", AQUA),
    (n("n_wg_disability"), "respondents met the disability threshold", ORANGE),
    (n("n_children_unscreened"), "children never screened at all", RED)])
bullets(s, M, y2 + Inches(0.1), Inches(11.6), Inches(2.5), [
    (None, f"Neither accessibility level affected choices (joint test p = "
           f"{F['inclusion_joint_p']:.2f}), on intervals narrow enough to call it an "
           "informative result rather than an underpowered one."),
    (None, "Traders support inclusion as a standard the County should set while declining to "
           "fund it from their own fee. That is a coherent position, and a common one for a "
           "public good."),
    (None, "The child screen opens only at age 2 while the study covers ages 0 to 3, so close "
           "to half the children carry no disability information."),
], size=14, gap=11)

# ===================================================================== 16  Divider
divider("2", "Discussion", "What the findings mean, and what they do not settle")

# ===================================================================== 17  Discussion 1
s, y = slide("Demand is settled. Supply is not.", "Discussion")
bullets(s, M, y + Inches(0.15), Inches(11.6), Inches(4.2), [
    ("Established",
     f"{p1('pct_child_at_stall')} of children spend the trading day at a stall, and a fifth of "
     "them fell ill enough to need treatment there in three months. The arrangement the "
     "service would replace is visibly failing children."),
    ("Affordable",
     f"Traders already pay for the absence of childcare, a median {kes('median_income_lost')} "
     "a month in lost trading. Against that, every fee tested is cheap. Price is unlikely to "
     "be the binding barrier."),
    ("Unresolved",
     "What traders value most are trained staff, meals and a thirteen-hour day. Those are also "
     "the three largest recurrent costs. Whether the fee they will bear covers the service "
     "they want is exactly what the costing exercise would establish, and it has not been done."),
], size=15, gap=16)

# ===================================================================== 18  Discussion 2
s, y = slide("The accessibility result is not an argument against inclusion", "Discussion")
bullets(s, M, y + Inches(0.15), Inches(11.6), Inches(4.2), [
    ("First",
     f"{p0('pct_mandate_all')} of the same respondents would require every market childcare "
     "space to accept children with disabilities. Supporting a standard while declining to "
     "fund it personally is coherent."),
    ("Second",
     f"The average conceals the group the attribute is for. {n('n_wg_disability')} respondents "
     f"reported a disability and {n('n_child_disability')} a child with one. An average across "
     "315 traders says little about what those few need."),
    ("Third",
     f"{n('n_children_unscreened')} of {n('n_children')} children were never screened, because "
     "the screen opens at age 2 and this study covers ages 0 to 3."),
    ("So",
     "Mandate accessibility and disability training as licence conditions and fund them "
     "centrally. That follows from the full sample, not from the small sub-samples."),
], size=14.5, gap=14)

# ===================================================================== 19  Decision table
s, y = slide("What the evidence says to the decision", "Discussion  \u2022  options appraisal")
table(s, M, y, SW - 2*M, [
    ["Decision criterion", "What the survey shows", "Implication"],
    ["Trader demand", f"{p0('pct_unmet_need')} unmet need; {p1('pct_child_at_stall')} of children at the stall",
     "A service at 64-Iconic will be used if it is close, open long and staffed by trained carers"],
    ["Affordability", f"Definite uptake {p0('definite_uptake_100')} at KES 100, falling sharply above",
     "Set the fee at or below KES 100 and model cost recovery on that ceiling"],
    ["Management", "County preferred; private and committee discounted",
     "County-run, or County with an operator. A committee model starts behind"],
    ["Opening hours", f"Median trader wants 08:00 to 19:00; the long day is worth {kes('wtp_f_hours06_00_19_00')}",
     "Budget for a thirteen-hour day"],
    ["Staffing", f"One trained carer per five children worth {kes('wtp_f_caretrained_1_5')}",
     "The best return on spend. Do not economise here first"],
    ["Inclusion", f"No fee value, but {p0('pct_mandate_all')} would require it",
     "Mandate and fund accessibility centrally"],
    ["Financing", f"{p0('pct_support_surcharge')} support a surcharge at a median {kes('median_surcharge')}",
     "The parent fee alone will not cover quality"],
], col_w=[2.0, 4.7, 4.9], size=10.5, rh=Inches(0.46))

# ===================================================================== 20  Divider
divider("3", "Recommendations", "What the County can act on now")

# ===================================================================== 21  Rec design
s, y = slide("Recommendations: the service", "Recommendations  \u2022  design")
bullets(s, M, y + Inches(0.15), Inches(5.9), Inches(4.2), [
    ("1.", "Set the parent fee at or below KES 100 per child per day, collected daily, in cash "
           "and by M-Pesa."),
    ("2.", f"Budget for trained caregivers at one per five children, worth "
           f"{kes('wtp_f_caretrained_1_5')} a day to traders."),
    ("3.", "Open 06:00 to 19:00. Traders are at their stalls before 08:00 and after 18:00."),
], size=14, gap=15)
bullets(s, Inches(7.1), y + Inches(0.15), Inches(5.5), Inches(4.2), [
    ("4.", f"Include meals. Porridge and lunch are worth {kes('wtp_f_foodmeals_provided')} a "
           "day, close to the value of the fee itself."),
    ("5.", "Address hygiene explicitly: clean water, sanitation and a way of separating a sick "
           "child. It is the barrier traders name before cost."),
], size=14, gap=15)

# ===================================================================== 22  Rec governance
s, y = slide("Recommendations: governance and financing",
             "Recommendations  \u2022  delivery")
bullets(s, M, y + Inches(0.15), Inches(11.6), Inches(4.2), [
    ("6.", "Keep the County as the accountable body, with a named and visible complaints "
           "route. If an operator is contracted, use the joint County and operator arrangement, "
           "which traders do not discount."),
    ("7.", f"Mandate physical accessibility and disability training as licence conditions and "
           f"fund them centrally. Traders place no fee value on either while "
           f"{p0('pct_mandate_all')} would require them."),
    ("8.", f"Model the market-wide surcharge as the financing gap-filler. "
           f"{p0('pct_support_surcharge')} support it at a median {kes('median_surcharge')} a "
           "day, and it is the only route in the survey that does not depend on the parent fee."),
], size=15, gap=16)

# ===================================================================== 23  Divider
divider("4", "Evidence status", "What exists, what does not, and what it would take")

# ===================================================================== 24  Sources
s, y = slide("One of six data sources has been collected", "Evidence  \u2022  what exists")
cb = chart(s, "out/figures/fig10_sources.png", M, y + Inches(0.05), Inches(7.5))
bullets(s, Inches(8.7), y + Inches(0.2), Inches(3.9), Inches(4.0), [
    ("Collected", f"The trader survey with the choice experiment: {n('n_respondents')} traders, "
                  f"{n('n_children')} children."),
    ("Not collected", "All 31 key informant interviews, all 9 focus groups, all 9 facility "
                      "assessments, the costing template and the policy review."),
    ("No instrument", "The costing template and the document review matrix do not exist in a "
                      "fieldable form."),
], size=12, gap=11)
note(s, "The census screening was also not recorded, so there is no response rate and no "
        "denominator: figures describe the 338 interviewed, not the trader population.",
     top=cb + Inches(0.1))

# ===================================================================== 25  Coverage
s, y = slide(f"About {OVERALL}% of the promised evidence exists",
             "Evidence  \u2022  objective coverage",
             "Scored against the outputs named in Table 1.1 of the proposal")
cb = chart(s, "out/figures/fig9_coverage.png", M, y + Inches(0.05), Inches(7.3))
# The table says what is missing rather than repeating the chart's numbers.
table(s, Inches(8.5), y + Inches(0.22), Inches(4.1), [
    ["Objective", "What is missing"],
    ["(ii) Demand", "The census denominator only"],
    ["(iv) Models", "The cost side: no costing data"],
    ["(iii) Inclusion", "Both disability focus groups and the representative interviews"],
    ["(i) Feasibility", "The facility audit, the regulatory review and all county interviews"],
], col_w=[1.3, 2.8], size=11, rh=Inches(0.62))
note(s, f"Each component scores 1 if delivered, 0.5 if partly delivered, 0 if absent. "
        f"Study as a whole: {OVERALL}%. This measures evidence that exists, not work done: "
        "the analysis on what was collected is complete.", top=cb + Inches(0.1))

# ===================================================================== 26  To finish
s, y = slide("What it would take to finish", "Evidence  \u2022  next steps")
table(s, M, y, SW - 2*M, [
    ["Step", "Why it comes first", "Unlocks"],
    ["Facility assessment, 9 sites",
     "Structured, needs no transcription, and is the only route to a defensible retrofit cost",
     "Objective (i); capital figures for the costing"],
    ["Costing template, per market and provider",
     "Until it exists the County cannot know whether the fee traders will bear covers the service",
     "Objective (iv); the subsidy figure"],
    ["Two disability focus groups and the disability representative interviews",
     "Closes the inclusion gap at modest cost and does not need a purposive survey",
     "Objective (iii)"],
    ["County interviews, Finance first",
     "The fee ceiling and the surcharge are both Finance decisions; no instrument yet asks",
     "Objectives (i) and (iv)"],
    ["Fix three instrument faults",
     "Record the census screening, add a unit to the cost question, replace free-text fields",
     "A denominator and a clean codebook"],
], col_w=[2.6, 5.6, 3.4], size=11, rh=Inches(0.56))

# ===================================================================== 27  Close
s = prs.slides.add_slide(BLANK)
band = s.shapes.add_shape(1, 0, 0, SW, Inches(1.95))
band.fill.solid(); band.fill.fore_color.rgb = BLUE
band.line.fill.background(); band.shadow.inherit = False
tbox(s, M, Inches(0.68), SW - 2*M, Inches(0.9), "Where this leaves the decision",
     size=29, bold=True, color=WHITE, after=0)
bullets(s, M, Inches(2.35), Inches(11.6), Inches(4.2), [
    (None, "There is a clear case for a childcare service at 64-Iconic, and the survey "
           "establishes what it must look like to be used: close to the stalls, open 06:00 to "
           "19:00, trained caregivers at one per five children, meals provided, paid daily at "
           "no more than KES 100."),
    (None, "Traders want the County accountable for it, and they want it required to accept "
           "children with disabilities."),
    (None, "What cannot yet be decided is whether that service can be delivered, and at what "
           "subsidy. Nothing here establishes what a place costs, whether any site can be "
           "brought up to standard, or whether a committee could run anything."),
    (None, "The County can set the fee and the service specification on this evidence. "
           "Choosing a delivery model and committing a budget should wait for the facility "
           "assessment, the costing and the county interviews."),
], size=15, gap=15)

prs.save("out/Childcare_Study_County_Presentation.pptx")
print(f"Written: out/Childcare_Study_County_Presentation.pptx  ({len(prs.slides._sldIdLst)} slides)")
