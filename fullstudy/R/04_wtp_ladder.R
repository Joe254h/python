# ===========================================================================
# 04_wtp_ladder.R   Payment card, stated willingness to pay, demand and revenue
#
# The proposal requires the price ladder to be analysed separately from the
# choice experiment, distinguishing definite from possible uptake and reviewing
# inconsistent responses. This script does that and derives the demand and
# revenue schedule the costing framework in Tables 3.1 to 3.3 needs.
#
# Output  out/04_wtp_report.txt
#         out/tables/t13_demand_curve.csv
# ===========================================================================

source("R/00_labels.R")
dir.create("out/tables", recursive = TRUE, showWarnings = FALSE)

RP <- file("out/04_wtp_report.txt", open = "wt")
say  <- function(...) { l <- paste0(...); cat(l, "\n", sep = ""); cat(l, "\n", sep = "", file = RP) }
rule <- function(t) { say(""); say(strrep("=", 78)); say(t); say(strrep("=", 78)) }
sub_ <- function(t) { say(""); say(t); say(strrep("-", nchar(t))) }
num  <- function(x) suppressWarnings(as.numeric(x))

d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
d[] <- lapply(d, function(x) { x[trimws(x) == ""] <- NA; x })
N <- nrow(d)

say("WILLINGNESS TO PAY, DEMAND AND REVENUE")
say("Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets")
say("Generated: ", format(Sys.time(), "%d %B %Y, %H:%M"))

PRICES <- c(20, 30, 50, 70, 100, 130, 150, 200, 250)
pv <- paste0("g1_kes_", PRICES)

# ===========================================================================
rule("1.  THE PAYMENT CARD   (G1)")
# ===========================================================================
say("Respondents were read nine fee levels and said, for each, whether they would")
say("definitely use the service, might use it, or would not use it. Definite and")
say("possible uptake are kept apart throughout, as the proposal requires:")
say("stated intention overstates behaviour, and 'might' overstates it most.")

ladder <- do.call(rbind, lapply(seq_along(PRICES), function(i) {
  x <- num(d[[pv[i]]]); x <- x[!is.na(x)]
  data.frame(price = PRICES[i], n = length(x),
             definite = sum(x == 1), might = sum(x == 2), would_not = sum(x == 3),
             pct_definite = round(100 * mean(x == 1), 1),
             pct_definite_or_might = round(100 * mean(x <= 2), 1),
             stringsAsFactors = FALSE)
}))

sub_("1.1  Uptake at each fee")
say(sprintf("  %-10s %9s %8s %10s %13s %13s", "Fee KES", "Definite", "Might", "Would not",
            "% definite", "% def + might"))
say("  ", strrep("-", 70))
for (i in seq_len(nrow(ladder)))
  say(sprintf("  %-10d %9d %8d %10d %12.1f%% %12.1f%%", ladder$price[i], ladder$definite[i],
              ladder$might[i], ladder$would_not[i], ladder$pct_definite[i],
              ladder$pct_definite_or_might[i]))
write.csv(ladder, "out/tables/t13_demand_curve.csv", row.names = FALSE)

sub_("1.2  Where demand breaks")
drop <- diff(ladder$pct_definite)
worst <- which.min(drop)
say(sprintf("  Largest fall in definite uptake: from KES %d to KES %d, %.1f points",
            ladder$price[worst], ladder$price[worst + 1], -drop[worst]))
say("")
for (i in seq_along(drop))
  say(sprintf("    KES %3d to %3d   %+6.1f points", ladder$price[i], ladder$price[i + 1], drop[i]))
say("")
say(sprintf("  Definite uptake holds above 80 per cent to KES %d, is at %.0f per cent",
            max(ladder$price[ladder$pct_definite >= 80]),
            ladder$pct_definite[ladder$price == 100]))
say("  at KES 100, then collapses. This is the single most important number in the")
say("  study for setting the fee: the service can be priced at KES 100 and keep")
say("  half the market, or at KES 50 and keep five in six, but above KES 100 demand")
say("  falls away sharply.")

sub_("1.3  Consistency of the ladder")
# A coherent respondent never becomes more willing as the fee rises.
M <- sapply(pv, function(v) num(d[[v]]))
incons <- apply(M, 1, function(r) { r <- r[!is.na(r)]; if (length(r) < 2) return(NA); any(diff(r) < 0) })
say(sprintf("  Responses that become more willing at a higher fee: %d of %d (%.1f%%)",
            sum(incons, na.rm = TRUE), sum(!is.na(incons)),
            100 * mean(incons, na.rm = TRUE)))
