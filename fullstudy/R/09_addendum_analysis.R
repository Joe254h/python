# ===========================================================================
# 09_addendum_analysis.R
#
# Analysis of the Section H addendum, following the plan in Table 10 of
# out/Addendum_Section_H_Purposive_Sample.docx.
#
# The addendum is a purposive sample of 15 to 20. Everything here is a count out
# of the achieved sample with the sample size stated alongside. The script will
# not produce a percentage, a significance test or a within-sample subgroup
# comparison, because the design does not support any of them.
#
# Input   data/raw/addendum_raw.json   KoboToolbox export of the addendum form
# Output  out/09_addendum_report.txt
#
# STATUS: written against the deployed addendum form and exercised on a
# synthetic fixture. It has not been run on real addendum data, because
# fieldwork has not taken place. Check the first table it prints against the
# paper forms before relying on the rest.
# ===========================================================================

suppressPackageStartupMessages(library(jsonlite))

ADDENDUM_JSON <- "data/raw/addendum_raw.json"
if (!file.exists(ADDENDUM_JSON)) {
  message("No addendum export at ", ADDENDUM_JSON, ".")
  message("Fieldwork has not taken place, or the export has not been placed there.")
  message("To create it, pull the addendum form the same way as the main form:")
  message("  curl -H \"Authorization: Token $KOBO_TOKEN\" \\")
  message("    \"https://kf.kobotoolbox.org/api/v2/assets/<ADDENDUM_UID>/data/?format=json\" \\")
  message("    -o ", ADDENDUM_JSON)
  quit(save = "no", status = 0)
}

RP <- file("out/09_addendum_report.txt", open = "wt")
say  <- function(...) { l <- paste0(...); cat(l, "\n", sep = ""); cat(l, "\n", sep = "", file = RP) }
rule <- function(t) { say(""); say(strrep("=", 78)); say(t); say(strrep("=", 78)) }
sub_ <- function(t) { say(""); say(t); say(strrep("-", nchar(t))) }
num  <- function(x) suppressWarnings(as.numeric(x))

raw <- fromJSON(ADDENDUM_JSON, simplifyVector = FALSE)

flat <- function(rec) {
  out <- list()
  for (k in names(rec)) {
    v <- rec[[k]]
    if (is.list(v)) next
    out[[sub("^.*/", "", k)]] <- if (length(v) == 0) NA_character_ else as.character(v[[1]])
  }
  out
}
F  <- lapply(raw, flat)
nm <- unique(unlist(lapply(F, names)))
d  <- as.data.frame(do.call(rbind, lapply(F, function(r)
        unlist(lapply(nm, function(n) if (is.null(r[[n]])) NA_character_ else r[[n]])))),
        stringsAsFactors = FALSE)
names(d) <- nm
d[] <- lapply(d, function(x) { x <- trimws(x); x[x == ""] <- NA; x })

# Child blocks are a repeat, so they are extracted separately.
kids <- list()
for (i in seq_along(raw)) {
  rk <- NULL
  for (k in names(raw[[i]])) if (grepl("child_block$", k)) rk <- raw[[i]][[k]]
  if (is.null(rk)) next
  for (ch in rk) {
    row <- list(rid = i)
    for (k in names(ch)) {
      v <- ch[[k]]
      if (is.list(v)) next
      row[[sub("^.*/", "", k)]] <- if (length(v) == 0) NA_character_ else as.character(v[[1]])
    }
    kids[[length(kids) + 1]] <- row
  }
}
kn <- unique(unlist(lapply(kids, names)))
kd <- if (length(kids))
  setNames(as.data.frame(do.call(rbind, lapply(kids, function(r)
    unlist(lapply(kn, function(n) if (is.null(r[[n]])) NA_character_ else r[[n]])))),
    stringsAsFactors = FALSE), kn) else data.frame()

N  <- nrow(d)
NK <- nrow(kd)

say("SECTION H ADDENDUM: ANALYSIS")
say("Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets")
say("Generated: ", format(Sys.time(), "%d %B %Y, %H:%M"))
say("")
say("Purposive sample. Every figure below is a count out of the achieved sample.")
say("No percentages, no tests, no within-sample comparisons.")

