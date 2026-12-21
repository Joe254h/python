# Analysis Roadmap
## Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets

**Dataset:** KoboToolbox form `aDPJwsYjaan6V7Q2m9mUwS`, 338 submissions pulled 19 December 2026.
**Reference:** Draft Proposal, Section 3.7 (Methods of Data Analysis).

---

## Phase 0 — Access and provenance *(complete)*

- Live pull from the Kobo API: 338 submissions, 250 populated fields, 383 form items.
- Form definition and all 59 choice lists retrieved, giving a full codebook.
- The 18-card design reconstructed from the form's own card text rather than from the
  design file, so what is analysed is what was shown on the tablet. It verifies as
  perfectly level-balanced on all seven attributes.
- Raw data placed under `fullstudy/data/raw/` and excluded from version control: it
  carries respondent names, phone numbers and stall GPS.

## Phase 1 — Cleaning and quality assurance

Five issues are already confirmed in the data and drive this phase.

1. **Two form versions in one file.** 23 cases collected 9–14 September on the pilot
   instrument; 315 collected 5 October – 1 December on the revised instrument. Eight
   Section E variables were renamed between them, and WHO-5, the third DCE block and the
   display-order randomiser exist only in the later version. The two are analysed
   separately where they are not comparable, and pooled only where the item is identical.
2. **Market name is free text.** 84 distinct spellings for roughly nine markets, including
   "Near 64 Iconic Market", "64 ICONIC Market ( champions retail market)" and
   "Champions retail market" for what is one site. Mapped to canonical markets against the
   eight named in the proposal plus the 64-Iconic site.
3. **Unequal DCE block allocation.** 129 / 112 / 97 against an expected 113 each. Tested
   rather than assumed, and carried into the design-efficiency check.
4. **WHO-5 scores incomplete.** The items are present for 315 cases but the computed score
   for only 300. Recomputed from the items with the standard scoring rule.
5. **Disability sub-samples are very small.** Four respondents reporting their own
   disability, three reporting a child with a disability. Objective (iii) cannot rest on
   the survey alone and the report says so.

Also checked: range and logic validation on age, household composition, earnings, trading
days and times; internal consistency between gated questions and their filters; duplicate
and near-duplicate detection; interview duration and enumerator-level patterns;
straight-lining; and completeness by section.

## Phase 2 — Descriptive analysis *(Objectives i, ii, iv)*

Frequencies, percentages, means and medians for trader and household characteristics,
trading patterns, earnings, current childcare arrangements, unmet need, barriers, awareness
of provision, and the features traders rate as important. Disaggregated by market and by sex
where cell sizes permit, as the proposal requires.

## Phase 3 — Discrete choice experiment *(Objective ii)*

Conditional logit on the 315 revised-form respondents, with standard errors clustered by
respondent. Specification follows the proposal: all seven attributes dummy-coded against
stated reference levels, plus an alternative-specific constant for the opt-out.

The pilot's failure was that cheaper options sat on the left in 9 of 12 cards, leaving price
and position 75% collinear. The revised form randomises which alternative is read first
while holding the A/B labels fixed, so position is now estimable separately from price.
The model therefore includes a display-order term, and the option-label and display-order
effects the proposal asks about are tested directly.

## Phase 4 — Willingness to pay and the price ladder *(Objective ii)*

WTP derived from the ratio of each attribute coefficient to the cost coefficient, with
confidence intervals, and reported only if the cost coefficient is negative and reliably
estimated — the condition the proposal sets. The nine-rung payment card is analysed
separately, separating definite from possible uptake and flagging non-monotonic responses.
Stated maximum WTP and the market-fee surcharge question are reported alongside.

## Phase 5 — Preference heterogeneity *(Objectives ii, iii)*

Prespecified: sex, market type (urban / peri-urban / rural) and caregiving circumstances,
including care for a child with a disability. Exploratory, where cells allow: trading
activity and income group. Tested as interactions and as subgroup models.

## Phase 6 — Reliability, validity and inclusion *(Objective iii)*

Cronbach's alpha and item-total statistics for the E1 importance battery, the E6 norms
battery (correctly reverse-coded) and WHO-5. Washington Group short-set disability
classification from C13. Section H accessibility findings reported with their sample sizes
stated plainly rather than as percentages of three.

## Phase 7 — Costing and options appraisal inputs *(Objective iv)*

Affordability distribution against the KES 30–150 fee range, demand at each fee level, and
revenue projections by occupancy — the trader-side inputs the costing framework in Tables
3.1–3.3 needs for the options appraisal.

## Phase 8 — Outputs

- `fullstudy/R/` — cleaning and analysis scripts, runnable in RStudio.
- A de-identified analysis dataset and codebook.
- A data quality report.
- A findings report structured on the proposal: numbered sections, numbered tables,
  organised by objective.
- Prose passed through the humanizer so it reads as written, not generated.

---

## What this can and cannot answer

Objectives (i), (ii) and (iv) are well served: 315 respondents on the final instrument
exceeds the 167 the Johnson and Orme rule requires for the DCE, and the census design gives
good market coverage.

Objective (iii) is the weak point, and not because of the analysis. Only four respondents
reported a disability of their own and three a child with a disability. Those numbers support
description, not inference, and the objective will have to lean on the FGDs with caregivers
with disabilities and the KIIs with disability representatives. Worth raising with the
county before the findings are presented.
