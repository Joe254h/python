# ===========================================================================
# 10_qual_readiness.R
#
# Readiness and coverage audit of the qualitative and facility instruments.
#
# The trader survey has closed with 338 submissions. Every other instrument in
# the study is deployed and empty. This script checks the instrument set against
# the qualitative sampling plan in Draft Proposal s3.3.2, records what is
# collected and what is not, and reports the gaps.
#
# Input   data/qual_forms/*.json   form definitions pulled from KoboToolbox
# Output  out/10_qual_readiness.txt
#         out/tables/t15_qual_coverage.csv
# ===========================================================================

suppressPackageStartupMessages(library(jsonlite))
dir.create("out/tables", recursive = TRUE, showWarnings = FALSE)

RP <- file("out/10_qual_readiness.txt", open = "wt")
say  <- function(...) { l <- paste0(...); cat(l, "\n", sep = ""); cat(l, "\n", sep = "", file = RP) }
rule <- function(t) { say(""); say(strrep("=", 78)); say(t); say(strrep("=", 78)) }
sub_ <- function(t) { say(""); say(t); say(strrep("-", nchar(t))) }
L1 <- function(x) if (is.list(x)) (if (length(x)) as.character(x[[1]]) else "") else as.character(x)

say("QUALITATIVE AND FACILITY INSTRUMENTS: READINESS AND COVERAGE")
say("Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets")
say("Generated: ", format(Sys.time(), "%d %B %Y, %H:%M"))

# Submission counts read from KoboToolbox on 22 December 2026. All instruments
# other than the trader questionnaire returned a count of zero from the data
# endpoint, not only from the asset metadata.
SUBS <- c(
  `Trader Questionnaire`                  = 338,
  `KII Department of Trade`               = 0,
  `KII Department of Health`              = 0,
  `KII Market Master`                     = 0,
  `KII Market Committee Chair`            = 0,
  `KII Representative of Persons with Disabilities` = 0,
  `KII Manager, County Children's Rescue Centre`    = 0,
  `FGD Women Traders`                     = 0,
  `FGD Women and Men Traders`             = 0,
  `FGD Parents with Disabilities`         = 0,
  `FGD Parents of Children with Disabilities` = 0,
  `Market Space and Accessibility Audit`  = 0)

# ===========================================================================
rule("1.  WHAT DATA EXISTS")
# ===========================================================================
say(sprintf("  %-50s %10s", "Instrument", "Submissions"))
say("  ", strrep("-", 62))
for (n in names(SUBS)) say(sprintf("  %-50s %10d", n, SUBS[[n]]))
say("")
say("  Eleven instruments are deployed and hold no data, and four more have been")
say("  built and not yet deployed. The trader questionnaire")
say("  is the only instrument with submissions. Counts were taken from each form's")
say("  data endpoint rather than from asset metadata, because a cached metadata")
say("  count can lag behind.")
say("")
say("  Nothing in this report analyses interview or facility data, because none")
say("  exists. What follows checks whether the instruments will answer the")
say("  objectives when they are fielded.")

# ===========================================================================
rule("2.  INSTRUMENT INVENTORY")
# ===========================================================================
fs <- sort(sub("\\.json$", "", list.files("data/qual_forms", pattern = "\\.json$")))
inv <- do.call(rbind, lapply(fs, function(f) {
  cc <- fromJSON(file.path("data/qual_forms", paste0(f, ".json")), simplifyVector = FALSE)
  nq <- 0; img <- 0; secs <- character(0); obj <- character(0); probes <- 0
  for (it in cc$survey) {
    ty <- it$type; lab <- L1(it$label)
    if (identical(ty, "begin_group")) {
      secs <- c(secs, lab)
      obj <- c(obj, regmatches(lab, gregexpr("O[0-9]", lab))[[1]])
    }
    if (ty %in% c("text", "integer", "decimal", "select_one", "select_multiple", "date", "time")) nq <- nq + 1
    if (identical(ty, "image")) img <- img + 1
    if (!is.null(it$hint) && nzchar(L1(it$hint))) probes <- probes + 1
  }
  data.frame(instrument = f, questions = nq, photos = img, sections = length(secs),
             probes = probes, objectives = paste(sort(unique(obj)), collapse = " "),
             stringsAsFactors = FALSE)
}))
say(sprintf("  %-28s %5s %7s %9s %7s  %s", "Instrument", "Qs", "photos", "sections", "probes", "objectives tagged"))
say("  ", strrep("-", 88))
for (i in seq_len(nrow(inv)))
  say(sprintf("  %-28s %5d %7d %9d %7d  %s", inv$instrument[i], inv$questions[i],
              inv$photos[i], inv$sections[i], inv$probes[i], inv$objectives[i]))
say("")
say(sprintf("  %d instruments, %d questions in total.", nrow(inv), sum(inv$questions)))
say("  The instruments are substantial and carry interviewer probes in the hint")
say("  field, which is the right place for them: a probe in the hint is visible to")
say("  the interviewer and is not read out.")

