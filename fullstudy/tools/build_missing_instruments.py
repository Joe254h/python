#!/usr/bin/env python3
"""
The four instruments the sampling plan needs and that do not exist.

  KII  Department of Education, Technical Training, Gender, Social Protection
       and Culture
  KII  Department of Finance and Economic Planning
  KII  Development partner or NGO
  FGD  Men traders

Each follows the structure of the deployed guides: session details, a note
explaining that hints are probes, consent with a stop rule, audio file
reference, substantive sections tagged to objectives, and a close that records
which sections were not covered. Questions are written against what the trader
survey found, so the interviews test those findings rather than restating them.

Run from fullstudy/:  python3 tools/build_missing_instruments.py
Output: out/instruments/*.xlsx, ready to upload to KoboToolbox.
"""
import csv, os
from openpyxl import Workbook
from openpyxl.styles import Font, Alignment, PatternFill

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
os.makedirs("out/instruments", exist_ok=True)

F = {r["key"]: float(r["value"]) for r in csv.DictReader(open("out/figures.csv"))}
def p0(k): return f"{F[k]:.0f}%"
def kes(k): return f"KES {abs(round(F[k])):,}"

COLS = ["type", "name", "label", "hint", "required", "relevant", "appearance",
        "calculation", "repeat_count", "constraint", "constraint_message"]

# Shared choice lists, matching the deployed guides so answers pool.
SHARED = {
    "yes_no":        [("1", "Yes"), ("2", "No")],
    "yes_no_unsure": [("1", "Yes"), ("2", "No"), ("3", "Not sure")],
    "sex":           [("1", "Female"), ("2", "Male"), ("3", "Other / prefers not to say")],
    "model":         [("1", "County-run"), ("2", "Privately operated"),
                      ("3", "Public-private partnership (PPP)"),
                      ("4", "Trader-committee model"),
                      ("98", "No preference / could not choose")],
    "market":        [("1", "64 Iconic"), ("2", "Bahati"), ("3", "Kahoya"), ("4", "Kapseret"),
                      ("5", "Kesses"), ("6", "Marura"), ("7", "West"),
                      ("8", "Municipal (Town Main)"), ("9", "Langas"), ("10", "Champions Retail"),
                      ("11", "Cheptiret"), ("12", "Annex / Rehema"), ("13", "Kapsoya"),
                      ("99", "Other (specify)")],
}

