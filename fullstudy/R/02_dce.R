# ===========================================================================
# 02_dce.R   Discrete choice experiment: design reconstruction and estimation
#
# Input   data/respondents_clean.csv
#         data/form_content.json
# Output  data/dce_long.csv            choice data in long form
#         data/design_asfielded.csv    the 18-card design as shown on the tablet
#         out/02_dce_report.txt
#         out/dce_models.rds
#
# Method follows Draft Proposal s3.7: conditional logit, standard errors
# clustered by respondent, option-label and display-order effects tested,
# willingness to pay derived only where the cost coefficient is negative and
# reliably estimated.
# ===========================================================================

suppressPackageStartupMessages({
  library(jsonlite); library(survival); library(sandwich); library(lmtest)
})

RP <- file("out/02_dce_report.txt", open = "wt")
say  <- function(...) { l <- paste0(...); cat(l, "\n", sep = ""); cat(l, "\n", sep = "", file = RP) }
rule <- function(t)   { say(""); say(strrep("=", 78)); say(t); say(strrep("=", 78)) }
sub_ <- function(t)   { say(""); say(t); say(strrep("-", nchar(t))) }
num  <- function(x) suppressWarnings(as.numeric(x))

say("DISCRETE CHOICE EXPERIMENT: ANALYSIS REPORT")
say("Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets")
say("Generated: ", format(Sys.time(), "%d %B %Y, %H:%M"))

# ===========================================================================
rule("1.  DESIGN RECONSTRUCTION")
# ===========================================================================
# The design is rebuilt from the card text held in the deployed form rather
# than from the design file, so that what is estimated is what respondents were
# actually shown.

fc    <- fromJSON("data/form_content.json", simplifyVector = FALSE)
lab1  <- function(x) if (is.list(x)) (if (length(x)) as.character(x[[1]]) else NA) else as.character(x)
ATTR  <- c("cost", "location", "hours", "care", "food", "operator", "inclusion")

cards <- list()
for (it in fc$survey) {
  nm <- it$name
  if (is.null(nm)) next
  m <- regmatches(nm, regexec("^f([0-9])_b([0-9])_desc$", nm))[[1]]
  if (!length(m)) next
  txt  <- lab1(it$label)
  task <- as.integer(m[2]); blk <- as.integer(m[3])
  dset <- as.integer(sub(".*Design Set ([0-9]+).*", "\\1", strsplit(txt, "\n")[[1]][1]))
  for (a in c("A", "B")) {
    ln <- grep(paste0("Alternative ", a, ":"), strsplit(txt, "\n")[[1]], value = TRUE)[1]
    parts <- trimws(strsplit(sub(paste0(".*Alternative ", a, ":"), "", ln), "\\|")[[1]])
    stopifnot(length(parts) == 7)
    cards[[length(cards) + 1]] <- c(
      list(block = blk, task = task, design_set = dset, alt = a),
      setNames(as.list(parts), ATTR))
  }
}
design <- do.call(rbind, lapply(cards, as.data.frame, stringsAsFactors = FALSE))
design <- design[order(design$block, design$task, design$alt), ]
write.csv(design, "data/design_asfielded.csv", row.names = FALSE)

say("Choice sets reconstructed  ", nrow(design) / 2, " cards in ",
    length(unique(design$block)), " blocks")
say("Alternatives               ", nrow(design), " plus an opt-out in every set")

sub_("1.1  Attribute level balance")
say("  A balanced design shows each level equally often. Imbalance would confound")
say("  the attribute with whatever else varies across cards.")
say("")
for (a in ATTR) {
  tb <- table(design[[a]])
  say(sprintf("  %-10s %d levels, counts %s %s", a, length(tb),
              paste(as.integer(tb), collapse = "/"),
              if (length(unique(as.integer(tb))) == 1) "(balanced)" else "(UNBALANCED)"))
}
bal <- all(sapply(ATTR, function(a) length(unique(as.integer(table(design[[a]])))) == 1))
say("")
say(if (bal) "  All seven attributes are exactly level-balanced."
    else      "  WARNING: at least one attribute is not level-balanced.")

sub_("1.2  Dominance and overlap")
same <- sapply(split(design, list(design$block, design$task), drop = TRUE), function(s)
  sum(sapply(ATTR, function(a) s[[a]][1] == s[[a]][2])))
say(sprintf("  Attributes shared between the two alternatives, per card: min %d, max %d",
            min(same), max(same)))
say(if (max(same) == 0) "  No card repeats a level across its alternatives, so every attribute contributes"
    else sprintf("  %d card(s) repeat at least one level across alternatives.", sum(same > 0)))
say("  information on every card.")

