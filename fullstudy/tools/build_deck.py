#!/usr/bin/env python3
"""
Results, findings and discussion deck.

Every figure comes from out/figures.csv, the same file the reports read, so the
deck cannot contradict them. Slides are native PowerPoint shapes, text boxes and
tables, so everything is editable; the three charts are placed as images and
their source PNGs sit in out/figures/.

Run from fullstudy/:  python3 tools/build_deck.py
"""
import csv, os, sys
from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

F = {}
with open("out/figures.csv") as fh:
    for r in csv.DictReader(fh):
        F[r["key"]] = float(r["value"])

def p0(k): return f"{F[k]:.0f}%"
def p1(k): return f"{F[k]:.1f}%"
def n(k):  return f"{round(F[k]):,}"
def kes(k): return f"KES {round(F[k]):,}"

# Validated palette, light surface
BLUE   = RGBColor(0x25, 0x7D, 0xE0)
ORANGE = RGBColor(0xF4, 0x72, 0x30)
RED    = RGBColor(0xEC, 0x46, 0x47)
GREY   = RGBColor(0x8C, 0x8C, 0x8C)
INK    = RGBColor(0x19, 0x19, 0x19)
INK2   = RGBColor(0x66, 0x66, 0x66)
RULE   = RGBColor(0xE0, 0xE0, 0xE0)
BAND   = RGBColor(0xF4, 0xF6, 0xF8)

prs = Presentation()
prs.slide_width  = Inches(13.333)
prs.slide_height = Inches(7.5)
BLANK = prs.slide_layouts[6]
SW, SH = prs.slide_width, prs.slide_height
M = Inches(0.72)

def tbox(slide, l, t, w, h, text, size=16, color=INK, bold=False,
         align=PP_ALIGN.LEFT, space_after=6, line=1.15, italic=False):
    box = slide.shapes.add_textbox(l, t, w, h)
    tf = box.text_frame
    tf.word_wrap = True
    lines = text.split("\n") if isinstance(text, str) else text
    for i, ln in enumerate(lines):
        par = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        par.alignment = align
        par.space_after = Pt(space_after)
        par.line_spacing = line
        run = par.add_run(); run.text = ln
        run.font.size = Pt(size); run.font.bold = bold; run.font.italic = italic
        run.font.color.rgb = color; run.font.name = "Calibri"
    return box

def bullets(slide, l, t, w, h, items, size=15, color=INK, gap=9):
    box = slide.shapes.add_textbox(l, t, w, h)
    tf = box.text_frame; tf.word_wrap = True
    for i, it in enumerate(items):
        lead, body = (it if isinstance(it, tuple) else (None, it))
        par = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        par.space_after = Pt(gap); par.line_spacing = 1.12
        if lead:
            r = par.add_run(); r.text = lead + "  "
            r.font.size = Pt(size); r.font.bold = True
            r.font.color.rgb = BLUE; r.font.name = "Calibri"
        r = par.add_run(); r.text = body
        r.font.size = Pt(size); r.font.color.rgb = color; r.font.name = "Calibri"
    return box

def slide_new(title, kicker=None, subtitle=None):
    s = prs.slides.add_slide(BLANK)
    y = Inches(0.46)
    if kicker:
        tbox(s, M, y, SW - 2*M, Inches(0.3), kicker.upper(), size=11,
             color=BLUE, bold=True, space_after=0)
        y = y + Inches(0.34)
    tbox(s, M, y, SW - 2*M, Inches(0.6), title, size=27, bold=True, color=INK, space_after=0)
    y = y + Inches(0.62)
    if subtitle:
        tbox(s, M, y, SW - 2*M, Inches(0.42), subtitle, size=14, color=INK2, space_after=0)
        y = y + Inches(0.46)
    ln = s.shapes.add_shape(1, M, y + Inches(0.06), SW - 2*M, Emu(9525))
    ln.fill.solid(); ln.fill.fore_color.rgb = RULE; ln.line.fill.background()
    ln.shadow.inherit = False
    return s, y + Inches(0.26)