class Form:
    def __init__(self, title, idstr, version="2026122201"):
        self.title, self.idstr, self.version = title, idstr, version
        self.rows, self.lists, self.sections = [], {}, []
    def row(self, **kw): self.rows.append({c: kw.get(c, "") for c in COLS})
    def lst(self, name, pairs): self.lists[name] = pairs
    def group(self, name, label):
        self.row(type="begin_group", name=name, label=label)
        if not name.startswith("grp_"): self.sections.append(label)
    def endgroup(self): self.row(type="end_group")
    def note(self, name, label, hint=""): self.row(type="note", name=name, label=label, hint=hint)
    def q(self, name, label, hint="", ty="text", lst=None, rel="", req=""):
        t = f"{ty} {lst}" if lst else ty
        self.row(type=t, name=name, label=label, hint=hint, relevant=rel, required=req)

    def scaffold_open(self, header, purpose, who, is_fgd=False):
        self.row(type="start", name="start_time"); self.row(type="end", name="end_time")
        self.row(type="today", name="survey_date"); self.row(type="deviceid", name="device_id")
        self.group("grp_intro", "FGD: session details" if is_fgd else "KII: session details")
        self.note("intro_note", f"**{header}**",
                  "Project: Designing Gender-Responsive Childcare Services in Uasin Gishu County Markets.")
        self.note("probe_note",
                  "Text in the grey hint under a question is a probe: do not read it out. "
                  "Follow the conversation and use the probe only if the answer stops short.")
        self.note("purpose_note", purpose)
        role = "Facilitator" if is_fgd else "Interviewer"
        self.q(f"{role.lower()}_id", f"{role} ID", "Your study code, not your name.", req="TRUE")
        self.q("notetaker_id", "Note-taker ID", "Study code. Leave blank if there is no separate note-taker.")
        self.q("session_date", "Date of the session", ty="date", req="TRUE")
        self.q("time_start", "Time the session started", ty="time", req="TRUE")
        self.q("venue", "Place of the session", "Example: county office, market office, meeting room.", req="TRUE")
        if not is_fgd:
            self.q("resp_designation", "Respondent: position / title",
                   "Example: Chief Officer, Director of ECDE.", req="TRUE")
            self.q("resp_department", "Department / directorate / organisation", req="TRUE")
            self.q("resp_sex", "Respondent: sex", ty="select_one", lst="sex", req="TRUE")
            self.note("no_name_note", f"Do not record the respondent's name in this form. {who}")
        self.endgroup()

    def roster(self, guide_is_for="men traders", expect_sex="2"):
        self.group("grp_participants", "Participant list")
        self.q("n_participants", "How many participants are in the group?",
               "Count everyone taking part. Not the facilitator or note-taker.",
               ty="integer", req="TRUE")
        self.note("roster_note",
                  "Fill one page for each participant. Use the code (P1, P2 ...) in your notes "
                  "instead of a name.")
        self.row(type="begin_repeat", name="roster", label="Participant",
                 repeat_count="${n_participants}")
        self.row(type="calculate", name="p_code", calculation="concat('P', position(..))")
        self.note("p_code_note", "Participant **${p_code}**")
        self.q("p_sex", "Sex", ty="select_one", lst="sex", req="TRUE")
        self.q("p_age", "Age in years", ty="integer")
        self.q("p_goods", "What do you sell?")
        self.q("p_children", "How many children under 3 do you care for?", ty="integer")
        self.row(type="calculate", name="p_is_woman", calculation="if(${p_sex} = '1', 1, 0)")
        self.row(type="calculate", name="p_is_man",   calculation="if(${p_sex} = '2', 1, 0)")
        self.row(type="end_repeat")
        self.row(type="calculate", name="n_women", calculation="sum(${p_is_woman})")
        self.row(type="calculate", name="n_men",   calculation="sum(${p_is_man})")
        self.endgroup()
        self.group("grp_summary", "Group summary")
        self.note("summary_note",
                  "Group: **${n_participants}** participants - **${n_women}** women, "
                  "**${n_men}** men.")
        self.note("mix_warning",
                  f"This guide is written for a group of {guide_is_for}, but the list includes "
                  "participants who are not. Check the roster before continuing, and note it at "
                  "the close if the group is mixed.",
                  )
        self.rows[-1]["relevant"] = "${n_women} > 0" if expect_sex == "2" else "${n_men} > 0"
        self.endgroup()

    def scaffold_consent(self, is_fgd=False):
        self.group("grp_consent", "Consent and recording")
        who = "all participants" if is_fgd else "the respondent"
        self.q("consent", f"Has informed consent been obtained from {who}, using the separate "
                          "consent form?", ty="select_one", lst="yes_no", req="TRUE")
        self.note("consent_stop", "**STOP.** Do not continue without consent. Save and close this form.")
        self.rows[-1]["relevant"] = "${consent} = '2'"
        self.q("audio_recorded", "Is the session being audio-recorded (on a separate recorder)?",
               ty="select_one", lst="yes_no", rel="${consent} = '1'")
        self.q("audio_file_id", "Recording file name or number",
               "So the notes can be matched to the recording later.",
               rel="${audio_recorded} = '1'")
        self.endgroup()

    def scaffold_close(self, is_fgd=False):
        self.group("grp_close", "Close")
        self.q("close_notes",
               "Closing: is there anything about this that I have not asked and you think is "
               "important?")
        self.q("time_end", "Time the session ended", ty="time")
        self.q("all_covered", "Were all sections covered?", ty="select_one", lst="yes_no")
        self.q("not_covered", "Which sections were not fully covered?",
               ty="select_multiple", lst="section_list", rel="${all_covered} = '2'")
        self.q("not_covered_why", "Why were they not covered?", rel="${all_covered} = '2'")
        self.q("obs", ("Facilitator" if is_fgd else "Interviewer") + " observations (optional)",
               "Mood, interruptions, anything that affects how the notes should be read.")
        self.endgroup()
        self.lst("section_list", [(str(i + 1), s) for i, s in enumerate(self.sections)])

    def save(self):
        wb = Workbook(); sv = wb.active; sv.title = "survey"; sv.append(COLS)
        for r in self.rows: sv.append([r[c] for c in COLS])
        ch = wb.create_sheet("choices"); ch.append(["list_name", "name", "label"])
        used = set()
        for r in self.rows:
            t = r["type"]
            if t.startswith(("select_one ", "select_multiple ")): used.add(t.split(" ", 1)[1])
        for ln in sorted(used):
            pairs = self.lists.get(ln) or SHARED.get(ln)
            if not pairs: raise SystemExit(f"{self.idstr}: choice list {ln} is not defined")
            for code, lab in pairs: ch.append([ln, code, lab])
        st = wb.create_sheet("settings")
        st.append(["form_title", "form_id", "version", "default_language", "style"])
        st.append([self.title, self.idstr, self.version, "English (en)", "pages"])
        for sh in (sv, ch, st):
            for c in sh[1]:
                c.font = Font(bold=True); c.fill = PatternFill("solid", fgColor="DDDDDD")
            sh.freeze_panes = "A2"
            for row in sh.iter_rows(min_row=2):
                for c in row: c.alignment = Alignment(vertical="top", wrap_text=True)
        for col, w in zip("ABCDEFGHIJK", [22, 24, 74, 48, 10, 32, 14, 30, 18, 22, 24]):
            sv.column_dimensions[col].width = w
        for col, w in zip("ABC", [20, 8, 58]): ch.column_dimensions[col].width = w
        path = f"out/instruments/{self.idstr}.xlsx"
        wb.save(path)
        nq = sum(1 for r in self.rows if r["type"].split(" ")[0] in
                 ("text", "integer", "decimal", "select_one", "select_multiple", "date", "time"))
        print(f"  {os.path.basename(path):42s} {len(self.rows):3d} rows, {nq:3d} questions, "
              f"{len(self.sections)} sections")
        return path

