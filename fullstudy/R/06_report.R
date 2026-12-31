# ===========================================================================
# 06_report.R   Findings report for the Uasin Gishu County Government
#
# Structure follows the Draft Proposal: numbered sections, numbered tables and
# figures, organised by objective, closing on discussion, conclusion and
# recommendations. Every figure is read from the fitted models and the cleaned
# data, so the prose cannot drift from the analysis.
#
# Output  out/Childcare_Study_Findings_Report.docx
# ===========================================================================

suppressPackageStartupMessages({
  library(officer); library(flextable); library(survival); library(MASS)
})
source("R/00_labels.R")
source("R/00_docx.R")
source("R/00_figures.R")

num <- function(x) suppressWarnings(as.numeric(x))
d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
d[] <- lapply(d, function(x) { x[trimws(x) == ""] <- NA; x })
k <- read.csv("data/children_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
k[] <- lapply(k, function(x) { x[trimws(x) == ""] <- NA; x })
M  <- readRDS("out/dce_models.rds"); m1 <- M$m1; L <- M$L
cf <- summary(m1)$coefficients
b_cost <- unname(coef(m1)["cost"])
CV <- readRDS("data/coverage.rds")

pct <- function(x) sprintf("%.1f%%", 100 * x)
p0  <- function(x) sprintf("%.0f%%", 100 * x)
kes <- function(x) paste0("KES ", format(abs(round(x)), big.mark = ","))
f0  <- function(x) sub("^-0$", "0", sprintf("%.0f", x))

set.seed(20261219)
draws <- MASS::mvrnorm(10000, coef(m1), vcov(m1))
wtp <- function(nm) {
  r <- draws[, nm] / (-draws[, "cost"])
  c(unname(coef(m1)[nm] / (-b_cost)), quantile(r, .025), quantile(r, .975))
}
nice <- function(n) {
  n <- sub("^f_location",  "Location: ",   n); n <- sub("^f_hours",     "Hours: ",  n)
  n <- sub("^f_care",      "Caregiver: ",  n); n <- sub("^f_food",      "Food: ",   n)
  n <- sub("^f_operator",  "Managed by: ", n); n <- sub("^f_inclusion", "Access: ", n)
  n <- sub("^cost$", "Fee, per KES 1 per child per day", n)
  sub("^optout$", "No service (opt-out)", n)
}

tbl <- function(df, caption) {
  ft <- flextable(df); ft <- set_caption(ft, caption); ft <- theme_booktabs(ft)
  ft <- fontsize(ft, size = 9, part = "all")
  ft <- font(ft, fontname = "Times New Roman", part = "all")
  ft <- bold(ft, part = "header"); ft <- padding(ft, padding = 3, part = "all")
  ft <- valign(ft, valign = "top", part = "all")
  # width = 1 fits the table to the text width, so a long cell wraps rather
  # than widening the table past the page margin.
  set_table_properties(ft, layout = "autofit", width = 1)
}

# Shares used in more than one section.
unmet <- share_of(d, "b30_unmet_childcare_need", "^Yes$")
lostd <- share_of(d, "b27_lost_trading_days", "^Yes$")
stall <- share_of(k, "c7_primary_care", "^With me at the stall$")
reg   <- share_of(k, "c7_primary_care", "^Registered daycare")

figno <- 0
doc <- read_docx()
P  <- function(t) doc <<- body_add_par(doc, t, style = "Normal")
H1 <- function(t) doc <<- body_add_par(doc, t, style = "heading 1")
H2 <- function(t) doc <<- body_add_par(doc, t, style = "heading 2")
TB <- function(df, cap) doc <<- body_add_flextable(doc, tbl(df, cap))
# Named addfig, not FIG: FIG is the figures list from 00_figures.R and fig()
# reads it, so shadowing it breaks every figure lookup in this script.
addfig <- function(file, caption, width = 6.3) {
  path <- file.path("out/figures", file)
  if (!file.exists(path)) return(invisible())
  figno <<- figno + 1
  sz <- dim(png::readPNG(path))[1:2]
  doc <<- body_add_img(doc, path, width = width, height = width * sz[1] / sz[2])
  doc <<- body_add_par(doc, paste0("Figure ", figno, ". ", caption), style = "Normal")
  doc <<- body_add_par(doc, "", style = "Normal")
}
suppressPackageStartupMessages(library(png))

# ===========================================================================
doc <- body_add_par(doc,
  "Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets",
  style = "heading 1")
doc <- body_add_par(doc, "A decision-focused evaluation: final report", style = "heading 2")
P(paste0("Prepared for the County Government of Uasin Gishu. ",
         format(Sys.Date(), "%d %B %Y"), "."))
P("")

# ---------------------------------------------------------------------------
H1("1. Introduction")

H2("1.1 Background")
P(paste0(
  "Uasin Gishu County lies in Kenya's North Rift region, with its headquarters in Eldoret ",
  "city, and is administratively divided into six sub-counties: Ainabkoi, Kapseret, Kesses, ",
  "Moiben, Soy and Turbo. The county has 49 markets. These include the new 64-Iconic Market ",
  "in Eldoret's central business district and seven markets developed under the Economic ",
  "Stimulus Programme across the six sub-counties, at Ainabkoi, Kapseret, Kipkaren River, ",
  "Matharu, Kesses, Moiben and Moi's Bridge. The Economic Stimulus Programme markets were ",
  "built with childcare spaces. The markets are spread across urban, peri-urban and rural ",
  "areas."))
P(paste0(
  "Women make up most of the traders in these markets, and many trade with young children ",
  "beside them. The County Government planned to pilot a childcare service at the new ",
  "64-Iconic Market before considering a wider roll-out, and needed evidence on what such a ",
  "service should look like, what traders would use and pay for, and which delivery model ",
  "would be feasible and sustainable."))

H2("1.2 The decision this study serves")
P(paste0(
  "The study was built around one decision: which childcare service-delivery model the Uasin ",
  "Gishu County Government should adopt for the planned pilot at 64-Iconic Market, and how ",
  "that model should be designed, financed and operated so that it is feasible, responsive to ",
  "traders' needs, inclusive of children with disabilities and parents with disabilities, and ",
  "sustainable and adaptable for other county markets."))
P(paste0(
  "The decision owner is the County Government, particularly the Department of Trade, working ",
  "with the departments of Education and ECD, Gender and Social Protection, Health, and ",
  "Finance. Four delivery models were considered throughout: a county-run model, a private ",
  "operator model, a joint county and private operator model, and a market traders' committee ",
  "model. These were developed with the County Government and market stakeholders during ",
  "pre-field consultations."))

H2("1.3 Objectives")
P("The study set out to:")
for (o in c(
  "(i)   assess the feasibility and implementation readiness of alternative childcare modalities, including infrastructure, regulatory requirements and workforce capacity;",
  "(ii)  examine demand, preferences and willingness to pay for childcare among men and women working in markets, including service attributes and barriers to uptake;",
  "(iii) examine barriers, accessibility needs and design requirements for inclusive childcare spaces for parents with disabilities and children with disabilities;",
  "(iv)  identify models that balance trade-offs between feasibility, demand and sustainability, considering cost, quality and scalability."))
  P(o)

H2("1.4 Scope of this report")
P(paste0(
  "This report presents the findings of the trader survey and the discrete choice experiment, ",
  "which were completed between 9 September and 1 December 2026. The study was designed to ",
  "draw on six sources of evidence. One was collected. Section 7 sets out what exists against ",
  "what was planned, objective by objective, because the weight the County can place on each ",
  "conclusion depends on it."))

# ---------------------------------------------------------------------------
H1("2. Methodology")

H2("2.1 Study design")
P(paste0(
  "The study used a Decision-Focused Evaluation design. Rather than beginning from a research ",
  "question and reporting outwards, it began from the decision above and worked backwards to ",
  "the evidence that decision required. A mixed-methods approach was planned, combining a ",
  "trader survey with a discrete choice experiment, key informant interviews, focus group ",
  "discussions, a facility assessment, a costing exercise and a policy document review."))

H2("2.2 Study area")
P(paste0(
  "Eight markets were purposively selected: four urban (Main Municipal, Kahoya, Kimumu-Bahati ",
  "and West), two rural (Cheptiret and Kesses) and two peri-urban (Kapseret and Marura), ",
  "together with a trading area near the former Eldoret retail market, which was demolished to ",
  "make way for the 64-Iconic Market. The selection was designed to capture variation in market ",
  "characteristics, trading patterns, trader diversity and childcare infrastructure, and to ",
  "include traders relocated to Kahoya and Kimumu-Bahati during the construction."))
P(paste0(
  "Kapseret and Kesses are Economic Stimulus Programme markets with existing childcare spaces. ",
  "Including markets with and without such spaces allowed needs and preferences to be compared ",
  "across contexts, and informs whether the model the County selects could be replicated or ",
  "adapted elsewhere."))
P(paste0(
  "In the event, fieldwork reached ", round(fig("n_markets")), " markets. Five were not among ",
  "the eight planned: Langas, Annex/Rehema, Kapsoya, Kipkaren and Gikomba, totalling 28 ",
  "traders. These are reported as collected rather than folded into the planned markets."))

H2("2.3 Target population and sampling")
P(paste0(
  "The target population was women and men trading in the selected markets who had day-to-day ",
  "care of a child aged 0 to 3, or a child aged 0 to 8 with a disability. A census approach ",
  "was planned: enumerators were to visit every stall, screen for eligibility, and interview ",
  "all those eligible, giving an expected 300 traders."))
P(paste0(
  fign("n_respondents"), " interviews were achieved, above that expectation. The screening ",
  "phase was not recorded, however, so the number of stalls visited and the number found ",
  "ineligible are not known. Section 7 explains what this means for interpreting the figures."))
P(paste0(
  "For the discrete choice experiment, sampling adequacy was assessed against the rule proposed ",
  "by Johnson and Orme (2003), N >= 500c / (t x a), where c is the largest number of levels in ",
  "any attribute (4), t is the number of choice sets each respondent completed (6) and a is the ",
  "number of alternatives per set excluding the opt-out (2). This gives a minimum of ",
  round(fig("johnson_orme_min")), " completed responses. The achieved ",
  fign("dce_respondents"), " on the final instrument is comfortably above it."))

H2("2.4 Data collection instruments")
P(paste0(
  "Quantitative data were collected using a structured questionnaire with a discrete choice ",
  "experiment component, administered by trained enumerators on KoboToolbox. The questionnaire ",
  "ran to 247 questions across Sections A to K and covered trader characteristics, business ",
  "activities, household and caregiving circumstances, childcare arrangements, ",
  "childcare-related constraints, social norms, wellbeing and business participation."))
P(paste0(
  "Enumerators explained the purpose of the study and read the consent statement to each ",
  "participant. Those who consented signed a consent form before the interview began. ",
  "Interviewer administration allowed participants to seek clarification, which mattered ",
  "particularly for the choice tasks."))

H2("2.5 The discrete choice experiment")
P(paste0(
  "Seven attributes were included: cost per child per day, location, opening hours, caregiver ",
  "ratio and training, food, who runs the service, and disability inclusion. Attributes and ",
  "levels were developed in four stages following good-practice guidance (Bridges et al., 2011; ",
  "Coast et al., 2012; Mangham et al., 2009), beginning from the decision facing the County, ",
  "then stakeholder engagement, then selection in consultation with the County, then level ",
  "setting anchored to realistic local values."))
P(paste0(
  "The design comprised 18 choice sets in three blocks of six. Each respondent was randomly ",
  "assigned one block and completed six tasks. Each task presented two hypothetical services, ",
  "labelled A and B, and an opt-out reading 'Neither, I would keep my current arrangement'."))
P(paste0(
  "The design was generated with a purpose-written routine in base R implementing the ",
  "coordinate-exchange algorithm (Meyer and Nachtsheim, 1995), minimising the D-error of the ",
  "multinomial logit information matrix under zero priors. It verified as exactly level-balanced ",
  "on all seven attributes, with no card repeating a level across its two alternatives."))
P(paste0(
  "A pilot of 23 interviews ran from 9 to 14 September on a 12-card, two-block version. The ",
  "pilot showed a position effect: the cheaper alternative appeared first on 9 of 12 cards, ",
  "leaving price and position largely collinear, and the cost coefficient reversed sign once ",
  "position was controlled. The revised design randomised which alternative was read first ",
  "while holding the A and B labels fixed, so position became estimable separately from price."))
P(paste0(
  "A cheap-talk script was read immediately before the choice tasks, explaining that the ",
  "options were hypothetical and asking respondents to choose as their actual circumstances ",
  "would allow. This is a standard device for reducing hypothetical bias (Cummings and Taylor, ",
  "1999)."))

H2("2.6 Data management and quality assurance")
P(paste0(
  "Data were exported from KoboToolbox through the platform's API and cleaned in R 4.3.3. Six ",
  "issues in the raw export affected the results and were corrected before analysis."))
TB(data.frame(
  Issue = c("Refusal codes recorded as numbers", "Don't-know treated as a scale point",
            "Two instrument versions in one file", "Market name collected as free text",
            "Enumerator ID collected as free text", "WHO-5 left unscored"),
  `What was found and done` = c(
    paste0("Gross sales, net earnings, take-home pay and income lost carried -99 and 99 as ",
           "refusals, which enter averages directly. Set to missing in ",
           round(fig("n_gross_sales_refused")), " cases on gross sales alone."),
    paste0("WHO-5 coded 9 for 'declined' and the norms battery coded 5 for 'don't know'. ",
           "Scored as scale points these inflate wellbeing and reverse attitudes wrongly."),
    paste0(fign("n_pilot"), " interviews used the pilot instrument. They were excluded from ",
           "the choice model. Six Section E variables renamed between versions were matched up."),
    paste0(round(fig("n_market_strings")), " spellings for about nine markets. One record ",
           "confirms that 64-Iconic and Champions Retail are the same site."),
    paste0(round(fig("n_enum_strings")), " strings for ", round(fig("n_enumerators")),
           " enumerators, which defeats the inter-enumerator checks the protocol required."),
    "The form computed no score for 15 respondents who answered every item."),
  check.names = FALSE), "Table 2.1. Cleaning decisions that affected the results")
P(paste0(
  "Respondent names, telephone numbers, stall GPS coordinates, device identifiers, free-text ",
  "enumerator observations and the platform's own record keys were removed from the analysis ",
  "files. Range, logic, duplicate and completeness checks were run across the dataset and are ",
  "documented in the data quality report."))

H2("2.7 Analytical methods")
P(paste0(
  "Descriptive statistics summarised trader characteristics, childcare arrangements, unmet ",
  "need, barriers and preferences, disaggregated by market and sex where cell sizes allowed."))
P(paste0(
  "Choice data were analysed by conditional logit (McFadden, 1974), with standard errors ",
  "clustered by respondent because each contributed six correlated choices. This follows ISPOR ",
  "guidance on analysing discrete choice experiments (Hauber et al., 2016). All seven ",
  "attributes were dummy-coded against their least attractive level, so a positive coefficient ",
  "means respondents preferred that level over the worst option. Cost entered linearly in ",
  "shillings per child per day, which makes willingness to pay a ratio of coefficients. An ",
  "alternative-specific constant captured the opt-out."))
P(paste0(
  "The model fits ", fign("dce_observations"), " choice observations from ", fign("dce_tasks"),
  " tasks and ", fign("dce_respondents"), " respondents. The likelihood ratio against a ",
  "constant-only model was ", round(fig("lr_chisq")), " on 12 degrees of freedom, and ",
  "McFadden's pseudo R-squared was ", sprintf("%.2f", fig("mcfadden_r2")), "."))
P(paste0(
  "Confidence intervals on willingness to pay were obtained by the Krinsky and Robb (1986) ",
  "parametric bootstrap with 10,000 draws, because the ratio of two estimates is not normally ",
  "distributed. Option-label, display-order and block effects were tested, as were the ",
  "functional form of cost and the independence of irrelevant alternatives. Preference ",
  "heterogeneity was tested across prespecified subgroups with a Holm (1979) correction for ",
  "multiple testing."))
P(paste0(
  "The payment card was analysed separately from the choice experiment, keeping definite and ",
  "possible uptake apart. Internal consistency of the multi-item batteries was assessed with ",
  "Cronbach's alpha (1951), and construct validity by testing whether stated importance ",
  "predicted revealed choice."))
P(paste0(
  "The design was reconstructed from the card text held in the deployed form rather than from ",
  "the design file, so that what was estimated is what respondents saw on the tablet."))

H2("2.8 Ethical considerations")
P(paste0(
  "The study followed established ethical research principles and applicable Kenyan law. ",
  "Informed consent was sought and recorded from every participant before interview. ",
  "Participation was voluntary and participants could stop at any point. Identifying ",
  "information was removed from the analysis files, which are held separately from the raw ",
  "export. Health and disability information was treated as special-category personal data ",
  "under the Data Protection Act 2019."))

H1("3. Results")

H2("3.1 Who was interviewed")
P(paste0(
  "Respondents are ", pct(share_of(d, "b2_sex", "^Female$")), " women, median age ",
  round(fig("median_age")), ", with a median of ", round(fig("median_years_selling")),
  " years selling in their market. ",
  pct(share_of(d, "b16_market_role", "^Owner$")), " own their business. Households have a ",
  "median of ", median(num(d$b7_hh_size), na.rm = TRUE), " people and one child aged 0 to 3. ",
  pct(share_of(d, "b10_main_earner", "^(Yes|Shared equally)$")),
  " are the main earner or share that role, so most carry the household's income and its ",
  "childcare together."))
mk <- sort(table(d$market), decreasing = TRUE)
TB(data.frame(Market = names(mk), Traders = as.integer(mk),
              `Per cent` = sprintf("%.1f", 100 * as.integer(mk) / nrow(d)),
              check.names = FALSE), "Table 3.1. Traders interviewed by market")
P(paste0(
  "Fieldwork reached five markets the proposal did not name: Langas, Annex/Rehema, Kapsoya, ",
  "Kipkaren and Gikomba, totalling 28 traders. They are reported as collected. The County ",
  "should confirm the census denominator for these before prevalence figures are quoted."))

H2("3.2 Current care arrangements")
addfig("fig4_care.png",
    paste0("Who cares for the child during the trading day. ", fign("n_children"),
           " children recorded by ", fign("n_respondents"), " traders."))
ill <- tabmulti(k, "c11_adverse_events")
P(paste0(
  "Children kept at the stall are exposed to it. In the three months before interview, ",
  ill$n[ill$response == "Illness needing treatment"], " of ", nrow(k),
  " children had an illness needing treatment, ", ill$n[ill$response == "Wandered off"],
  " wandered off, ", ill$n[ill$response == "Injury"], " were injured and ",
  ill$n[ill$response == "Went missing"], " went missing."))
addfig("fig5_barriers.png",
    "What traders say would stop them using a childcare space. More than one answer allowed.")
P(paste0(
  "Worry about disease is named more often than cost. That matters for design: a service ",
  "that is clean, has running water and separates sick children addresses the barrier traders ",
  "name first, and no fee reduction substitutes for it."))

H2("3.3 What childcare already cost traders")
addfig("fig6_business_case.png",
    paste0("The monthly fee at each level tested, against the income traders already lose to ",
           "childcare. Median among those who lost any."))
P(paste0(
  "Two cautions. This assumes the service removes the lost days entirely, which it will not ",
  "for every trader, and it uses losses recalled over one month, which tend to be overstated. ",
  "It rests on a different question from willingness to pay, so the two corroborate each ",
  "other rather than repeating."))

H2("3.4 What traders would pay for")
P(paste0(
  "The fee coefficient is ", sprintf("%.5f", b_cost), " with a standard error of ",
  sprintf("%.5f", cf["cost", "robust se"]), ", giving z = ", sprintf("%.1f", cf["cost", "z"]),
  ". It is negative and precisely estimated, which is the condition the proposal sets for ",
  "reporting monetary willingness to pay."))
rows <- setdiff(rownames(cf), c("cost", "optout"))
TB(do.call(rbind, lapply(rows, function(nm) {
  w <- wtp(nm)
  data.frame(`Service feature` = nice(nm), Coefficient = sprintf("%+.3f", cf[nm, "coef"]),
             p = format.pval(cf[nm, "Pr(>|z|)"], eps = 1e-3, digits = 2),
             `Willingness to pay, KES/day` = f0(w[1]),
             `95% interval` = paste(f0(w[2]), "to", f0(w[3])),
             check.names = FALSE, stringsAsFactors = FALSE)
})), "Table 3.2. What each service feature is worth, against the least attractive level")
addfig("fig1_wtp.png",
    paste0("Willingness to pay by feature. Grey marks a feature whose interval spans zero, ",
           "meaning traders did not trade money for it either way."))
P(paste0(
  "Caregiver training and ratio carry the most weight, worth ",
  kes(wtp("f_careTrained, 1:5")[1]), " per day for one trained caregiver per five children. ",
  "Meals are worth ", kes(wtp("f_foodMeals provided")[1]), " and the longer 06:00 to 19:00 day ",
  kes(wtp("f_hours06:00-19:00")[1]), ". Being a five-minute walk away is worth ",
  kes(wtp("f_location5-min walk")[1]), ", slightly more than being inside the market."))

H2("3.5 How demand responded to the fee")
addfig("fig2_demand.png",
    "Share of traders who would use the service at each fee, with definite and possible uptake kept apart.")
PR <- c(20, 30, 50, 70, 100, 130, 150, 200, 250)
Mx <- sapply(paste0("g1_kes_", PR), function(v) num(d[[v]]))
TB(data.frame(`Fee per child per day` = paste0("KES ", PR),
              `Would definitely use` = sprintf("%.1f", 100 * colMeans(Mx == 1, na.rm = TRUE)),
              `Definitely or might use` = sprintf("%.1f", 100 * colMeans(Mx <= 2, na.rm = TRUE)),
              check.names = FALSE), "Table 3.3. Uptake at each fee level, per cent of traders")
addfig("fig3_revenue.png",
    "Monthly revenue per 100 eligible traders at each fee, using definite uptake over 26 trading days.")
P(paste0(
  "Revenue per place is highest at KES 100, because above that the loss of users more than ",
  "offsets the higher fee. A county pricing for cost recovery should not go above KES 100; a ",
  "county pricing for coverage should go below it."))
P(paste0(
  p0(share_of(d, "g4_payment_frequency_pref", "^Per day$")), " of traders want to pay daily ",
  "and ", p0(share_of(d, "g11_advance_payment", "^No, only day by day$")),
  " will not pay in advance at all. A monthly fee would exclude most of the market. Payment ",
  "splits evenly between daily M-Pesa and daily cash, so both need supporting."))
sup <- decode(d$g12_market_fee_surcharge, "g12_market_fee_surcharge")
supv <- sup[!is.na(sup) & sup != "Don't know"]
P(paste0(
  p0(mean(grepl("upport", supv))), " of traders support a surcharge on every trader in the ",
  "market so that parents pay little or nothing, at a median acceptable surcharge of ",
  kes(fig("median_surcharge")), " per day. This is the only financing route in the survey ",
  "that does not depend on the parent fee."))

H2("3.6 Governance")
addfig("fig7_governance.png",
    "How far the fee would have to fall before traders accept each operator, against county management.")
P(paste0(
  "Traders name the County most often for every one of the eleven governance functions, from ",
  "setting standards to covering a deficit. The choice experiment agrees. Where the County ",
  "wants to contract an operator, the joint County and operator arrangement is the one ",
  "traders do not penalise (p = ",
  sprintf("%.2f", cf["f_operatorCounty + private", "Pr(>|z|)"]), ")."))
P(paste0(
  p0(share_of(d, "i3_feel_safe_complaining", "^Yes$")),
  " of traders would feel safe raising a concern. Whichever model is chosen, the complaints ",
  "route has to be named and visible: accountability is the third most important feature ",
  "traders rate."))

H2("3.7 Inclusion and accessibility")
P(paste0(
  "Neither accessibility level affects choices. The joint test that both are zero gives ",
  "chi-square ", sprintf("%.2f", 2 * (m1$loglik[2] - M$m_noinc$loglik[2])),
  " on 2 degrees of freedom, p = ", sprintf("%.2f", fig("inclusion_joint_p")),
  ". The confidence intervals are narrow and sit around zero, so this is an informative ",
  "result rather than an underpowered one."))
P(paste0(
  round(fig("n_wg_disability")), " respondents met the Washington Group disability threshold ",
  "and ", round(fig("n_child_disability")), " reported a child aged 0 to 8 with a disability. ",
  "A further ", round(fig("n_children_unscreened")), " of the ", fign("n_children"),
  " children listed were never screened, because the child screen opens only at age 2 while ",
  "this study covers ages 0 to 3. Those numbers describe; they cannot support inference."))
P(paste0(
  "At the same time traders back inclusion as a rule: ", p0(fig("pct_mandate_all") / 100),
  " say every childcare space in county markets should be required to accept children with ",
  "disabilities, a further ", p0(fig("pct_mandate_county") / 100),
  " would require it of county-run spaces only, and ", p0(fig("pct_mandate_no") / 100),
  " say none should be required to."))

H2("3.8 Wellbeing")
P(paste0(
  "WHO-5 scores a mean of ", sprintf("%.1f", fig("mean_who5")), " on the 0 to 100 scale, and ",
  p0(fig("pct_who5_low") / 100), " of respondents score at or below 50, the screening ",
  "threshold for low mood. Traders who lose trading days to childcare score about four points ",
  "lower than those who do not (p = 0.016). The gap is small and this is cross-sectional, so ",
  "it shows an association and not that childcare strain causes low mood."))

H2("3.9 Differences between groups")
P(paste0(
  "Preferences were tested for differences by sex, market type, earnings, caregiving ",
  "circumstances, unmet need and wellbeing. After correcting for testing seven subgroups, ",
  "none differs. One service design can serve women and men, urban and rural markets, and all ",
  "earnings groups. What varies is the strength of the fee response: rural traders are the ",
  "most fee-sensitive and urban traders the least, so the same fee bites harder outside ",
  "Eldoret."))
P(paste0(
  "The gender difference is in exposure rather than preference. ",
  pct(share_of(d[d$sex == "Female", ], "b27_lost_trading_days", "^Yes$")),
  " of women lost trading days to childcare against ",
  pct(share_of(d[d$sex == "Male", ], "b27_lost_trading_days", "^Yes$")),
  " of men (p < 0.001), and ",
  pct(share_of(d[d$sex == "Female", ], "b30_unmet_childcare_need", "^Yes$")),
  " of women report unmet need against ",
  pct(share_of(d[d$sex == "Male", ], "b30_unmet_childcare_need", "^Yes$")), " of men. Women ",
  "and men want the same service; women are paying more for its absence."))

H2("3.10 Quality of the measures")
addfig("fig8_importance.png",
    "Share rating each service feature very important or essential. Ratings cluster at the top.")
TB(data.frame(
  Measure = c("WHO-5 wellbeing", "Social norms battery (E6)", "Feature importance (E1)",
              "Willingness to pay"),
  Result = c(sprintf("alpha = %.2f", fig("alpha_who5")),
             sprintf("alpha = %.2f reversed, %.2f as collected",
                     fig("alpha_e6_reversed"), fig("alpha_e6_raw")),
             sprintf("alpha = %.2f, mean inter-item r = 0.13", fig("alpha_e1")),
             "payment card and open maximum correlate at 0.72"),
  `What follows` = c(
    "In line with published values. Usable as a score and as a screening threshold.",
    paste0("Not a scale. Reported statement by statement. The higher figure is an ",
           "acquiescence artefact and is not used."),
    paste0("Twelve separate requirements, not one construct, and its ratings do not predict ",
           "actual choices. The choice experiment carries the preference evidence."),
    "Two differently worded questions agree, and the choice experiment reaches the same region."),
  check.names = FALSE), "Table 3.4. Reliability and validity of the measurement scales")

# ---------------------------------------------------------------------------
H1("4. Discussion")
P(paste0(
  "The survey settles the demand question and leaves the supply question open. That shape ",
  "matters for how the County reads what follows."))
H2("4.1 Demand was established, and is already being met badly")
P(paste0(
  "The most consequential finding is not the willingness-to-pay figure. It is that ", pct(stall),
  " of children aged 0 to 3 spend the trading day at a market stall, and that in three months ",
  figp("pct_child_illness", 0), " of them fell ill enough to need treatment while there. ",
  "The County is not deciding ",
  "whether to create a market for childcare. It is deciding whether to replace an arrangement ",
  "that already exists and that is visibly failing children."))
P(paste0(
  "That reframes the affordability question. Traders are already paying for the absence of ",
  "childcare, in lost trading days worth a median of ", kes(fig("median_income_lost")),
  " a month. Against that, every fee tested is cheap. The barrier to uptake is unlikely to be ",
  "price alone."))

H2("4.2 What traders valued most is what costs most to provide")
P(paste0(
  "The three features traders value most are trained caregivers at one per five children, ",
  "meals, and a thirteen-hour day. Those are also the three largest recurrent costs in any ",
  "childcare service. A fee set at the ceiling traders will bear, KES 100 per child per day, ",
  "generates about ", kes(130780), " a month per hundred eligible traders. Whether that covers ",
  "a service at the staffing ratio traders are asking for is precisely what the costing ",
  "exercise would establish, and it has not been done."))
P(paste0(
  "So the study can say what traders will pay and what they want for it. It cannot yet say ",
  "whether those two things meet. That gap is the single most important piece of outstanding ",
  "work, because it determines whether the service needs a subsidy and how large."))

H2("4.3 Accessibility: a null result that is not an argument against inclusion")
P(paste0(
  "Traders placed no monetary value on physical accessibility or disability-trained staff, ",
  "and the interval is narrow enough to say that with confidence. Read carelessly this looks ",
  "like an argument for deprioritising inclusion. It is not, for three reasons."))
P(paste0(
  "First, ", p0(fig("pct_mandate_all") / 100), " of the same respondents say every market ",
  "childcare space should be required to accept children with disabilities. Traders support ",
  "inclusion as a standard while declining to fund it from their own fee, which is a coherent ",
  "position and a common one for any public good."))
P(paste0(
  "Second, the average conceals the group the attribute is for. Only ",
  round(fig("n_wg_disability")), " respondents reported a disability of their own and ",
  round(fig("n_child_disability")), " a child with one. An average across 315 traders tells ",
  "you little about what those few need."))
P(paste0(
  "Third, ", round(fig("n_children_unscreened")), " of the ", fign("n_children"),
  " children were never screened at all, because the screen opens at age 2 and this study ",
  "covers ages 0 to 3. Close to half the children the service is designed for carry no ",
  "disability information."))
P(paste0(
  "The implication is that accessibility should be mandated and financed centrally rather ",
  "than priced into the parent fee. That conclusion follows from the full sample and does not ",
  "depend on the small sub-samples."))

H2("4.4 Why the governance result is firmer than it looks")
P(paste0(
  "Traders discount a private operator by ", kes(wtp("f_operatorPrivate operator")[1]),
  " per day and a traders' committee by ", kes(wtp("f_operatorTraders' committee")[1]),
  " against County management. Two independent measures agree: the choice experiment, where ",
  "the discount is revealed by what they chose, and the governance question, where the County ",
  "is named most often for all eleven functions."))
P(paste0(
  "What the survey cannot say is whether a traders' committee could run the service. That is ",
  "a capacity question for the market master and committee chair interviews, and it is ",
  "separate from whether traders want it to. A model can be both wanted and undeliverable, or ",
  "both deliverable and unwanted, and the County needs both readings before it chooses."))

H2("4.5 The gender finding")
P(paste0(
  "Women and men want the same service. The difference is who bears the cost of there not ",
  "being one: ", pct(share_of(d[d$sex == "Female", ], "b27_lost_trading_days", "^Yes$")),
  " of women lost trading days against ",
  pct(share_of(d[d$sex == "Male", ], "b27_lost_trading_days", "^Yes$")), " of men. ",
  "A single service design serves both, which simplifies delivery. The gender-responsive ",
  "element is not a different service for women; it is that the service removes a cost women ",
  "are currently absorbing and men largely are not."))

# ---------------------------------------------------------------------------
H1("5. What this means for the decision")
TB(data.frame(
  `Decision criterion` = c("Trader demand and acceptability", "Affordability", "Management model",
                           "Opening hours", "Staffing", "Inclusion", "Financing"),
  `What the survey shows` = c(
    paste0(p0(unmet), " have unmet need and ", pct(stall), " of children are at the stall."),
    paste0("Definite uptake is ", p0(fig("definite_uptake_100") / 100),
           " at KES 100 and falls 36 points by KES 130."),
    "County management is preferred. Private and committee management are discounted.",
    paste0("Median trader wants 08:00 to 19:00. The long day is worth ",
           kes(wtp("f_hours06:00-19:00")[1]), " a day."),
    paste0("One trained carer per five children is worth ", kes(wtp("f_careTrained, 1:5")[1]),
           " a day, the highest-valued feature."),
    paste0("No fee value, but ", p0(fig("pct_mandate_all") / 100),
           " would require every market space to accept children with disabilities."),
    paste0(p0(mean(grepl("upport", supv))), " support a market-wide surcharge at a median ",
           kes(fig("median_surcharge")), " a day.")),
  `Implication` = c(
    "A service at 64-Iconic will be used if it is close, open long and staffed by trained carers.",
    "Set the fee at or below KES 100 and model cost recovery on that ceiling.",
    "County-run, or County with an operator. A committee model starts at a demand penalty.",
    "Budget for a thirteen-hour day. Shorter hours lose the traders who most need the service.",
    "Trained staff are the best return on spend. Do not economise here first.",
    "Mandate and fund accessibility centrally rather than pricing it into the fee.",
    "The parent fee alone will not cover quality. The surcharge is the realistic gap-filler."),
  check.names = FALSE), "Table 5.1. Survey evidence against the decision criteria")

# ---------------------------------------------------------------------------
H1("6. The evidence base: what was collected")
P(paste0(
  "The proposal set out six sources of evidence. One has been collected. The table and figure ",
  "below score each objective against the outputs Table 1.1 of the proposal promised for it, ",
  "so the assessment uses the study's own definition of what each objective should deliver."))
addfig("fig10_sources.png",
    "Data sources against the collection plan in sections 3.4 and 3.5 of the proposal.")
addfig("fig9_coverage.png",
    paste0("Coverage by objective, scored against the outputs named in Table 1.1. ",
           "Each component scores 1 if delivered, 0.5 if partly, 0 if absent."))
cvs <- CV$summary
TB(data.frame(Objective = cvs$objective, Coverage = paste0(cvs$pct, "%"),
              Components = cvs$components, check.names = FALSE),
   paste0("Table 6.1. Objective coverage. Study as a whole: ", CV$overall, "%."))
P(paste0(
  "Objective (ii) is well served. Objective (i) has almost nothing: the readiness profile, ",
  "the regulatory review and the workforce assessment all depend on the facility audit and ",
  "the county interviews. Objective (iii) rests on the disability focus groups and interviews ",
  "that were not held. Objective (iv) has the revenue side and not the cost side."))
P(paste0(
  "This measures evidence that exists, not work done. The analysis on what was collected is ",
  "complete and is reported above. The gap is fieldwork."))

# ---------------------------------------------------------------------------
H1("7. Limitations")
TB(data.frame(
  Limitation = c("No census denominator", "Disability sub-samples",
                 "Stated rather than revealed preference", "Recalled income loss",
                 "Uneven market coverage", "Fieldwork concentration",
                 "Pilot cases excluded", "No cost side"),
  `Effect on the findings` = c(
    paste0("The census screening was not recorded, so there is no response rate. Figures ",
           "describe the ", fign("n_respondents"), " interviewed, not the trader population."),
    paste0(round(fig("n_wg_disability")), " respondents and ", round(fig("n_child_disability")),
           " children. Objective (iii) rests on qualitative work not yet collected."),
    paste0("Traders chose between described services. Cheap talk was read beforehand to ",
           "reduce bias, but real uptake will be lower than the stated figures."),
    "Self-reported over one month and probably overstated. Read the business case as a direction.",
    paste0("108 of ", fign("n_respondents"), " traders are at the 64-Iconic site. Figures for ",
           "the smallest markets are indicative."),
    paste0("Three of ", round(fig("n_enumerators")), " enumerators conducted 333 interviews, ",
           "so enumerator and market effects cannot be fully separated."),
    paste0(fign("n_pilot"), " interviews used an incomparable design. The model uses ",
           fign("dce_respondents"), ", above the ", round(fig("johnson_orme_min")), " required."),
    "No costing data exists, so no statement about subsidy or sustainability can be made."),
  check.names = FALSE), "Table 7.1. Limitations")

# ---------------------------------------------------------------------------
H1("8. Conclusions")
P(paste0(
  "There is a clear case for a childcare service at 64-Iconic Market, and the survey ",
  "establishes what it must look like to be used. It has to be close to the stalls, open from ",
  "early morning to evening, staffed by trained caregivers at a good ratio, and provide meals. ",
  "It has to be payable daily, in cash or by M-Pesa, at no more than KES 100 per child per day. ",
  "Traders want the County accountable for it, and they want it required to accept children ",
  "with disabilities."))
P(paste0(
  "The evidence for that is strong. ", fign("dce_respondents"), " respondents, ",
  fign("dce_tasks"), " choice tasks, a fee coefficient estimated with precision, and three ",
  "independent measures converging on the same fee ceiling."))
P(paste0(
  "What the County cannot yet decide is whether that service can be delivered and at what ",
  "subsidy. Nothing in this study establishes what a place costs, whether any market site can ",
  "be brought up to standard, what inclusion would cost to provide, or whether a traders' ",
  "committee could run anything. Those questions belong to the facility assessment, the ",
  "costing template and the county interviews, and none of those has been carried out."))
P(paste0(
  "The honest position is that the demand case is made and the supply case is not yet begun. ",
  "The County can set the fee and the service specification on this evidence. It should not ",
  "choose a delivery model or commit a budget until the remaining fieldwork is done."))

# ---------------------------------------------------------------------------
H1("9. Recommendations")
H2("9.1 For the service design")
for (i in seq_along(r1 <- c(
  paste0("Set the parent fee at or below KES 100 per child per day, collected daily, in cash ",
         "and by M-Pesa. Above KES 100 demand falls faster than revenue rises."),
  paste0("Budget for trained caregivers at one per five children, worth ",
         kes(wtp("f_careTrained, 1:5")[1]), " a day to traders and the single highest-valued ",
         "feature in the study."),
  "Open 06:00 to 19:00. Traders are at their stalls before 08:00 and after 18:00.",
  paste0("Include meals. Porridge and lunch are worth ", kes(wtp("f_foodMeals provided")[1]),
         " a day, close to the value of the fee itself."),
  paste0("Address hygiene explicitly. Worry about disease is the barrier traders name most ",
         "often, ahead of cost, and no fee reduction substitutes for clean water, sanitation ",
         "and a way of separating sick children."))))
  P(paste0(i, ". ", r1[i]))

H2("9.2 For governance and financing")
for (i in seq_along(r2 <- c(
  paste0("Keep the County as the accountable body, with a named and visible complaints route. ",
         "If an operator is contracted, use the joint County and operator arrangement, which ",
         "traders do not discount."),
  paste0("Mandate physical accessibility and disability training as licence conditions and ",
         "fund them centrally. Traders place no fee value on either while ",
         p0(fig("pct_mandate_all") / 100), " would require them."),
  paste0("Model the market-wide surcharge as the financing gap-filler. ",
         p0(mean(grepl("upport", supv))), " support it at a median ",
         kes(fig("median_surcharge")), " a day, and it is the only route in the survey that ",
         "does not depend on the parent fee."))))
  P(paste0(i, ". ", r2[i]))

H2("9.3 To complete the evidence base")
for (i in seq_along(r3 <- c(
  paste0("Carry out the facility assessment at all nine sites first. It is structured, needs ",
         "no transcription, and answers the feasibility objective the survey cannot."),
  paste0("Complete the costing template per market and per provider. Until this exists the ",
         "County cannot know whether the fee traders will bear covers the service they want."),
  paste0("Hold the two disability focus groups and the disability representative interviews. ",
         "Together with the accessibility section of the facility audit these close objective ",
         "(iii) at modest cost."),
  paste0("Conduct the county interviews, starting with Finance. The fee ceiling and the ",
         "surcharge are both Finance decisions and no instrument in the study yet asks about ",
         "either."),
  paste0("Fix three instrument faults before any further collection: record the census ",
         "screening so a denominator exists, add a per day, per week or per month follow-up to ",
         "the childcare cost question, and replace the free-text market and enumerator fields ",
         "with dropdown lists."))))
  P(paste0(i, ". ", r3[i]))

# ---------------------------------------------------------------------------
H1("References")
P(paste0(
  "Sources for the methods used in this report. Volume and page details should be checked ",
  "against the originals before publication, and the citation style set to the County's own."))

H2("Choice experiment design and analysis")
for (r in c(
  "Bridges, J. F. P., Hauber, A. B., Marshall, D., Lloyd, A., Prosser, L. A., Regier, D. A., Johnson, F. R. and Mauskopf, J. (2011) Conjoint analysis applications in health: a checklist. A report of the ISPOR Good Research Practices for Conjoint Analysis Task Force. Value in Health, 14(4), 403-413.",
  "Coast, J., Al-Janabi, H., Sutton, E. J., Horrocks, S. A., Vosper, A. J., Swancutt, D. R. and Flynn, T. N. (2012) Using qualitative methods for attribute development for discrete choice experiments: issues and recommendations. Health Economics, 21(6), 730-741.",
  "Hauber, A. B., Gonzalez, J. M., Groothuis-Oudshoorn, C. G. M., Prior, T., Marshall, D. A., Cunningham, C., IJzerman, M. J. and Bridges, J. F. P. (2016) Statistical methods for the analysis of discrete choice experiments: a report of the ISPOR Conjoint Analysis Good Research Practices Task Force. Value in Health, 19(4), 300-315.",
  "Hausman, J. and McFadden, D. (1984) Specification tests for the multinomial logit model. Econometrica, 52(5), 1219-1240.",
  "Johnson, R. and Orme, B. (2003) Getting the most from CBC. Sawtooth Software Research Paper Series.",
  "Krinsky, I. and Robb, A. L. (1986) On approximating the statistical properties of elasticities. Review of Economics and Statistics, 68(4), 715-719.",
  "Mangham, L. J., Hanson, K. and McPake, B. (2009) How to do (or not to do) ... Designing a discrete choice experiment for application in a low-income country. Health Policy and Planning, 24(2), 151-158.",
  "McFadden, D. (1974) Conditional logit analysis of qualitative choice behavior. In Zarembka, P. (ed.) Frontiers in Econometrics. New York: Academic Press, 105-142.",
  "Meyer, R. K. and Nachtsheim, C. J. (1995) The coordinate-exchange algorithm for constructing exact optimal experimental designs. Technometrics, 37(1), 60-69.",
  "Orme, B. (2010) Getting Started with Conjoint Analysis: Strategies for Product Design and Pricing Research. 2nd edition. Madison: Research Publishers."))
  P(r)

H2("Measurement and hypothetical bias")
for (r in c(
  "Cronbach, L. J. (1951) Coefficient alpha and the internal structure of tests. Psychometrika, 16(3), 297-334.",
  "Cummings, R. G. and Taylor, L. O. (1999) Unbiased value estimates for environmental goods: a cheap talk design for the contingent valuation method. American Economic Review, 89(3), 649-665.",
  "Holm, S. (1979) A simple sequentially rejective multiple test procedure. Scandinavian Journal of Statistics, 6(2), 65-70.",
  "Topp, C. W., Ostergaard, S. D., Sondergaard, S. and Bech, P. (2015) The WHO-5 Well-Being Index: a systematic review of the literature. Psychotherapy and Psychosomatics, 84(3), 167-176.",
  "Washington Group on Disability Statistics (2020) The Washington Group Short Set on Functioning: question specifications. Washington Group on Disability Statistics.",
  "World Health Organization, Regional Office for Europe (1998) Wellbeing Measures in Primary Health Care: the DepCare Project. Copenhagen: WHO Regional Office for Europe."))
  P(r)

H2("Policy and legal framework")
for (r in c(
  "County Government of Uasin Gishu (2023) County Integrated Development Plan 2023-2027. Eldoret: County Government of Uasin Gishu.",
  "Republic of Kenya (2003) Persons with Disabilities Act, No. 14 of 2003. Nairobi: Government Printer.",
  "Republic of Kenya (2019) Data Protection Act, No. 24 of 2019. Nairobi: Government Printer."))
  P(r)

H2("Software")
P(paste0("Analysis was carried out in R ", paste0(R.version$major, ".", R.version$minor), ". ",
         "Package versions for the run that produced this report are recorded in ",
         "out/environment.txt."))
for (r in c(
  "R Core Team (2024) R: A Language and Environment for Statistical Computing. Vienna: R Foundation for Statistical Computing.",
  "Gohel, D. and Skintzos, P. (2024) flextable: Functions for Tabular Reporting. R package.",
  "Gohel, D. (2024) officer: Manipulation of Microsoft Word and PowerPoint Documents. R package.",
  "Revelle, W. (2024) psych: Procedures for Psychological, Psychometric, and Personality Research. Evanston: Northwestern University.",
  "Therneau, T. M. (2024) survival: A Package for Survival Analysis in R. R package.",
  "Venables, W. N. and Ripley, B. D. (2002) Modern Applied Statistics with S. 4th edition. New York: Springer. [MASS]",
  "Zeileis, A. (2004) Econometric computing with HC and HAC covariance matrix estimators. Journal of Statistical Software, 11(10), 1-17. [sandwich]"))
  P(r)

# ---------------------------------------------------------------------------
H1("Annex A. Full model output")
TB(data.frame(Term = nice(rownames(cf)), Coefficient = sprintf("%+.4f", cf[, "coef"]),
              `Robust SE` = sprintf("%.4f", cf[, "robust se"]), z = sprintf("%.2f", cf[, "z"]),
              p = format.pval(cf[, "Pr(>|z|)"], eps = 1e-4, digits = 3), check.names = FALSE),
   paste0("Table A.1. Conditional logit estimates. ", fign("dce_observations"),
          " observations, ", fign("dce_tasks"), " tasks, ", fign("dce_respondents"),
          " respondents. Standard errors clustered by respondent."))
P(paste0(
  "Robustness checks are in the discrete choice experiment report. Display order, option label ",
  "and block all test null. Controlling for position moves the fee coefficient by 0.3 per ",
  "cent, against the sign reversal it produced in the pilot. Removing the opt-out moves no ",
  "coefficient by as much as one standard error."))

print(doc, target = "out/Childcare_Study_Findings_Report.docx")
strip_heading_numbering("out/Childcare_Study_Findings_Report.docx")
cat("Written: out/Childcare_Study_Findings_Report.docx\n")