# ===========================================================================
rule("3.  COVERAGE AGAINST THE SAMPLING PLAN")
# ===========================================================================
say("Draft Proposal s3.3.2 names the informant groups. Each is set against the")
say("instruments that exist.")
cov <- data.frame(
  `Planned informant group` = c(
    "Department of Trade, Industrialization, Tourism, Co-operatives and Enterprise Development (CECM and one director)",
    "Department of Education, Technical Training, Gender, Social Protection and Culture (CECM and one director)",
    "Department of Finance and Economic Planning (CECM and one director)",
    "Department of Health Services (CECM and one director)",
    "Market masters, 8 markets",
    "Market traders' committee chairpersons, 8 markets",
    "Childcare providers",
    "Representatives of persons with disabilities, one woman and one man",
    "Development partners and NGOs",
    "FGD, women traders",
    "FGD, men traders",
    "FGD, women and men together",
    "FGD, caregivers with disabilities",
    "FGD, caregivers of children with disabilities",
    "Facility assessment, 8 markets plus the 64-Iconic site"),
  Planned = c("2", "2", "2", "2", "8", "8", "4", "2", "1",
              "3 groups", "3 groups", "1 group", "1 group", "1 group", "9 sites"),
  Instrument = c(
    "KII Department of Trade", "KII Education, Gender and Social Protection",
    "KII Finance and Economic Planning", "KII Department of Health",
    "KII Market Master", "KII Market Committee Chair",
    "KII Manager, County Children's Rescue Centre",
    "KII Representative of Persons with Disabilities", "KII Development Partner or NGO",
    "FGD Women Traders", "FGD Men Traders", "FGD Women and Men Traders",
    "FGD Parents with Disabilities", "FGD Parents of Children with Disabilities",
    "Market Space and Accessibility Audit"),
  Status = c("Deployed, no data", "Built, not deployed", "Built, not deployed",
             "Deployed, no data", "Deployed, no data", "Deployed, no data",
             "Partial, one provider type only", "Deployed, no data",
             "Built, not deployed", "Deployed, no data", "Built, not deployed",
             "Deployed, no data", "Deployed, no data", "Deployed, no data",
             "Deployed, no data"),
  check.names = FALSE, stringsAsFactors = FALSE)
for (i in seq_len(nrow(cov)))
  say(sprintf("  %-62s  %-9s  %s", substr(cov$`Planned informant group`[i], 1, 62),
              cov$Planned[i], cov$Status[i]))
write.csv(cov, "out/tables/t15_qual_coverage.csv", row.names = FALSE)

sub_("3.1  Gaps in the instrument set, and how they were closed")
say("  Four groups in the sampling plan had no instrument. All four were built in")
say("  December 2026 and are in out/instruments/, ready to upload to KoboToolbox.")
say("  Each follows the structure of the deployed guides, so answers pool where the")
say("  items are comparable, and each carries probes written against what the trader")
say("  survey found rather than restating it.")
say("")
gaps <- data.frame(
  Gap = c("Department of Education, Technical Training, Gender, Social Protection and Culture",
          "Department of Finance and Economic Planning",
          "Development partners and NGOs",
          "FGD with men traders"),
  `Why it matters` = c(
    paste0("This department holds ECDE. The Department of Trade instrument itself asks ",
           "which department holds the mandate for market-based childcare and lists ",
           "Education (ECDE) first among the options, so the study already treats it as ",
           "the likely answer. Caregiver qualification standards and any posting of county ",
           "ECDE staff sit here, and the choice experiment found caregiver training and ",
           "ratio to be the most valued feature of all, worth KES 48 per child per day."),
    paste0("The survey evidence points at a financing gap that the parent fee cannot close: ",
           "revenue per place is maximised at KES 100 per day, and 73 per cent of traders ",
           "support a market-wide surcharge at a median of KES 50. Both are Finance ",
           "decisions and no instrument asks Finance about either."),
    paste0("Named in the plan to identify technical and financial support, models and ",
           "co-financing. With the parent fee unable to fund the service traders describe, ",
           "this is the group that might close the gap."),
    paste0("The sampling plan calls for three men-only groups and none had a guide. 48 of ",
           "the 338 survey respondents are men, and the survey found a sharp gender difference ",
           "in exposure: 73 per cent of women lost trading days to childcare against 33 per ",
           "cent of men. The women-and-men guide exists and is not a substitute, because a ",
           "mixed group is where the norms are performed rather than described.")),
  check.names = FALSE, stringsAsFactors = FALSE)
built <- c("kii_dept_education.xlsx", "kii_dept_finance.xlsx",
           "kii_development_partner.xlsx", "fgd_men_traders.xlsx")
for (i in seq_len(nrow(gaps))) {
  say(sprintf("  %s", gaps$Gap[i]))
  say(sprintf("    %s", gaps$`Why it matters`[i]))
  say(sprintf("    Built: out/instruments/%s", built[i]))
  say("")
}