# --- answer labels, taken from the addendum form itself ---------------------
LAB <- list(
  disability_provisions = c("1" = "Trained caregiver", "2" = "Fewer children per caregiver",
    "3" = "Ramp / accessible toilet", "4" = "Someone who can give medication or therapy",
    "5" = "Other children who won't bully", "6" = "Close enough that I can come quickly",
    "7" = "Other"),
  child_care_support = c("1" = "Communication", "2" = "Mobility", "3" = "Feeding",
    "4" = "Toileting", "5" = "Medication", "6" = "Behaviour support", "7" = "Sensory needs",
    "8" = "Therapy schedule", "9" = "Emergency response", "10" = "Other"),
  inclusion_barriers = c("1" = "Cost", "2" = "Stigma", "3" = "Negative attitudes",
    "4" = "Documentation requirements", "5" = "Transport", "6" = "Communication barriers",
    "7" = "Refusal to make an accommodation", "8" = "None of these", "9" = "Other"),
  inclusion_arrangement = c("1" = "Same room with ordinary support",
    "2" = "Same room with additional individual support",
    "3" = "Access to a quiet or flexible support space when needed",
    "4" = "Another arrangement", "5" = "Don't know"),
  mandatory_inclusion = c("1" = "Yes, all of them", "2" = "Only County-run ones",
    "3" = "Only where it is practical", "4" = "No", "5" = "Don't know"),
  comm_format = c("1" = "Standard print", "2" = "Large print", "3" = "Sign language",
    "4" = "Audio", "5" = "Pictorial / easy-read", "6" = "Help from a trusted person",
    "7" = "Other"),
  recruit_route = c("1" = "NCPWD county office", "2" = "Disability organisation",
    "3" = "Market committee or market master", "4" = "Referral from another participant",
    "5" = "Re-approached from the main survey"),
  yes_no_dk_ref = c("1" = "Yes", "2" = "No", "3" = "Don't know", "4" = "Refused"),
  ncpwd_reg = c("1" = "Yes, the respondent", "2" = "Yes, the child", "3" = "Both",
    "4" = "Neither", "5" = "Don't know"),
  backup_caregiver = c("1" = "Spouse or partner", "2" = "Another adult in the household",
    "3" = "Another trader", "4" = "A paid helper",
    "5" = "No one, the child would stay with me", "6" = "Other"),
  market_list = setNames(
    c("64-Iconic (Champions Retail)", "Main Municipal", "Kahoya", "Kimumu-Bahati", "West",
      "Marura", "Kapseret", "Kesses", "Cheptiret", "Langas", "Annex/Rehema", "Kapsoya",
      "Kipkaren", "Gikomba", "Other"),
    as.character(1:15))
)

count1 <- function(df, var, list_name, title, base = NULL) {
  if (!var %in% names(df)) { sub_(title); say("  not in the export"); return(invisible()) }
  lv <- LAB[[list_name]]
  x  <- df[[var]][!is.na(df[[var]])]
  sub_(title)
  if (!length(x)) { say("  no answers"); return(invisible()) }
  b <- if (is.null(base)) length(x) else base
  say(sprintf("  (answered by %d of %d)", length(x), b))
  tb <- table(factor(x, levels = names(lv)))
  for (cd in names(lv)) if (tb[[cd]] > 0)
    say(sprintf("  %-50s %2d of %d", lv[[cd]], tb[[cd]], b))
  invisible()
}
countmulti <- function(df, var, list_name, title) {
  if (!var %in% names(df)) { sub_(title); say("  not in the export"); return(invisible()) }
  lv <- LAB[[list_name]]
  x  <- df[[var]][!is.na(df[[var]])]
  sub_(title)
  if (!length(x)) { say("  no answers"); return(invisible()) }
  say(sprintf("  (asked of %d; more than one answer allowed)", length(x)))
  res <- sapply(names(lv), function(cd) sum(grepl(paste0("(^| )", cd, "( |$)"), x)))
  for (cd in names(sort(res, decreasing = TRUE))) if (res[[cd]] > 0)
    say(sprintf("  %-50s %2d of %d", lv[[cd]], res[[cd]], length(x)))
  invisible()
}
open_answers <- function(df, var, title, limit = 30) {
  if (!var %in% names(df)) return(invisible())
  x <- df[[var]][!is.na(df[[var]])]
  sub_(title)
  if (!length(x)) { say("  no answers"); return(invisible()) }
  say(sprintf("  (%d answers; verbatim, for thematic coding)", length(x)))
  for (i in seq_len(min(length(x), limit))) say("  - ", x[i])
  if (length(x) > limit) say("  ... ", length(x) - limit, " more in the export")
  invisible()
}

# ===========================================================================
rule("1.  ACHIEVED SAMPLE")
# ===========================================================================
say("Interviews         ", N)
say("Children described ", NK)
if ("a9_consent" %in% names(d))
  say("Consent given      ", sum(d$a9_consent == "1", na.rm = TRUE), " of ", N)