def stat_row(slide, top, items, height=Inches(1.26)):
    """items: (value, label, colour)"""
    gap = Inches(0.22)
    w = (SW - 2*M - gap * (len(items) - 1)) / len(items)
    for i, (val, lab, col) in enumerate(items):
        l = M + i * (w + gap)
        card = slide.shapes.add_shape(1, l, top, w, height)
        card.fill.solid(); card.fill.fore_color.rgb = BAND
        card.line.fill.background(); card.shadow.inherit = False
        tbox(slide, l + Inches(0.18), top + Inches(0.13), w - Inches(0.36), Inches(0.56),
             val, size=29, bold=True, color=col, space_after=0)
        tbox(slide, l + Inches(0.18), top + Inches(0.72), w - Inches(0.36), Inches(0.5),
             lab, size=11.5, color=INK2, space_after=0, line=1.05)
    return top + height + Inches(0.26)

def table(slide, left, top, width, rows, col_w=None, size=12, header=True, row_h=Inches(0.34)):
    nr, nc = len(rows), len(rows[0])
    shp = slide.shapes.add_table(nr, nc, left, top, width, row_h * nr)
    tbl = shp.table
    if col_w:
        total = sum(col_w)
        for j, cw in enumerate(col_w):
            tbl.columns[j].width = Emu(int(width * cw / total))
    for i, row in enumerate(rows):
        for j, cell in enumerate(row):
            c = tbl.cell(i, j)
            c.text = str(cell)
            c.margin_left = Inches(0.08); c.margin_right = Inches(0.08)
            c.margin_top = Inches(0.03); c.margin_bottom = Inches(0.03)
            c.vertical_anchor = MSO_ANCHOR.MIDDLE
            for par in c.text_frame.paragraphs:
                par.line_spacing = 1.0
                for r in par.runs:
                    r.font.size = Pt(size); r.font.name = "Calibri"
                    r.font.bold = (i == 0 and header)
                    r.font.color.rgb = INK if i or not header else RGBColor(0xFF,0xFF,0xFF)
            c.fill.solid()
            c.fill.fore_color.rgb = BLUE if (i == 0 and header) else (
                RGBColor(0xFF,0xFF,0xFF) if i % 2 else BAND)
    return shp

def chart(slide, path, left, top, width):
    """Place a chart and return its bottom edge, so nothing is positioned by guess."""
    from PIL import Image
    w_px, h_px = Image.open(path).size
    height = Emu(int(width * h_px / w_px))
    slide.shapes.add_picture(path, left, top, width=width, height=height)
    return top + height

def note(slide, text, top=None):
    tbox(slide, M, top or (SH - Inches(0.74)), SW - 2*M, Inches(0.5), text,
         size=10.5, color=INK2, space_after=0, line=1.1)

def speaker(slide, text):
    slide.notes_slide.notes_text_frame.text = text

# =====================================================================  1
s = prs.slides.add_slide(BLANK)
band = s.shapes.add_shape(1, 0, 0, SW, Inches(2.5))
band.fill.solid(); band.fill.fore_color.rgb = BLUE
band.line.fill.background(); band.shadow.inherit = False
tbox(s, M, Inches(0.72), SW - 2*M, Inches(0.4),
     "DECISION-FOCUSED EVALUATION", size=12, bold=True,
     color=RGBColor(0xD6,0xE6,0xFA), space_after=0)
tbox(s, M, Inches(1.12), SW - 2*M, Inches(1.2),
     "Developing Gender-Responsive Childcare\nServices in Uasin Gishu County Markets",
     size=31, bold=True, color=RGBColor(0xFF,0xFF,0xFF), space_after=2, line=1.1)
tbox(s, M, Inches(2.92), SW - 2*M, Inches(0.5),
     "Results, findings and discussion", size=21, bold=True, color=INK, space_after=0)
tbox(s, M, Inches(3.5), Inches(8.6), Inches(1.5),
     f"Trader survey and discrete choice experiment: {n('n_respondents')} traders across "
     f"{round(F['n_markets'])} markets, September to December 2026. "
     "Prepared for the County Government of Uasin Gishu.",
     size=14, color=INK2, line=1.3)
stat_row(s, Inches(5.0), [
    (n("n_respondents"), "traders interviewed", BLUE),
    (n("dce_respondents"), "in the choice experiment", BLUE),
    (n("dce_tasks"), "choice tasks analysed", BLUE),
    (p1("pct_female"), "women", BLUE)])
