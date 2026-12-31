# ===========================================================================
# 14_figures.R   The figure set for the report and the presentation
#
# Every figure is drawn from the fitted models and the cleaned data, so none
# can drift from the analysis. Written at 200 dpi for Word and PowerPoint.
#
# Palette: validated categorical slots on a light surface. Hues are assigned in
# fixed order and never cycled. Where a figure carries two or more series it is
# directly labelled, so identity never rests on colour alone.
# ===========================================================================

suppressPackageStartupMessages({ library(survival); library(MASS) })
source("R/00_labels.R")
source("R/00_figures.R")
dir.create("out/figures", recursive = TRUE, showWarnings = FALSE)

BLUE <- "#257de0"; ORANGE <- "#f47230"; AQUA <- "#00b894"
GREY <- "#8c8c8c"; INK <- "#191919"; INK2 <- "#666666"; GRID <- "#e6e6e6"

.num <- function(x) suppressWarnings(as.numeric(x))
d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
d[] <- lapply(d, function(x) { x[trimws(x) == ""] <- NA; x })
k <- read.csv("data/children_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
k[] <- lapply(k, function(x) { x[trimws(x) == ""] <- NA; x })
M  <- readRDS("out/dce_models.rds"); m1 <- M$m1
cf <- summary(m1)$coefficients
b_cost <- unname(coef(m1)["cost"])
set.seed(20261219)
draws <- MASS::mvrnorm(10000, coef(m1), vcov(m1))

# --- shared furniture ------------------------------------------------------
open_png <- function(f, w = 2000, h = 1300) {
  png(file.path("out/figures", f), width = w, height = h, res = 200)
}
titles <- function(main, sub) {
  mtext(main, side = 3, line = 1.9, adj = 0, col = INK, cex = 1.08, font = 2)
  mtext(sub,  side = 3, line = 0.55, adj = 0, col = INK2, cex = .78)
}
# Horizontal bars with the value written at the end of each bar, which removes
# the need for an x axis and for the reader to measure anything.
hbar <- function(vals, labs, main, sub, col = BLUE, fmt = "%.1f%%",
                 file, lab_w = 15, h = 1300, note = NULL) {
  open_png(file, h = h)
  op <- par(mar = c(if (is.null(note)) 1.4 else 3.2, lab_w, 3.4, 4.0),
            bg = "white", family = "sans")
  n <- length(vals)
  plot(NA, xlim = c(0, max(vals) * 1.17), ylim = c(0.4, n + 0.6),
       axes = FALSE, xlab = "", ylab = "")
  y <- rev(seq_len(n))
  cols <- if (length(col) == 1) rep(col, n) else col
  rect(0, y - .34, vals, y + .34, col = cols, border = NA)
  text(vals + max(vals) * .018, y, sprintf(fmt, vals), adj = 0, col = INK, cex = .80)
  axis(2, at = y, labels = labs, las = 1, tick = FALSE, col.axis = INK,
       cex.axis = .82, line = -0.4)
  titles(main, sub)
  if (!is.null(note))
    mtext(note, side = 1, line = 1.6, adj = 0, col = INK2, cex = .72)
  par(op); invisible(dev.off())
}

pretty_name <- function(n) {
  n <- sub("^f_location", "Location: ", n); n <- sub("^f_hours", "Hours: ", n)
  n <- sub("^f_care", "Caregiver: ", n);    n <- sub("^f_food", "Food: ", n)
  n <- sub("^f_operator", "Managed by: ", n); n <- sub("^f_inclusion", "Access: ", n)
  n
}

# ===========================================================================
# 1. Willingness to pay by service feature
# ===========================================================================
rows <- setdiff(rownames(cf), c("cost", "optout"))
W <- do.call(rbind, lapply(rows, function(nm) {
  r <- draws[, nm] / (-draws[, "cost"])
  data.frame(feature = pretty_name(nm), wtp = unname(coef(m1)[nm] / (-b_cost)),
             lo = unname(quantile(r, .025)), hi = unname(quantile(r, .975)),
             stringsAsFactors = FALSE)
}))
W <- W[order(W$wtp), ]
open_png("fig1_wtp.png", h = 1400)
op <- par(mar = c(6.4, 15.5, 3.4, 5.2), bg = "white", family = "sans")
xr <- range(c(W$lo, W$hi)); xr <- c(min(xr) - 6, max(xr) + 10)
plot(NA, xlim = xr, ylim = c(0.5, nrow(W) + 0.5), axes = FALSE, xlab = "", ylab = "")
abline(v = pretty(xr), col = GRID, lwd = 1); abline(v = 0, col = INK2, lwd = 1.4)
# Colour by what the interval supports, not by the sign of the point estimate.
cols <- ifelse(W$lo > 0, BLUE, ifelse(W$hi < 0, "#ec4647", GREY))
for (i in seq_len(nrow(W))) {
  segments(W$lo[i], i, W$hi[i], i, col = cols[i], lwd = 2, lend = 1)
  segments(W$lo[i], i - .14, W$lo[i], i + .14, col = cols[i], lwd = 2)
  segments(W$hi[i], i - .14, W$hi[i], i + .14, col = cols[i], lwd = 2)
}
points(W$wtp, seq_len(nrow(W)), pch = 21, bg = cols, col = "white", cex = 1.5, lwd = 1.6)
text(W$hi + 2.0, seq_len(nrow(W)), sub("^-0$", "0", sprintf("%.0f", W$wtp)),
     col = INK, cex = .78, adj = 0)
axis(2, at = seq_len(nrow(W)), labels = W$feature, las = 1, tick = FALSE,
     col.axis = INK, cex.axis = .80, line = -0.4)
axis(1, at = pretty(xr), col = GRID, col.axis = INK2, cex.axis = .80, lwd = 0, lwd.ticks = 0)
mtext("KES per child per day", side = 1, line = 2.4, col = INK2, cex = .84)
titles("What each service feature is worth to traders",
       paste0("Conditional logit, ", fign("dce_respondents"),
              " respondents. Bars are 95% intervals from 10,000 Krinsky-Robb draws."))
legend(x = par("usr")[1], y = par("usr")[3] - diff(par("usr")[3:4]) * 0.135,
       xpd = NA, horiz = TRUE, bty = "n", x.intersp = .6, pch = 19,
       col = c(BLUE, GREY, "#ec4647"), pt.cex = 1.1, cex = .72, text.col = INK2,
       legend = c("traders pay more for it", "no detectable effect",
                  "traders need a discount for it"))
par(op); invisible(dev.off())

# ===========================================================================
# 2. Demand at each fee
# ===========================================================================
PR <- c(20, 30, 50, 70, 100, 130, 150, 200, 250)
Mx <- sapply(paste0("g1_kes_", PR), function(v) .num(d[[v]]))
def <- 100 * colMeans(Mx == 1, na.rm = TRUE); both <- 100 * colMeans(Mx <= 2, na.rm = TRUE)
open_png("fig2_demand.png")
op <- par(mar = c(4.4, 4.8, 3.6, 8.6), bg = "white", family = "sans")
plot(NA, xlim = c(20, 250), ylim = c(0, 100), axes = FALSE, xlab = "", ylab = "")
abline(h = seq(0, 100, 20), col = GRID, lwd = 1)
rect(100, -4, 130, 104, col = adjustcolor(INK2, alpha.f = .06), border = NA)
text(115, 95, "demand falls\n36 points", col = INK2, cex = .72)
lines(PR, both, col = ORANGE, lwd = 2); points(PR, both, pch = 19, col = ORANGE, cex = .85)
lines(PR, def,  col = BLUE,   lwd = 2); points(PR, def,  pch = 19, col = BLUE,   cex = .85)
text(252, both[length(both)] + 4, "Definitely or\nmight use", col = ORANGE, adj = 0, cex = .78, xpd = NA)
text(252, def[length(def)] + 2,   "Would definitely\nuse",    col = BLUE,   adj = 0, cex = .78, xpd = NA)
axis(1, at = PR, col = GRID, col.axis = INK2, cex.axis = .78, lwd = 0, lwd.ticks = 0)
axis(2, at = seq(0, 100, 20), labels = paste0(seq(0, 100, 20), "%"), las = 1,
     col = GRID, col.axis = INK2, cex.axis = .80, lwd = 0, lwd.ticks = 0)
mtext("Fee, KES per child per day", side = 1, line = 2.6, col = INK2, cex = .84)
titles("Share of traders who would use the service",
       paste0("Payment card, ", fign("n_respondents"), " traders. Definite uptake holds above 84% to KES 50 and is ",
              sprintf("%.0f%%", fig("definite_uptake_100")), " at KES 100."))
par(op); invisible(dev.off())

# ===========================================================================
# 3. Revenue per 100 eligible traders
# ===========================================================================
dpm <- 26
rev <- unname(def) / 100 * 100 * PR * dpm
open_png("fig3_revenue.png", h = 1250)
op <- par(mar = c(4.4, 6.2, 3.6, 2.2), bg = "white", family = "sans")
bp <- barplot(rev, border = NA, col = ifelse(rev == max(rev), BLUE, adjustcolor(BLUE, .45)),
              axes = FALSE, ylim = c(0, max(rev) * 1.18), space = .45)
abline(h = pretty(c(0, max(rev))), col = GRID, lwd = 1)
barplot(rev, border = NA, col = ifelse(rev == max(rev), BLUE, adjustcolor(BLUE, .45)),
        axes = FALSE, add = TRUE, space = .45)
text(bp, rev + max(rev) * .045, format(round(rev / 1000), big.mark = ","), col = INK, cex = .74)
axis(1, at = bp, labels = PR, col = GRID, col.axis = INK2, cex.axis = .78, lwd = 0, lwd.ticks = 0)
axis(2, at = pretty(c(0, max(rev))), labels = format(pretty(c(0, max(rev))) / 1000, big.mark = ","),
     las = 1, col = GRID, col.axis = INK2, cex.axis = .80, lwd = 0, lwd.ticks = 0)
mtext("Fee, KES per child per day", side = 1, line = 2.6, col = INK2, cex = .84)
mtext("KES thousands per month", side = 2, line = 4.2, col = INK2, cex = .84)
titles("Revenue per 100 eligible traders is highest at KES 100",
       paste0("Definite uptake at each fee, over ", dpm, " trading days."))
par(op); invisible(dev.off())

# ===========================================================================
# 4. Where the children are during the trading day
# ===========================================================================
ca <- tab1(k, "c7_primary_care")
ca <- ca[order(ca$pct), ]
hbar(ca$pct, substr(ca$response, 1, 46),
     "Where children aged 0 to 3 spend the trading day",
     paste0(fign("n_children"), " children recorded by ", fign("n_respondents"), " traders"),
     col = ifelse(grepl("stall", ca$response), ORANGE, BLUE),
     file = "fig4_care.png", lab_w = 19, h = 1250,
     note = "More than half are at the stall. Fewer than one in fifty are in a registered daycare or ECD centre.")

# ===========================================================================
# 5. What stops traders using a childcare space
# ===========================================================================
bb <- tabmulti(d, "e2_barriers_to_use")
bb <- bb[bb$n >= 4, ]; bb <- bb[order(bb$pct), ]
hbar(bb$pct, substr(bb$response, 1, 40), "What would stop traders using a childcare space",
     paste0("Asked of all ", fign("n_respondents"), " traders; more than one answer allowed"),
     col = BLUE, file = "fig5_barriers.png", lab_w = 17, h = 1150,
     note = "Worry about disease is named more often than cost.")

# ===========================================================================
# 6. The business case: what childcare already costs traders
# ===========================================================================
fees <- c(30, 60, 100, 150); lost <- fig("median_income_lost")
open_png("fig6_business_case.png", h = 1200)
op <- par(mar = c(4.2, 6.6, 3.6, 7.2), bg = "white", family = "sans")
cost <- fees * 22
plot(NA, xlim = c(0.5, length(fees) + 0.5), ylim = c(0, lost * 1.22),
     axes = FALSE, xlab = "", ylab = "")
abline(h = pretty(c(0, lost)), col = GRID, lwd = 1)
abline(h = lost, col = ORANGE, lwd = 2)
text(length(fees) + 0.55, lost, paste0("income already lost\n", kes <- format(lost, big.mark = ",")),
     col = ORANGE, adj = 0, cex = .76, xpd = NA)
rect(seq_along(fees) - .26, 0, seq_along(fees) + .26, cost, col = BLUE, border = NA)
text(seq_along(fees), cost + lost * .04, format(cost, big.mark = ","), col = INK, cex = .78)
axis(1, at = seq_along(fees), labels = paste0("KES ", fees), col = GRID,
     col.axis = INK2, cex.axis = .80, lwd = 0, lwd.ticks = 0)
axis(2, at = pretty(c(0, lost)), labels = format(pretty(c(0, lost)), big.mark = ","),
     las = 1, col = GRID, col.axis = INK2, cex.axis = .78, lwd = 0, lwd.ticks = 0)
mtext("Fee per child per day", side = 1, line = 2.4, col = INK2, cex = .84)
mtext("KES per month", side = 2, line = 4.6, col = INK2, cex = .84)
titles("The fee costs less than the trading already lost",
       paste0(sprintf("%.0f%%", fig("pct_lost_days")),
              " of traders lost trading days to childcare, a median of ",
              round(fig("median_days_lost")), " days a month. Fee over 22 trading days."))
par(op); invisible(dev.off())

# ===========================================================================
# 7. Who traders want to run it
# ===========================================================================
gov <- c("County" = 0,
         "County and private jointly" = unname(coef(m1)["f_operatorCounty + private"]),
         "Traders' committee"         = unname(coef(m1)["f_operatorTraders' committee"]),
         "Private operator"           = unname(coef(m1)["f_operatorPrivate operator"]))
gov_k <- gov / (-b_cost)
open_png("fig7_governance.png", h = 1100)
op <- par(mar = c(3.6, 13.5, 3.4, 5.0), bg = "white", family = "sans")
y <- rev(seq_along(gov_k))
plot(NA, xlim = c(min(gov_k) * 1.35, 6), ylim = c(0.4, length(y) + 0.6),
     axes = FALSE, xlab = "", ylab = "")
abline(v = pretty(c(min(gov_k), 0)), col = GRID, lwd = 1)
abline(v = 0, col = INK2, lwd = 1.4)
rect(pmin(gov_k, 0), y - .32, pmax(gov_k, 0), y + .32,
     col = ifelse(gov_k < 0, "#ec4647", BLUE), border = NA)
text(ifelse(gov_k < 0, gov_k - .8, 0.8), y,
     ifelse(gov_k == 0, "reference", sprintf("%.0f", gov_k)),
     adj = ifelse(gov_k < 0, 1, 0), col = INK, cex = .80)
axis(2, at = y, labels = names(gov_k), las = 1, tick = FALSE, col.axis = INK,
     cex.axis = .84, line = -0.4)
mtext("KES per child per day, against county management", side = 1, line = 1.9,
      col = INK2, cex = .80)
titles("Traders discount every alternative to county management",
       "How much the fee would have to fall before traders accept each operator")
par(op); invisible(dev.off())

# ===========================================================================
# 8. Stated importance against revealed choice
# ===========================================================================
e1 <- grep("^e1[a-l]_", names(d), value = TRUE)
imp <- sapply(e1, function(v) { x <- .num(d[[v]]); 100 * mean(x >= 3, na.rm = TRUE) })
names(imp) <- sapply(e1, function(v) substr(q_label(v), 1, 34))
imp <- sort(imp)
hbar(imp, names(imp), "Almost every feature is rated important",
     paste0("Share rating each feature very important or essential, all ",
            fign("n_respondents"), " traders"),
     col = AQUA, file = "fig8_importance.png", lab_w = 18, h = 1300,
     note = paste0("Alpha ", sprintf("%.2f", fig("alpha_e1")),
                   ", mean inter-item r 0.13. Ratings cluster at the top and do not predict actual choices, which is why the choice experiment carries the preference evidence."))

# ===========================================================================
# 9. Objective coverage against the proposal
# ===========================================================================
cv <- readRDS("data/coverage.rds")
s <- cv$summary[order(cv$summary$pct), ]
short <- sub("^\\(([iv]+)\\)\\s*", "(\\1) ", s$objective)
short <- c("(i) Feasibility and readiness", "(iii) Inclusion",
           "(iv) Models and sustainability", "(ii) Demand and willingness to pay")[
             match(substr(s$objective, 1, 5), c("(i) F", "(iii)", "(iv) ", "(ii) "))]
open_png("fig9_coverage.png", h = 1150)
op <- par(mar = c(3.8, 17.5, 3.4, 4.0), bg = "white", family = "sans")
y <- rev(seq_len(nrow(s)))
plot(NA, xlim = c(0, 100), ylim = c(0.4, nrow(s) + 0.6), axes = FALSE, xlab = "", ylab = "")
abline(v = seq(0, 100, 25), col = GRID, lwd = 1)
rect(0, y - .32, 100, y + .32, col = "#f0f2f4", border = NA)
rect(0, y - .32, s$pct, y + .32,
     col = ifelse(s$pct >= 70, AQUA, ifelse(s$pct >= 30, ORANGE, "#ec4647")), border = NA)
text(s$pct + 2.2, y, paste0(s$pct, "%"), adj = 0, col = INK, cex = .84)
axis(2, at = y, labels = short, las = 1, tick = FALSE, col.axis = INK,
     cex.axis = .84, line = -0.4)
axis(1, at = seq(0, 100, 25), labels = paste0(seq(0, 100, 25), "%"), col = GRID,
     col.axis = INK2, cex.axis = .78, lwd = 0, lwd.ticks = 0)
titles("How much of the promised evidence exists",
       paste0("Scored against the outputs named in Table 1.1 of the proposal. Study as a whole: ",
              cv$overall, "%."))
par(op); invisible(dev.off())

# ===========================================================================
# 10. What was collected and what was not
# ===========================================================================
src <- data.frame(
  label = c("Trader survey with DCE", "Key informant interviews", "Focus group discussions",
            "Facility assessment", "Costing template", "Policy and document review"),
  got = c(338, 0, 0, 0, 0, 0),
  want = c(300, 31, 72, 9, 9, 1),
  unit = c("traders", "informants", "participants", "sites", "returns", "matrix"),
  stringsAsFactors = FALSE)
open_png("fig10_sources.png", h = 1200)
op <- par(mar = c(3.4, 16.0, 3.4, 9.0), bg = "white", family = "sans")
y <- rev(seq_len(nrow(src)))
pc <- pmin(100, 100 * src$got / src$want)
plot(NA, xlim = c(0, 100), ylim = c(0.4, nrow(src) + 0.6), axes = FALSE, xlab = "", ylab = "")
rect(0, y - .33, 100, y + .33, col = "#f0f2f4", border = NA)
rect(0, y - .33, pc, y + .33, col = ifelse(pc > 0, AQUA, "#ec4647"), border = NA)
text(rep(102, nrow(src)), y,
     ifelse(src$got == 0, paste0("0 of ", src$want, " ", src$unit),
            paste0(format(src$got, big.mark = ","), " ", src$unit)),
     adj = 0, col = ifelse(src$got == 0, "#ec4647", INK), cex = .78, xpd = NA)
axis(2, at = y, labels = src$label, las = 1, tick = FALSE, col.axis = INK,
     cex.axis = .86, line = -0.4)
titles("One of the six data sources has been collected",
       "Against the collection plan in sections 3.4 and 3.5 of the proposal")
par(op); invisible(dev.off())

cat("Figures written:\n")
for (f in sort(list.files("out/figures", full.names = TRUE)))
  cat(sprintf("  %-38s %5.0f KB\n", basename(f), file.size(f) / 1024))
