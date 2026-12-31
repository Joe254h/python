# Full study analysis

Analysis of the trader survey and discrete choice experiment for *Developing
Gender-Responsive Childcare Services in Uasin Gishu County Markets*.

## Running it

Place the KoboToolbox export at `data/raw/data_raw.json`, open `fullstudy/` as the
working directory in RStudio, and run:

```r
source("R/99_run_all.R")
```

That runs every script in dependency order, stops at the first failure rather
than leaving a mix of old and new output, records the R and package versions in
`out/environment.txt`, and finishes by checking that every document agrees.
It takes about half a minute.

To run a step on its own, the order is:

```r
source("R/01_clean.R")        # cleaning, de-identification, quality report
source("R/02_dce.R")          # design reconstruction, conditional logit, WTP
source("R/15_coverage.R")     # objective coverage against the proposal
source("R/03_descriptives.R") # descriptive analysis by objective
source("R/04_wtp_ladder.R")   # payment card, demand and revenue schedules
source("R/05_reliability.R")  # Cronbach's alpha, construct validity
source("R/14_figures.R")      # the ten figures
source("R/06_report.R")       # findings report
source("R/13_build_reports.R")# a Word report per analysis
```

`R/00_labels.R` and `R/00_figures.R` are sourced by the others and are not run
directly. `00_figures.R` reads what `01` and `02` produce, so those two come
first; it says so rather than failing on a missing file.

Then, from a shell:

```sh
python3 tools/build_deck.py                  # the county presentation
python3 tools/build_missing_instruments.py   # the four instruments the plan needs
python3 tools/build_instrument_guide.py      # a readable Word version of those four
python3 tools/check_alignment.py             # verify every document agrees
```

## Reproducibility

Given the same `data/raw/data_raw.json`, every number reproduces exactly. The
scripts that use randomness fix their seeds: `set.seed(20261219)` for the
Krinsky-Robb draws in `02_dce.R`, `06_report.R` and `14_figures.R`, and seed
`20260918` for the coordinate exchange that generated the design.
`out/environment.txt`, written by the run-all script, records the R version,
platform, locale and the version of every package used.

No figure in any report or slide is typed in by hand. `R/00_figures.R` computes
all of them once to `out/figures.csv`, and every report, note and the deck read
from that file. `tools/check_alignment.py` verifies across all fifteen
documents and exits non-zero on a contradiction.

## Packages

jsonlite, survival, sandwich, lmtest, psych, MASS, officer, flextable.

On Ubuntu these install from the archive without CRAN:

```sh
sudo apt-get install -y r-cran-jsonlite r-cran-survival r-cran-sandwich \
  r-cran-lmtest r-cran-psych r-cran-mass r-cran-officer r-cran-flextable
```

`mlogit` is not needed. `survival::clogit` fits the conditional logit, and with
one chosen alternative per task its Breslow partial likelihood is identical to
the exact conditional likelihood. `02_dce.R` fits both and reports the
difference, which is of the order 1e-16.

## Getting the data

`data/raw/data_raw.json` is the KoboToolbox API export and is excluded from
version control, because it holds respondent names, telephone numbers and stall
GPS coordinates. To refresh it:

```sh
curl -H "Authorization: Token $KOBO_TOKEN" \
  "https://kf.kobotoolbox.org/api/v2/assets/aDPJwsYjaan6V7Q2m9mUwS/data/?format=json&limit=200" \
  -o data/raw/page1.json
```

The endpoint pages at 200 records; follow the `next` field until it is null and
concatenate the `results` arrays. `data/form_content.json` is the `content`
field of `https://kf.kobotoolbox.org/api/v2/assets/aDPJwsYjaan6V7Q2m9mUwS/`.

The three files written to `data/` by `01_clean.R` are de-identified and safe to
share with the study team.

## What each script found

`01_clean.R` corrects six problems that change the results: refusal codes of -99
and 99 recorded as numbers in the earnings questions, two instrument versions in
one file, market name and enumerator ID collected as free text, WHO-5 scores the
form left uncomputed, and question C9 mixing daily and monthly amounts.

`02_dce.R` rebuilds the 18-card design from the card text held in the form, so
what is estimated is what respondents saw. It verifies as exactly level-balanced
on all seven attributes. The fee coefficient is negative and precisely
estimated, so willingness to pay is reported, with Krinsky and Robb intervals.
Display order, option label and block all test null, which is the check the
pilot failed.

`03_descriptives.R` to `05_reliability.R` cover the descriptive analysis, the
payment card and the measurement properties of the three multi-item batteries.

`06_report.R` writes `out/Childcare_Study_Findings_Report.docx`. Every figure in
it is read from the fitted models and the cleaned data, so the prose cannot
drift from the analysis when the data are refreshed.