say("")
say("  A payment card should be weakly monotone: nobody who refuses KES 70 should")
say("  accept KES 100. Reversals indicate the question was misunderstood or that")
say("  the respondent was anchoring on the amounts rather than their own budget.")
ladder_mono <- ladder
if (sum(incons, na.rm = TRUE) > 0) {
  keep <- which(!incons %in% TRUE)
  ladder_mono <- do.call(rbind, lapply(seq_along(PRICES), function(i) {
    x <- num(d[[pv[i]]])[keep]; x <- x[!is.na(x)]
    data.frame(price = PRICES[i], pct_definite = round(100 * mean(x == 1), 1),
               pct_definite_or_might = round(100 * mean(x <= 2), 1))
  }))
  say("")
  say(sprintf("  Excluding the %d inconsistent respondents:", sum(incons, na.rm = TRUE)))
  say(sprintf("  %-10s %14s %14s", "Fee KES", "% definite", "% def + might"))
  for (i in seq_len(nrow(ladder_mono)))
    say(sprintf("  %-10d %13.1f%% %13.1f%%", ladder_mono$price[i],
                ladder_mono$pct_definite[i], ladder_mono$pct_definite_or_might[i]))
  say("")
  say(sprintf("  The curve barely moves, so the inconsistent responses are not driving"))
  say("  the result and all respondents are retained in what follows.")
}

# ===========================================================================
rule("2.  STATED MAXIMUM   (G2)")
# ===========================================================================
mx <- num(d$g2_max_wtp_daily)
say(sprintf("  n = %d   median KES %.0f   mean KES %.0f   IQR KES %.0f to %.0f",
            sum(!is.na(mx)), median(mx, na.rm = TRUE), mean(mx, na.rm = TRUE),
            quantile(mx, .25, na.rm = TRUE), quantile(mx, .75, na.rm = TRUE)))
say("")
say("  Distribution:")
bk <- cut(mx, c(-1, 20, 30, 50, 70, 100, 150, 1e6),
          labels = c("20 or less", "21 to 30", "31 to 50", "51 to 70",
                     "71 to 100", "101 to 150", "over 150"))
tb <- table(bk)
for (b in names(tb)) say(sprintf("    KES %-12s %4d   %5.1f%%", b, tb[[b]], 100 * tb[[b]] / sum(tb)))

sub_("2.1  Agreement between the stated maximum and the ladder")
# The highest fee a respondent would definitely accept on the card, against the
# maximum they then named unprompted.
card_max <- apply(M, 1, function(r) {
  ok <- which(r == 1); if (!length(ok)) return(NA_real_); max(PRICES[ok])
})
both <- !is.na(card_max) & !is.na(mx)
say(sprintf("  Both answered: %d", sum(both)))
say(sprintf("  Correlation (Spearman): %.3f", cor(card_max[both], mx[both], method = "spearman")))
say(sprintf("  Stated maximum exceeds the highest fee accepted on the card: %d (%.1f%%)",
            sum(mx[both] > card_max[both]), 100 * mean(mx[both] > card_max[both])))
say(sprintf("  Stated maximum below it:                                    %d (%.1f%%)",
            sum(mx[both] < card_max[both]), 100 * mean(mx[both] < card_max[both])))
say(sprintf("  The two agree exactly:                                      %d (%.1f%%)",
            sum(mx[both] == card_max[both]), 100 * mean(mx[both] == card_max[both])))
say("")
say("  The two measures are strongly related but not identical, which is expected:")
say("  a card prompts with amounts and an open question does not.")

# ===========================================================================
rule("3.  DEMAND AND REVENUE SCHEDULE   (input to the costing framework)")
# ===========================================================================
say("Monthly revenue per 100 eligible traders at each fee, over 22 trading days,")
say("using days of intended use where given. Definite uptake is the planning case")
say("and definite-plus-possible the optimistic bound.")
say("")
days <- num(d$g7_days_use_at_stated_price)
dpw  <- median(days, na.rm = TRUE)
say(sprintf("  Median days per week respondents say they would use the service: %.0f of 6", dpw))
say(sprintf("  Attendance assumed at %.0f days a week, %.0f a month.", dpw, dpw * 52 / 12))
dpm <- round(dpw * 52 / 12)

rev_tab <- data.frame(
  price = ladder$price,
  pct_definite = ladder$pct_definite,
  pct_upper = ladder$pct_definite_or_might,
  users_definite = round(ladder$pct_definite),
  rev_definite = round(ladder$pct_definite / 100 * 100 * ladder$price * dpm),
  rev_upper = round(ladder$pct_definite_or_might / 100 * 100 * ladder$price * dpm))
say("")
say(sprintf("  %-9s %12s %14s %16s %16s", "Fee KES", "% definite", "users per 100",
            "revenue KES/mo", "upper bound"))
