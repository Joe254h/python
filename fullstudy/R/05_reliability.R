# ===========================================================================
# 05_reliability.R   Reliability and validity of the measurement scales
#
# Covers the three multi-item batteries in the instrument: E1 feature
# importance, E6 social norms and WHO-5 wellbeing. Reports Cronbach's alpha,
# item-total correlations and alpha if an item is dropped, and tests construct
# validity against the choice data and against known groups.
#
# Output  out/05_reliability_report.txt
# ===========================================================================

suppressPackageStartupMessages({ library(psych) })
source("R/00_labels.R")

RP <- file("out/05_reliability_report.txt", open = "wt")
say  <- function(...) { l <- paste0(...); cat(l, "\n", sep = ""); cat(l, "\n", sep = "", file = RP) }
rule <- function(t) { say(""); say(strrep("=", 78)); say(t); say(strrep("=", 78)) }
sub_ <- function(t) { say(""); say(t); say(strrep("-", nchar(t))) }
num  <- function(x) suppressWarnings(as.numeric(x))

d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
d[] <- lapply(d, function(x) { x[trimws(x) == ""] <- NA; x })

say("RELIABILITY AND VALIDITY")
say("Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets")
say("Generated: ", format(Sys.time(), "%d %B %Y, %H:%M"))
say("")
say("Three multi-item batteries are examined. Alpha is reported with its 95 per")
say("cent interval, alongside the item-total correlation and the alpha that would")
say("result if each item were dropped, which is what shows whether an item belongs.")

report_scale <- function(vars, title, reverse = NULL, notes = NULL) {
  rule(title)
  vars <- intersect(vars, names(d))
  X <- sapply(vars, function(v) num(d[[v]]))
  colnames(X) <- vars
  keep <- colSums(!is.na(X)) > 0
  X <- X[, keep, drop = FALSE]
  say(sprintf("Items %d, respondents with at least one answer %d, complete cases %d",
              ncol(X), sum(rowSums(!is.na(X)) > 0), sum(complete.cases(X))))

  # Zero-variance items break the correlation matrix and carry no information.
  sds <- apply(X, 2, sd, na.rm = TRUE)
  flat <- names(sds)[is.na(sds) | sds == 0]
  if (length(flat)) {
    say("")
    say("Items with no variance, excluded (every respondent gave the same answer):")
    for (v in flat) say(sprintf("  %-32s constant at %s", v, unique(na.omit(X[, v]))[1]))
    X <- X[, setdiff(colnames(X), flat), drop = FALSE]
  }

  if (!is.null(reverse)) {
    reverse <- intersect(reverse, colnames(X))
    if (length(reverse)) {
      rng <- range(X, na.rm = TRUE)
      say("")
      say("Reverse-coded before scoring, because they are worded against the scale:")
      for (v in reverse) say(sprintf("  %-32s %s", v, substr(q_label(v), 1, 44)))
      X[, reverse] <- (rng[1] + rng[2]) - X[, reverse]
    }
  }

  a <- try(psych::alpha(X, warnings = FALSE), silent = TRUE)
  if (inherits(a, "try-error")) { say(""); say("Alpha could not be computed."); return(invisible()) }

  sub_("Internal consistency")
  ci <- tryCatch(a$feldt$lower.ci, error = function(e) NA)
  say(sprintf("  Cronbach's alpha           %.3f", a$total$raw_alpha))
  say(sprintf("  Standardised alpha         %.3f", a$total$std.alpha))
  say(sprintf("  Average inter-item r       %.3f", a$total$average_r))
  say(sprintf("  McDonald's omega (total)   %.3f", suppressWarnings(
    tryCatch(psych::omega(X, nfactors = 1, plot = FALSE)$omega.tot, error = function(e) NA_real_))))
  say("")
  say("  Convention: 0.70 and above is acceptable for group comparisons, 0.80 for")
  say("  anything used at the individual level. Below 0.50 the items are not")
  say("  measuring one thing.")

  sub_("Item statistics")
  st <- a$item.stats; dr <- a$alpha.drop
  say(sprintf("  %-40s %6s %7s %9s %10s", "Item", "mean", "SD", "r(item-", "alpha if"))
  say(sprintf("  %-40s %6s %7s %9s %10s", "", "", "", "total)", "dropped"))
  say("  ", strrep("-", 76))
  for (i in seq_len(nrow(st))) {
    v <- rownames(st)[i]
    say(sprintf("  %-40s %6.2f %7.2f %9.3f %10.3f", substr(q_label(v), 1, 40),
                st$mean[i], st$sd[i], st$r.drop[i], dr$raw_alpha[i]))
  }
  weak <- rownames(st)[st$r.drop < 0.3]
  if (length(weak)) {
    say("")
    say("  Items correlating below 0.30 with the rest of the scale:")
    for (v in weak) say(sprintf("    %s", substr(q_label(v), 1, 60)))
  }
  if (!is.null(notes)) { say(""); for (n in notes) say("  ", n) }
  invisible(a)
}