# ===========================================================================
# 1.  KII - Department of Education, Technical Training, Gender, Social
#     Protection and Culture
# ===========================================================================
f = Form("KII - Department of Education, Gender and Social Protection", "kii_dept_education")
f.scaffold_open(
    "KII - Department of Education, Technical Training, Gender, Social Protection and Culture",
    "Purpose: this department holds ECDE, gender and social protection. The trader survey found "
    f"caregiver training and ratio to be the single most valued feature of a childcare service, "
    f"worth {kes('wtp_f_caretrained_1_5')} per child per day, so caregiver standards and staffing "
    "sit at the centre of whether the service can be delivered.",
    "Record the post, not the person.")
f.scaffold_consent()

f.group("sec_mandate", "A. Respondent and mandate")
f.q("q1_role", "1. What is your role, and how long have you held it?")
f.q("q2_mandate", "2. Where does the mandate for childcare serving children aged 0 to 3 sit "
    "between this department and Health, Trade and Finance?",
    "Probe for the division between ECDE for ages 4 to 5 and care for ages 0 to 3, which is "
    "the age group this study covers.")
f.q("q3_coordination", "3. How do the departments coordinate on something that crosses all of "
    "them, and what has that looked like in practice?")
f.endgroup()

f.group("sec_ecde", "B. ECDE standards and the caregiver workforce (O1)")
f.q("q4_standards", "4. What qualification, registration and ratio standards apply to someone "
    "caring for children aged 0 to 3 in a county facility?",
    "Probe: is there a standard distinct from ECDE teaching, and who certifies it?")
f.q("q5_ratio_feasible", "5. Traders value one trained caregiver per five children above every "
    "other feature of the service. Is that ratio achievable, and what would it cost in staff?",
    "Probe for what ratio the department would regard as the minimum, and what it would regard "
    "as affordable.")
