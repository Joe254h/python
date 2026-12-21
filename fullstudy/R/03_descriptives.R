# ===========================================================================
# 03_descriptives.R   Descriptive analysis
#
# Addresses Objectives (i) feasibility and readiness, (ii) demand and
# preferences, (iii) inclusion, (iv) trade-offs, following Draft Proposal s3.7.
# Results are disaggregated by sex and market where cell sizes permit.
#
# Output  out/03_descriptives.txt
#         out/tables/*.csv
# ===========================================================================

suppressPackageStartupMessages({ library(jsonlite) })
source("R/00_labels.R")
dir.create("out/tables", recursive = TRUE, showWarnings = FALSE)

RP <- file("out/03_descriptives.txt", open = "wt")
say  <- function(...) { l <- paste0(...); cat(l, "\n", sep = ""); cat(l, "\n", sep = "", file = RP) }
rule <- function(t) { say(""); say(strrep("=", 78)); say(t); say(strrep("=", 78)) }
sub_ <- function(t) { say(""); say(t); say(strrep("-", nchar(t))) }
num  <- function(x) suppressWarnings(as.numeric(x))

d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
d[] <- lapply(d, function(x) { x[trimws(x) == ""] <- NA; x })
k <- read.csv("data/children_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
k[] <- lapply(k, function(x) { x[trimws(x) == ""] <- NA; x })

N <- nrow(d)
say("DESCRIPTIVE ANALYSIS")
say("Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets")
say("Generated: ", format(Sys.time(), "%d %B %Y, %H:%M"))
say("")
say("Respondents ", N, "   Children listed ", nrow(k))

# --- helpers ---------------------------------------------------------------
show <- function(tb, title, note = NULL, file = NULL) {
  if (is.null(tb) || !nrow(tb)) { say(""); say(title); say("  no data"); return(invisible()) }
  sub_(title)
  base <- attr(tb, "base")
  if (!is.null(base)) say(sprintf("  (asked of %d respondents; a respondent could give more than one answer)", base))
  w <- max(nchar(tb$response))
  for (i in seq_len(nrow(tb)))
    say(sprintf("  %-*s %4d   %5.1f%%", min(w, 58), substr(tb$response[i], 1, 58), tb$n[i], tb$pct[i]))
  if (!is.null(note)) { say(""); say("  ", note) }
  if (!is.null(file)) write.csv(tb, file.path("out/tables", file), row.names = FALSE)
  invisible(tb)
}
desc_num <- function(x, label, unit = "") {
  x <- num(x); x <- x[!is.na(x)]
  if (!length(x)) { say(sprintf("  %-40s no data", label)); return(invisible()) }
  say(sprintf("  %-40s n=%3d  median %s%s  mean %s%s  IQR %s to %s",
              label, length(x), format(round(median(x), 1), big.mark = ","), unit,
              format(round(mean(x), 1), big.mark = ","), unit,
              format(round(quantile(x, .25), 1), big.mark = ","),
              format(round(quantile(x, .75), 1), big.mark = ",")))
}
# Cross-tabulation with a chi-square test where the expected counts allow one.
crosstab <- function(var, by = "sex", title = NULL, file = NULL) {
  if (!var %in% names(d)) return(invisible())
  x <- decode(d[[var]], var); g <- d[[by]]
  ok <- !is.na(x) & !is.na(g)
  if (sum(ok) < 20) return(invisible())
  tb <- table(x[ok], g[ok])
  sub_(if (is.null(title)) paste0(q_label(var), ", by ", by) else title)
  cn <- colnames(tb)
  say(sprintf("  %-44s %s", "", paste(sprintf("%12s", cn), collapse = "")))
  for (r in rownames(tb)) {
    cells <- sapply(cn, function(cc) sprintf("%5d %5.1f%%", tb[r, cc], 100 * tb[r, cc] / sum(tb[, cc])))
    say(sprintf("  %-44s %s", substr(r, 1, 44), paste(cells, collapse = "")))
  }
  ct <- suppressWarnings(chisq.test(tb))
  small <- mean(ct$expected < 5)
  say(sprintf("  chi-square = %.2f, df = %d, p = %s%s", ct$statistic, ct$parameter,
              format.pval(ct$p.value, eps = 1e-4, digits = 3),
              if (small > .2) "   (over a fifth of expected counts below 5; read with caution)" else ""))
  if (!is.null(file)) write.csv(as.data.frame.matrix(tb), file.path("out/tables", file))
  invisible(tb)
}

# ===========================================================================
rule("1.  WHO WAS INTERVIEWED")
# ===========================================================================
show(tab1(d, "b2_sex"), "Sex of respondent", file = "t1_sex.csv")
sub_("Age, household and trading experience")
desc_num(d$b1_age,          "Age, years")
desc_num(d$b3_years_selling,"Years selling in this market")
desc_num(d$b7_hh_size,      "Household size")
desc_num(d$b9_hh_children,  "Children under 18 in the household")
desc_num(d$c1_children_0_3, "Children aged 0 to 3")
show(tab1(d, "b4_education"),     "Highest level of education completed", file = "t2_education.csv")
show(tab1(d, "b5_marital_status"),"Marital status")
show(tab1(d, "b10_main_earner"),  "Main income earner in the household",
     note = "Most respondents carry the household's income as well as its childcare.")

sub_("Market coverage")
mt <- sort(table(d$market), decreasing = TRUE)
for (m in names(mt)) say(sprintf("  %-32s %4d   %5.1f%%", m, mt[[m]], 100 * mt[[m]] / N))
say("")
tt <- sort(table(d$market_type), decreasing = TRUE)
for (t in names(tt)) say(sprintf("  %-32s %4d   %5.1f%%", t, tt[[t]], 100 * tt[[t]] / N))

# ===========================================================================
rule("2.  TRADING AND EARNINGS   (Objective ii, affordability)")
# ===========================================================================
sub_("Trading pattern")
desc_num(d$b19_days_last_7,    "Days traded in the last 7")
desc_num(d$b20_days_normal_week,"Days in a normal week")
show(tab1(d, "b16_market_role"),"Role in the market")
show(tab1(d, "b23_seasonal_variation"), "Trade varies by season")

sub_("Hours at the stall")
at <- num(gsub(":.*", "", d$b21_arrival_time)); dt <- num(gsub(":.*", "", d$b22_departure_time))
desc_num(at, "Arrival hour")
desc_num(dt, "Departure hour")
desc_num(dt - at, "Hours at the stall")
say("")
say("  These hours are what the opening-hours attribute has to cover. The choice")
say("  model values the 06:00 to 19:00 option over 07:00 to 17:00, and the stall")
say("  hours above show why.")

sub_("Earnings, KES")
desc_num(d$b24_gross_sales,  "Daily gross sales")
desc_num(d$b25_net_earnings, "Daily net earnings")
desc_num(d$b26a_take_home_best, "Take-home on a good day")
desc_num(d$b26a_take_home_worst,"Take-home on a bad day")
show(tab1(d, "b26_income_stability"), "How stable is income")
say("")
say(sprintf("  Gross sales are missing for %d respondents who declined the question.",
            sum(is.na(d$b24_gross_sales))))
net <- num(d$b25_net_earnings)
say(sprintf("  A fee of KES 30 is %.1f%% of median daily net earnings; KES 150 is %.1f%%.",
            100 * 30 / median(net, na.rm = TRUE), 100 * 150 / median(net, na.rm = TRUE)))
say("  That ratio is the affordability constraint the costing has to work within.")

# ===========================================================================
rule("3.  CHILDREN AND CURRENT CARE   (Objectives i, ii)")
# ===========================================================================
desc_num(k$c_child_age_years, "Age of children listed, years")
show(tab1(k, "c5_child_sex"),  "Sex of children listed")
show(tab1(k, "c7_primary_care"), "Who mainly cares for the child while the respondent trades",
     note = NULL, file = "t3_care_arrangement.csv")
say("")
say("  This is the central finding for the county. More than half of these children")
say("  spend the trading day at the stall, and fewer than one in fifty are in a")
say("  registered daycare or ECD centre. The demand the study set out to measure is")
say("  not latent: it is being met informally, at the stall.")

show(tab1(k, "c10_stall_stay_location"), "Where the child stays at the stall")
show(tabmulti(k, "c11_adverse_events"),  "Incidents while the child was at the stall",
     note = "Reported for the three months before interview.")
desc_num(k$c15_hours_care_needed, "Hours of care needed per week")
hw <- num(k$c15_hours_care_needed)
say(sprintf("  Over a 6-day trading week that is about %.1f hours a day, which matches",
            median(hw, na.rm = TRUE) / 6))
say("  the stall hours reported in section 2 and the opening hours traders ask for.")

sub_("Current spend on childcare")
# C9 asks for a monthly figure but offers no unit follow-up. The answers fall
# into two clear clusters, and C17b, which does ask the unit, shows why: when
# asked, 75 per cent of traders answer in per-day terms, median KES 100, while
# those answering per month have a median of KES 5,000. The low cluster on C9 is
# therefore daily amounts recorded against a monthly question.
cc9 <- num(k$c8_childcare_cost_month)
cc9 <- cc9[!is.na(cc9)]
lo <- cc9[cc9 <= 300]; hi <- cc9[cc9 > 300]
say(sprintf("  Answers given: %d", length(cc9)))
say(sprintf("  Cluster at or below KES 300   n=%2d   median KES %s   (read as a daily amount)",
            length(lo), format(median(lo), big.mark = ",")))
say(sprintf("  Cluster above KES 300         n=%2d   median KES %s   (read as a monthly amount)",
            length(hi), format(median(hi), big.mark = ",")))
say("")
say("  No single average is reported for C9, because averaging across the two")
say("  clusters would mix daily and monthly figures. The instrument should carry")
say("  the same per day / per week / per month follow-up that C17b has; that is a")
say("  one-line fix for the next round.")

sub_("Paying for childcare")
show(tab1(d, "c14_ever_paid_childcare"), "Has ever paid for childcare")
sub_("Most ever paid, by the unit the respondent stated (C17a and C17b)")
u <- decode(d$c14a_most_paid_unit, "c14a_most_paid_unit")
amt <- num(d$c14a_most_paid_amt)
for (lv in c("Per Day", "Per Week", "Per Month")) {
  v <- amt[which(u == lv)]; v <- v[!is.na(v)]
  if (!length(v)) next
  say(sprintf("  %-10s n=%3d  median KES %7s  IQR %s to %s", lv, length(v),
              format(median(v), big.mark = ","),
              format(quantile(v, .25), big.mark = ","),
              format(quantile(v, .75), big.mark = ",")))
}
say("")
say("  This is the reliable reading of what traders have paid, because the unit was")
say("  asked rather than assumed. Three quarters answer in daily terms at a median")
say("  of KES 100 a day, which sits inside the KES 30 to 150 range the choice")
say("  experiment tested and supports that range as realistic.")
sub_("Why the paid arrangement ended (C17c, open-ended, coded)")
# Open text, coded by keyword into the themes that recur. Each response is
# assigned to one theme, cost taking precedence where several are mentioned.
rr <- tolower(d$c14b_reason_ended); rr <- rr[!is.na(rr)]
themes <- list(
  "Cost"                      = "cost|expensiv|afford|costly|money|pay|fee|manage",
  "Child outgrew the need"    = "grown|grew|older|age|school|big",
  "Distance or relocation"    = "distan|far|relocat|moved|shift",
  "Quality, trust or safety"  = "bad care|neglect|trust|safe|sick|ill|mistreat|poor",
  "Provider closed"           = "clos|stopped|shut|ended",
  "Family took over care"     = "grandmother|mother|family|relativ|sister|husband|home",
  "Still paying"              = "currently paying|still pay"
)
coded <- rep("Other / unclear", length(rr))
for (th in rev(names(themes))) coded[grepl(themes[[th]], rr)] <- th
coded[grepl(themes[["Cost"]], rr)] <- "Cost"
tb <- sort(table(coded), decreasing = TRUE)
say(sprintf("  (%d of the %d respondents who had ever paid gave a reason)",
            length(rr), sum(decode(d$c14_ever_paid_childcare, "c14_ever_paid_childcare") == "Yes", na.rm = TRUE)))
for (nmv in names(tb))
  say(sprintf("  %-28s %3d   %5.1f%%", nmv, tb[[nmv]], 100 * tb[[nmv]] / length(rr)))
write.csv(data.frame(theme = names(tb), n = as.integer(tb)),
          "out/tables/t3b_why_care_ended.csv", row.names = FALSE)
say("")
say("  Cost dominates, which is consistent with cost being the second-ranked")
say("  barrier in E2 and with the fee sensitivity the choice model measures.")

# ===========================================================================
rule("4.  UNMET NEED AND LOST TRADING TIME   (Objective ii, the business case)")
# ===========================================================================
show(tabmulti(d, "b29_childcare_problems"), "Childcare problems reported for the business",
     file = "t4a_business_problems.csv")
show(tab1(d, "b29a_main_childcare_problem"), "Main problem")
show(tab1(d, "b30_unmet_childcare_need"), "Has needed childcare and had none available",
     file = "t4_unmet_need.csv")
desc_num(d$b30a_unmet_need_days, "Days in the last month with no care available")
show(tab1(d, "b27_lost_trading_days"), "Lost trading days because of childcare")
desc_num(d$b27a_days_lost,   "Trading days lost in the last month")
desc_num(d$b27c_income_lost, "Income lost, KES")
show(tabmulti(d, "b27b_disruption_types"), "What caused the disruption")

say("")
lost <- num(d$b27c_income_lost)
if (sum(!is.na(lost))) {
  med_lost <- median(lost[lost > 0], na.rm = TRUE)
  say(sprintf("  Median income lost, among those losing any: KES %s per month.",
              format(med_lost, big.mark = ",")))
  say("")
  say("  Set against the monthly cost of the fee levels tested, over 22 trading days:")
  say("")
  say(sprintf("    %-14s %-16s %-16s %s", "Fee per day", "Cost per month", "Income lost", "Net position"))
  say("    ", strrep("-", 66))
  for (f in c(30, 60, 100, 150)) {
    cm  <- f * 22
    net_pos <- med_lost - cm
    say(sprintf("    KES %-10d KES %-12s KES %-12s %s%s", f,
                format(cm, big.mark = ","), format(med_lost, big.mark = ","),
                if (net_pos > 0) "+" else "", format(net_pos, big.mark = ",")))
  }
  say("")
  say(sprintf("  At every fee the study tested, the median trader who currently loses"))
  say("  trading days to childcare is better off paying for the service than going")
  say("  without it. That holds even at KES 150, the top of the range.")
  say("")
  say("  Two cautions. The comparison assumes the service removes the lost days")
  say("  entirely, which it will not do for every trader, and it uses recalled")
  say("  losses over one month, which tend to be overstated. It is still the")
  say("  strongest affordability argument available to the county, and it rests on")
  say("  a different question from the willingness-to-pay figures, so the two")
  say("  corroborate rather than repeat each other.")
}

crosstab("b30_unmet_childcare_need", "sex", "Unmet childcare need, by sex", "t5_unmet_by_sex.csv")
crosstab("b27_lost_trading_days",    "sex", "Lost trading days, by sex")

# ===========================================================================
rule("5.  WHAT TRADERS WANT   (Objective ii)")
# ===========================================================================
sub_("5.1  Importance of service features (E1)")
e1 <- grep("^e1[a-l]_", names(d), value = TRUE)
say(sprintf("  %-36s %10s %10s %9s", "Feature", "very imp.", "would not", "mean"))
say(sprintf("  %-36s %10s %10s %9s", "", "or more", "use without", "(1-4)"))
say("  ", strrep("-", 70))
e1_tab <- do.call(rbind, lapply(e1, function(v) {
  x <- num(d[[v]]); x <- x[!is.na(x)]
  if (!length(x)) return(NULL)
  data.frame(feature = q_label(v), n = length(x),
             pct_very = round(100 * mean(x >= 3), 1),
             pct_essential = round(100 * mean(x == 4), 1),
             mean = round(mean(x), 2), stringsAsFactors = FALSE)
}))
e1_tab <- e1_tab[order(-e1_tab$mean), ]
for (i in seq_len(nrow(e1_tab)))
  say(sprintf("  %-36s %9.1f%% %9.1f%% %9.2f", substr(e1_tab$feature[i], 1, 36),
              e1_tab$pct_very[i], e1_tab$pct_essential[i], e1_tab$mean[i]))
write.csv(e1_tab, "out/tables/t6_feature_importance.csv", row.names = FALSE)
say("")
say("  Scale: 1 not important, 2 somewhat, 3 very, 4 would not use the service")
say("  without it. Ratings run high across the board, which is why the choice")
say("  experiment matters: it forces the trade-offs that a rating scale does not.")

sub_("5.2  Barriers to using a childcare space (E2)")
show(tabmulti(d, "e2_barriers_to_use"), "All barriers mentioned", file = "t7_barriers.csv")
show(tab1(d, "e2a_main_barrier"), "Main barrier")

sub_("5.3  Schedule required (E3)")
show(tabmulti(d, "e3a_days_needed"), "Days care is needed")
ot <- num(gsub(":.*", "", d$e3b_opening_time)); ct2 <- num(gsub(":.*", "", d$e3c_closing_time))
desc_num(ot,  "Preferred opening hour")
desc_num(ct2, "Preferred closing hour")
desc_num(d$e3d_max_travel_stall_min, "Longest acceptable walk from stall, minutes")
say("")
say(sprintf("  The median trader wants care from %02d:00 to %02d:00 and will walk no more",
            median(ot, na.rm = TRUE), median(ct2, na.rm = TRUE)))
say(sprintf("  than %.0f minutes. Both are design requirements, not preferences.",
            median(num(d$e3d_max_travel_stall_min), na.rm = TRUE)))

# ===========================================================================
rule("6.  GOVERNANCE AND ACCOUNTABILITY   (Objectives i, iv)")
# ===========================================================================
sub_("6.1  Who should be responsible for each function (E4)")
e4 <- grep("^e4_[0-9]", names(d), value = TRUE)
e4_tab <- do.call(rbind, lapply(e4, function(v) {
  t <- tab1(d, v); if (is.null(t)) return(NULL)
  data.frame(`function` = q_label(v), top = t$response[1], pct = t$pct[1],
             second = if (nrow(t) > 1) t$response[2] else NA,
             pct2 = if (nrow(t) > 1) t$pct[2] else NA,
             check.names = FALSE, stringsAsFactors = FALSE)
}))
say(sprintf("  %-34s %-22s %6s  %-20s %6s", "Function", "Most named", "%", "Next", "%"))
say("  ", strrep("-", 94))
for (i in seq_len(nrow(e4_tab)))
  say(sprintf("  %-34s %-22s %5.1f%%  %-20s %5.1f%%", substr(e4_tab$`function`[i], 1, 34),
              substr(e4_tab$top[i], 1, 22), e4_tab$pct[i],
              substr(ifelse(is.na(e4_tab$second[i]), "", e4_tab$second[i]), 1, 20),
              ifelse(is.na(e4_tab$pct2[i]), NA, e4_tab$pct2[i])))
write.csv(e4_tab, "out/tables/t8_governance.csv", row.names = FALSE)

show(tab1(d, "e5_complaint_destination"), "Where a complaint should go", file = "t9_complaints.csv")
show(tab1(d, "i1_complaint_channel_pref"), "Preferred way to raise a concern")
show(tab1(d, "i3_feel_safe_complaining"),  "Would feel safe complaining")
say("")
say("  The choice model puts a penalty of about KES 16 per day on a private")
say("  operator and KES 15 on a traders' committee against county management.")
say("  The governance answers above say the same thing in a different way.")

# ===========================================================================
rule("7.  SOCIAL NORMS   (Objective ii, uptake)")
# ===========================================================================
e6 <- grep("^e6[a-g]_", names(d), value = TRUE)
say(sprintf("  %-46s %9s %9s", "Statement", "agree", "disagree"))
say("  ", strrep("-", 68))
e6_tab <- do.call(rbind, lapply(e6, function(v) {
  x <- num(d[[v]]); x <- x[!is.na(x)]
  if (!length(x)) return(NULL)
  data.frame(statement = q_label(v), n = length(x),
             pct_agree = round(100 * mean(x <= 2), 1),
             pct_disagree = round(100 * mean(x >= 3), 1), stringsAsFactors = FALSE)
}))
for (i in seq_len(nrow(e6_tab)))
  say(sprintf("  %-46s %8.1f%% %8.1f%%", substr(e6_tab$statement[i], 1, 46),
              e6_tab$pct_agree[i], e6_tab$pct_disagree[i]))
write.csv(e6_tab, "out/tables/t10_norms.csv", row.names = FALSE)
say("")
say("  Scale: 1 strongly agree to 4 strongly disagree, don't know set aside.")
say("  These statements run in opposite directions by design, so the battery is")
say("  not a scale and is not summed. Reliability is examined in 05_reliability.R.")

# ===========================================================================
rule("8.  WELLBEING   (WHO-5)")
# ===========================================================================
w <- num(d$who5_pct)
desc_num(w, "WHO-5 score, 0 to 100")
say(sprintf("  Score at or below 50, the screening threshold: %d of %d (%.1f%%)",
            sum(num(d$who5_low), na.rm = TRUE), sum(!is.na(w)),
            100 * mean(num(d$who5_low), na.rm = TRUE)))
show(tab1(d, "who5_referral_offered"), "Referral offered where the score was low")
sub_("Wellbeing against childcare strain")
say("  Mean WHO-5 score by whether the trader reports each strain. Only yes/no")
say("  items are compared; the multi-answer problem list is not a grouping variable.")
say("")
strain <- c(b30_unmet_childcare_need = "Needed care and had none available",
            b27_lost_trading_days     = "Lost trading days to childcare",
            b29_childcare_problems    = NA)   # multi-answer, excluded
for (v in names(strain)) {
  if (is.na(strain[[v]]) || is_multi(v)) next
  x <- decode(d[[v]], v); ok <- !is.na(x) & !is.na(w) & x %in% c("Yes", "No")
  if (sum(ok) < 30) next
  yes <- w[ok][x[ok] == "Yes"]; no <- w[ok][x[ok] == "No"]
  tt <- t.test(yes, no)
  say(sprintf("  %-38s  yes %.1f (n=%d)   no %.1f (n=%d)   difference %+.1f, p = %s",
              strain[[v]], mean(yes), length(yes), mean(no), length(no),
              mean(yes) - mean(no), format.pval(tt$p.value, eps = 1e-4, digits = 3)))
}
say("")
say("  Traders who lose trading days to childcare score about four points lower on")
say("  wellbeing. The gap is small on a 0 to 100 scale and this is cross-sectional,")
say("  so it shows an association and not that childcare strain causes low mood.")

# ===========================================================================
rule("9.  INCLUSION AND DISABILITY   (Objective iii)")
# ===========================================================================
say("Reported as counts. The sub-samples are too small for percentages to mean")
say("anything, and presenting them as percentages would overstate the evidence.")
say("")
say(sprintf("  Respondents meeting the Washington Group threshold        %3d of %d", 
            sum(num(d$wg_disability), na.rm = TRUE), N))
say(sprintf("  Respondents reporting a child aged 0 to 8 with a disability %3d of %d",
            sum(num(d$child_disability), na.rm = TRUE), N))
say(sprintf("  Children flagged on the roster screen                      %3d of %d",
            sum(num(k$c12_child_flagged), na.rm = TRUE), nrow(k)))
sub_("Barriers to inclusive childcare (H14, asked of everyone)")
show(tabmulti(d, "h14_childcare_barriers"), "Barriers mentioned", file = "t11_inclusion_barriers.csv")
show(tab1(d, "h14a_main_childcare_barrier"), "Main barrier")
show(tab1(d, "h15_mandatory_inclusion"), "Should inclusion be a requirement of any county centre",
     file = "t12_mandatory_inclusion.csv")
show(tab1(d, "h17_ncpwd_registration"), "NCPWD registration status")
say("")
say("  The choice experiment found no average willingness to pay for physical")
say("  accessibility or disability-trained staff. The question above shows strong")
say("  support for inclusion as a requirement. Those are not in conflict: traders")
say("  support inclusion as a standard the county should set, but will not fund it")
say("  from their own fee. That is an argument for mandating and financing it")
say("  centrally rather than pricing it into the service.")

# ===========================================================================
rule("10.  AWARENESS OF EXISTING PROVISION   (Objective i)")
# ===========================================================================
show(tab1(d, "d1_know_daycare_in_market"), "Knows of a daycare in or near the market")
show(tab1(d, "d6_heard_county_plan"),      "Has heard of the county's plan")
say("")
say(sprintf("  %d respondents know of a daycare at their market. Awareness of the",
            sum(decode(d$d1_know_daycare_in_market, "d1_know_daycare_in_market") == "Yes", na.rm = TRUE)))
say("  county's plan is the baseline against which any launch communication works.")

close(RP)
say_done <- TRUE
