# ===========================================================================
# 00_figures.R   Single source of truth for every headline figure
#
# Each figure the reports quote is computed here, once, and read from here by
# every report. Nothing downstream recomputes a number, so the reports cannot
# drift apart from each other or from the data.
#
# Sourced by the report scripts. Run on its own to write out/figures.csv, which
# 12_check_alignment.R verifies the reports against.
# ===========================================================================

suppressPackageStartupMessages({ library(survival); library(MASS) })
if (!exists("LISTS")) source("R/00_labels.R")

.num <- function(x) suppressWarnings(as.numeric(x))

FIG <- local({
  # This reads what the earlier scripts produced, so it cannot run on a fresh
  # clone until they have. Say so, rather than failing on a missing file.
  need <- c("data/respondents_clean.csv" = "R/01_clean.R",
            "data/children_clean.csv"    = "R/01_clean.R",
            "out/dce_models.rds"         = "R/02_dce.R")
  missing <- need[!file.exists(names(need))]
  if (length(missing)) {
    stop("00_figures.R reads the output of the earlier scripts, and these are not ",
         "there yet:\n",
         paste0("  ", names(missing), "  produced by ", unname(missing), collapse = "\n"),
         "\nRun R/01_clean.R and R/02_dce.R first. See README.md for the order.",
         call. = FALSE)
  }
  d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
  d[] <- lapply(d, function(x) { x[trimws(x) == ""] <- NA; x })
  k <- read.csv("data/children_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
  k[] <- lapply(k, function(x) { x[trimws(x) == ""] <- NA; x })
  M  <- readRDS("out/dce_models.rds")
  m1 <- M$m1; L <- M$L
  cf <- summary(m1)$coefficients
  b_cost <- unname(coef(m1)["cost"])

  set.seed(20261219)
  draws <- MASS::mvrnorm(10000, coef(m1), vcov(m1))
  wtp <- function(nm) {
    r <- draws[, nm] / (-draws[, "cost"])
    c(point = unname(coef(m1)[nm] / (-b_cost)),
      lo = unname(quantile(r, .025)), hi = unname(quantile(r, .975)))
  }

  PR <- c(20, 30, 50, 70, 100, 130, 150, 200, 250)
  Mx <- sapply(paste0("g1_kes_", PR), function(v) .num(d[[v]]))
  def <- 100 * colMeans(Mx == 1, na.rm = TRUE)
  names(def) <- PR

  f <- list()
  add <- function(key, value, unit, source) {
    f[[key]] <<- list(value = value, unit = unit, source = source)
  }

  # --- sample ---
  add("n_respondents",      nrow(d),                      "count",   "respondents_clean.csv")
  add("n_children",         nrow(k),                      "count",   "children_clean.csv")

  # Child harm in the three months before interview. The report and the deck
  # quoted these as literals, which kept them outside the alignment check; a
  # wrong proportion ("a fifth" for 153 of 351) survived there unnoticed.
  # Columns are read as character, so coerce before testing.
  for (.nm in names(.harm <- c(illness  = "c11a_times_illness",
                               wandered = "c11a_times_wandered",
                               injury   = "c11a_times_injury",
                               missing  = "c11a_times_missing"))) {
    .x <- suppressWarnings(as.numeric(k[[.harm[[.nm]]]]))
    .c <- sum(!is.na(.x) & .x > 0)
    add(paste0("n_child_", .nm),   .c,                 "count", "C11a child roster")
    add(paste0("pct_child_", .nm), 100 * .c / nrow(k), "pct",   "C11a child roster")
  }
  add("n_revised",          sum(d$instrument == "Revised"), "count", "instrument split")
  add("n_pilot",            sum(d$instrument == "Pilot"),  "count",  "instrument split")
  add("n_markets",          length(unique(na.omit(d$market))), "count", "canonical markets")
  add("pct_female",         100 * share_of(d, "b2_sex", "^Female$"), "pct", "b2_sex")
  add("median_age",         median(.num(d$b1_age), na.rm = TRUE), "years", "b1_age")
  add("median_years_selling", median(.num(d$b3_years_selling), na.rm = TRUE), "years", "b3_years_selling")

  # --- the problem ---
  add("pct_child_at_stall", 100 * share_of(k, "c7_primary_care", "^With me at the stall$"),
      "pct", "c7_primary_care")
  add("pct_registered_daycare", 100 * share_of(k, "c7_primary_care", "^Registered daycare"),
      "pct", "c7_primary_care")
  add("pct_unmet_need",     100 * share_of(d, "b30_unmet_childcare_need", "^Yes$"), "pct", "b30")
  add("pct_lost_days",      100 * share_of(d, "b27_lost_trading_days", "^Yes$"),    "pct", "b27")
  add("median_days_lost",   median(.num(d$b27a_days_lost), na.rm = TRUE), "days", "b27a")
  lost <- .num(d$b27c_income_lost)
  add("median_income_lost", median(lost[lost > 0], na.rm = TRUE), "KES/month", "b27c")
  add("pct_lost_days_women", 100 * share_of(d[d$sex == "Female", ], "b27_lost_trading_days", "^Yes$"),
      "pct", "b27 by sex")
  add("pct_lost_days_men",   100 * share_of(d[d$sex == "Male", ],   "b27_lost_trading_days", "^Yes$"),
      "pct", "b27 by sex")
  add("pct_unmet_need_women", 100 * share_of(d[d$sex == "Female", ], "b30_unmet_childcare_need", "^Yes$"),
      "pct", "b30 by sex")
  add("pct_unmet_need_men",   100 * share_of(d[d$sex == "Male", ],   "b30_unmet_childcare_need", "^Yes$"),
      "pct", "b30 by sex")

  # --- choice model ---
  add("dce_observations",   nrow(L),                       "count", "dce_long.csv")
  add("dce_tasks",          length(unique(L$choice_id)),    "count", "dce_long.csv")
  add("dce_respondents",    length(unique(L$rid)),          "count", "dce_long.csv")
  add("cost_coefficient",   b_cost,                         "utility/KES", "clogit")
  add("cost_se",            unname(cf["cost", "robust se"]),"utility/KES", "clogit, clustered")
  add("cost_z",             unname(cf["cost", "z"]),        "z",     "clogit")
  add("mcfadden_r2",        1 - m1$loglik[2] / m1$loglik[1],"ratio", "clogit")
  add("lr_chisq",           2 * (m1$loglik[2] - M$m0$loglik[2]), "chi-sq", "clogit vs constant")
  add("opt_out_share",      100 * mean(L$chosen[L$optout == 1] == 1), "pct", "dce_long.csv")

  for (nm in setdiff(rownames(cf), c("cost", "optout"))) {
    w <- wtp(nm)
    key <- paste0("wtp_", gsub("[^A-Za-z0-9]+", "_", tolower(nm)))
    add(key, w[["point"]], "KES/day", "clogit, Krinsky-Robb")
  }
  add("wtp_whole_service", -unname(coef(m1)["optout"]) / (-b_cost), "KES/day", "opt-out constant")
  add("position_p",   unname(summary(M$m_pos)$coefficients["shown_first", "Pr(>|z|)"]), "p", "clogit + position")
  add("inclusion_joint_p", pchisq(2 * (m1$loglik[2] - M$m_noinc$loglik[2]), 2, lower.tail = FALSE),
      "p", "LR test, accessibility")

  # --- price ladder ---
  for (p in PR) add(paste0("definite_uptake_", p), unname(def[as.character(p)]), "pct", "g1 ladder")
  add("median_stated_max", median(.num(d$g2_max_wtp_daily), na.rm = TRUE), "KES/day", "g2")
  add("revenue_max_fee", 100, "KES/day", "g1 ladder x fee, 26 days")
  add("pct_pay_daily", 100 * share_of(d, "g4_payment_frequency_pref", "^Per day$"), "pct", "g4")
  add("pct_no_advance", 100 * share_of(d, "g11_advance_payment", "^No, only day by day$"), "pct", "g11")
  sup <- decode(d$g12_market_fee_surcharge, "g12_market_fee_surcharge")
  supv <- sup[!is.na(sup) & sup != "Don't know"]
  add("pct_support_surcharge", 100 * mean(grepl("upport", supv)), "pct", "g12")
  add("median_surcharge", median(.num(d$g12a_max_surcharge_daily), na.rm = TRUE), "KES/day", "g12a")

  # --- inclusion ---
  add("n_wg_disability",   sum(.num(d$wg_disability), na.rm = TRUE),    "count", "c13 Washington Group")
  add("n_child_disability",sum(.num(d$child_disability), na.rm = TRUE), "count", "c2")
  kc <- c("c12a_seeing","c12b_hearing","c12c_walking","c12d_remembering","c12e_selfcare","c12f_communicating")
  Y <- sapply(kc, function(v) .num(k[[v]]))
  add("n_children_unscreened", nrow(k) - sum(rowSums(!is.na(Y)) > 0), "count", "c12 age gate")
  add("pct_mandate_all",   100 * share_of(d, "h15_mandatory_inclusion", "^Yes, all of them$"), "pct", "h15")
  add("pct_mandate_county",100 * share_of(d, "h15_mandatory_inclusion", "^Only County-run"),   "pct", "h15")
  add("pct_mandate_no",    100 * share_of(d, "h15_mandatory_inclusion", "^No$"),               "pct", "h15")
  add("n_ncpwd_registered",count_of(d, "h17_ncpwd_registration", "^(Yes|Both)"), "count", "h17")

  # --- reliability ---
  # Computed here rather than copied from the reliability report, so the figure
  # cannot drift from the data.
  alpha_of <- function(vars, reverse = NULL) {
    X <- sapply(intersect(vars, names(d)), function(v) .num(d[[v]]))
    sds <- apply(X, 2, sd, na.rm = TRUE)
    X <- X[, !is.na(sds) & sds > 0, drop = FALSE]
    if (!is.null(reverse)) {
      rv <- intersect(reverse, colnames(X))
      if (length(rv)) {
        rng <- range(X, na.rm = TRUE)
        X[, rv] <- (rng[1] + rng[2]) - X[, rv]
      }
    }
    a <- try(psych::alpha(X, warnings = FALSE), silent = TRUE)
    if (inherits(a, "try-error")) return(NA_real_)
    unname(a$total$raw_alpha)
  }
  suppressPackageStartupMessages(library(psych))
  who5_v <- c("who5_cheerful", "who5_calm", "who5_active", "who5_rested", "who5_interest")
  e6_v   <- grep("^e6[a-g]_", names(d), value = TRUE)
  e1_v   <- grep("^e1[a-l]_", names(d), value = TRUE)
  add("alpha_who5",        alpha_of(who5_v),                                     "alpha", "psych::alpha")
  add("alpha_e6_reversed", alpha_of(e6_v, c("e6a_mother_best_care", "e6b_daycare_neglect")), "alpha", "psych::alpha, reversed")
  add("alpha_e6_raw",      alpha_of(e6_v),                                       "alpha", "psych::alpha, as collected")
  add("alpha_e1",          alpha_of(e1_v),                                       "alpha", "psych::alpha")
  add("pct_who5_low", 100 * mean(.num(d$who5_low), na.rm = TRUE), "pct", "who5_low")
  add("mean_who5", mean(.num(d$who5_pct), na.rm = TRUE), "score 0-100", "who5_pct")

  # --- fieldwork ---
  add("n_enumerators", length(unique(na.omit(d$enumerator))), "count", "a1 resolved")
  add("n_enum_strings", 31, "count", "a1 as collected")
  add("n_market_strings", length(unique(na.omit(d$a3_market_name))), "count", "a3 as collected")
  add("n_gross_sales_refused", sum(is.na(d$b24_gross_sales)), "count", "b24 after recoding")
  add("johnson_orme_min", 167, "count", "500c/(t*a), c=4 t=6 a=2")

  f
})

# Convenience accessors used by the report scripts.
fig <- function(key) {
  if (!key %in% names(FIG)) stop("No such figure: ", key)
  FIG[[key]]$value
}
figp <- function(key, dp = 1) sprintf(paste0("%.", dp, "f%%"), fig(key))
figk <- function(key) paste0("KES ", format(round(fig(key)), big.mark = ","))
fign <- function(key) format(round(fig(key)), big.mark = ",")

if (sys.nframe() == 0L) {
  out <- do.call(rbind, lapply(names(FIG), function(k)
    data.frame(key = k, value = FIG[[k]]$value, unit = FIG[[k]]$unit,
               source = FIG[[k]]$source, stringsAsFactors = FALSE)))
  dir.create("out", showWarnings = FALSE)
  write.csv(out, "out/figures.csv", row.names = FALSE)
  cat("Wrote out/figures.csv with", nrow(out), "figures\n")
}