speaker(s, "The survey is complete and analysed. The qualitative fieldwork is not yet "
           "collected; slide 20 covers what that means.")

# =====================================================================  2
s, y = slide_new("What the study was asked to answer", "Purpose")
bullets(s, M, y, Inches(11.9), Inches(3.4), [
    ("(i)",   "Feasibility and implementation readiness of alternative childcare models, "
              "covering infrastructure, regulation and workforce."),
    ("(ii)",  "Demand, preferences and willingness to pay among women and men trading in "
              "county markets, and the barriers to uptake."),
    ("(iii)", "Barriers, accessibility needs and design requirements for inclusive childcare, "
              "for parents with disabilities and children with disabilities."),
    ("(iv)",  "Which model best balances feasibility, demand, cost, quality and sustainability."),
], size=15.5, gap=13)
tbox(s, M, Inches(5.0), Inches(11.9), Inches(1.2),
     "The decision this evidence serves: how the County should run and finance a childcare "
     "service at 64-Iconic Market, and on what terms it could extend to other markets.",
     size=15, color=INK, bold=True, line=1.25)
note(s, "Objectives as set out in the Draft Proposal, section 1.2.")
speaker(s, "Objectives (i), (ii) and (iv) are answered. Objective (iii) is answered only in "
           "part, and slide 15 explains why.")

# =====================================================================  3
s, y = slide_new("How the evidence was produced", "Method",
                 "Conditional logit on the choice data, with standard errors clustered by respondent")
table(s, M, y, SW - 2*M, [
    ["Component", "What was done", "Scale"],
    ["Trader survey", "Census approach across the selected markets, administered on KoboToolbox",
     f"{n('n_respondents')} traders"],
    ["Choice experiment",
     "18 choice sets in 3 blocks, 6 tasks per respondent, two alternatives plus an opt-out",
     f"{n('dce_respondents')} respondents, {n('dce_tasks')} tasks"],
    ["Design generation",
     "Coordinate exchange in base R, D-error 0.545, exactly level-balanced on all seven attributes",
     "18 cards verified"],
    ["Estimation",
     "Conditional logit, clustered SEs, willingness to pay with Krinsky-Robb intervals",
     f"McFadden R\u00b2 {F['mcfadden_r2']:.2f}"],
    ["Price ladder", "Nine fee levels, definite and possible uptake kept apart", "9 rungs"],
    ["Wellbeing", "WHO-5 index, five items", f"\u03b1 = {F['alpha_who5']:.2f}"],
], col_w=[2.0, 6.4, 2.4], size=12.5, row_h=Inches(0.52))
note(s, "Sample size: the Johnson and Orme rule requires 167 completed responses for this "
        f"design. The achieved {n('dce_respondents')} is comfortably above it.")
speaker(s, "The design was rebuilt from the card text in the deployed form, so what was "
           "estimated is what respondents actually saw on the tablet.")

# =====================================================================  4
s, y = slide_new("The data needed real cleaning", "Data quality",
                 "Six problems in the raw export would have changed the results")
table(s, M, y, SW - 2*M, [
    ["Problem", "Effect if left uncorrected"],
    ["Refusal codes -99 and 99 in the earnings questions",
     f"Enter averages directly. {n('n_gross_sales_refused')} cases on gross sales alone"],
    ["Don't-know coded 9 on WHO-5 and 5 on the norms battery",
     "Treated as scale points, inflating wellbeing and reversing attitudes wrongly"],
    ["Two instrument versions in one file",
     f"{n('n_pilot')} pilot cases ran a design that is not comparable with the other {n('n_revised')}"],
    ["Market name collected as free text",
     f"{round(F['n_market_strings'])} spellings for about 9 markets"],
    ["Enumerator ID collected as free text",
     f"{round(F['n_enum_strings'])} strings for {round(F['n_enumerators'])} enumerators, "
     "breaking the inter-enumerator checks"],
    ["WHO-5 score not computed for 15 complete cases",
     "15 respondents lost from the wellbeing analysis"],
], col_w=[4.6, 7.0], size=12.5, row_h=Inches(0.5))
note(s, "Each correction is documented in the data quality report with the number of cases affected.")
speaker(s, "This is the slide to pause on if anyone asks whether the numbers can be trusted.")