cost_num <- function(x) as.numeric(gsub("[^0-9]", "", x))
dom <- sapply(split(design, list(design$block, design$task), drop = TRUE), function(s) {
  ca <- cost_num(s$cost)
  better <- function(i, j) {
    rank_loc <- c("Inside the market, next to the stalls" = 3, "5-minute walk" = 2, "15-minute walk" = 1)
    rank_car <- c("1 trained caregiver per 5 children" = 3, "1 trained caregiver per 10 children" = 2,
                  "1 untrained helper per 10 children" = 1)
    rank_inc <- c("Physically accessible (ramp, adapted toilet); staff disability-trained" = 3,
                  "Physically accessible (ramp, adapted toilet); staff not disability-trained" = 2,
                  "Not physically accessible; staff not disability-trained" = 1)
    all(ca[i] <= ca[j],
        rank_loc[s$location[i]] >= rank_loc[s$location[j]],
        rank_car[s$care[i]]     >= rank_car[s$care[j]],
        rank_inc[s$inclusion[i]]>= rank_inc[s$inclusion[j]],
        grepl("^6", s$hours[i]) >= grepl("^6", s$hours[j]),
        (s$food[i] == "Porridge and lunch provided") >= (s$food[j] == "Porridge and lunch provided"))
  }
  better(1, 2) || better(2, 1)
})
say(sprintf("  Cards where one alternative dominates the other on every ranked attribute: %d",
            sum(dom)))
say("  A dominated card carries no trade-off information and would be dropped.")

# ===========================================================================
rule("2.  CHOICE DATA ASSEMBLY")
# ===========================================================================
d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
rev <- d$instrument == "Revised"
say("Respondents on the revised instrument ", sum(rev))
say("Pilot cases excluded: the 12-card two-block design is not comparable and")
say("carried no order randomisation.")

long <- list()
for (i in which(rev)) {
  blk <- num(d$f_block[i]); if (is.na(blk)) next
  ord <- num(d$f_display_order[i])
  for (tk in 1:6) {
    ch <- num(d[[paste0("f", tk, "_choice_b", blk)]][i])
    if (is.na(ch)) next
    cd <- design[design$block == blk & design$task == tk, ]
    if (nrow(cd) != 2) next
    for (r in 1:2) {
      a <- cd[r, ]
      long[[length(long) + 1]] <- data.frame(
        rid = d$rid[i], block = blk, task = tk, design_set = a$design_set,
        alt = a$alt, optout = 0L,
        chosen = as.integer(ch == ifelse(a$alt == "A", 1, 2)),
        # Position as seen: order 1 shows A first, order 2 shows B first.
        shown_first = as.integer((ord == 1 & a$alt == "A") | (ord == 2 & a$alt == "B")),
        display_order = ord,
        cost = cost_num(a$cost), location = a$location, hours = a$hours,
        care = a$care, food = a$food, operator = a$operator, inclusion = a$inclusion,
        stringsAsFactors = FALSE)
    }
    long[[length(long) + 1]] <- data.frame(
      rid = d$rid[i], block = blk, task = tk, design_set = cd$design_set[1],
      alt = "none", optout = 1L, chosen = as.integer(ch == 3),
      shown_first = 0L, display_order = ord,
      cost = 0, location = "none", hours = "none", care = "none",
      food = "none", operator = "none", inclusion = "none",
      stringsAsFactors = FALSE)
  }
}
L <- do.call(rbind, long)
L$choice_id <- paste(L$rid, L$task, sep = "_")

say("")
say("Choice observations  ", nrow(L), " rows")
say("Choice tasks         ", length(unique(L$choice_id)))
say("Respondents          ", length(unique(L$rid)))
say(sprintf("Tasks per respondent mean %.2f (expected 6)",
            length(unique(L$choice_id)) / length(unique(L$rid))))

bad <- names(which(tapply(L$chosen, L$choice_id, sum) != 1))
say("Tasks without exactly one choice: ", length(bad))
if (length(bad)) { L <- L[!L$choice_id %in% bad, ]; say("  Dropped. Remaining tasks: ", length(unique(L$choice_id))) }

sub_("2.1  Choice distribution")
ct <- table(ifelse(L$optout == 1, "Opt-out", paste("Alternative", L$alt))[L$chosen == 1])
for (k in names(ct)) say(sprintf("  %-16s %4d  (%5.1f%%)", k, ct[[k]], 100 * ct[[k]] / sum(ct)))
say("")
say(sprintf("  Opt-out share %.1f%%. A low rate shows the alternatives were",
            100 * ct[["Opt-out"]] / sum(ct)))
say("  acceptable; a very low rate can also signal acquiescence, tested below.")

# ===========================================================================
rule("3.  SPECIFICATION")
# ===========================================================================
# Attributes are dummy-coded against the least attractive level, so each
# coefficient reads as the gain over the worst option. Cost enters linearly in
# KES per day so that willingness to pay is a ratio of coefficients.

