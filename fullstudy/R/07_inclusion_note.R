# ===========================================================================
# 07_inclusion_note.R   Note to the County Government on Objective (iii)
#
# Raises the limitation on the disability and inclusion objective before the
# findings are presented, sets out what the survey can and cannot support, and
# puts options to the county.
#
# Output  out/Note_on_Objective_iii_Inclusion.docx
# ===========================================================================

suppressPackageStartupMessages({ library(officer); library(flextable) })
source("R/00_labels.R")
source("R/00_docx.R")
num <- function(x) suppressWarnings(as.numeric(x))

d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
d[] <- lapply(d, function(x) { x[trimws(x) == ""] <- NA; x })
k <- read.csv("data/children_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
M <- readRDS("out/dce_models.rds")

wg <- c("c13a_seeing", "c13b_hearing", "c13c_walking",
        "c13d_remembering", "c13e_selfcare", "c13f_communicating")
X  <- sapply(wg, function(v) num(d[[v]]))
kc <- c("c12a_seeing", "c12b_hearing", "c12c_walking",
        "c12d_remembering", "c12e_selfcare", "c12f_communicating")
Y  <- sapply(kc, function(v) num(k[[v]]))

n_resp_strict <- sum(rowSums(X >= 3, na.rm = TRUE) > 0)
n_resp_some   <- sum(rowSums(X >= 2, na.rm = TRUE) > 0)
n_child_rep   <- sum(num(d$child_disability), na.rm = TRUE)
n_kid_screen  <- sum(rowSums(!is.na(Y)) > 0)
n_kid_unscr   <- nrow(k) - n_kid_screen
n_kid_strict  <- sum(rowSums(Y >= 3, na.rm = TRUE) > 0)
n_kid_some    <- sum(rowSums(Y >= 2, na.rm = TRUE) > 0)
# Looked up by label, not by code, so the mapping cannot be transposed.
mand_all    <- share_of(d, "h15_mandatory_inclusion", "^Yes, all of them$")
mand_county <- share_of(d, "h15_mandatory_inclusion", "^Only County-run")
mand_prac   <- share_of(d, "h15_mandatory_inclusion", "^Only where it is practical")
mand_no     <- share_of(d, "h15_mandatory_inclusion", "^No$")
lr_inc <- 2 * (M$m1$loglik[2] - M$m_noinc$loglik[2])
p_inc  <- pchisq(lr_inc, 2, lower.tail = FALSE)
pct <- function(x) sprintf("%.0f%%", 100 * x)

tbl <- function(df, caption) {
  ft <- flextable(df); ft <- set_caption(ft, caption); ft <- theme_booktabs(ft)
  ft <- fontsize(ft, size = 9, part = "all")
  ft <- font(ft, fontname = "Times New Roman", part = "all")
  ft <- bold(ft, part = "header"); ft <- padding(ft, padding = 3, part = "all")
  # width = 1 fits the table to the text width, so a long cell wraps rather
  # than widening the table past the page margin.
  set_table_properties(ft, layout = "autofit", width = 1)
}
doc <- read_docx()
P  <- function(t) doc <<- body_add_par(doc, t, style = "Normal")
H1 <- function(t) doc <<- body_add_par(doc, t, style = "heading 1")

doc <- body_add_par(doc, "Note on Objective (iii): inclusion and disability", style = "heading 1")
doc <- body_add_par(doc,
  "Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets",
  style = "heading 2")
P(paste0("For the attention of the County Government of Uasin Gishu, Department of Trade, ",
         "Industrialization, Tourism, Co-operatives and Wildlife Management"))
P(paste0("Date: ", format(Sys.Date(), "%d %B %Y")))
P("")

H1("1. Why we are raising this now")
P(paste0(
  "The trader survey has closed with ", nrow(d), " interviews, above the ",
  "target of about 300, and it answers Objectives (i), (ii) and (iv) well. ",
  "Objective (iii), on barriers, accessibility needs and design requirements for ",
  "inclusive childcare, is a different matter. The survey reached very few of the ",
  "people that objective is about, and so cannot answer it. We want the County to know ",
  "that before the findings are presented rather than after, and to agree how the ",
  "objective should be handled."))

H1("2. What the survey found")
sens <- data.frame(
  Group = c("Respondents, strict threshold",
            "Respondents, relaxed threshold",
            "Respondents reporting a child aged 0 to 8 with a disability",
            "Children screened for disability",
            "Children not screened at all",
            "Children screened, strict threshold",
            "Children screened, relaxed threshold"),
  Count = c(paste0(n_resp_strict, " of ", nrow(d)),
            paste0(n_resp_some, " of ", nrow(d)),
            paste0(n_child_rep, " of ", nrow(d)),
            paste0(n_kid_screen, " of ", nrow(k)),
            paste0(n_kid_unscr, " of ", nrow(k)),
            as.character(n_kid_strict),
            as.character(n_kid_some)),
  Note = c("A lot of difficulty or cannot do at all in any Washington Group domain",
           "Some difficulty or more in any domain",
           "Self-reported at question C2",
           "Question C12 opens only for children aged 2 and over",
           "All are under 2, so the screen never reached them",
           "A lot of difficulty or cannot do at all",
           "Some difficulty or more"),
  stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(sens, "Table 1. Disability identified in the survey"))
P(paste0(
  "Relaxing the threshold from the standard Washington Group cut to any reported ",
  "difficulty moves the respondent count from ", n_resp_strict, " to ", n_resp_some,
  " and the child count from ", n_kid_strict, " to ", n_kid_some,
  ". The small numbers are therefore not an artefact of a strict definition."))

H1("3. Three separate reasons the objective is not answerable from the survey")
P(paste0(
  "First, the counts are too small to support inference. With ", n_resp_strict,
  " respondents reporting a disability of their own and ", n_child_rep,
  " reporting a child with one, no percentage, comparison or model is meaningful. ",
  "Reporting these as proportions would give the County a number that looks like ",
  "evidence and is not."))
P(paste0(
  "Second, Section H of the questionnaire is gated on those answers. The questions ",
  "that carry the substance of Objective (iii), on commute difficulties, drop-off and ",
  "collection needs, refusal of service, communication format, the support a child ",
  "needs daily and what caregiver training would be required, were each answered by ",
  "three or four respondents. The instrument is sound; it simply had almost nobody to ",
  "ask."))
P(paste0(
  "Third, and most consequential for a study about children aged 0 to 3, ", n_kid_unscr,
  " of the ", nrow(k), " children listed were never screened for disability. Question ",
  "C12 opens only for children aged 2 and over, so every child under 2 falls outside ",
  "the screen. That is close to half the children the service is being designed for. ",
  "There is a reason for the age gate, since the Washington Group child functioning ",
  "module is validated from age 2, and no equivalent short screen exists for infants. ",
  "The effect is still that the youngest children carry no disability information at all."))

H1("4. What the survey can still say about inclusion")
P("Three findings stand on the full sample and should be reported.")
inc <- data.frame(
  Finding = c("Traders want inclusion made a rule",
              "Accessibility carries no fee value",
              "The barrier named is refusal, not cost alone"),
  Evidence = c(
    paste0(pct(mand_all), " say every childcare space in county markets should be required ",
           "to accept children with disabilities, ", pct(mand_county),
           " would require it of county-run spaces only, ", pct(mand_prac),
           " only where practical, and ", pct(mand_no), " say none should be required to."),
    paste0("Neither accessibility level affected choices in the experiment. The joint test ",
           "gives chi-square ", sprintf("%.2f", lr_inc), " on 2 degrees of freedom, p = ",
           sprintf("%.2f", p_inc), ", with confidence intervals that are narrow and centred ",
           "near zero. This is an informative result, not an underpowered one."),
    paste0("Asked of all ", nrow(d), " traders, refusal to make an accommodation is named ",
           "as the main barrier by ",
           pct(share_of(d, "h14a_main_childcare_barrier", "Refusal to make an accommodation")),
           ", close behind cost at ",
           pct(share_of(d, "h14a_main_childcare_barrier", "^Cost$")), ".")),
  stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(inc, "Table 2. Inclusion findings that hold on the full sample"))
P(paste0(
  "Taken together these are consistent rather than contradictory. Traders support ",
  "inclusion as a standard the County should set and enforce, and will not fund it out ",
  "of the fee they pay. The implication for the decision is that physical accessibility ",
  "and disability training should be licence conditions financed centrally, not priced ",
  "into the parent fee. That conclusion does not depend on the small sub-samples."))

H1("5. What we propose")
P(paste0(
  "We recommend the County takes the first option below. The others are available if ",
  "the County wants a firmer evidence base for the inclusion requirements before the ",
  "pilot opens."))
opts <- data.frame(
  Option = c("1. Report the objective honestly and lean on the qualitative work",
             "2. Add a short purposive sample",
             "3. Screen the under-2s at the facility assessment stage",
             "4. Draw on NCPWD and partner records"),
  `What it involves` = c(
    paste0("Present Objective (iii) on the three full-sample findings above, state the ",
           "sub-sample sizes as counts, and answer the design and accessibility questions ",
           "from the focus group with caregivers with disabilities, the focus group with ",
           "caregivers of children with disabilities, and the two interviews with ",
           "representatives of persons with disabilities already in the design."),
    paste0("Recruit 15 to 20 trader caregivers of children with disabilities through NCPWD, ",
           "market committees and the disability representatives, and administer Section H ",
           "only. This would not support statistics, and it would give the design ",
           "requirements the objective asks for from the people who hold them."),
    paste0("The facility assessment is still to be done. Adding the accessibility and ",
           "support-needs items for children under 2 there would close the screening gap ",
           "for the next round without reopening the trader survey."),
    paste0("Only ", count_of(d, "h17_ncpwd_registration", "^(Yes|Both)"),
           " of ", nrow(d), " traders report any NCPWD registration in the household, for ",
           "themselves or a child. That points to under-registration rather than absence of ",
           "disability. NCPWD and the disability organisations in Eldoret are likely to hold ",
           "better counts for planning how many places to provide.")),
  check.names = FALSE, stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(opts, "Table 3. Options for the County"))

H1("6. What this does not affect")
P(paste0(
  "Objectives (i), (ii) and (iv) are unaffected. The choice experiment has ",
  length(unique(M$L$rid)), " respondents against the 167 the Johnson and Orme rule ",
  "requires, the fee coefficient is negative and precisely estimated, and the design ",
  "checks that the pilot failed all pass. The findings on demand, fee level, opening ",
  "hours, staffing and management model are firm, and the recommendation to mandate and ",
  "centrally fund accessibility follows from the full sample rather than from the small ",
  "sub-samples discussed here."))
P("")
P(paste0("Prepared by the research team. The detailed figures behind this note are in the ",
         "data quality report and the discrete choice experiment report accompanying the ",
         "findings."))

print(doc, target = "out/Note_on_Objective_iii_Inclusion.docx")
strip_heading_numbering("out/Note_on_Objective_iii_Inclusion.docx")
cat("Written: out/Note_on_Objective_iii_Inclusion.docx\n")
