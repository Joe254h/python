# ===========================================================================
# 08_section_h_addendum.R
#
# Addendum protocol and instrument for a purposive sample of trader caregivers
# of children with disabilities. This is option 2 in the note on Objective (iii):
# Section H administered on its own to people recruited for it, plus the items
# needed to close the under-2 screening gap the note identified.
#
# Question wording is read from the deployed form so it matches the main survey
# verbatim. New items are marked as new.
#
# Output  out/Addendum_Section_H_Purposive_Sample.docx
# ===========================================================================

suppressPackageStartupMessages({ library(officer); library(flextable); library(jsonlite) })
source("R/00_labels.R")
source("R/00_docx.R")
num <- function(x) suppressWarnings(as.numeric(x))

d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
d[] <- lapply(d, function(x) { x[trimws(x) == ""] <- NA; x })
k <- read.csv("data/children_clean.csv", stringsAsFactors = FALSE, colClasses = "character")

n_resp  <- sum(num(d$wg_disability), na.rm = TRUE)
n_child <- sum(num(d$child_disability), na.rm = TRUE)
kc <- c("c12a_seeing", "c12b_hearing", "c12c_walking",
        "c12d_remembering", "c12e_selfcare", "c12f_communicating")
Y <- sapply(kc, function(v) num(k[[v]]))
n_unscreened <- nrow(k) - sum(rowSums(!is.na(Y)) > 0)

# --- question text, verbatim from the deployed form ------------------------
fc <- fromJSON("data/form_content.json", simplifyVector = FALSE)
L1 <- function(x) if (is.list(x)) (if (length(x)) as.character(x[[1]]) else NA) else as.character(x)
QT <- local({
  out <- character(0)
  for (it in fc$survey) if (!is.null(it$name) && !is.null(it$label)) out[it$name] <- L1(it$label)
  out
})
qt <- function(v) {
  t <- QT[[v]]
  if (is.null(t) || is.na(t)) return(paste0("[", v, "]"))
  trimws(t)
}
# Answer options as a single readable line.
opts <- function(v) {
  if (!v %in% names(VAR_LIST)) return("Open response")
  lv <- LISTS[[VAR_LIST[[v]]]]
  paste(clean_label(lv), collapse = "; ")
}
qtype <- function(v) {
  ty <- VAR_TYPE[[v]]
  if (is.null(ty)) return("Open")
  if (grepl("select_multiple", ty)) return("Select all that apply")
  if (grepl("select_one", ty))      return("Select one")
  if (grepl("integer|decimal", ty)) return("Number")
  "Open"
}

tbl <- function(df, caption, widths = NULL) {
  ft <- flextable(df); ft <- set_caption(ft, caption); ft <- theme_booktabs(ft)
  ft <- fontsize(ft, size = 9, part = "all")
  ft <- font(ft, fontname = "Times New Roman", part = "all")
  ft <- bold(ft, part = "header"); ft <- padding(ft, padding = 3, part = "all")
  ft <- valign(ft, valign = "top", part = "all")
  ft <- set_table_properties(ft, layout = "autofit", width = 1)
  if (!is.null(widths)) ft <- width(ft, width = widths)
  ft
}

doc <- read_docx()
P  <- function(t) doc <<- body_add_par(doc, t, style = "Normal")
H1 <- function(t) doc <<- body_add_par(doc, t, style = "heading 1")
H2 <- function(t) doc <<- body_add_par(doc, t, style = "heading 2")

doc <- body_add_par(doc, "Addendum: Section H with a purposive sample of caregivers",
                    style = "heading 1")
doc <- body_add_par(doc,
  "Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets",
  style = "heading 2")
P(paste0("Protocol and instrument. Prepared ", format(Sys.Date(), "%d %B %Y"), "."))
P("")

# ---------------------------------------------------------------------------
H1("1. Purpose")
P(paste0(
  "The trader survey identified ", n_resp, " respondents meeting the Washington Group ",
  "disability threshold and ", n_child, " reporting a child aged 0 to 8 with a disability. ",
  "Section H is gated on those answers, so the questions carrying the substance of Objective ",
  "(iii) were each answered by three or four people. A further ", n_unscreened, " of the ",
  nrow(k), " children listed were never screened, because question C12 opens only at age 2 ",
  "while the study covers ages 0 to 3."))