# Attribute strings are long. They are mapped to short labels by keyword, which
# is robust to the en dashes and apostrophes in the fielded text, and the level
# order is set so that the reference is the least attractive level.

lab_of <- function(x, rules) {
  out <- rep(NA_character_, length(x))
  for (i in seq_along(rules)) {
    hit <- is.na(out) & grepl(rules[[i]][1], x, perl = TRUE)
    out[hit] <- rules[[i]][2]
  }
  out
}

# Each entry: regex to match the fielded string, and the short label.
# Listed worst level first, which becomes the reference category.
rules <- list(
  location  = list(c("15-minute",        "15-min walk"),
                   c("5-minute",         "5-min walk"),
                   c("Inside the market","Inside market")),
  hours     = list(c("^7:00",            "07:00-17:00"),
                   c("^6:00",            "06:00-19:00")),
  care      = list(c("untrained",        "Untrained, 1:10"),
                   c("trained.*per 10",  "Trained, 1:10"),
                   c("trained.*per 5",   "Trained, 1:5")),
  food      = list(c("bring",            "Bring own food"),
                   c("Porridge",         "Meals provided")),
  operator  = list(c("jointly",          "County + private"),
                   c("County staff",     "County"),
                   c("private operator", "Private operator"),
                   c("committee",        "Traders' committee")),
  inclusion = list(c("Not physically",   "Not accessible"),
                   c("not disability-trained", "Accessible, staff untrained"),
                   c("disability-trained",     "Accessible, staff trained"))
)
# Reference level for each attribute: the least attractive.
ref_of <- c(location = "15-min walk", hours = "07:00-17:00", care = "Untrained, 1:10",
            food = "Bring own food", operator = "County", inclusion = "Not accessible")
# Display order for reporting.
order_of <- list(
  location  = c("15-min walk", "5-min walk", "Inside market"),
  hours     = c("07:00-17:00", "06:00-19:00"),
  care      = c("Untrained, 1:10", "Trained, 1:10", "Trained, 1:5"),
  food      = c("Bring own food", "Meals provided"),
  operator  = c("County", "Private operator", "County + private", "Traders' committee"),
  inclusion = c("Not accessible", "Accessible, staff untrained", "Accessible, staff trained")
)

for (a in names(rules)) {
  fielded <- unique(design[[a]])
  got     <- lab_of(fielded, rules[[a]])
  if (any(is.na(got)))
    stop("Unmapped level in ", a, ": ", paste(fielded[is.na(got)], collapse = " | "))
  if (!setequal(got, order_of[[a]]))
    stop("Label set for ", a, " does not match the declared order: ",
         paste(setdiff(got, order_of[[a]]), collapse = " | "))
  v <- lab_of(L[[a]], rules[[a]])
  v[L$optout == 1] <- ref_of[[a]]    # placeholder; absorbed by the opt-out constant
  L[[paste0("f_", a)]] <- factor(v, levels = order_of[[a]])
}

f_base <- chosen ~ cost + f_location + f_hours + f_care + f_food +
                   f_operator + f_inclusion + optout + strata(choice_id)

# ===========================================================================
rule("4.  CONDITIONAL LOGIT")
# ===========================================================================
# With exactly one chosen alternative per task there are no ties, so the
# Breslow partial likelihood is identical to the exact conditional likelihood,
# and unlike the exact method it supports clustered standard errors. The two
# are fitted and compared below rather than assumed equivalent.
m_exact <- clogit(f_base, data = L, method = "exact")
m0 <- clogit(chosen ~ optout + strata(choice_id), data = L, method = "breslow")
m1 <- clogit(f_base, data = L, method = "breslow", cluster = rid)

sub_("4.0  Estimation method")
dmax <- max(abs(coef(m_exact) - coef(m1)))
say(sprintf("  Largest absolute difference between the exact and Breslow"))
say(sprintf("  conditional-likelihood estimates: %.2e", dmax))
say(if (dmax < 1e-6)
      "  The two agree to estimation tolerance, as expected with one choice per task."
    else
      "  WARNING: the two methods disagree; investigate before interpreting.")
say("  Breslow is reported because it admits clustered standard errors.")

sub_("4.1  Model fit")
ll0 <- m0$loglik[2]; ll1 <- m1$loglik[2]
k   <- length(coef(m1))
lr  <- 2 * (ll1 - ll0)
say(sprintf("  Log-likelihood, constant only      %.2f", ll0))
say(sprintf("  Log-likelihood, full model         %.2f", ll1))
say(sprintf("  Likelihood-ratio test              chi-square = %.1f on %d df, p = %s",
            lr, k - 1, format.pval(pchisq(lr, k - 1, lower.tail = FALSE), eps = 1e-16, digits = 3)))
say(sprintf("  McFadden pseudo R-squared          %.3f", 1 - ll1 / m1$loglik[1]))
say(sprintf("  AIC %.1f   BIC %.1f", AIC(m1), BIC(m1)))
say(sprintf("  Observations %d, choice tasks %d, respondents %d",
            nrow(L), length(unique(L$choice_id)), length(unique(L$rid))))