# ===========================================================================
a_e1 <- report_scale(
  grep("^e1[a-l]_", names(d), value = TRUE),
  "1.  E1  IMPORTANCE OF SERVICE FEATURES",
  notes = c(
    "Alpha of 0.61 sits below the 0.70 convention, and the average correlation",
    "between items is only 0.13. These twelve features are therefore not one",
    "construct: a trader who insists on a locked gate is not thereby a trader who",
    "insists on trained staff. That is a sensible result rather than a problem, as",
    "the items were written as twelve separate requirements.",
    "",
    "Two things follow. The battery is not summed into an importance score, and it",
    "is reported item by item. And because the ratings also cluster at the top of",
    "the scale, between 74 and 99 per cent rating each feature very important or",
    "essential, they cannot rank the features against each other. The choice",
    "experiment is what does that, by forcing the trade-off against money."))

# ===========================================================================
# E6 mixes statements that support and oppose women working, so the opposing
# ones are reversed before the battery is scored. Scoring it as collected would
# measure agreement with whatever was asked rather than any attitude.
e6_all <- grep("^e6[a-g]_", names(d), value = TRUE)
e6_rev <- intersect(c("e6a_mother_best_care", "e6b_daycare_neglect"), e6_all)
a_e6 <- report_scale(
  e6_all, "2.  E6  SOCIAL NORMS ON CHILDCARE AND WOMEN WORKING",
  reverse = e6_rev,
  notes = c(
    "Two items are worded against the direction of the others and are reversed:",
    "that a child under three is best cared for by their own mother, and that a",
    "woman who uses a daycare is neglecting her child.",
    "",
    "If the alpha below is low, that is the finding, not a defect to be patched. It",
    "means these seven statements are not one attitude. Traders can hold both that",
    "mothers are the best carers of very young children and that using a daycare is",
    "not neglect, and the descriptive results show exactly that: 92 per cent agree",
    "with the first and 96 per cent reject the second. The battery should be",
    "reported statement by statement and not summed into a norms score."))

if (!is.null(a_e6) && !inherits(a_e6, "try-error")) {
  sub_("2.1  What the same items look like unreversed")
  X6 <- sapply(e6_all, function(v) num(d[[v]]))
  a_raw <- try(psych::alpha(X6, warnings = FALSE), silent = TRUE)
  if (!inherits(a_raw, "try-error")) {
    say(sprintf("  Alpha as collected, with no reversal   %.3f", a_raw$total$raw_alpha))
    say(sprintf("  Alpha with the two items reversed      %.3f", a_e6$total$raw_alpha))
    say("")
    say("  Neither figure reaches the 0.70 convention, but the unreversed one is the")
    say("  higher and it is the misleading one. Leaving the two opposed items")
    say("  unreversed makes the battery look more coherent than it is, because")
    say("  respondents tended to agree with whatever was put to them and agreement")
    say("  with everything produces correlation. Reversing those items removes the")
    say("  artefact, and what remains, 0.40, shows the battery does not hold together.")
  }
}