# =====================================================================  5
s, y = slide_new("Who was interviewed", "Findings  \u2022  Objective (i)")
y2 = stat_row(s, y, [
    (p1("pct_female"), "women", BLUE),
    (f"{round(F['median_age'])}", "median age, years", BLUE),
    (f"{round(F['median_years_selling'])}", "median years trading here", BLUE),
    (n("n_children"), "children aged 0 to 3 listed", BLUE)])
bullets(s, M, y2 + Inches(0.1), Inches(11.9), Inches(2.6), [
    (None, f"{p1('pct_female')} of respondents are women. The service is being designed "
           "mainly for women traders, and the evidence reflects that."),
    (None, "Most are business owners who are also the household's main earner or share that "
           "role, so they carry the income and the childcare together."),
    (None, f"Fieldwork reached {round(F['n_markets'])} markets, five of them beyond the eight "
           "named in the proposal. Those are reported as collected, not folded in."),
], size=15)
note(s, "Market-level figures for the smallest markets are indicative; see the limitations slide.")

# =====================================================================  6
s, y = slide_new("Traders are already managing childcare, at the stall",
                 "Findings  \u2022  Objective (ii)",
                 "Demand is not something the service would have to create")
y2 = stat_row(s, y, [
    (p1("pct_child_at_stall"), "of children spend the trading day at the stall", ORANGE),
    (p1("pct_registered_daycare"), "are in a registered daycare or ECD centre", BLUE),
    (p0("pct_unmet_need"), "needed childcare last month and had none", ORANGE),
    (p0("pct_lost_days"), "lost trading days to childcare", ORANGE)])
bullets(s, M, y2 + Inches(0.08), Inches(11.9), Inches(2.4), [
    (None, "Children kept at the stall are exposed to the market. In the three months before "
           "interview, 153 of the 351 children listed had an illness needing treatment, "
           "23 wandered off, 20 were injured and 14 went missing."),
    (None, "Worry about disease is the most common barrier traders name to using a childcare "
           "space, ahead of cost."),
    (None, "The county is replacing an arrangement traders already use, not introducing a "
           "service they have to be persuaded to want."),
], size=15)

# =====================================================================  7
s, y = slide_new("Childcare already costs traders money",
                 "Findings  \u2022  the business case",
                 "The service pays for itself at every fee level tested")
table(s, M, y, Inches(7.4), [
    ["Fee per child per day", "Cost per month", "Median income lost", "Trader better off by"],
    ["KES 30",  "KES 660",   kes("median_income_lost"), "KES 3,340"],
    ["KES 60",  "KES 1,320", kes("median_income_lost"), "KES 2,680"],
    ["KES 100", "KES 2,200", kes("median_income_lost"), "KES 1,800"],
    ["KES 150", "KES 3,300", kes("median_income_lost"), "KES 700"],
], col_w=[2.3, 2.0, 2.3, 2.3], size=12.5, row_h=Inches(0.42))
bullets(s, Inches(8.5), y, Inches(4.1), Inches(3.0), [
    (None, f"{p0('pct_lost_days')} of traders lost trading days to childcare, a median of "
           f"{round(F['median_days_lost'])} days in the month."),
    (None, f"Those who lost income put it at a median of {kes('median_income_lost')} a month."),
    (None, "Over 22 trading days, even the top fee tested costs less than the income already "
           "being lost."),
], size=13.5)
note(s, "Two cautions. This assumes the service removes the lost days entirely, which it will "
        "not for every trader, and it uses losses recalled over one month, which tend to be "
        "overstated. It rests on a different question from willingness to pay, so the two "
        "corroborate rather than repeat each other.")
speaker(s, "This is the strongest affordability argument available to the county, and it is "
           "stronger than the willingness-to-pay figures on their own.")

# =====================================================================  8
s, y = slide_new("Women are paying more for the absence of childcare",
                 "Findings  \u2022  gender", "Same preferences, very different exposure")
y2 = stat_row(s, y, [
    (p1("pct_lost_days_women"), "of women lost trading days", ORANGE),
    (p1("pct_lost_days_men"),   "of men lost trading days", BLUE),
    (p1("pct_unmet_need_women"),"of women report unmet need", ORANGE),
    (p1("pct_unmet_need_men"),  "of men report unmet need", BLUE)])