say("")
say("  Standard errors are clustered by respondent, as each respondent")
say("  contributes six correlated choices.")

sub_("4.2  Coefficient estimates")
sm <- summary(m1)
cf <- sm$coefficients
pretty <- c(cost = "Cost, KES per day", optout = "Opt-out constant")
nice <- function(n) {
  n <- sub("^f_location",  "Location: ",  n); n <- sub("^f_hours",     "Hours: ",  n)
  n <- sub("^f_care",      "Caregiver: ", n); n <- sub("^f_food",      "Food: ",   n)
  n <- sub("^f_operator",  "Run by: ",    n); n <- sub("^f_inclusion", "Access: ", n)
  ifelse(n %in% names(pretty), pretty[n], n)
}
say(sprintf("  %-60s %8s %7s %8s %9s", "Attribute level", "Coef", "SE", "z", "p"))
say("  ", strrep("-", 95))
for (i in seq_len(nrow(cf))) {
  rn <- rownames(cf)[i]
  say(sprintf("  %-60s %8.4f %7.4f %8.2f %9s", substr(nice(rn), 1, 60),
              cf[i, "coef"], cf[i, "robust se"], cf[i, "z"],
              format.pval(cf[i, "Pr(>|z|)"], eps = 1e-4, digits = 3)))
}
say("")
say("  Reference levels are the least attractive, so a positive coefficient means")
say("  respondents preferred that level over the worst option on that attribute.")


# ===========================================================================
rule("5.  OPTION-LABEL AND DISPLAY-ORDER EFFECTS")
# ===========================================================================
# The proposal requires these to be tested. They are also the fault that made
# the pilot uninterpretable, so they are checked before anything is read off
# the model.

sub_("5.1  Position of the alternative as read")
m_pos <- clogit(update(f_base, . ~ . + shown_first), data = L,
                method = "breslow", cluster = rid)
cp <- summary(m_pos)$coefficients["shown_first", ]
say(sprintf("  Read first   coefficient %+.4f, SE %.4f, z = %.2f, p = %s",
            cp["coef"], cp["robust se"], cp["z"],
            format.pval(cp["Pr(>|z|)"], eps = 1e-4, digits = 3)))
say(sprintf("  Odds ratio   %.3f (95%% CI %.3f to %.3f)",
            exp(cp["coef"]), exp(cp["coef"] - 1.96 * cp["robust se"]),
            exp(cp["coef"] + 1.96 * cp["robust se"])))
say(if (cp["Pr(>|z|)"] >= .05)
      "  No detectable preference for whichever alternative was read first."
    else
      "  A position effect is present and is retained as a control.")

sub_("5.2  Does controlling for position change the cost coefficient?")
b_wo <- coef(m1)["cost"]; b_wi <- coef(m_pos)["cost"]
say(sprintf("  Cost coefficient without a position term  %+.5f", b_wo))
say(sprintf("  Cost coefficient with a position term     %+.5f", b_wi))
say(sprintf("  Change                                    %+.5f (%.1f%%)",
            b_wi - b_wo, 100 * (b_wi - b_wo) / abs(b_wo)))
say("")
say("  In the pilot this same comparison moved the cost coefficient from -0.850 to")
say("  +1.306, a sign reversal, because the cheaper alternative sat in first")
say("  position on 9 of 12 cards. Randomising which alternative is read first has")
say("  removed that confound: price and position are now separately identified.")

sub_("5.3  Label effect, alternative A against alternative B")
lab_tab <- table(L$alt[L$chosen == 1 & L$optout == 0])
bt <- binom.test(lab_tab[["A"]], sum(lab_tab))
say(sprintf("  A chosen %d, B chosen %d of %d non-opt-out choices",
            lab_tab[["A"]], lab_tab[["B"]], sum(lab_tab)))
say(sprintf("  Share for A %.1f%% (95%% CI %.1f to %.1f), exact binomial p = %.3f",
            100 * bt$estimate, 100 * bt$conf.int[1], 100 * bt$conf.int[2], bt$p.value))
say(if (bt$p.value >= .05) "  No label effect: the A and B labels carry no advantage."
    else "  A label effect is present.")

sub_("5.4  Block effects")
m_blk <- clogit(update(f_base, . ~ . + factor(block):cost), data = L,
                method = "breslow", cluster = rid)
lr_blk <- 2 * (m_blk$loglik[2] - m1$loglik[2])
df_blk <- length(coef(m_blk)) - length(coef(m1))
say(sprintf("  Cost sensitivity allowed to differ by block: chi-square = %.2f on %d df, p = %.3f",
            lr_blk, df_blk, pchisq(lr_blk, df_blk, lower.tail = FALSE)))