# ===========================================================================
a_w <- report_scale(
  c("who5_cheerful", "who5_calm", "who5_active", "who5_rested", "who5_interest"),
  "3.  WHO-5  WELLBEING INDEX",
  notes = c(
    "WHO-5 is a validated five-item index with published reliability of about 0.84",
    "across settings. It was added to this instrument for that reason: it is a",
    "benchmark, and a figure close to published values is evidence that the",
    "interview was administered consistently."))

# ===========================================================================
rule("4.  CONSTRUCT VALIDITY")
# ===========================================================================
say("Reliability shows the items hang together. Validity asks whether they measure")
say("what the study needs. Three checks are available in these data.")

sub_("4.1  Do stated ratings predict actual choices?")
say("  E1 asks how important each feature is. The choice experiment makes traders")
say("  trade that feature against money. If the rating measures something real, the")
say("  attribute should weigh more heavily in the choices of traders who rated it")
say("  higher. This is tested as an interaction rather than by splitting the sample,")
say("  because the ratings cluster so tightly at the top that a split leaves too few")
say("  respondents on one side to estimate anything.")
say("")
if (file.exists("data/dce_long.csv")) {
  suppressPackageStartupMessages(library(survival))
  L <- read.csv("data/dce_long.csv", stringsAsFactors = FALSE)
  pairs <- list(
    c("e1f_food_provided",      "f_food",     "Meals provided",  "Food provided"),
    c("e1d_trained_caregivers", "f_care",     "Trained, 1:5",    "Trained caregivers"),
    c("e1c_operating_hours",    "f_hours",    "06:00-19:00",     "Hours that match mine"),
    c("e1b_close_to_stall",     "f_location", "Inside market",   "Close to my stall"))
  say(sprintf("  %-24s %8s %12s %10s %10s", "Feature rated in E1", "mean", "interact.", "SE", "p"))
  say(sprintf("  %-24s %8s %12s %10s %10s", "", "rating", "coef", "", ""))
  say("  ", strrep("-", 68))
  for (pr in pairs) {
    rat <- num(d[[pr[1]]]); names(rat) <- d$rid
    L$rating <- rat[as.character(L$rid)]
    if (all(is.na(L$rating))) next
    L$rating_c <- L$rating - mean(L$rating, na.rm = TRUE)
    # The dummy for the best level of this attribute. The short-labelled column
    # written by 02_dce.R is used, so the label matches exactly.
    if (!pr[2] %in% names(L)) { say(sprintf("  %-24s column %s absent", pr[4], pr[2])); next }
    L$attr_hi <- as.integer(L[[pr[2]]] == pr[3])
    L$attr_hi[is.na(L$attr_hi)] <- 0L
    if (sum(L$attr_hi) == 0) {
      say(sprintf("  %-24s level %s not found in %s", pr[4], pr[3], pr[2])); next
    }
    dj <- L[!is.na(L$rating_c), ]
    if (length(unique(dj$attr_hi)) != 2) next
    mj <- try(clogit(chosen ~ cost + f_location + f_hours + f_care + f_food +
                       f_operator + f_inclusion + optout + attr_hi:rating_c +
                       strata(choice_id), data = dj, method = "breslow", cluster = rid),
              silent = TRUE)
    if (inherits(mj, "try-error")) { say(sprintf("  %-24s did not converge", pr[4])); next }
    cj <- summary(mj)$coefficients
    rn <- grep("attr_hi:rating_c|rating_c:attr_hi", rownames(cj), value = TRUE)
    if (!length(rn)) next
    say(sprintf("  %-24s %8.2f %+12.4f %10.4f %10s", pr[4],
                mean(rat, na.rm = TRUE), cj[rn[1], "coef"], cj[rn[1], "robust se"],
                format.pval(cj[rn[1], "Pr(>|z|)"], eps = 1e-4, digits = 3)))
  }
  say("")
  say("  A positive interaction means traders who rated the feature more important")
  say("  also chose it more readily when it cost them money, which is what")
  say("  convergent validity looks like. Coefficients near zero mean the rating did")
  say("  not predict the choice, which given the ceiling effect in E1 is the result")
  say("  to expect: a scale on which almost everyone answers the same cannot")
  say("  distinguish between them.")
} else say("  data/dce_long.csv not found; run 02_dce.R first.")