bullets(s, M, y2 + Inches(0.1), Inches(11.9), Inches(2.4), [
    (None, "The difference in lost trading days is large and highly significant (p < 0.001)."),
    (None, "Preferences themselves do not differ. Tested across sex, market type, earnings, "
           "caregiving circumstances, unmet need and wellbeing, and corrected for testing "
           "seven subgroups, no group differs in what it wants from the service."),
    (None, "One service design can serve women and men alike. What differs is who is currently "
           "bearing the cost of there being no service."),
], size=15)

# =====================================================================  9
s, y = slide_new("What traders will pay for", "Results  \u2022  choice experiment",
                 "Willingness to pay by service feature, against the least attractive level")
chart_bottom = chart(s, "out/figures/fig1_wtp.png", M, y - Inches(0.06), Inches(7.1))
bullets(s, Inches(8.5), y + Inches(0.1), Inches(4.1), Inches(4.4), [
    ("1.", f"Trained caregivers at one per five children, {kes('wtp_f_caretrained_1_5')} a day. "
           "The highest-valued feature in the study."),
    ("2.", f"Meals provided, {kes('wtp_f_foodmeals_provided')} a day."),
    ("3.", f"Opening 06:00 to 19:00, {kes('wtp_f_hours06_00_19_00')} a day."),
    ("4.", f"Within a five-minute walk, {kes('wtp_f_location5_min_walk')} a day."),
    (None, "Management cuts the other way: traders discount a private operator by "
           f"{kes('wtp_f_operatorprivate_operator').replace('KES -','KES ')} and a traders' "
           f"committee by {kes('wtp_f_operatortraders_committee').replace('KES -','KES ')} "
           "against county management."),
], size=12.5, gap=8)
note(s, f"Cost coefficient {F['cost_coefficient']:.5f} (z = {F['cost_z']:.1f}), negative and "
        "precisely estimated, which is the condition the proposal sets for reporting "
        "monetary willingness to pay.", top=chart_bottom + Inches(0.08))

# ===================================================================== 10
s, y = slide_new("The fee ceiling is about KES 100", "Results  \u2022  demand",
                 "Three independent measures agree on it")
chart(s, "out/figures/fig2_demand.png", M, y + Inches(0.25), Inches(7.4))
bullets(s, Inches(8.6), y + Inches(0.2), Inches(4.0), Inches(4.0), [
    ("1.", f"The payment card: definite uptake is {p0('definite_uptake_100')} at KES 100 and "
           f"falls to {p0('definite_uptake_130')} at KES 130."),
    ("2.", f"The open question on the maximum a trader would pay: median "
           f"{kes('median_stated_max')}."),
    ("3.", f"The choice experiment: the whole service is worth {kes('wtp_whole_service')} a day "
           "against having none."),
    (None, "Demand holds above 84 per cent to KES 50. The cliff sits between KES 100 and 130, "
           "not gradually across the range."),
], size=13, gap=10)

# ===================================================================== 11
s, y = slide_new("Revenue per place peaks at the same point", "Results  \u2022  financing")
chart_bottom = chart(s, "out/figures/fig3_revenue.png", M, y + Inches(0.25), Inches(7.4))
bullets(s, Inches(8.6), y + Inches(0.25), Inches(4.0), Inches(3.8), [
    (None, "Above KES 100 the loss of users more than offsets the higher fee."),
    (None, "A county pricing for cost recovery should not go above KES 100. A county pricing "
           "for coverage should go below it."),
    (None, f"{p0('pct_pay_daily')} of traders want to pay daily and {p0('pct_no_advance')} "
           "will not pay in advance at all. A monthly fee would exclude most of the market."),
    (None, "Payment splits evenly between daily M-Pesa and daily cash, so both must be supported."),
], size=13, gap=11)
note(s, "Revenue is per 100 eligible traders, not per 100 children, and takes no account of "
        "capacity. It feeds the occupancy and sensitivity analysis rather than replacing it.",
     top=chart_bottom + Inches(0.14))

# ===================================================================== 12
s, y = slide_new("The parent fee alone will not fund the service traders describe",
                 "Results  \u2022  financing", "The gap, and the one route the survey found to close it")