count1(d, "a4_route", "recruit_route", "1.1  How respondents were reached")
say("")
say("  Recruitment through NCPWD and disability organisations reaches people already")
say("  in contact with services. Committee and referral routes offset that. The")
say("  balance above is what the reporting should describe.")
count1(d, "a3_market", "market_list", "1.2  Markets")
if ("b1_resp_disability" %in% names(d)) {
  sub_("1.3  Who is described")
  say(sprintf("  Respondent reports a disability of their own   %2d of %d",
              sum(d$b1_resp_disability == "1", na.rm = TRUE), N))
}
if (NK && "b3_age_years" %in% names(kd)) {
  u2 <- sum(num(kd$b3_age_years) < 2, na.rm = TRUE)
  say(sprintf("  Children under 2 described                    %2d of %d", u2, NK))
  say("")
  say("  Children under 2 are the group the main survey never screened, because")
  say("  question C12 opens only at age 2. Section F covers them.")
}

# ===========================================================================
rule("2.  DESIGN REQUIREMENTS FOR THE CENTRE")
# ===========================================================================
say("What a childcare space would need before a caregiver would leave their child.")
say("This is the minimum specification the county should build to.")
countmulti(kd, "d3_space_features", "disability_provisions",
           "2.1  Children aged 2 and over (D3)")
countmulti(kd, "f8_space_features", "disability_provisions",
           "2.2  Children under 2 (F8)")
if (NK && all(c("d3_space_features", "f8_space_features") %in% names(kd))) {
  sub_("2.3  Both age groups together")
  both <- c(kd$d3_space_features[!is.na(kd$d3_space_features)],
            kd$f8_space_features[!is.na(kd$f8_space_features)])
  lv <- LAB$disability_provisions
  res <- sapply(names(lv), function(cd) sum(grepl(paste0("(^| )", cd, "( |$)"), both)))
  say(sprintf("  (%d children)", length(both)))
  for (cd in names(sort(res, decreasing = TRUE))) if (res[[cd]] > 0)
    say(sprintf("  %-50s %2d of %d", lv[[cd]], res[[cd]], length(both)))
}
open_answers(kd, "d3_other", "2.4  Other features named (D3 other)")

# ===========================================================================
rule("3.  STAFFING AND TRAINING")
# ===========================================================================
countmulti(kd, "d6_daily_support", "child_care_support",
           "3.1  Support needed during a normal day, age 2 and over (D6)")
countmulti(kd, "f7_daily_support", "child_care_support",
           "3.2  Support needed during a normal day, under 2 (F7)")
open_answers(kd, "d7_training_needed",
             "3.3  Training caregivers would need before a parent would trust them (D7)")
count1(kd, "d8_arrangement", "inclusion_arrangement",
       "3.4  Arrangement that would let the child take part (D8)")
open_answers(kd, "d9_why_best", "3.5  Why that arrangement (D9)")

# ===========================================================================
rule("4.  ACCESS AND THE JOURNEY")
# ===========================================================================
say("A centre a caregiver cannot reach is a centre they cannot use. These are the")
say("answers that decide whether the service is usable at all.")
open_answers(d, "c3_dropoff", "4.1  What would be needed to drop off and collect (C3)")
open_answers(d, "c1_commute", "4.2  What makes the journey to market difficult (C1)")
open_answers(d, "c2_mobility", "4.3  What makes moving around the market difficult (C2)")
countmulti(d, "c6_comm_pref", "comm_format", "4.4  Communication format preferred (C6)")
count1(d, "e8_backup", "backup_caregiver",
       "4.5  Who would manage drop-off if the caregiver could not (E8)")

# ===========================================================================
rule("5.  REFUSAL AND ACCOMMODATION")
# ===========================================================================
count1(d,  "c4_refused",       "yes_no_dk_ref", "5.1  Respondent ever refused a service (C4)")
open_answers(d, "c5_refusal_details", "5.2  What happened (C5)")
count1(kd, "d1_refused_child", "yes_no_dk_ref", "5.3  Child ever refused by a provider (D1)")
open_answers(kd, "d2_refusal_reason", "5.4  Reason given (D2)")
say("")
say("  In the main survey, refusal to make an accommodation was named as the main")
say("  inclusion barrier by 40 per cent of all 338 traders, almost level with cost.")
say("  The accounts above are what that refusal looks like in practice.")