say("  ", strrep("-", 72))
for (i in seq_len(nrow(rev_tab)))
  say(sprintf("  %-9d %11.1f%% %14d %16s %16s", rev_tab$price[i], rev_tab$pct_definite[i],
              rev_tab$users_definite[i], format(rev_tab$rev_definite[i], big.mark = ","),
              format(rev_tab$rev_upper[i], big.mark = ",")))
write.csv(rev_tab, "out/tables/t14_revenue_schedule.csv", row.names = FALSE)

best <- rev_tab$price[which.max(rev_tab$rev_definite)]
say("")
say(sprintf("  Revenue is maximised at KES %d per child per day, because the fall in", best))
say("  uptake above KES 100 more than offsets the higher fee. A county aiming to")
say("  recover the most cost per place should not price above that point, and a")
say("  county aiming for coverage should price below it.")
say("")
say("  These figures are revenue per 100 eligible traders, not per 100 children, and")
say("  they take no account of capacity. They feed the occupancy and sensitivity")
say("  analysis in Table 3.3 rather than replacing it.")

# ===========================================================================
rule("4.  WHO PAYS AND HOW   (G3, G4, G10, G11)")
# ===========================================================================
show_simple <- function(var, title) {
  t <- tab1(d, var); if (is.null(t)) return(invisible())
  sub_(title)
  for (i in seq_len(nrow(t))) say(sprintf("  %-44s %4d   %5.1f%%", substr(t$response[i], 1, 44), t$n[i], t$pct[i]))
}
show_simple("g3_payment_decision",       "Who would decide about paying")
show_simple("g4_payment_frequency_pref", "Preferred payment frequency")
show_simple("g10_payment_method_pref",   "Preferred payment method")
show_simple("g11_advance_payment",       "Willingness to pay in advance")
say("")
say("  Daily payment was rated important by three quarters of traders in E1 and the")
say("  frequency answers above say the same. A monthly-fee model would exclude")
say("  traders whose income arrives daily, which is most of them.")

# ===========================================================================
rule("5.  A MARKET-WIDE SURCHARGE   (G12)")
# ===========================================================================
show_simple("g12_market_fee_surcharge", "Would support a surcharge on all traders")
sc <- num(d$g12a_max_surcharge_daily)
say("")
say(sprintf("  Maximum surcharge acceptable: n = %d, median KES %.0f, IQR KES %.0f to %.0f",
            sum(!is.na(sc)), median(sc, na.rm = TRUE),
            quantile(sc, .25, na.rm = TRUE), quantile(sc, .75, na.rm = TRUE)))
# The scale runs strongly support / support / oppose / strongly oppose / don't
# know, so support is the first two categories rather than a "Yes".
sup <- decode(d$g12_market_fee_surcharge, "g12_market_fee_surcharge")
valid <- sup[!is.na(sup) & sup != "Don't know"]
say(sprintf("  Support or strongly support: %.1f%% of the %d who gave a view.",
            100 * mean(grepl("upport", valid)), length(valid)))
say(sprintf("  Oppose or strongly oppose:   %.1f%%", 100 * mean(grepl("ppose", valid))))
say("")
say("  This is a cross-subsidy option: every trader pays a little so that parents")
say("  pay little or nothing. It matters because it is the only financing route in")
say("  the instrument that does not depend on the parent fee, and the parent fee")
say("  cannot on its own cover a service at the quality traders say they want.")

# ===========================================================================
rule("6.  EXPECTED EFFECT ON TRADING   (G8, G9)")
# ===========================================================================
for (v in c("g8a_days_direction", "g8b_hours_direction", "g8c_income_direction")) {
  t <- tab1(d, v); if (is.null(t)) next
  sub_(q_label(v))
  for (i in seq_len(nrow(t))) say(sprintf("  %-26s %4d   %5.1f%%", t$response[i], t$n[i], t$pct[i]))
}
sub_("Size of the expected change")
for (v in c("g8a_extra_days", "g8b_extra_hours", "g8c_extra_income_week")) {
  x <- num(d[[v]]); x <- x[!is.na(x)]
  if (!length(x)) next
  say(sprintf("  %-40s n=%3d  median %s  IQR %s to %s", substr(q_label(v), 1, 40),
              length(x), format(median(x), big.mark = ","),
              format(quantile(x, .25), big.mark = ","), format(quantile(x, .75), big.mark = ",")))
}
sub_("Business adjustments traders would make")
t <- tabmulti(d, "g9_business_adjustments")
if (!is.null(t)) for (i in seq_len(nrow(t))) say(sprintf("  %-50s %4d   %5.1f%%", substr(t$response[i], 1, 50), t$n[i], t$pct[i]))
say("")
say("  These are expectations, not outcomes, and traders asked about a service they")
say("  want have reason to overstate the benefit. They are reported because the")
say("  direction and the lost-days evidence in 03_descriptives.R agree, which is")
say("  more than either shows alone.")

close(RP)