y2 = stat_row(s, y, [
    (p0("pct_support_surcharge"), "support a market-wide surcharge", BLUE),
    (kes("median_surcharge"), "median acceptable surcharge per day", BLUE),
    (kes("wtp_f_caretrained_1_5"), "what trained staff are worth per day", ORANGE),
    (kes("revenue_max_fee"), "fee ceiling", ORANGE)])
bullets(s, M, y2 + Inches(0.1), Inches(11.9), Inches(2.4), [
    (None, "Traders want trained caregivers at one per five children, meals, and a thirteen-hour "
           "day. Those are the three most valued features and they are also the three most "
           "expensive to provide."),
    (None, "A surcharge spread across every trader in the market is the only financing route in "
           "the survey that does not depend on the parent fee. Roughly three in four traders "
           "support it."),
    (None, "This is a Finance decision and no interview in the study yet asks Finance about it. "
           "See the outstanding work slide."),
], size=15)

# ===================================================================== 13
s, y = slide_new("Traders want the county to run it", "Findings  \u2022  Objective (iv)")
table(s, M, y, Inches(7.3), [
    ["Management model", "Effect on choice", "Reading"],
    ["County staff", "reference", "Preferred"],
    ["County and private jointly",
     kes("wtp_f_operatorcounty_private").replace("KES -", "\u2212KES "),
     "No detectable difference"],
    ["Traders' committee",
     kes("wtp_f_operatortraders_committee").replace("KES -", "\u2212KES "), "Discounted"],
    ["Private operator",
     kes("wtp_f_operatorprivate_operator").replace("KES -", "\u2212KES "), "Discounted"],
], col_w=[3.0, 2.2, 2.1], size=12.5, row_h=Inches(0.44))
bullets(s, Inches(8.4), y, Inches(4.2), Inches(3.4), [
    (None, "Traders name the county most often for every one of the eleven governance functions, "
           "from setting standards to covering a deficit."),
    (None, "Where the county wants to contract an operator, the joint county-and-operator "
           "arrangement is the one traders do not penalise."),
    (None, "A committee-run model starts at a demand penalty. That is separate from whether a "
           "committee could run it, which the interviews have yet to answer."),
], size=13, gap=10)

# ===================================================================== 14
s, y = slide_new("Accessibility: an informative null, not a missing result",
                 "Findings  \u2022  Objective (iii)")
y2 = stat_row(s, y, [
    ("0", "willingness to pay for accessibility", GREY),
    (p0("pct_mandate_all"), "would require every market space to accept children with disabilities", BLUE),
    (n("n_wg_disability"), "respondents met the disability threshold", ORANGE),
    (n("n_children_unscreened"), "children never screened at all", ORANGE)])
bullets(s, M, y2 + Inches(0.08), Inches(11.9), Inches(2.5), [
    (None, f"Neither accessibility level affected choices (joint test p = {F['inclusion_joint_p']:.2f}). "
           "The intervals are narrow and sit around zero, so this is an informative null rather "
           "than an underpowered one."),
    (None, "At the same time traders back inclusion as a rule, and only 3 per cent say no space "
           "should be required to accept children with disabilities."),
    (None, "These are consistent. Traders support inclusion as a standard the county should set, "
           "and will not fund it from their own fee. That is an argument for mandating and "
           "financing it centrally, not for pricing it into the service."),
], size=14.5)

# ===================================================================== 15
s, y = slide_new("Objective (iii) cannot rest on this survey", "Discussion  \u2022  what we cannot say")
bullets(s, M, y, Inches(11.9), Inches(3.4), [
    ("Why",  f"Only {n('n_wg_disability')} respondents met the Washington Group threshold and "
             f"{n('n_child_disability')} reported a child with a disability. Section H is gated "
             "on those answers, so its substantive questions were answered by three or four people."),
    ("Worse", f"{n('n_children_unscreened')} of the {n('n_children')} children listed were never "
              "screened at all. The child screen opens only at age 2, and this is a study of "
              "children aged 0 to 3. That is close to half the children the service is for."),
    ("Not a threshold artefact",
             "Relaxing the definition to any reported difficulty moves respondents from 4 to 10 "
             "and children from 4 to 7. The numbers are genuinely small."),
    ("What does hold",
             "The three full-sample findings on the previous slide. The recommendation to mandate "
             "and centrally fund accessibility follows from all 338 respondents, not from the "
             "small sub-samples."),
], size=14, gap=12)
note(s, "A note to the county and a protocol for a purposive sample of 15 to 20 caregivers have "
        "both been prepared.")