sub_("3.2  Childcare providers")
say("  The plan plans four provider interviews to cover delivery models, staffing")
say("  and caregiver competencies, costs, child safety, nutrition and quality")
say("  standards. One provider instrument exists, for the manager of the county")
say("  children's rescue centre. A rescue centre is a residential child protection")
say("  facility rather than a day crèche, so it answers the safeguarding and")
say("  standards questions well and the operating-model and fee questions less well.")
say("  Three further provider interviews are planned and the same guide will serve")
say("  them, though the operating-cost questions should be checked against a day")
say("  provider before it is used for one.")

# ===========================================================================
rule("4.  OBJECTIVE COVERAGE ACROSS THE INSTRUMENT SET")
# ===========================================================================
say("Section headings in the FGD guides and two of the KII guides carry objective")
say("tags. The facility audit and four KII guides carry none, so coverage there is")
say("read from the section headings instead.")
say("")
obj_map <- data.frame(
  Objective = c("(i) Feasibility and implementation readiness",
                "(ii) Demand, preferences and willingness to pay",
                "(iii) Inclusion and accessibility",
                "(iv) Trade-offs, cost and sustainability"),
  `Instruments that address it` = c(
    "Facility audit (all sections), KII Trade (legal and regulatory, existing structure, budget and staffing), KII Health (standards, licensing, inspection), KII Market Master, KII Committee Chair, FGD women and men, KII rescue centre, KII disability representative",
    "FGD women traders, FGD women and men, FGD caregivers with disabilities, FGD caregivers of children with disabilities, KII Committee Chair (demand and preferences), KII Trade (demand and equity). The trader survey already answers this objective and the groups are there to explain it.",
    "Facility audit (accessibility section), KII disability representative, FGD caregivers with disabilities, FGD caregivers of children with disabilities, KII Trade (disability-inclusion policy), KII rescue centre",
    "KII Trade (costs, financing and sustainability), KII Health, KII Market Master, KII Committee Chair (governance), all four FGDs (who should run it), KII rescue centre"),
  check.names = FALSE, stringsAsFactors = FALSE)
for (i in seq_len(nrow(obj_map))) {
  say(sprintf("  %s", obj_map$Objective[i]))
  say(sprintf("    %s", obj_map$`Instruments that address it`[i]))
  say("")
}
say("  Objective (iii) is the one the survey cannot answer, and the instrument set")
say("  does cover it: the facility audit measures physical accessibility directly,")
say("  and three guides ask caregivers and a disability representative what is")
say("  needed. Fielding those four is what closes the gap identified in the note on")
say("  Objective (iii), and it closes it more cheaply than the purposive-sample")
say("  addendum does.")

# ===========================================================================
rule("5.  THE FACILITY AUDIT")
# ===========================================================================
fa <- fromJSON("data/qual_forms/Facility_Audit.json", simplifyVector = FALSE)
secs <- character(0)
for (it in fa$survey) if (identical(it$type, "begin_group")) secs <- c(secs, L1(it$label))
say("Sections:")
for (s in secs) say("  - ", s)
say("")
say("This is the instrument that answers Objective (i) on physical readiness, and")
say("it is the one the findings report currently has to leave open. The report says")
say("a service at 64-Iconic will be used if it is close, open long and staffed by")
say("trained carers. Whether the structure can be made to meet minimum standards,")
say("and at what cost, is a facility-audit question and nothing in the survey")
say("substitutes for it.")
say("")
say("Nine sites are planned. The audit is structured rather than open-ended, so it")
say("produces a readiness score per site that can go straight into the options")
say("appraisal. 11_qual_analysis.R scores it once the data exists.")

# ===========================================================================
rule("6.  WHAT TO DO")
# ===========================================================================
todo <- c(
  paste0("Field the facility audit at all nine sites first. It is structured, it needs ",
         "no transcription, and it answers the feasibility objective the survey cannot. ",
         "It is also the shortest route to a defensible cost estimate for the retrofit."),
  paste0("Field the four disability-related instruments next: the facility audit's ",
         "accessibility section, the disability representative interview, and the two ",
         "caregiver focus groups. Together these close the Objective (iii) gap, and they ",
         "are cheaper than the purposive-sample addendum. Run the addendum only if these ",
         "four leave the design requirements unclear."),
  paste0("Deploy the four instruments in out/instruments/ as separate Kobo assets: ",
         "Education and Gender, Finance, development partners, and the men-only focus ",
         "group guide. They are built and validated; what remains is uploading them and ",
         "scheduling the sessions. The Finance interview is the one to schedule first, ",
         "because the fee ceiling and the surcharge are both Finance decisions and no ",
         "other interview asks about either."),
  paste0("Check the provider guide against a day-crèche operator before using it for the ",
         "three provider interviews beyond the rescue centre."),
  paste0("Decide how transcripts will be handled. The guides record open answers in Kobo ",
         "and audio separately, so the analysis depends on transcripts that Kobo will not ",
         "hold. Agree the file naming, storage and consent position before fieldwork, not ",
         "after."),
  paste0("Keep the recording file name field populated. Every guide has it, and it is the ",
         "only link between a Kobo session record and its transcript."))
for (i in seq_along(todo)) say(paste0("  ", i, ". ", todo[i]))

close(RP)
cat("\nWritten: out/10_qual_readiness.txt\n")