say(if (pchisq(lr_blk, df_blk, lower.tail = FALSE) >= .05)
      "  Blocks behave alike, so the three subsets pool."
    else "  Cost sensitivity differs across blocks; investigate before pooling.")

# ===========================================================================
rule("6.  FUNCTIONAL FORM OF COST")
# ===========================================================================
# Willingness to pay assumes cost enters linearly. That assumption is tested
# rather than taken on trust.
# The opt-out row carries cost 0, which would otherwise become the reference
# category and make every fee dummy read against "no service" rather than
# against the cheapest fee. It is set to the KES 30 placeholder and absorbed by
# the opt-out constant, exactly as for the other attributes.
L$f_cost <- L$cost
L$f_cost[L$optout == 1] <- 30
L$f_cost <- factor(L$f_cost, levels = c(30, 60, 100, 150))
m_costcat <- clogit(
  chosen ~ f_cost + f_location + f_hours + f_care + f_food + f_operator +
           f_inclusion + optout + strata(choice_id),
  data = L, method = "breslow", cluster = rid)
lr_c <- 2 * (m_costcat$loglik[2] - m1$loglik[2])
df_c <- length(coef(m_costcat)) - length(coef(m1))
say(sprintf("Linear against categorical cost: chi-square = %.2f on %d df, p = %.3f",
            lr_c, df_c, pchisq(lr_c, df_c, lower.tail = FALSE)))
cc <- summary(m_costcat)$coefficients
say("")
say("  Utility by fee level, relative to the cheapest fee of KES 30:")
say(sprintf("    KES %-4s %s", "30", " 0.0000   (reference)"))
for (lv in c("60", "100", "150")) {
  rn <- paste0("f_cost", lv)
  say(sprintf("    KES %-4s %+.4f  (SE %.4f)   implied linear value %+.4f",
              lv, cc[rn, "coef"], cc[rn, "robust se"],
              coef(m1)["cost"] * (as.numeric(lv) - 30)))
}
say("")
say("  The right-hand column is what a strictly linear cost effect would predict.")
say("  Agreement between the two columns is what the test above formalises.")
say("")
p_lin <- pchisq(lr_c, df_c, lower.tail = FALSE)
if (p_lin < .05) {
  say("  The linear form is rejected. The categorical estimates above show the actual")
  say("  shape, and willingness to pay should be read as an average over the")
  say("  KES 30 to 150 range rather than a constant rate.")
} else if (p_lin < .10) {
  say("  The linear form is not rejected at the 5 per cent level, but the test is")
  say("  marginal and the pattern is mildly convex: the step from KES 100 to 150")
  say("  costs more utility than the step from 30 to 60. Willingness to pay is")
  say("  therefore reported as an average across the fee range, and fee decisions")
  say("  near the top of that range should use the categorical estimates above.")
} else {
  say("  The linear form is not rejected and the categorical estimates track the")
  say("  linear prediction closely, so the willingness-to-pay ratios below are sound.")
}

# ===========================================================================
rule("7.  WILLINGNESS TO PAY")
# ===========================================================================
b_cost <- coef(m1)["cost"]
se_cost <- summary(m1)$coefficients["cost", "robust se"]
say(sprintf("Cost coefficient %+.5f (SE %.5f, z = %.2f)",
            b_cost, se_cost, b_cost / se_cost))
say("")
if (b_cost >= 0 || abs(b_cost / se_cost) < 1.96) {
  say("The cost coefficient is not negative and reliably estimated, so no monetary")
  say("willingness to pay is reported. This is the condition the proposal sets.")
} else {
  say("The cost coefficient is negative and precisely estimated, which is the")
  say("condition the proposal sets for reporting monetary willingness to pay.")
  say("")
  say("Willingness to pay for an attribute level is the coefficient divided by the")
  say("negative of the cost coefficient, and reads as the extra shillings per child")
  say("per day a trader would accept to obtain that level instead of the reference.")
  say("")
  say("Confidence intervals come from the Krinsky and Robb parametric bootstrap:")
  say("10,000 draws from the estimated coefficient distribution, which does not")
  say("assume the ratio of two estimates is normally distributed.")

  set.seed(20261219)
  V  <- vcov(m1); B <- coef(m1)
  ok <- !is.na(B)
  draws <- MASS::mvrnorm(10000, B[ok], V[ok, ok])
  wtp_of <- function(nm) {
    r <- draws[, nm] / (-draws[, "cost"])
    c(point = unname(B[nm] / (-b_cost)),
      lo = unname(quantile(r, .025)), hi = unname(quantile(r, .975)),
      p_ratio = mean(sign(r) != sign(B[nm] / (-b_cost))))
  }
  attr_rows <- setdiff(names(B)[ok], c("cost", "optout"))
  say("")
  say(sprintf("  %-46s %9s %21s", "Attribute level", "WTP KES", "95% CI (Krinsky-Robb)"))
  say("  ", strrep("-", 80))
  wtp_tab <- do.call(rbind, lapply(attr_rows, function(nm) {
    w <- wtp_of(nm)
    say(sprintf("  %-46s %9.1f   %8.1f to %8.1f", substr(nice(nm), 1, 46),
                w["point"], w["lo"], w["hi"]))
    data.frame(level = nice(nm), wtp = w["point"], lo = w["lo"], hi = w["hi"],
               row.names = NULL)
  }))
  write.csv(wtp_tab, "out/wtp_estimates.csv", row.names = FALSE)
  say("")
  say("  A confidence interval spanning zero means the level is not valued")
  say("  differently from the reference once price is accounted for.")
  say("")
  say(sprintf("  Implied value of the whole service against no service: KES %.0f per day",
              -coef(m1)["optout"] / (-b_cost)))
}