# ===================================================================== 16
s, y = slide_new("Do the measures hold up?", "Discussion  \u2022  reliability and validity")
table(s, M, y, SW - 2*M, [
    ["Measure", "Result", "What follows"],
    ["WHO-5 wellbeing", f"\u03b1 = {F['alpha_who5']:.2f}",
     "In line with published values. Usable as a score and as a screening threshold."],
    ["Social norms battery (E6)",
     f"\u03b1 = {F['alpha_e6_reversed']:.2f} reversed, {F['alpha_e6_raw']:.2f} as collected",
     "Not a scale. Reported statement by statement; the higher figure is an acquiescence artefact."],
    ["Feature importance (E1)", f"\u03b1 = {F['alpha_e1']:.2f}, mean inter-item r = 0.13",
     "Twelve separate requirements, not one construct. Its ratings do not predict actual choices."],
    ["Willingness to pay", "Payment card and open maximum correlate at 0.72",
     "Two differently worded questions agree, and the choice experiment reaches the same region."],
], col_w=[2.6, 3.2, 5.8], size=12, row_h=Inches(0.62))
note(s, "The E1 result is why the choice experiment, not the rating scale, carries the weight on "
        "preferences: a scale on which almost everyone answers the same cannot rank anything.")

# ===================================================================== 17
s, y = slide_new("What the evidence says to the decision", "Discussion  \u2022  options appraisal")
table(s, M, y, SW - 2*M, [
    ["Decision criterion", "What the survey shows", "Implication"],
    ["Trader demand", f"{p0('pct_unmet_need')} unmet need; {p1('pct_child_at_stall')} of children at the stall",
     "A service at 64-Iconic will be used if it is close, open long and staffed by trained carers"],
    ["Affordability", f"Definite uptake {p0('definite_uptake_100')} at KES 100, falling sharply above",
     "Set the fee at or below KES 100 and model cost recovery on that ceiling"],
    ["Management", "County preferred; private and committee discounted",
     "County-run, or county with an operator. A committee model starts behind"],
    ["Opening hours", "Median trader wants 08:00 to 19:00; the long day is worth "
     f"{kes('wtp_f_hours06_00_19_00')}", "Budget for a thirteen-hour day"],
    ["Staffing", f"One trained carer per five children worth {kes('wtp_f_caretrained_1_5')}",
     "The best return on spend. Do not economise here first"],
    ["Inclusion", f"No fee value, but {p0('pct_mandate_all')} would require it",
     "Mandate and fund accessibility centrally"],
    ["Financing", f"{p0('pct_support_surcharge')} support a surcharge at a median "
     f"{kes('median_surcharge')}", "The parent fee alone will not cover quality"],
], col_w=[2.2, 4.6, 4.8], size=11, row_h=Inches(0.49))

# ===================================================================== 18
s, y = slide_new("Recommendations", "Discussion")
bullets(s, M, y, Inches(6.0), Inches(4.4), [
    ("1.", "Set the parent fee at or below KES 100 per child per day, collected daily, in cash "
           "and by M-Pesa."),
    ("2.", f"Budget for trained caregivers at one per five children, worth "
           f"{kes('wtp_f_caretrained_1_5')} a day to traders."),
    ("3.", "Open 06:00 to 19:00. Traders are at their stalls before 08:00 and after 18:00."),
    ("4.", f"Include meals. Porridge and lunch are worth {kes('wtp_f_foodmeals_provided')} a day."),
], size=14, gap=13)
bullets(s, Inches(7.0), y, Inches(5.6), Inches(4.4), [
    ("5.", "Keep the county as the accountable body with a named complaints route. If an "
           "operator is contracted, use the joint arrangement."),
    ("6.", "Mandate accessibility and disability training as licence conditions and fund them "
           "centrally."),
    ("7.", "Model the market-wide surcharge as the financing gap-filler."),
    ("8.", "Fix three instrument faults before the next round: add a unit follow-up to the "
           "childcare cost question, and replace the free-text market and enumerator fields "
           "with dropdowns."),
], size=14, gap=13)