f.q("q6_training_route", "6. What training route exists for market childcare caregivers, and "
    "how long does it take?")
f.q("q7_posting", "7. Could existing county ECDE staff be posted to a market facility? Under "
    "what terms, and would the department support it?")
f.q("q8_supervision", "8. Who would supervise and appraise caregivers in a market facility, "
    "and how often would it be inspected?")
f.endgroup()

f.group("sec_gender", "C. Gender and social protection (O2, O3)")
f.q("q9_gender_mandate", "9. What does the department's gender and social protection mandate "
    "say about women's economic participation, and does market childcare sit inside it?")
f.q("q10_targeting", "10. The survey found that "
    f"{p0('pct_lost_days_women')} of women traders lost trading days to childcare against "
    f"{p0('pct_lost_days_men')} of men. Does the department have an instrument that could "
    "target support at that?",
    "Probe for cash transfer, fee waiver, bursary or any existing scheme that could be used.")
f.q("q11_vulnerable", "11. How would a childcare service identify and support traders who "
    "cannot pay anything at all?")
f.q("q12_disability_mandate", "12. What is this department's role in disability inclusion for "
    "early years services, and how does it work with NCPWD?")
f.endgroup()

f.group("sec_safeguard", "D. Safeguarding and child protection (O1, O3)")
f.q("q13_safeguarding", "13. What safeguarding requirements would apply to a market childcare "
    "facility, and who enforces them?",
    "Probe: staff vetting, reporting procedure, designated safeguarding lead.")
f.q("q14_referral", "14. Where would a safeguarding concern raised at a market facility go, and "
    "what happens then?")
f.q("q15_records", "15. What records about children would the department require to be kept, "
    "and under what data protection rules?")
f.endgroup()

f.group("sec_model", "E. Modality and sustainability (O4)")
f.q("q16_model", "16. Of the four models, county-run, privately operated, a public-private "
    "partnership and a trader-committee model, which does the department consider workable for "
    "a market facility, and why?",
    "Traders discount a private operator and a traders' committee against county management. "
    "Probe on whether the department's view aligns and why.")
f.q("q16a_model_choice", "16a. Record the model the department favours",
    ty="select_one", lst="model")
f.q("q17_capacity", "17. What would this department need to contribute if that model were "
    "chosen, in staff, standards or budget?")
f.q("q18_risk", "18. What is the most likely way a market childcare service fails, in your "
    "experience of county services?")
f.endgroup()

f.group("sec_evidence", "F. Decision and evidence (O4)")
f.q("q19_evidence", "19. What evidence would this department need before supporting a "
    "particular model?")
f.q("q20_outcomes", "20. What outcomes for children would the department want measured, "
    "separately from outcomes for traders?")
f.endgroup()
f.scaffold_close()
f.save()

# ===========================================================================
# 2.  KII - Department of Finance and Economic Planning
# ===========================================================================
f = Form("KII - Department of Finance and Economic Planning", "kii_dept_finance")
f.scaffold_open(
    "KII - Department of Finance and Economic Planning",
    "Purpose: the survey shows that the parent fee alone will not fund the service traders "
    f"describe. Revenue per place is highest at {kes('revenue_max_fee')} per child per day, and "
    f"{p0('pct_support_surcharge')} of traders support a market-wide surcharge at a median of "
    f"{kes('median_surcharge')} per day. Both the fee ceiling and the surcharge are Finance "
    "decisions, and no other interview in this study asks about them.",
    "Record the post, not the person.")
f.scaffold_consent()

f.group("sec_mandate", "A. Respondent and mandate")
f.q("q1_role", "1. What is your role, and how long have you held it?")
f.q("q2_process", "2. Walk me through how a new recurrent service gets into the county budget, "
    "from proposal to approved line.",
    "Probe for the timetable: when does a submission have to be made for the next financial year?")
f.endgroup()

f.group("sec_budget", "B. Budget position (O1, O4)")
f.q("q3_spent", "3. What has the county spent on the market childcare spaces so far, and under "
    "which vote?")