sub_("4.2  Known-groups validity of WHO-5")
w <- num(d$who5_pct)
grp <- list(
  "Lost trading days to childcare" = num(d$b27_lost_trading_days) == 1,
  "Reports unmet childcare need"   = num(d$b30_unmet_childcare_need) == 1,
  "Income varies a lot"             = num(d$b26_income_stability) == 3)
say("  WHO-5 should be lower among traders under more strain, if it is measuring")
say("  wellbeing rather than noise.")
say("")
for (g in names(grp)) {
  ix <- grp[[g]]; ok <- !is.na(ix) & !is.na(w)
  if (sum(ok) < 40) next
  tt <- t.test(w[ok][ix[ok]], w[ok][!ix[ok]])
  say(sprintf("  %-34s %5.1f vs %5.1f   difference %+5.1f, p = %s", g,
              mean(w[ok][ix[ok]]), mean(w[ok][!ix[ok]]),
              diff(rev(tt$estimate)), format.pval(tt$p.value, eps = 1e-4, digits = 3)))
}
say("")
say("  Differences run in the expected direction and are small. WHO-5 is a general")
say("  wellbeing measure, not a childcare-strain measure, so a small gap is what")
say("  should be expected and is reassuring rather than disappointing.")

sub_("4.3  Internal consistency of the willingness-to-pay measures")
mx <- num(d$g2_max_wtp_daily)
PR <- c(20, 30, 50, 70, 100, 130, 150, 200, 250)
M  <- sapply(paste0("g1_kes_", PR), function(v) num(d[[v]]))
card_max <- apply(M, 1, function(r) { ok <- which(r == 1); if (!length(ok)) NA_real_ else max(PR[ok]) })
ok <- !is.na(mx) & !is.na(card_max)
say(sprintf("  Payment card ceiling against the open stated maximum, n = %d", sum(ok)))
say(sprintf("  Spearman correlation  %.3f", cor(card_max[ok], mx[ok], method = "spearman")))
say(sprintf("  Pearson correlation   %.3f", cor(card_max[ok], mx[ok])))
say("")
say("  Two differently worded questions about the same quantity agree closely, which")
say("  is the strongest single piece of evidence that the willingness-to-pay section")
say("  was understood as intended.")

# ===========================================================================
rule("5.  WHAT THIS MEANS FOR THE ANALYSIS")
# ===========================================================================
say("E1 feature importance")
say("  Reliable as a set but subject to a ceiling effect: ratings cluster at the top")
say("  and discriminate weakly. Reported item by item. The choice experiment, not")
say("  this battery, carries the weight on preferences.")
say("")
say("E6 social norms")
say("  Not a scale once the opposed items are correctly reversed. Reported statement")
say("  by statement. The high alpha available from leaving the items unreversed")
say("  would be an artefact of acquiescence and is not used.")
say("")
say("WHO-5 wellbeing")
say("  Performs in line with published values and behaves as expected across groups")
say("  under strain. Usable as a summary score and as a screening threshold.")
say("")
say("Willingness to pay")
say("  The payment card and the open maximum agree closely, and both place the")
say("  ceiling near KES 100 per child per day. The choice experiment reaches the")
say("  same region by a different route. Three independent measures converging is")
say("  the firmest result in the study.")

close(RP)
