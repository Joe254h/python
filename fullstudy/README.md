# Full study analysis

Analysis of the trader survey and discrete choice experiment for *Developing
Gender-Responsive Childcare Services in Uasin Gishu County Markets*.

## Running it

Open `fullstudy/` as the working directory in RStudio and run the scripts in
order. Each writes its own report to `out/` and can be run on its own once
`01_clean.R` has produced the cleaned data.

```r
source("R/01_clean.R")        # cleaning, harmonisation, de-identification, QA
source("R/02_dce.R")          # design reconstruction and conditional logit
source("R/03_descriptives.R") # descriptive analysis by objective
source("R/04_wtp_ladder.R")   # payment card, demand and revenue schedule
source("R/05_reliability.R")  # Cronbach's alpha, construct validity
source("R/06_report.R")       # findings report as a Word document
source("R/07_inclusion_note.R") # note to the county on Objective (iii)
```

`R/00_labels.R` is sourced by the others and reads the deployed form's own
choice lists, so output carries the labels traders were read rather than codes.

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
| `out/Childcare_Study_Findings_Report.docx` | Findings report |
| `out/Note_on_Objective_iii_Inclusion.docx` | Note to the county on the inclusion objective |