f.q("q4_recurrent", "4. Is there a recurrent budget line for market childcare, or only "
    "development and capital funding?",
    "This is the single most important question in this interview. Probe until the answer is "
    "specific.")
f.q("q4a_recurrent_exists", "4a. Record whether a recurrent line exists",
    ty="select_one", lst="yes_no_unsure")
f.q("q5_create_line", "5. If there is no recurrent line, what would it take to create one, and "
    "on what timetable?", rel="${q4a_recurrent_exists} != '1'")
f.q("q6_ceiling", "6. What annual recurrent figure would be realistic for a single market "
    "facility, and what would be out of the question?")
f.endgroup()

f.group("sec_fee", "C. The fee and the gap (O2, O4)")
f.q("q7_affordable", "7. What fee per child per day does the department consider affordable for "
    "traders?",
    f"The survey puts the ceiling at about {kes('revenue_max_fee')}: definite uptake is "
    f"{p0('definite_uptake_100')} there and falls to {p0('definite_uptake_130')} at KES 130. "
    "Ask for the department's own figure before offering this.")
f.q("q8_gap", "8. Traders most value trained caregivers at one per five children, meals and a "
    "thirteen-hour day. Those are the expensive parts. If the fee cannot cover them, where does "
    "the difference come from?")
f.q("q9_collection", "9. Traders want to pay daily, in cash or by M-Pesa, and most will not pay "
    "in advance. What does daily collection mean for county revenue systems and reconciliation?",
    f"{p0('pct_pay_daily')} want to pay daily; {p0('pct_no_advance')} will not pay in advance "
    "at all.")
f.q("q10_retention", "10. Would fee revenue collected at a market facility be retained by that "
    "facility, or go to the county revenue account first?")
f.endgroup()

f.group("sec_surcharge", "D. A market-wide surcharge (O4)")
f.q("q11_surcharge_legal", "11. Could a surcharge be added to the existing market fee that all "
    "traders pay, and what would it take legally and administratively?",
    f"{p0('pct_support_surcharge')} of traders support this, at a median acceptable surcharge of "
    f"{kes('median_surcharge')} per day. Probe on the Finance Act, public participation and the "
    "fee schedule.")
f.q("q11a_surcharge_feasible", "11a. Record whether Finance regards a surcharge as feasible",
    ty="select_one", lst="yes_no_unsure")
f.q("q12_surcharge_risk", "12. What is the risk in raising the market fee, and how has the "
    "county handled fee increases before?")
f.q("q13_other_sources", "13. What other financing could support this: conditional grants, "
    "development partners, CSR, a public-private arrangement?")
f.endgroup()

f.group("sec_model", "E. Model and value for money (O4)")
f.q("q14_model", "14. From a financing standpoint, which of the four models is most and least "
    "attractive to the county?",
    "Probe on who carries the deficit under each, which is the question traders cannot answer.")
f.q("q14a_model_choice", "14a. Record the model Finance favours", ty="select_one", lst="model")
f.q("q15_vfm", "15. How would the county judge value for money on a service like this?")
f.q("q16_procurement", "16. If an operator were contracted, what procurement route would apply "
    "and how long would it take?")
f.endgroup()

f.group("sec_evidence", "F. Decision and evidence (O4)")
f.q("q17_evidence", "17. What evidence would Finance need to commit a recurrent line?")
f.q("q18_sustain", "18. What would make this service survive a change of administration?")
f.endgroup()
f.scaffold_close()
f.save()

# ===========================================================================
# 3.  KII - Development partner or NGO
# ===========================================================================
f = Form("KII - Development Partner or NGO", "kii_development_partner")
f.scaffold_open(
    "KII - Development Partner or NGO",
    "Purpose: the sampling plan names this interview to identify technical and financial "
    "support, relevant models and best practice, and opportunities for collaboration. The "
    "survey shows a financing gap the parent fee cannot close, so this is the interview that "
    "tests whether anyone else could close it.",
    "Record the organisation and the post, not the person.")
f.scaffold_consent()