P(paste0(
  "This addendum administers Section H on its own to a purposive sample recruited for it, ",
  "and adds the items needed for children under 2. It is designed to answer the design and ",
  "accessibility questions in Objective (iii), which the main survey cannot."))
P(paste0(
  "The addendum will not produce statistics and is not intended to. It produces the design ",
  "requirements, and it produces them from the people who hold them. Where numbers appear in ",
  "the output they are counts out of the achieved sample, never percentages."))

# ---------------------------------------------------------------------------
H1("2. Sample and eligibility")
elig <- data.frame(
  Criterion = c("Trading status", "Child", "Disability or developmental concern",
                "Market", "Target number", "Stratification"),
  Requirement = c(
    "Trades in one of the markets covered by the main survey, on any basis: owner, employee or family member assisting.",
    "Has day-to-day care of at least one child aged 0 to 8. The main survey covers 0 to 3; the wider range is used here because caregivers of older children hold the service-refusal and accommodation experience the objective needs.",
    paste0("Either the caregiver or the child has a disability, a diagnosed condition, or a ",
           "developmental concern the caregiver reports. Self-identification is sufficient. ",
           "No NCPWD card, medical letter or assessment is required, and asking for one would ",
           "exclude most eligible people: only ",
           count_of(d, "h17_ncpwd_registration", "^(Yes|Both)"), " of ", nrow(d),
           " traders in the main survey report any NCPWD registration."),
    "Spread across urban, peri-urban and rural markets, including at least two interviews at the 64-Iconic site.",
    "15 to 20 interviews. Stop at 20, or earlier once three consecutive interviews raise no new design requirement.",
    "At least 4 caregivers of a child under 2, since that is the group the main survey never screened. At least 3 caregivers who themselves have a disability."),
  stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(elig, "Table 1. Eligibility and sample", widths = c(1.6, 4.9)))

H2("2.1 Recruitment")
P(paste0(
  "Four routes, used together, because no one of them reaches the whole group."))
rec <- data.frame(
  Route = c("NCPWD county office", "Disability organisations in Eldoret",
            "Market committees and market masters", "Referral from participants",
            "The main survey"),
  `How it works` = c(
    "Request introductions to registered members who trade in the listed markets. Reaches people with formal registration, who are the minority.",
    "Approach organisations of and for persons with disabilities operating in Eldoret for introductions. Reaches people who are connected to services but not necessarily registered.",
    "Ask committees to identify trader caregivers of children with disabilities in their market. Reaches people with no service contact at all, who are the group most likely to be missed.",
    "Ask each participant whether they know another trader caregiver in a similar position. Record the referral chain so it can be reported.",
    paste0("The ", n_child, " main-survey respondents who reported a child with a disability may ",
           "be re-approached if they consented to further contact at question J1. Their earlier ",
           "answers are linked, not repeated.")),
  check.names = FALSE, stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(rec, "Table 2. Recruitment routes", widths = c(1.8, 4.7)))
P(paste0(
  "Recruitment through NCPWD and disability organisations reaches people already in contact ",
  "with services, who are likelier to know what to ask for and likelier to have been refused ",
  "somewhere. Committee and referral routes are included to offset that, and the route each ",
  "participant came through is recorded at question A4 below so the bias can be described in ",
  "the reporting rather than left implicit."))

# ---------------------------------------------------------------------------
H1("3. Consent, safeguarding and accessibility")
P(paste0(
  "This addendum collects disability information about identifiable children from caregivers ",
  "who may themselves have a disability. It carries obligations the main survey did not."))
saf <- data.frame(
  Requirement = c("Approvals", "Consent", "Consent format",
                  "Child data", "Distress and disclosure", "Interview accessibility",
                  "Interpretation", "Storage"),
  `What is required` = c(
    "The existing NACOSTI approval and county authorisation cover Section H as already approved. Confirm with the ethics committee whether re-approaching main-survey respondents and widening the child age range to 8 need a protocol amendment before fieldwork starts.",
    "Written informed consent from the caregiver, covering the child's information as well as their own. Consent is for this interview only and does not extend to the child's records held elsewhere.",
    paste0("Consent must be offered in the format the respondent asks for. Question H5 in the ",
           "main survey lists these: ", opts("h5_comm_format_pref"),
           ". Carry large-print and pictorial versions of the information sheet to every interview."),
    "No child names. Children are referred to by their roster position, as in the main survey. Nothing about a diagnosis, therapy or school refusal is shared with market committees or the county in a form that could identify a child.",
    paste0("If a caregiver describes a child being refused care, mistreated, or at risk, the ",
           "enumerator records it and refers upward the same day under the study's safeguarding ",
           "procedure. Interviews must not continue through evident distress; the enumerator ",
           "offers to stop and offers the referral information."),
    "Hold the interview where the respondent can reach and use the space: at the stall if they prefer, seated, with no step-only access. Allow more time than the main survey; the median main-survey interview ran 45 minutes and this one will run longer.",
    "Arrange a Kenyan Sign Language interpreter in advance where a respondent requests one. Do not use a family member as interpreter for questions about that family.",
    "The same de-identification rules as the main survey apply. Names, telephone numbers and GPS stay out of the analysis file."),
  check.names = FALSE, stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(saf, "Table 3. Consent and safeguarding", widths = c(1.5, 5.0)))