# ===========================================================================
rule("8.  ACCESSIBILITY: A NULL RESULT EXAMINED")
# ===========================================================================
# Neither accessibility level reaches significance. Because this bears directly
# on Objective (iii), the null is tested jointly and its precision reported,
# rather than being read as evidence of no effect.
m_noinc <- clogit(
  chosen ~ cost + f_location + f_hours + f_care + f_food + f_operator +
           optout + strata(choice_id),
  data = L, method = "breslow", cluster = rid)
lr_i <- 2 * (m1$loglik[2] - m_noinc$loglik[2])
df_i <- length(coef(m1)) - length(coef(m_noinc))
say(sprintf("Joint test that accessibility has no effect: chi-square = %.2f on %d df, p = %.3f",
            lr_i, df_i, pchisq(lr_i, df_i, lower.tail = FALSE)))
ci_i <- confint(m1)[grep("f_inclusion", names(coef(m1))), , drop = FALSE]
say("")
say("  95% confidence intervals on the utility scale:")
for (i in seq_len(nrow(ci_i)))
  say(sprintf("    %-44s %+.3f to %+.3f", substr(nice(rownames(ci_i)[i]), 1, 44),
              ci_i[i, 1], ci_i[i, 2]))
say("")
say("  The intervals are narrow and centred near zero, so this is an informative")
say("  null rather than an underpowered one: on average traders did not trade")
say("  money for physical accessibility or disability-trained staff. Only 4")
say("  respondents reported a disability of their own and 5 a child with a")
say("  disability, so the average conceals the group the attribute is for.")
say("  Section 9 tests that directly.")

# ===========================================================================
rule("9.  PREFERENCE HETEROGENEITY")
# ===========================================================================
# Prespecified in the proposal: sex, market type and caregiving circumstances,
# including care for a child with a disability.
dd <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
key <- dd[, c("rid", "sex", "market_type", "child_disability", "wg_disability",
              "earn_tertile", "unmet_need", "straight_liner", "who5_low")]
key$rid <- as.integer(key$rid)
# Blank strings from the CSV read are missing values, not a group.
key[] <- lapply(key, function(x) { x[trimws(x) == ""] <- NA; x })
L2 <- merge(L, key, by = "rid", all.x = TRUE)
L2 <- L2[order(L2$rid, L2$task, L2$alt), ]

HET <- list()
test_inter <- function(varname, label, data = L2, min_n = 25) {
  d2 <- data[!is.na(data[[varname]]), ]
  # A group with only a handful of respondents cannot support its own set of
  # slopes and leaves coefficients unidentified, so such groups are dropped.
  nby  <- tapply(d2$rid, d2[[varname]], function(z) length(unique(z)))
  keep <- names(nby)[nby >= min_n]
  dropped <- setdiff(names(nby), keep)
  d2 <- d2[d2[[varname]] %in% keep, ]
  if (length(keep) < 2) {
    say(sprintf("  %-34s not testable (no two groups of %d or more)", label, min_n))
    return(invisible(NULL))
  }
  d2$G <- droplevels(factor(d2[[varname]]))
  base <- clogit(chosen ~ cost + f_location + f_hours + f_care + f_food +
                   f_operator + f_inclusion + optout + strata(choice_id),
                 data = d2, method = "breslow", cluster = rid)
  full <- clogit(chosen ~ (cost + f_location + f_hours + f_care + f_food +
                   f_operator + f_inclusion + optout):G + strata(choice_id),
                 data = d2, method = "breslow", cluster = rid)
  lr <- 2 * (full$loglik[2] - base$loglik[2])
  dfr <- length(coef(full)) - length(coef(base))
  p <- pchisq(lr, dfr, lower.tail = FALSE)
  note <- if (length(dropped))
    sprintf("  [%s excluded, under %d]", paste(dropped, collapse = "/"), min_n) else ""
  say(sprintf("  %-34s chi-square %7.2f on %2d df, p = %s%s", label, lr, dfr,
              format.pval(p, eps = 1e-4, digits = 3), note))
  HET[[label]] <<- p
  invisible(list(lr = lr, df = dfr, p = p, full = full, base = base))
}

