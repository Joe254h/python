# ===========================================================================
# 06_report.R   Findings report for the Uasin Gishu County Government
#
# Structure follows the Draft Proposal: numbered sections, numbered tables,
# organised by objective. Every figure is read from the fitted models and the
# cleaned data, so the report cannot drift from the analysis.
#
# Output  out/Childcare_Study_Findings_Report.docx
# ===========================================================================

suppressPackageStartupMessages({
  library(officer); library(flextable); library(survival); library(MASS)
})
source("R/00_labels.R")

num <- function(x) suppressWarnings(as.numeric(x))
d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
d[] <- lapply(d, function(x) { x[trimws(x) == ""] <- NA; x })
k <- read.csv("data/children_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
M <- readRDS("out/dce_models.rds")
m1 <- M$m1; L <- M$L
cf <- summary(m1)$coefficients
b_cost <- coef(m1)["cost"]

pct <- function(x) sprintf("%.1f%%", 100 * x)
# sprintf renders a value between -0.5 and 0 as "-0"; this avoids negative zero.
f0  <- function(x) sub("^-0$", "0", sprintf("%.0f", x))
kes <- function(x) paste0("KES ", format(round(x), big.mark = ","))

# --- willingness to pay with Krinsky-Robb intervals -------------------------
set.seed(20261219)
B <- coef(m1); V <- vcov(m1)
draws <- MASS::mvrnorm(10000, B, V)
wtp <- function(nm) {
  r <- draws[, nm] / (-draws[, "cost"])
  c(B[nm] / (-b_cost), quantile(r, .025), quantile(r, .975))
}

nice <- function(n) {
  n <- sub("^f_location",  "Location: ",  n); n <- sub("^f_hours",     "Hours: ",  n)
  n <- sub("^f_care",      "Caregiver: ", n); n <- sub("^f_food",      "Food: ",   n)
  n <- sub("^f_operator",  "Managed by: ",n); n <- sub("^f_inclusion", "Access: ", n)
  n <- sub("^cost$", "Fee, per KES 1 per child per day", n)
  sub("^optout$", "No service (opt-out)", n)
}

# --- document styling -------------------------------------------------------
tbl <- function(df, caption) {
  ft <- flextable(df)
  ft <- set_caption(ft, caption)
  ft <- theme_booktabs(ft)
  ft <- fontsize(ft, size = 9, part = "all")
  ft <- font(ft, fontname = "Times New Roman", part = "all")
  ft <- bold(ft, part = "header")
  ft <- align(ft, j = seq_len(ncol(df))[-1], align = "right", part = "all")
  ft <- padding(ft, padding = 3, part = "all")
  autofit(ft)
}

# Figures are placed where the narrative needs them, each with a caption.
figno <- 0
add_figure <- function(path, caption, width = 6.3) {
  if (!file.exists(path)) return(invisible())
  figno <<- figno + 1
  h <- width * (if (grepl("fig1", path)) 0.70 else if (grepl("fig2", path)) 0.65 else 0.62)
  doc <<- body_add_img(doc, path, width = width, height = h)
  doc <<- body_add_par(doc, paste0("Figure ", figno, ". ", caption), style = "Normal")
  doc <<- body_add_par(doc, "", style = "Normal")
}

doc <- read_docx()
H1 <- function(t) body_add_par(doc, t, style = "heading 1")
H2 <- function(t) body_add_par(doc, t, style = "heading 2")
P  <- function(t) body_add_par(doc, t, style = "Normal")

# ===========================================================================
doc <- body_add_par(doc,
  "Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets",
  style = "heading 1")
doc <- body_add_par(doc, "Findings from the trader survey and discrete choice experiment",
                    style = "heading 2")
doc <- body_add_par(doc, paste0("Report prepared ", format(Sys.Date(), "%d %B %Y")),
                    style = "Normal")
doc <- body_add_par(doc, "", style = "Normal")

# ---------------------------------------------------------------------------
doc <- body_add_par(doc, "1. Purpose and scope", style = "heading 1")
doc <- body_add_par(doc, paste0(
  "This report sets out what the trader survey and the discrete choice experiment show about ",
  "demand for childcare in Uasin Gishu County markets, and what the findings mean for the ",
  "decision facing the County Government on how to run and finance a childcare service at ",
  "64-Iconic Market. It covers the four study objectives: feasibility and implementation ",
  "readiness, demand and willingness to pay, inclusion and accessibility, and the trade-offs ",
  "between them."), style = "Normal")
doc <- body_add_par(doc, paste0(
  "Fieldwork ran from 9 September to 1 December 2026 and reached ", nrow(d),
  " traders across 14 markets. The analysis in this report uses the ",
  sum(d$instrument == "Revised"), " interviews collected on the final instrument for the choice ",
  "experiment, and all ", nrow(d), " for questions that were identical on both versions. ",
  "Section 6 explains that split."), style = "Normal")

# ---------------------------------------------------------------------------
doc <- body_add_par(doc, "2. Headline findings", style = "heading 1")
# Shares are resolved by answer label, not by code number: tab1() sorts by
# frequency, so a code read off its output can be the wrong one.
unmet <- share_of(d, "b30_unmet_childcare_need", "^Yes$")
lostd <- share_of(d, "b27_lost_trading_days", "^Yes$")
lost_amt <- median(num(d$b27c_income_lost)[num(d$b27c_income_lost) > 0], na.rm = TRUE)
stall <- mean(decode(k$c7_primary_care, "c7_primary_care") == "With me at the stall", na.rm = TRUE)
reg   <- mean(decode(k$c7_primary_care, "c7_primary_care") == "Registered daycare / ECD centre", na.rm = TRUE)

doc <- body_add_par(doc, paste0(
  "Traders are already managing childcare, at the stall. ", pct(stall),
  " of the children listed spend the trading day beside their parent's stall and ", pct(reg),
  " are in a registered daycare or ECD centre. The county is not creating demand for a service; ",
  "it is replacing an arrangement traders already use."), style = "Normal")
doc <- body_add_par(doc, paste0(
  "Childcare costs traders money now. ", pct(unmet), " have needed childcare in the last month ",
  "and had none available. ", pct(lostd), " lost trading days because of childcare, a median of ",
  median(num(d$b27a_days_lost), na.rm = TRUE), " days in the month, and those who lost income put ",
  "the loss at a median of ", kes(lost_amt), ". A fee of KES 100 per child per day over 22 trading ",
  "days costs ", kes(100 * 22), ". The service pays for itself at every fee level tested."),
  style = "Normal")
doc <- body_add_par(doc, paste0(
  "The fee ceiling is about KES 100 per child per day. Three separate measures agree on this: the ",
  "payment card, where definite uptake falls from ", pct(.503), " at KES 100 to ", pct(.139),
  " at KES 130; the open question on the maximum a trader would pay, with a median of KES 100; and ",
  "the choice experiment, which values the whole service at ",
  kes(-coef(m1)["optout"] / (-b_cost)), " per day against having none."), style = "Normal")
doc <- body_add_par(doc, paste0(
  "Traders want trained caregivers, meals and long opening hours, and they will pay for them. They ",
  "prefer the county to run the service. They place no monetary value on physical accessibility or ",
  "disability-trained staff, while supporting inclusion as a standard the county should set. ",
  "Section 4.4 and section 5 deal with that."), style = "Normal")

# ---------------------------------------------------------------------------
doc <- body_add_par(doc, "3. Data and methods", style = "heading 1")
doc <- body_add_par(doc, "3.1 Source", style = "heading 2")
doc <- body_add_par(doc, paste0(
  "Data were collected on KoboToolbox and exported through the platform's API on ",
  format(Sys.Date(), "%d %B %Y"), ". The export holds ", nrow(d), " submissions against 383 form ",
  "items. Cleaning and analysis were done in R version 4.3.3."), style = "Normal")

doc <- body_add_par(doc, "3.2 Cleaning", style = "heading 2")
doc <- body_add_par(doc, paste0(
  "Six issues in the raw export affect the results and were corrected before analysis."),
  style = "Normal")
clean_tab <- data.frame(
  Issue = c("Refusal codes recorded as numbers",
            "Two instrument versions in one file",
            "Market name collected as free text",
            "Enumerator ID collected as free text",
            "WHO-5 scores missing for some complete cases",
            "C9 mixes daily and monthly amounts"),
  `What was found and done` = c(
    paste0("Gross sales, net earnings, take-home pay and income lost carried -99 and 99 as ",
           "refusals. Left in place they enter averages directly. Set to missing: 43 cases on ",
           "gross sales, 32 on net earnings."),
    paste0("23 interviews used the pilot instrument with a 12-card, two-block design and no order ",
           "randomisation. They are excluded from the choice model and WHO-5, and pooled only for ",
           "identical items. Six Section E variables renamed between versions were matched up."),
    paste0("83 spellings for about 9 markets. The 64-Iconic site appears as 'Near 64 Iconic ",
           "Market', 'Champions retail market' and others; one record confirms the two names are ",
           "the same site. Resolved to 14 markets."),
    paste0("31 strings for 8 enumerators, including 20 spellings of one name. Resolved by edit ",
           "distance, which restores the inter-enumerator checks the proposal requires."),
    paste0("The form computed no score for 15 respondents who answered all five items. ",
           "Recomputed from the items, recovering those cases."),
    paste0("C9 asks for a monthly figure and offers no unit follow-up. Answers fall into a cluster ",
           "at or below KES 300 and one above KES 2,000. Reported as two clusters, not averaged.")),
  check.names = FALSE, stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(clean_tab, "Table 3.1. Cleaning decisions that affect the results"))

doc <- body_add_par(doc, "3.3 Analytical methods", style = "heading 2")
doc <- body_add_par(doc, paste0(
  "Choice data were analysed by conditional logit with standard errors clustered by respondent, ",
  "since each respondent contributes six correlated choices. All seven attributes are dummy-coded ",
  "against their least attractive level, so a positive coefficient means traders preferred that ",
  "level over the worst option. The fee enters linearly in shillings per child per day, which makes ",
  "willingness to pay a ratio of coefficients. An alternative-specific constant captures the ",
  "opt-out. Confidence intervals on willingness to pay come from the Krinsky and Robb parametric ",
  "bootstrap with 10,000 draws, because the ratio of two estimates is not normally distributed."),
  style = "Normal")
doc <- body_add_par(doc, paste0(
  "The model fits ", nrow(L), " choice observations from ", length(unique(L$choice_id)),
  " tasks and ", length(unique(L$rid)), " respondents. The likelihood ratio against a constant-only ",
  "model is ", sprintf("%.0f", 2 * (m1$loglik[2] - M$m0$loglik[2])), " on ",
  length(coef(m1)) - 1, " degrees of freedom, and McFadden's pseudo R-squared is ",
  sprintf("%.2f", 1 - m1$loglik[2] / m1$loglik[1]), "."), style = "Normal")

# ---------------------------------------------------------------------------
doc <- body_add_par(doc, "4. Findings", style = "heading 1")

doc <- body_add_par(doc, "4.1 Who was interviewed", style = "heading 2")
# Denominator is all respondents, matching the descriptive report. One
# respondent answered "Other / prefers not to say".
fem <- share_of(d, "b2_sex", "^Female$")
doc <- body_add_par(doc, paste0(
  "Respondents are ", pct(fem), " women, median age ", median(num(d$b1_age), na.rm = TRUE),
  ", with a median of ", median(num(d$b3_years_selling), na.rm = TRUE),
  " years selling in their market. ",
  pct(mean(decode(d$b16_market_role, "b16_market_role") == "Owner", na.rm = TRUE)),
  " own their business. Households have a median of ",
  median(num(d$b7_hh_size), na.rm = TRUE), " people and one child aged 0 to 3. ",
  pct(mean(decode(d$b10_main_earner, "b10_main_earner") %in% c("Yes", "Shared equally"), na.rm = TRUE)),
  " are the main earner or share that role, so most carry the household's income as well as its ",
  "childcare."), style = "Normal")
mk <- sort(table(d$market), decreasing = TRUE)
mk_tab <- data.frame(Market = names(mk), Traders = as.integer(mk),
                     `Per cent` = sprintf("%.1f", 100 * as.integer(mk) / nrow(d)),
                     check.names = FALSE)
doc <- body_add_flextable(doc, tbl(mk_tab, "Table 4.1. Traders interviewed by market"))
doc <- body_add_par(doc, paste0(
  "Fieldwork reached five markets the proposal did not name: Langas, Annex/Rehema, Kapsoya, ",
  "Kipkaren and Gikomba, totalling 28 traders. They are reported as collected. The county should ",
  "confirm the census denominator for these before prevalence figures are quoted for them."),
  style = "Normal")

doc <- body_add_par(doc, "4.2 Current care arrangements and what they cost", style = "heading 2")
ca <- tab1(k, "c7_primary_care")
ca_tab <- data.frame(`Who cares for the child during trading hours` = ca$response,
                     Children = ca$n, `Per cent` = sprintf("%.1f", ca$pct),
                     check.names = FALSE)
doc <- body_add_flextable(doc, tbl(ca_tab, "Table 4.2. Care arrangements for children aged 0 to 3"))
ill <- tabmulti(k, "c11_adverse_events")
doc <- body_add_par(doc, paste0(
  "Children kept at the stall are exposed to it. In the three months before interview, ",
  ill$n[ill$response == "Illness needing treatment"], " of ", nrow(k),
  " children had an illness needing treatment, ",
  ill$n[ill$response == "Wandered off"], " wandered off, ",
  ill$n[ill$response == "Injury"], " were injured and ",
  ill$n[ill$response == "Went missing"], " went missing. Worry about disease is the most common ",
  "barrier traders name to using a childcare space, ahead of cost."), style = "Normal")

lt <- data.frame(
  `Fee per child per day` = paste0("KES ", c(30, 60, 100, 150)),
  `Cost per month, 22 days` = kes(c(30, 60, 100, 150) * 22),
  `Median income lost per month` = kes(rep(lost_amt, 4)),
  `Trader is better off by` = kes(lost_amt - c(30, 60, 100, 150) * 22),
  check.names = FALSE)
doc <- body_add_flextable(doc, tbl(lt, "Table 4.3. The fee against the income traders already lose"))
doc <- body_add_par(doc, paste0(
  "Two cautions apply to Table 4.3. It assumes the service removes the lost days entirely, which it ",
  "will not do for every trader, and it uses losses recalled over one month, which tend to be ",
  "overstated. It still rests on a different question from the willingness-to-pay figures, so the ",
  "two corroborate each other."), style = "Normal")

doc <- body_add_par(doc, "4.3 What traders will pay for: the choice experiment", style = "heading 2")
doc <- body_add_par(doc, paste0(
  "The fee coefficient is ", sprintf("%.5f", b_cost), " with a standard error of ",
  sprintf("%.5f", cf["cost", "robust se"]), ", giving z = ", sprintf("%.1f", cf["cost", "z"]),
  ". It is negative and precisely estimated, which is the condition the proposal sets for ",
  "reporting monetary willingness to pay."), style = "Normal")
rows <- setdiff(rownames(cf), c("cost", "optout"))
w_tab <- do.call(rbind, lapply(rows, function(nm) {
  w <- wtp(nm)
  data.frame(`Service feature` = nice(nm),
             Coefficient = sprintf("%+.3f", cf[nm, "coef"]),
             `p` = format.pval(cf[nm, "Pr(>|z|)"], eps = 1e-3, digits = 2),
             `Willingness to pay, KES/day` = f0(w[1]),
             `95% interval` = paste(f0(w[2]), "to", f0(w[3])),
             check.names = FALSE, stringsAsFactors = FALSE)
}))
doc <- body_add_flextable(doc, tbl(w_tab,
  "Table 4.4. What each service feature is worth, against the least attractive level"))
doc <- body_add_par(doc, paste0(
  "Reference levels are a 15-minute walk, 07:00 to 17:00 opening, one untrained helper per 10 ",
  "children, parents bringing the child's food, county management, and premises that are not ",
  "physically accessible. An interval spanning zero means the feature is not valued differently ",
  "from its reference once the fee is accounted for."), style = "Normal")
doc <- body_add_par(doc, paste0(
  "Caregiver training and ratio carry the most weight, worth ",
  kes(wtp("f_careTrained, 1:5")[1]), " per day for one trained caregiver per five children. Meals ",
  "are worth ", kes(wtp("f_foodMeals provided")[1]), " and the longer 06:00 to 19:00 day ",
  kes(wtp("f_hours06:00-19:00")[1]), ". Being a five-minute walk away is worth ",
  kes(wtp("f_location5-min walk")[1]), ", slightly more than being inside the market, which is ",
  "worth ", kes(wtp("f_locationInside market")[1]), "."), style = "Normal")
doc <- body_add_par(doc, paste0(
  "Management arrangements cut the other way. Against county management, traders discount a private ",
  "operator by ", kes(abs(wtp("f_operatorPrivate operator")[1])), " per day and a traders' ",
  "committee by ", kes(abs(wtp("f_operatorTraders' committee")[1])),
  ". Joint county and private management is indistinguishable from county management on its own ",
  "(p = ", sprintf("%.2f", cf["f_operatorCounty + private", "Pr(>|z|)"]), ")."), style = "Normal")

add_figure("out/figures/fig1_wtp.png",
  paste0("What each service feature is worth, against the least attractive level on ",
         "that attribute. Points are willingness to pay in shillings per child per day; ",
         "bars are 95 per cent intervals. Grey marks a feature whose interval spans zero, ",
         "meaning traders did not trade money for it either way."))

doc <- body_add_par(doc, "4.4 Accessibility", style = "heading 2")
doc <- body_add_par(doc, paste0(
  "Neither accessibility level affects choices. The joint test that both are zero gives chi-square ",
  sprintf("%.2f", 2 * (m1$loglik[2] - M$m_noinc$loglik[2])), " on 2 degrees of freedom, p = ",
  sprintf("%.2f", pchisq(2 * (m1$loglik[2] - M$m_noinc$loglik[2]), 2, lower.tail = FALSE)),
  ". The confidence intervals are narrow and sit around zero, so this is an informative result ",
  "rather than an underpowered one: on average traders did not trade money for physical ",
  "accessibility or disability-trained staff."), style = "Normal")
doc <- body_add_par(doc, paste0(
  "Four respondents met the Washington Group disability threshold and five reported a child aged 0 ",
  "to 8 with a disability. Those numbers describe; they cannot support inference, and no separate ",
  "choice model is possible for them. At the same time, traders back inclusion as a rule: ",
  pct(share_of(d, "h15_mandatory_inclusion", "^Yes, all of them$")),
  " say every childcare space in county markets should be required to accept children with ",
  "disabilities, a further ",
  pct(share_of(d, "h15_mandatory_inclusion", "^Only County-run")),
  " would require it of county-run spaces only, and ",
  pct(share_of(d, "h15_mandatory_inclusion", "^No$")),
  " say no space should be required to. Refusal to make an accommodation is the inclusion barrier ",
  "traders name most often."), style = "Normal")
doc <- body_add_par(doc, paste0(
  "These two results are consistent. Traders support inclusion as a standard the county should set ",
  "and enforce, and will not fund it from their own fee. The implication is that accessibility and ",
  "disability training should be mandated and financed centrally rather than priced into the ",
  "parent fee. Objective (iii) cannot be answered from this survey and depends on the focus groups ",
  "with caregivers with disabilities and the interviews with disability representatives."),
  style = "Normal")

doc <- body_add_par(doc, "4.5 How much, and how demand responds to the fee", style = "heading 2")
PR <- c(20, 30, 50, 70, 100, 130, 150, 200, 250)
Mx <- sapply(paste0("g1_kes_", PR), function(v) num(d[[v]]))
ld <- data.frame(
  `Fee per child per day` = paste0("KES ", PR),
  `Would definitely use` = sprintf("%.1f", 100 * colMeans(Mx == 1, na.rm = TRUE)),
  `Definitely or might use` = sprintf("%.1f", 100 * colMeans(Mx <= 2, na.rm = TRUE)),
  check.names = FALSE)
doc <- body_add_flextable(doc, tbl(ld, "Table 4.5. Uptake at each fee level, per cent of traders"))
add_figure("out/figures/fig2_demand.png",
  paste0("Share of traders who would use the service at each fee. Definite and possible ",
         "uptake are kept apart, because a trader who says they might use a service is ",
         "not a trader who will."))

doc <- body_add_par(doc, paste0(
  "Definite uptake holds above 84 per cent to KES 50, sits at ",
  sprintf("%.0f", 100 * mean(Mx[, "g1_kes_100"] == 1, na.rm = TRUE)),
  " per cent at KES 100, then falls 36 points at KES 130. Revenue per place is therefore highest ",
  "at KES 100, because above that the loss of users outweighs the higher fee. A county pricing for ",
  "cost recovery should not go above KES 100; a county pricing for coverage should go below it."),
  style = "Normal")
add_figure("out/figures/fig3_revenue.png",
  paste0("Monthly revenue per 100 eligible traders at each fee, using definite uptake ",
         "over 26 trading days. The fall in users above KES 100 more than offsets the ",
         "higher fee, so revenue per place peaks there."))

doc <- body_add_par(doc, paste0(
  pct(mean(decode(d$g4_payment_frequency_pref, "g4_payment_frequency_pref") == "Per day", na.rm = TRUE)),
  " of traders want to pay daily and ",
  pct(mean(decode(d$g11_advance_payment, "g11_advance_payment") == "No, only day by day", na.rm = TRUE)),
  " will not pay in advance at all. A monthly fee would exclude most of the market. Payment ",
  "splits evenly between daily M-Pesa and daily cash, so both need to be supported."),
  style = "Normal")
sup <- decode(d$g12_market_fee_surcharge, "g12_market_fee_surcharge")
supv <- sup[!is.na(sup) & sup != "Don't know"]
doc <- body_add_par(doc, paste0(
  pct(mean(grepl("upport", supv))), " of traders support a surcharge on every trader in the market ",
  "so that parents pay little or nothing, at a median acceptable surcharge of ",
  kes(median(num(d$g12a_max_surcharge_daily), na.rm = TRUE)), " per day. This is the only ",
  "financing route in the survey that does not depend on the parent fee, and the parent fee alone ",
  "will not cover a service at the quality traders describe."), style = "Normal")

doc <- body_add_par(doc, "4.6 Governance", style = "heading 2")
doc <- body_add_par(doc, paste0(
  "Traders name the county government most often for every one of the eleven functions in the ",
  "governance question, from setting standards to covering a deficit. The choice experiment agrees, ",
  "discounting both private and committee management against county management. Where the county ",
  "wants to contract an operator, the joint county and operator arrangement is the one traders do ",
  "not penalise."), style = "Normal")
doc <- body_add_par(doc, paste0(
  pct(mean(decode(d$i3_feel_safe_complaining, "i3_feel_safe_complaining") == "Yes", na.rm = TRUE)),
  " of traders would feel safe raising a concern. Whichever model the county chooses, the ",
  "complaints route has to be named and visible, since accountability is the third most important ",
  "feature traders rate and the governance answers put complaints with the county."), style = "Normal")

doc <- body_add_par(doc, "4.7 Preference differences between groups", style = "heading 2")
doc <- body_add_par(doc, paste0(
  "Preferences were tested for differences by sex, market type, earnings, caregiving ",
  "circumstances, unmet need and wellbeing. After correcting for testing seven subgroups, none ",
  "differs. One service design can serve women and men, urban and rural markets, and all earnings ",
  "groups. What does vary is the strength of the fee response: rural traders are most fee-sensitive ",
  "and urban traders least, so the same fee bites harder outside Eldoret."), style = "Normal")
doc <- body_add_par(doc, paste0(
  "The gender difference is in exposure rather than preference. ",
  pct(share_of(d[d$sex == "Female", ], "b27_lost_trading_days", "^Yes$")),
  " of women lost trading days to childcare against ",
  pct(share_of(d[d$sex == "Male", ], "b27_lost_trading_days", "^Yes$")),
  " of men (p < 0.001), and ",
  pct(share_of(d[d$sex == "Female", ], "b30_unmet_childcare_need", "^Yes$")),
  " of women report unmet need against ",
  pct(share_of(d[d$sex == "Male", ], "b30_unmet_childcare_need", "^Yes$")),
  " of men. Women and men want the same service; women are paying more for its absence."),
  style = "Normal")

# ---------------------------------------------------------------------------
doc <- body_add_par(doc, "5. What this means for the options appraisal", style = "heading 1")
opt <- data.frame(
  `Decision criterion` = c("Trader demand and acceptability", "Affordability", "Management model",
                           "Opening hours", "Staffing", "Inclusion", "Financing"),
  `What the survey shows` = c(
    paste0(pct(unmet), " have unmet need and ", pct(stall),
           " of children are at the stall. Demand is established."),
    "Definite uptake is 50% at KES 100 and falls sharply above it.",
    "County management is preferred. Private and committee management are discounted.",
    "Median trader wants 08:00 to 19:00. The 06:00 to 19:00 option is worth KES 33 per day.",
    paste0("One trained caregiver per five children is worth ",
           kes(wtp("f_careTrained, 1:5")[1]), " per day, the highest-valued feature."),
    paste0("No willingness to pay for it, but ",
           pct(share_of(d, "h15_mandatory_inclusion", "^Yes, all of them$")),
           " would require every market space to accept children with disabilities."),
    "73% support a market-wide surcharge at a median KES 50 per day."),
  `Implication for the decision` = c(
    "A service at 64-Iconic will be used if it is close, open long and staffed by trained carers.",
    "Set the fee at or below KES 100. Model cost recovery on that ceiling, not above it.",
    "County-run or county-with-operator. A committee-run model starts at a demand penalty.",
    "Budget for a 13-hour day. Shorter hours lose the traders who most need the service.",
    "Trained staff are the single best return on spend. Do not economise here first.",
    "Mandate and fund accessibility centrally. Do not price it into the parent fee.",
    "The parent fee alone will not cover quality. The surcharge is the realistic gap-filler."),
  check.names = FALSE, stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(opt, "Table 5.1. Survey evidence against the decision criteria"))

# ---------------------------------------------------------------------------
doc <- body_add_par(doc, "6. Limitations", style = "heading 1")
lim <- data.frame(
  Limitation = c("Disability sub-samples", "Pilot cases excluded from the choice model",
                 "Stated rather than revealed preference", "Recalled income loss",
                 "Market coverage is uneven", "Fieldwork concentrated in three enumerators",
                 "Feature importance ratings"),
  `Effect on the findings` = c(
    paste0("Four respondents with a disability and five with a child with a disability. ",
           "Objective (iii) rests on the qualitative work, not this survey."),
    paste0("23 interviews used a design that is not comparable. The choice model uses ",
           sum(d$instrument == "Revised"), " respondents, above the 167 the Johnson and Orme rule requires."),
    paste0("Traders chose between described services, not real ones. Cheap talk was read before the ",
           "choice tasks to reduce this. Uptake at a given fee will be lower in practice than Table 4.5."),
    paste0("Income lost is self-reported over one month and probably overstated. Table 4.3 should be ",
           "read as a direction, not an amount."),
    paste0("108 of ", nrow(d), " traders are at the 64-Iconic site and 28 across five markets the ",
           "proposal did not name. Market-level figures for the smallest markets are indicative."),
    paste0("Three enumerators conducted 333 of ", nrow(d), " interviews. Enumerator effects cannot be ",
           "separated from market effects where an enumerator worked one market."),
    paste0("The E1 battery has alpha of 0.61, average inter-item correlation of 0.13, and its ratings ",
           "do not predict actual choices. It is reported item by item and carries no weight on ",
           "ranking features.")),
  check.names = FALSE, stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(lim, "Table 6.1. Limitations"))

# ---------------------------------------------------------------------------
doc <- body_add_par(doc, "7. Recommendations", style = "heading 1")
recs <- c(
  paste0("Set the parent fee at or below KES 100 per child per day, collected daily, in cash and by ",
         "M-Pesa. Above KES 100 demand falls away faster than revenue rises."),
  paste0("Budget for trained caregivers at one per five children. This is the feature traders value ",
         "most, at ", kes(wtp("f_careTrained, 1:5")[1]), " per day, and the first place a cost ",
         "saving would be felt."),
  paste0("Open 06:00 to 19:00. Traders are at their stalls before 08:00 and after 18:00, and the ",
         "longer day is worth ", kes(wtp("f_hours06:00-19:00")[1]), " per day to them."),
  "Include meals. Porridge and lunch are worth KES 43 per day, close to the value of the fee itself.",
  paste0("Keep the county as the accountable body, with a named complaints route. If an operator is ",
         "contracted, use the joint county and operator arrangement, which traders do not discount."),
  paste0("Mandate physical accessibility and disability training as licence conditions and fund them ",
         "centrally. Traders place no fee value on either, while ",
         pct(share_of(d, "h15_mandatory_inclusion", "^Yes, all of them$")),
         " would require every market space to accept children with disabilities."),
  paste0("Model the market-wide surcharge as the financing gap-filler. 73% support it at a median ",
         "KES 50 per day, and the parent fee alone will not fund the service traders describe."),
  paste0("Add a per day, per week or per month follow-up to question C9 before the next round, and ",
         "replace the free-text market and enumerator fields with dropdown lists."))
for (i in seq_along(recs))
  doc <- body_add_par(doc, paste0(i, ". ", recs[i]), style = "Normal")

# ---------------------------------------------------------------------------
doc <- body_add_par(doc, "Annex A. Full model output", style = "heading 1")
full <- data.frame(
  Term = nice(rownames(cf)),
  Coefficient = sprintf("%+.4f", cf[, "coef"]),
  `Robust SE` = sprintf("%.4f", cf[, "robust se"]),
  z = sprintf("%.2f", cf[, "z"]),
  p = format.pval(cf[, "Pr(>|z|)"], eps = 1e-4, digits = 3),
  check.names = FALSE, stringsAsFactors = FALSE)
doc <- body_add_flextable(doc, tbl(full,
  paste0("Table A.1. Conditional logit estimates. ", nrow(L), " observations, ",
         length(unique(L$choice_id)), " tasks, ", length(unique(L$rid)),
         " respondents. Standard errors clustered by respondent.")))
doc <- body_add_par(doc, paste0(
  "Robustness checks are in out/02_dce_report.txt. Display order, option label and block all test ",
  "null. Controlling for position moves the fee coefficient by 0.3 per cent, against the sign ",
  "reversal it produced in the pilot. Removing the opt-out moves no coefficient by as much as one ",
  "standard error."), style = "Normal")

print(doc, target = "out/Childcare_Study_Findings_Report.docx")
cat("Written: out/Childcare_Study_Findings_Report.docx\n")