# ---------------------------------------------------------------------------
H1("4. The instrument")
P(paste0(
  "Sections A and B below are new and short. Sections C to E are Section H of the main survey ",
  "with the gates removed, since every respondent here is eligible by recruitment. Wording is ",
  "unchanged from the deployed form so answers can be pooled with the main survey where it ",
  "helps. Section F is new and closes the under-2 screening gap."))

qrow <- function(code, v, note = "") {
  data.frame(No = code, Question = qt(v), Type = qtype(v),
             `Answer options` = opts(v), Notes = note,
             check.names = FALSE, stringsAsFactors = FALSE)
}
newrow <- function(code, q, ty, o, note = "New") {
  data.frame(No = code, Question = q, Type = ty, `Answer options` = o, Notes = note,
             check.names = FALSE, stringsAsFactors = FALSE)
}
W <- c(0.45, 2.1, 0.95, 2.0, 0.9)

H2("Section A. Interview record")
secA <- rbind(
  newrow("A1", "Enumerator", "Select one",
         "Pre-loaded list of enumerators",
         "Dropdown, not free text. The main survey collected this as free text and produced 31 spellings for 8 enumerators."),
  newrow("A2", "Date of interview", "Date", "", "New"),
  newrow("A3", "Market", "Select one",
         "Pre-loaded list of the markets covered",
         "Dropdown, not free text. The main survey produced 83 spellings for about 9 markets."),
  newrow("A4", "How was this respondent reached?", "Select one",
         "NCPWD county office; disability organisation; market committee or market master; referral from another participant; re-approached from the main survey",
         "Records the recruitment route so selection can be described in the reporting."),
  newrow("A5", "If re-approached from the main survey, respondent ID", "Text", "",
         "Links to the main survey record so earlier answers are not repeated."),
  newrow("A6", "Communication format used for consent and interview", "Select all that apply",
         opts("h5_comm_format_pref"),
         "Asked before consent, not after. Record what was actually used."),
  newrow("A7", "Interpreter present", "Select one", "No; Kenyan Sign Language; other language; other",
         "New"))
doc <- body_add_flextable(doc, tbl(secA, "Table 4. Section A, interview record", widths = W))

H2("Section B. Who is being described")
secB <- rbind(
  newrow("B1", "Does the respondent have a disability, a diagnosed condition, or difficulty in any of the Washington Group domains?",
         "Select one", "Yes; No; Prefers not to say",
         "Determines whether Section C applies. Self-identified."),
  newrow("B2", "How many children aged 0 to 8 in the respondent's care have a disability, a diagnosed condition, or a developmental concern?",
         "Number", "", "New"),
  newrow("B3", "For the child this interview is about: age in completed years and months",
         "Number", "",
         "Months matter because the main survey could not screen children under 2."),
  newrow("B4", "Child's sex", "Select one", opts("c5_child_sex"), "As the main survey"),
  newrow("B5", "Is this child in the respondent's main survey roster?", "Select one",
         "Yes; No; Not applicable, not in the main survey", "New"))
doc <- body_add_flextable(doc, tbl(secB, "Table 5. Section B, who is being described", widths = W))
P(paste0(
  "Where a respondent cares for more than one child with a disability, Sections D and F are ",
  "repeated for each, to a maximum of two children per interview."))