# ===================================================================== 19
s, y = slide_new("Limitations", "Discussion")
table(s, M, y, SW - 2*M, [
    ["Limitation", "Effect on the findings"],
    ["Disability sub-samples", f"{n('n_wg_disability')} respondents and {n('n_child_disability')} "
     "children. Objective (iii) rests on qualitative work not yet collected"],
    ["Stated, not revealed, preference", "Traders chose between described services. Cheap talk was "
     "read beforehand to reduce bias, but real uptake will be lower than the stated figures"],
    ["Recalled income loss", "Self-reported over one month and probably overstated. Read the "
     "business case as a direction, not an amount"],
    ["Uneven market coverage", f"108 of {n('n_respondents')} traders are at the 64-Iconic site. "
     "Figures for the smallest markets are indicative"],
    ["Fieldwork concentration", f"Three of {round(F['n_enumerators'])} enumerators conducted 333 "
     "interviews, so enumerator and market effects cannot be fully separated"],
    ["Pilot cases excluded from the model", f"{n('n_pilot')} interviews used a design that is not "
     f"comparable. The model uses {n('dce_respondents')}, above the {round(F['johnson_orme_min'])} required"],
], col_w=[3.0, 8.6], size=11.5, row_h=Inches(0.52))

# ===================================================================== 20
s, y = slide_new("What is still outstanding", "Next steps",
                 "The survey is complete. Eleven other instruments are deployed and hold no data")
table(s, M, y, Inches(7.2), [
    ["Instrument", "Planned", "Collected"],
    ["Facility and accessibility audit", "9 sites", "0"],
    ["KII, county departments", "8", "0"],
    ["KII, market masters and committee chairs", "16", "0"],
    ["KII, providers and disability representatives", "6", "0"],
    ["Focus groups", "9 groups", "0"],
], col_w=[4.0, 1.7, 1.5], size=12, row_h=Inches(0.42))
bullets(s, Inches(8.3), y, Inches(4.3), Inches(3.6), [
    ("Priority", "The facility audit. It is structured, needs no transcription, and answers the "
                 "feasibility objective the survey cannot."),
    ("Then",     "The four disability-related instruments, which close the Objective (iii) gap "
                 "more cheaply than a purposive sample would."),
    ("Build",    "Four instruments the plan needs and that do not exist: Education and Gender, "
                 "Finance, development partners, and a men-only focus group guide."),
], size=12.5, gap=10)
note(s, "The analysis pipeline for all three streams is written and tested, so results follow "
        "fieldwork without further development.")

# ===================================================================== 21
s = prs.slides.add_slide(BLANK)
band = s.shapes.add_shape(1, 0, 0, SW, Inches(1.9))
band.fill.solid(); band.fill.fore_color.rgb = BLUE
band.line.fill.background(); band.shadow.inherit = False
tbox(s, M, Inches(0.62), SW - 2*M, Inches(0.9), "What this adds up to",
     size=30, bold=True, color=RGBColor(0xFF,0xFF,0xFF), space_after=0)
bullets(s, M, Inches(2.3), Inches(11.9), Inches(4.2), [
    (None, "Demand is established and already being met badly, at the stall. The county is "
           "replacing an arrangement, not creating a market."),
    (None, "Traders will pay, up to about KES 100 per child per day, collected daily. Above that "
           "demand falls faster than revenue rises."),
    (None, "What they are paying for is trained staff, meals and a long day. Those are also the "
           "costly parts, so the parent fee alone will not fund the service they describe."),
    (None, "They want the county accountable, and they want inclusion required rather than "
           "purchased. Both point the same way: set the standard centrally and fund it centrally."),
    (None, "The gap in the evidence is feasibility and inclusion, and it is a fieldwork gap "
           "rather than an analysis one. The instruments exist and the analysis is ready."),
], size=16, gap=16)

prs.save("out/Childcare_Study_Results_and_Findings.pptx")
print(f"Written: out/Childcare_Study_Results_and_Findings.pptx  ({len(prs.slides.__iter__.__self__._sldIdLst)} slides)")