# ===========================================================================
rule("6.  CHILDREN UNDER 2")
# ===========================================================================
say("These items record caregiver-reported concern and service contact. They are")
say("NOT a disability screen and must not be reported as prevalence. The Washington")
say("Group child functioning module is validated from age 2 and has no equivalent")
say("below it.")
count1(kd, "f1_preterm",            "yes_no_dk_ref", "6.1  Born early or spent time in a newborn unit (F1)")
count1(kd, "f2_clinician_concern",  "yes_no_dk_ref", "6.2  A health worker has raised a concern (F2)")
count1(kd, "f3_caregiver_concern",  "yes_no_dk_ref", "6.3  The caregiver has a concern (F3)")
open_answers(kd, "f4_concern_detail", "6.4  What the concern is (F4)")
count1(kd, "f5_regular_appointments","yes_no_dk_ref", "6.5  Attends appointments regularly (F5)")
open_answers(kd, "f6_appointment_pattern", "6.6  Appointment pattern (F6)")
say("")
say("  Appointment patterns decide whether a childcare place can be held open for a")
say("  child who is absent on fixed days, which is an operating-policy question for")
say("  the county rather than a design one.")
open_answers(kd, "f9_unsuitable",
             "6.7  Anything that would make a childcare space unsuitable whatever it provided (F9)")
say("")
say("  Answers at F9 identify children for whom centre-based care is not the answer.")
say("  They should be reported as such rather than folded into the specification.")

# ===========================================================================
rule("7.  COMPARABLE WITH THE MAIN SURVEY")
# ===========================================================================
say("Only these items are worded identically to the main survey and may be set")
say("against it. Nothing else should be compared, because the samples are selected")
say("differently.")
countmulti(d, "e1_barriers",   "inclusion_barriers",  "7.1  Barriers experienced (E1, main survey H14)")
count1(d,    "e2_main_barrier","inclusion_barriers",  "7.2  Main barrier (E2, main survey H14a)")
count1(d,    "e3_mandatory",   "mandatory_inclusion", "7.3  Should inclusion be required (E3, main survey H15)")
say("")
say("  Main survey comparison for 7.3, all 338 traders: 246 said yes for every")
say("  space, 42 for county-run spaces only, 39 only where practical, 9 no, 2 don't")
say("  know.")
open_answers(d, "e4_mandatory_reason", "7.4  Reason for the answer (E4)")
count1(d, "e5_ncpwd", "ncpwd_reg", "7.5  NCPWD registration (E5, main survey H16)")
say("")
say("  Main survey comparison: 8 of 338 traders reported any registration.")
open_answers(d, "e7_register_details", "7.6  What happened when they tried to register (E7)")

# ===========================================================================
rule("8.  SAFEGUARDING AND FIELDWORK")
# ===========================================================================
if ("g4_safeguarding" %in% names(d)) {
  n_ref <- sum(d$g4_safeguarding %in% c("2", "3"), na.rm = TRUE)
  say("Interviews that required a safeguarding referral: ", n_ref, " of ", N)
  if (n_ref > 0) say("  Check each against the referral log before the report is finalised.")
}
if ("g3_fgd_consent" %in% names(d))
  say("Consented to contact about the focus group: ",
      sum(d$g3_fgd_consent == "1", na.rm = TRUE), " of ", N)
if (all(c("start_time", "end_time") %in% names(d))) {
  t0 <- as.POSIXct(sub("([+-]\\d\\d):(\\d\\d)$", "\\1\\2", d$start_time), format = "%Y-%m-%dT%H:%M:%OS%z")
  t1 <- as.POSIXct(sub("([+-]\\d\\d):(\\d\\d)$", "\\1\\2", d$end_time),   format = "%Y-%m-%dT%H:%M:%OS%z")
  dur <- as.numeric(difftime(t1, t0, units = "mins"))
  dur <- dur[!is.na(dur) & dur < 480]
  if (length(dur))
    say(sprintf("Interview duration, plausible records: median %.0f min, range %.0f to %.0f",
                median(dur), min(dur), max(dur)))
}

rule("9.  WHAT TO DO WITH THIS")
say("The counts in sections 2 and 3 are the minimum specification for the centre:")
say("what it must have, and what caregivers must be trained to do. Section 4 says")
say("whether caregivers can reach it. Section 6 says which children the centre")
say("cannot serve as designed, and what the operating policy has to accommodate.")
say("")
say("Code sections 2 to 6 alongside the focus group with caregivers with")
say("disabilities, the focus group with caregivers of children with disabilities,")
say("and the interviews with representatives of persons with disabilities. The")
say("addendum gives the specification; the focus groups give the reasoning behind")
say("it. Neither answers Objective (iii) on its own.")

close(RP)
cat("\nWritten: out/09_addendum_report.txt\n")