f.group("sec_org", "A. Organisation and mandate")
f.q("q1_role", "1. What is your role, and what does your organisation do in this county?")
f.q("q2_childcare_work", "2. What work has your organisation done on childcare, early years or "
    "women's economic participation, here or elsewhere in Kenya?")
f.q("q3_geography", "3. Which markets or sub-counties do you currently work in?")
f.endgroup()

f.group("sec_models", "B. Models and experience (O1, O4)")
f.q("q4_models_seen", "4. What childcare models have you seen work in market or informal "
    "settings, and what made them work?")
f.q("q5_failures", "5. What have you seen fail, and why?",
    "Probe for the failure mode rather than the project name.")
f.q("q6_ratios_costs", "6. What does a childcare place actually cost to run in a setting like "
    "this, in your experience?",
    f"Traders value one trained caregiver per five children at {kes('wtp_f_caretrained_1_5')} "
    "per child per day. Probe on whether that ratio is affordable anywhere.")
f.q("q7_quality", "7. What quality standards would your organisation expect before associating "
    "with a facility?")
f.endgroup()

f.group("sec_support", "C. Technical and financial support (O4)")
f.q("q8_support_type", "8. What support could your organisation realistically offer: funding, "
    "staff training, equipment, technical assistance, monitoring?")
f.q("q9_conditions", "9. What conditions would attach to that support, and what would rule it "
    "out?")
f.q("q10_cofinance", "10. The parent fee will not cover a service at the quality traders "
    "describe. Is co-financing something your organisation could consider, and on what basis?")
f.q("q11_timeline", "11. What is your funding cycle, and when would a proposal need to reach "
    "you?")
f.q("q12_exit", "12. How do you handle exit, so that a service does not collapse when support "
    "ends?")
f.endgroup()

f.group("sec_inclusion", "D. Inclusion (O3)")
f.q("q13_inclusion_experience", "13. What experience does your organisation have of making "
    "early years services accessible to children with disabilities?")
f.q("q14_inclusion_cost", "14. What does inclusion cost in practice, in building adaptation and "
    "in staff?",
    "The survey found traders place no fee value on accessibility while "
    f"{p0('pct_mandate_all')} would require it of every market space. Probe on who pays for it "
    "where your organisation has worked.")
f.q("q15_partners", "15. Which organisations of persons with disabilities should the county be "
    "talking to about this?")
f.endgroup()

f.group("sec_coordination", "E. Coordination and evidence (O4)")
f.q("q16_coordination", "16. Who else is working on this in the county, and is anything being "
    "duplicated?")
f.q("q17_evidence", "17. What evidence would your organisation want before committing?")
f.q("q18_advice", "18. If the county asked you one thing about how to do this, what would you "
    "tell them?")
f.endgroup()
f.scaffold_close()
f.save()

# ===========================================================================
# 4.  FGD - Men traders
# ===========================================================================
f = Form("FGD - Men Traders", "fgd_men_traders")
f.scaffold_open(
    "FGD - Men Traders",
    "Purpose: understand how men traders see childcare, what they would use and pay for, and "
    "how they talk about who does the caring. The survey reached "
    f"{p0('pct_female')} women, and found that {p0('pct_lost_days_women')} of women lost "
    f"trading days to childcare against {p0('pct_lost_days_men')} of men. Most of what the "
    "survey records about men's attitudes was reported by women. This group asks men directly.",
    "", is_fgd=True)
f.q("market", "Market where the participants trade", ty="select_one", lst="market", req="TRUE")
f.q("market_other", "Write the market name", rel="${market} = '99'")
f.roster(guide_is_for="men traders", expect_sex="2")
f.scaffold_consent(is_fgd=True)

f.group("sec_open", "1. Opening (10 min)")
f.q("q1_1", "1.1 Round of introductions: first name, what you sell, how long you have traded "
    "here, and how many children under 3 are in your household.")
f.endgroup()

f.group("sec_day", "2. A trading day and who does the caring (15 min) - O2")
f.q("q2_1", "2.1 Take me through a normal trading day. When do you open, when do you close, and "
    "where are the young children in your household during that time?")