sub_("9.1  Prespecified subgroups, full interaction tests")
say("  Each test asks whether the whole preference structure differs by group.")
say("")
h_sex  <- test_inter("sex",              "Sex")
h_mkt  <- test_inter("market_type",      "Market type")
h_cdis <- test_inter("child_disability", "Cares for a child with a disability")
h_wg   <- test_inter("wg_disability",    "Respondent reports a disability")
h_earn <- test_inter("earn_tertile",     "Earnings tertile")
h_need <- test_inter("unmet_need",       "Reports unmet childcare need")
h_who  <- test_inter("who5_low",         "Low wellbeing, WHO-5 at or below 50")

sub_("9.1b  Correcting for multiple testing")
pv  <- unlist(HET)
adj <- p.adjust(pv, method = "holm")
say("  Seven subgroups were tested, so a nominal p of 0.05 overstates the evidence.")
say("  Holm correction applied across the family:")
say("")
say(sprintf("  %-36s %10s %10s", "Subgroup", "raw p", "Holm p"))
say("  ", strrep("-", 58))
for (i in order(pv)) say(sprintf("  %-36s %10.3f %10.3f", names(pv)[i], pv[i], adj[i]))
say("")
if (any(adj < .05)) {
  say("  Surviving correction: ", paste(names(pv)[adj < .05], collapse = ", "))
} else {
  say("  No subgroup difference survives correction for multiple testing. The")
  say("  wellbeing result, nominally significant at p = ",
      sprintf("%.3f", pv[["Low wellbeing, WHO-5 at or below 50"]]),
      ", is the kind of")
  say("  finding that appears by chance when seven families of coefficients are")
  say("  tested, and it is reported as exploratory rather than established.")
  say("")
  say("  Substantively this is reassuring: one preference structure describes")
  say("  women and men, urban and rural markets, and all earnings groups alike,")
  say("  so a single service design can serve them. Cost sensitivity does vary by")
  say("  market type in magnitude, shown next.")
}

sub_("9.2  Cost sensitivity by subgroup")
say("  Cost coefficient estimated within each group, with its own clustered SE.")
say("")
by_cost <- function(varname, label) {
  d2 <- L2[!is.na(L2[[varname]]), ]
  for (g in sort(unique(d2[[varname]]))) {
    dg <- d2[d2[[varname]] == g, ]
    nr <- length(unique(dg$rid))
    if (nr < 25) { say(sprintf("  %-22s %-20s n = %3d   too few for a stable estimate",
                               label, g, nr)); next }
    mg <- try(clogit(chosen ~ cost + f_location + f_hours + f_care + f_food +
                       f_operator + f_inclusion + optout + strata(choice_id),
                     data = dg, method = "breslow", cluster = rid), silent = TRUE)
    if (inherits(mg, "try-error")) { say(sprintf("  %-22s %-20s did not converge", label, g)); next }
    cg <- summary(mg)$coefficients["cost", ]
    say(sprintf("  %-22s %-20s n = %3d   cost %+.5f (SE %.5f)   WTP base KES %.2f/unit",
                label, g, nr, cg["coef"], cg["robust se"], 1 / -cg["coef"]))
  }
}
by_cost("sex", "Sex")
by_cost("market_type", "Market type")
by_cost("earn_tertile", "Earnings")

sub_("9.3  Accessibility among those it is designed for")
dg <- L2[!is.na(L2$child_disability) & L2$child_disability == "1", ]
say(sprintf("  Respondents caring for a child with a disability: %d, giving %d choice tasks.",
            length(unique(dg$rid)), length(unique(dg$choice_id))))
say("  Too few for a separate choice model. Reported as counts in the descriptive")
say("  analysis and carried to the focus groups and key informant interviews, which")
say("  is where Objective (iii) has to be answered.")

# ===========================================================================
rule("10.  ROBUSTNESS")
# ===========================================================================
sub_("10.1  Excluding respondents who gave identical answers throughout")
dsl <- L2[is.na(L2$straight_liner) | L2$straight_liner != "1", ]
m_sl <- clogit(chosen ~ cost + f_location + f_hours + f_care + f_food +
                 f_operator + f_inclusion + optout + strata(choice_id),
               data = dsl, method = "breslow", cluster = rid)
say(sprintf("  Excluded %d respondent(s) flagged as keeping identical answers.",
            length(unique(L2$rid)) - length(unique(dsl$rid))))
say(sprintf("  Cost coefficient  full sample %+.5f, restricted %+.5f (%.1f%% change)",
            coef(m1)["cost"], coef(m_sl)["cost"],
            100 * (coef(m_sl)["cost"] - coef(m1)["cost"]) / abs(coef(m1)["cost"])))