H2("Section C. The respondent's own access")
P("Main survey H1 to H5, asked of every respondent who answers yes at B1.")
secC <- rbind(
  qrow("C1", "h1_commute_difficulties", "Main survey H1"),
  qrow("C2", "h2_market_mobility_difficulties", "Main survey H2"),
  qrow("C3", "h3_dropoff_collection_needs", "Main survey H3. The central design question for this group."),
  qrow("C4", "h4_refused_service_disability", "Main survey H4"),
  qrow("C5", "h4a_refusal_details", "Main survey H4a. Asked where C4 is yes."),
  qrow("C6", "h5_comm_format_pref", "Main survey H5"))
doc <- body_add_flextable(doc, tbl(secC, "Table 6. Section C, respondent access", widths = W))

H2("Section D. The child's needs")
P("Main survey H6 to H13, asked for each child described, with no age gate.")
secD <- rbind(
  qrow("D1", "h6_childcare_refused_child", "Main survey H6"),
  qrow("D2", "h7_refusal_reason_given", "Main survey H7. Asked where D1 is yes."),
  qrow("D3", "h8_space_features_needed", "Main survey H8. The design specification for the centre."),
  qrow("D4", "h9_therapy_service_received", "Main survey H9"),
  qrow("D5", "h9a_therapy_services_list", "Main survey H9a. Asked where D4 is yes."),
  qrow("D6", "h10_daily_caregiver_support", "Main survey H10. Drives the staffing and training specification."),
  qrow("D7", "h11_caregiver_training_needed", "Main survey H11"),
  qrow("D8", "h12_inclusion_arrangement", "Main survey H12"),
  qrow("D9", "h13_why_arrangement_best", "Main survey H13"))
doc <- body_add_flextable(doc, tbl(secD, "Table 7. Section D, the child's needs", widths = W))

H2("Section E. Barriers and inclusion requirements")
P("Main survey H14 to H17, asked of every respondent.")
secE <- rbind(
  qrow("E1", "h14_childcare_barriers", "Main survey H14"),
  qrow("E2", "h14a_main_childcare_barrier", "Main survey H14a"),
  qrow("E3", "h15_mandatory_inclusion", "Main survey H15. Comparable with all 338 main-survey answers."),
  qrow("E4", "h15a_mandatory_inclusion_reason", "Main survey H15a"),
  qrow("E5", "h17_ncpwd_registration", "Main survey H16"),
  qrow("E6", "h17a_tried_register_ncpwd", "Main survey H16a"),
  qrow("E7", "h17b_tried_register_details", "Main survey H16b"),
  qrow("E8", "h18_backup_pickup_person", "Main survey H17"))
doc <- body_add_flextable(doc, tbl(secE, "Table 8. Section E, barriers and requirements", widths = W))

H2("Section F. Children under 2")
P(paste0(
  "Asked for every child described who is under 2, and this is the part the main survey has ",
  "nothing on. The Washington Group child functioning module is validated from age 2 and there ",
  "is no equivalent short screen below it, so these items do not measure disability and must ",
  "not be reported as prevalence. They record what the caregiver observes and what services the ",
  "child is in contact with, which is what the service design needs."))
secF <- rbind(
  newrow("F1", "Was the child born early, or did they spend time in a newborn unit after birth?",
         "Select one", "Yes; No; Don't know", "Factual, not a screen."),
  newrow("F2", "Has a health worker ever told you they have a concern about how this child is growing, moving, hearing, seeing or responding?",
         "Select one", opts("h6_childcare_refused_child"),
         "Caregiver-reported, from a clinician."),
  newrow("F3", "Do you yourself have any concern about how this child is developing?",
         "Select one", "Yes; No; Not sure", "Caregiver-reported concern."),
  newrow("F4", "If yes to F2 or F3, what is the concern?", "Open", "", "New"),
  newrow("F5", "Does this child attend any clinic, therapy or follow-up appointment on a regular basis?",
         "Select one", opts("h9_therapy_service_received"),
         "Determines whether a childcare day has to work around appointments."),
  newrow("F6", "How often, and on which days?", "Open", "",
         "Appointment patterns decide whether a childcare place can be held open."),
  newrow("F7", "During a normal day, what does this child need that an ordinary caregiver might not provide?",
         "Select all that apply", opts("h10_daily_caregiver_support"),
         "Same list as D6, so the two pool."),
  newrow("F8", "What would a childcare space need to have before you would leave this child there?",
         "Select all that apply", opts("h8_space_features_needed"),
         "Same list as D3, so the two pool."),
  newrow("F9", "Is there anything about this child's care that would make a childcare space unsuitable, whatever it provided?",
         "Open", "", "Identifies children for whom centre-based care is not the answer."))