f.q("q2_2", "2.2 Who looks after them, and how was that decided?",
    "Probe gently. Do not lead toward a particular answer about whose job it is.")
f.q("q2_3", "2.3 What happens when that arrangement falls through: the child is sick, the usual "
    "person is unavailable, it is a market day?")
f.q("q2_4", "2.4 Has childcare ever cost you trading time or money? What happened?",
    f"The survey found {p0('pct_lost_days_men')} of men reported losing trading days to "
    "childcare, against a much higher figure for women. Probe on whether the cost falls "
    "somewhere else in the household instead.")
f.endgroup()

f.group("sec_norms", "3. Who is expected to do what (20 min) - O2, O3")
f.q("q3_1", "3.1 In this market, who is expected to deal with a young child during the trading "
    "day, and what would people say if it were the other way round?")
f.q("q3_2", "3.2 Would you drop a child off at a childcare space in the market yourself, or "
    "collect them?",
    "The survey, answered mostly by women, found 85 per cent saying it is acceptable for a "
    "father to drop off and collect. Test that here rather than assuming it.")
f.q("q3_3", "3.3 Some people say a child under three is best cared for by their own mother. "
    "What do you think, and does it change anything about using a daycare?",
    "92 per cent of survey respondents agreed with this statement, while 96 per cent rejected "
    "the idea that using a daycare is neglect. Probe how both can be true.")
f.q("q3_4", "3.4 If your partner, or the mother of your children, wanted to use a market "
    "childcare space, what would you say?",
    "The survey found 96 per cent saying men in this market would support it. Test it.")
f.endgroup()

f.group("sec_service", "4. What a crèche would have to be (25 min) - O2, O3")
f.q("q4_1", "4.1 If the county opened a childcare space in this market, what would it have to "
    "have before you would use it or support your household using it?",
    "Let the group generate the list before probing. Note the order they raise things in.")
f.q("q4_2", "4.2 What would stop you using it?",
    "The survey's top barriers were worry about disease, then cost, then distance and hours.")
f.q("q4_3", "4.3 How much per child per day would be reasonable, and at what point is it too "
    "much?",
    f"The survey puts the ceiling at about {kes('revenue_max_fee')} per child per day. Ask the "
    "group for their own figure first.")
f.q("q4_4", "4.4 Who in the household would decide whether to pay for it, and who would hand "
    "over the money?")
f.q("q4_5", "4.5 Should a childcare space in a county market have to accept children with "
    "disabilities, whoever runs it?",
    f"{p0('pct_mandate_all')} of survey respondents said yes, all of them. Probe on whether "
    "they would pay more for it, which the choice experiment says traders would not.")
f.endgroup()

f.group("sec_run", "5. Who should run it, and paying for it together (15 min) - O1, O4")
f.q("q5_1", "5.1 Who should run a childcare space in this market: the county, a private "
    "operator, the two together, or the traders' committee? Why?",
    "The survey discounts a private operator and a traders' committee against county "
    "management. Probe on trust and on what would go wrong under each.")
f.q("q5_1a", "5.1a Record where the group landed", ty="select_one", lst="model")
f.q("q5_2", "5.2 If the committee ran it, could it? What would it need?")
f.q("q5_3", "5.3 Suppose every trader in this market paid a small extra amount on the market "
    "fee so that childcare was free or very cheap for the parents who use it. What do you think "
    "of that?",
    f"{p0('pct_support_surcharge')} of survey respondents supported this, at a median of "
    f"{kes('median_surcharge')} per day. This group includes men without young children, so "
    "listen for whether support holds when the payer does not benefit directly.")
f.q("q5_4", "5.4 Where would you take a complaint about the childcare space, and would you feel "
    "able to raise one?")
f.endgroup()

f.group("sec_close", "6. Close (10 min)")
f.q("q6_1", "6.1 If the county does one thing about childcare in this market, what should it be?")
f.q("q6_2", "6.2 Is there anything we have not asked that matters here?")
f.endgroup()
f.scaffold_close(is_fgd=True)
f.save()

print("\nAll four written to out/instruments/.")