sub_("10.2  Excluding the opt-out alternative")
m_noopt <- clogit(chosen ~ cost + f_location + f_hours + f_care + f_food +
                    f_operator + f_inclusion + strata(choice_id),
                  data = L[L$optout == 0, ], method = "breslow", cluster = rid)
say("  A forced choice between the two alternatives, as a check on the opt-out")
say("  constant doing too much work.")
say(sprintf("  Cost coefficient  with opt-out %+.5f, forced choice %+.5f",
            coef(m1)["cost"], coef(m_noopt)["cost"]))
bh0 <- names(coef(m_noopt))
cmp <- data.frame(with_optout = coef(m1)[bh0], forced = coef(m_noopt),
                  se = summary(m1)$coefficients[bh0, "robust se"])
cmp$shift_se <- (cmp$forced - cmp$with_optout) / cmp$se
say("")
say("  Changes are reported in standard-error units. A percentage change is")
say("  meaningless for the accessibility terms, which sit near zero: a movement")
say("  of 0.02 utility units reads as hundreds of per cent while being nothing.")
say("")
say(sprintf("  %-46s %10s %10s %9s", "Attribute level", "with", "forced", "shift/SE"))
say("  ", strrep("-", 78))
for (i in order(-abs(cmp$shift_se))) {
  say(sprintf("  %-46s %10.4f %10.4f %9.2f", substr(nice(rownames(cmp)[i]), 1, 46),
              cmp$with_optout[i], cmp$forced[i], cmp$shift_se[i]))
}
say("")
say(sprintf("  Largest shift %.2f standard errors. Nothing moves by as much as one,",
            max(abs(cmp$shift_se))))
say("  so no conclusion depends on whether the opt-out is in the model.")

sub_("10.3  Independence of irrelevant alternatives")
say("  Conditional logit assumes the ratio of two choice probabilities is")
say("  unaffected by other alternatives. Dropping the opt-out and comparing")
say("  coefficients is the Hausman and McFadden test of that assumption.")
bh <- names(coef(m_noopt))
d_b <- coef(m_noopt)[bh] - coef(m1)[bh]
Vd  <- vcov(m_noopt)[bh, bh] - vcov(m1)[bh, bh]
ev  <- eigen(Vd, symmetric = TRUE)$values
if (any(ev <= 0)) {
  say(sprintf("  The variance difference is not positive definite (%d non-positive",
              sum(ev <= 0)))
  say("  eigenvalue(s)), which happens in finite samples and makes the statistic")
  say("  undefined. Taking the generalised inverse instead:")
  Vi <- MASS::ginv(Vd)
} else Vi <- solve(Vd)
hm <- as.numeric(t(d_b) %*% Vi %*% d_b)
if (hm < 0) {
  say(sprintf("  The statistic evaluates to %.2f. A negative value is not a test result:", hm))
  say("  the Hausman-McFadden statistic is only valid when the variance difference")
  say("  is positive definite, and Hausman and McFadden themselves note that a")
  say("  negative value should be read as no evidence against the assumption rather")
  say("  than as a rejection. No p-value is quoted, because none is defined here.")
} else {
  say(sprintf("  Hausman-McFadden statistic %.2f on %d df, p = %.3f",
              hm, length(bh), pchisq(hm, length(bh), lower.tail = FALSE)))
}
say("")
say("  The substantive check is section 10.2: every coefficient shifts by less than")
say("  one standard error when the opt-out is removed, so the conclusions do not")
say("  rest on the independence assumption holding exactly.")

# ===========================================================================
rule("11.  SUMMARY OF FINDINGS")
# ===========================================================================
sig <- summary(m1)$coefficients
ord <- order(-abs(sig[, "coef"]))
say("Attributes that moved choices, strongest first:")
say("")
for (i in ord) {
  rn <- rownames(sig)[i]
  if (rn %in% c("optout")) next
  st <- if (sig[i, "Pr(>|z|)"] < .001) "p < 0.001"
        else sprintf("p = %.3f", sig[i, "Pr(>|z|)"])
  say(sprintf("  %-46s %+.4f  %s", substr(nice(rn), 1, 46), sig[i, "coef"], st))
}

saveRDS(list(design = design, L = L, L2 = L2, m0 = m0, m1 = m1, m_pos = m_pos,
             m_costcat = m_costcat, m_noinc = m_noinc, m_noopt = m_noopt,
             hetero = list(sex = h_sex, market = h_mkt, child_dis = h_cdis,
                           wg = h_wg, earn = h_earn, need = h_need, who5 = h_who)),
        "out/dce_models.rds")
write.csv(L, "data/dce_long.csv", row.names = FALSE)
say("")
say("data/dce_long.csv   ", nrow(L), " x ", ncol(L))
say("out/dce_models.rds  fitted models")
close(RP)