`07_inclusion_note.R` writes the note to the county on Objective (iii). The
survey identified 4 respondents meeting the Washington Group threshold and 5
reporting a child with a disability, and 161 of the 351 children listed were
never screened, because question C12 opens only at age 2 while the study covers
ages 0 to 3.

## The addendum

`08_section_h_addendum.R` writes the protocol and instrument for the purposive
sample of 15 to 20 trader caregivers that the note recommends as option 2. It
takes question wording verbatim from the deployed form, including its
punctuation, so answers pool with the main survey where the items are identical.
Section F of the addendum is new and covers children under 2.

`tools/build_addendum_xlsform.py` writes the same instrument as an XLSForm ready
to upload to KoboToolbox: 79 survey rows, 113 choice rows, 21 choice lists, with
the child block as a repeat and Section F gated on age under 2. Enumerator and
market are dropdowns rather than free text, which is what produced 31 spellings
for 8 enumerators and 83 for 9 markets in the main survey. Deploy it as a
separate asset, not a sixth version of the main form.

`R/09_addendum_analysis.R` produces the counts the addendum's analysis plan
specifies. It has been exercised on `tests/SYNTHETIC_addendum_fixture.json` and
not on real data, because fieldwork has not taken place. That fixture is
invented; see `tests/README.md` before using it.

## Keeping the documents aligned

`R/00_figures.R` computes every headline figure once and writes `out/figures.csv`.
Every report, the note, the addendum and the deck read from it, so none of them
recomputes a number and they cannot drift apart.

`tools/check_alignment.py` verifies this. It reads all fourteen documents, Word,
plain text and PowerPoint, finds each claim by its wording and checks the number
against `out/figures.csv`. It exits non-zero on a contradiction, so it can gate a
release. Percentages carry a tolerance of 0.5 because the deck prints them to
zero decimals where the reports print one; counts carry none, because a count
that differs by one is wrong.

Run it after any change to the analysis or the prose.

## The qualitative instruments

As of 22 December 2026 the trader survey is the only instrument with data.
Eleven others are deployed and empty: six key informant guides, four focus group
guides and the facility audit. `10_qual_readiness.R` audits the set against the
sampling plan in proposal section 3.3.2 and reports four groups that have no
instrument at all, including the three men-only focus groups the plan calls for.
`11_qual_analysis.R` is the analysis for all three streams and runs once exports
are placed in `data/raw/qual/`.

The four missing instruments were built in December 2026 and are in
`out/instruments/`, ready to upload to KoboToolbox as separate assets. Each
follows the structure of the deployed guides so answers pool where items are
comparable, and each carries probes written against what the trader survey
found. `out/Four_New_Instruments.docx` is the readable version for briefing.
Schedule Finance first: the fee ceiling and the market-wide surcharge are both
Finance decisions and no other interview asks about either.

## One trap worth knowing

`tab1()` sorts by frequency, so the order it prints is not the order of the
answer codes. On `h17_ncpwd_registration`, "Neither" is code 4 and prints first
because 329 respondents chose it. Logic written against a code read off that
output can invert silently. Use `share_of()`, `count_of()` and `code_of()` from
`R/00_labels.R` instead: they take the answer label and look the code up in the
deployed form.

## Output

| File | Contents |
|---|---|
| `out/01_quality_report.txt` | Data quality assurance, against proposal s3.6 |
| `out/02_dce_report.txt` | Design checks, choice model, robustness |
| `out/03_descriptives.txt` | Descriptive analysis by objective |
| `out/04_wtp_report.txt` | Payment card, demand and revenue schedule |
| `out/05_reliability_report.txt` | Reliability and validity |
| `out/tables/*.csv` | Tables for the report and the options appraisal |
| `out/Childcare_Study_Findings_Report.docx` | Findings report, with three figures |
| `out/Childcare_Study_County_Presentation.pptx` | 27-slide presentation to the County Government |
| `out/reports/*.docx` | A Word report for each analysis |
| `out/figures/*.png` | The ten figures |
| `out/15_coverage_report.txt` | Objective coverage, scored with the reasons |
| `out/environment.txt` | R and package versions for the last full run |
| `out/figures.csv` | Every headline figure, the single source of truth |
| `out/instruments/*.xlsx` | The four new instruments as deployable XLSForms |
| `out/Four_New_Instruments.docx` | Readable version of those four, for briefing |
| `out/Note_on_Objective_iii_Inclusion.docx` | Note to the county on the inclusion objective |
| `out/Addendum_Section_H_Purposive_Sample.docx` | Addendum protocol and instrument |
| `out/Addendum_Section_H_KoboForm.xlsx` | The addendum as a deployable XLSForm |
| `out/09_addendum_report.txt` | Addendum analysis, once fieldwork has happened |