doc <- body_add_flextable(doc, tbl(secF, "Table 9. Section F, children under 2", widths = W))

H2("Section G. Close")
P(paste0(
  "Record interview duration, whether anyone else was present, whether their presence affected ",
  "the answers, and whether the respondent consents to being contacted about the focus group ",
  "with caregivers of children with disabilities. Use the main survey's Section K wording."))

# ---------------------------------------------------------------------------
H1("5. Analysis")
an <- data.frame(
  Output = c("Design requirements", "Staffing and training specification",
             "Access and the journey", "Refusal and accommodation",
             "The under-2 group", "Comparison with the main survey", "Qualitative synthesis"),
  Method = c(
    "Count how many of the achieved sample select each option at D3 and F8, reported as counts out of the achieved sample. These become the minimum specification for the centre.",
    "The same for D6 and F7, read with the open answers at D7, which say what training caregivers would need before a parent would trust them.",
    "Thematic coding of C1 to C3. C3 is the question that says whether a caregiver can use the service at all, since a centre they cannot reach is a centre they cannot use.",
    "Counts at C4 and D1 with the open accounts at C5 and D2. The main survey found refusal to make an accommodation named as the main barrier by 40 per cent of all traders, so this describes what refusal looks like in practice.",
    "Reported separately and labelled as caregiver-reported concern, never as prevalence. The useful output is F5, F6 and F9: whether a childcare day can accommodate appointments, and for which children centre-based care is not suitable.",
    "E3 on mandatory inclusion is identical to main survey H15 and can be set against all 338 answers. E1 and E2 are likewise comparable. Nothing else should be compared, because the samples are selected differently.",
    "Code alongside the focus group with caregivers with disabilities, the focus group with caregivers of children with disabilities, and the two interviews with representatives of persons with disabilities. The addendum supplies the specification; the focus groups supply the reasoning behind it."),
  stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(an, "Table 10. Analysis plan", widths = c(1.9, 4.6)))
P(paste0(
  "Reporting rule. Every figure from this addendum is a count out of the achieved sample, with ",
  "the sample size stated in the same sentence. No percentages, no significance tests, and no ",
  "comparison between subgroups within the addendum."))

# ---------------------------------------------------------------------------
H1("6. Fieldwork notes")
P(paste0(
  "Allow 60 to 75 minutes per interview. The main survey ran at a median of 45 minutes across ",
  "all sections; this instrument is shorter but its questions are open and the answers are the ",
  "point."))
P(paste0(
  "Use the enumerators who conducted the main survey. Three of them conducted 333 of the ",
  nrow(d), " interviews, so the experience is concentrated and available."))
P(paste0(
  "Brief enumerators on two things in particular. First, eligibility is self-identified, so no ",
  "respondent should be asked to prove a disability or produce a card. Second, questions D3, D6, ",
  "F7 and F8 are the specification for the centre, so an answer of \"anything\" or \"whatever ",
  "they have\" should be followed up until it names something concrete."))
P(paste0(
  "Build the form in KoboToolbox as a separate asset rather than a new version of the main form. ",
  "The main form already carries five deployed versions, and adding a sixth would complicate the ",
  "harmonisation the analysis already has to do. Use dropdown lists for enumerator and market, ",
  "and add the per day, per week or per month follow-up to any amount question."))

# ---------------------------------------------------------------------------
H1("7. What this does and does not deliver")
P(paste0(
  "Delivered: the design, staffing, access and accommodation requirements Objective (iii) asks ",
  "for, from caregivers who hold them, including for children under 2 whom the main survey never ",
  "screened. Comparable answers on mandatory inclusion. A described rather than hidden selection ",
  "process."))
P(paste0(
  "Not delivered: prevalence of disability among trader households, willingness to pay for ",
  "accessibility among caregivers of children with disabilities, or any statistical comparison ",
  "with the main survey. A purposive sample of 15 to 20 cannot support those, and the addendum ",
  "is not designed to attempt them. The choice experiment already found no average willingness ",
  "to pay for accessibility on a tight null, and the recommendation that follows, to mandate and ",
  "centrally fund it, does not need this addendum to stand."))

print(doc, target = "out/Addendum_Section_H_Purposive_Sample.docx")
strip_heading_numbering("out/Addendum_Section_H_Purposive_Sample.docx")
cat("Written: out/Addendum_Section_H_Purposive_Sample.docx\n")
