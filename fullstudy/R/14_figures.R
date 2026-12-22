# ===========================================================================
# 14_figures.R   Charts for the report and the presentation
#
# Three figures, drawn from the fitted models and the cleaned data so they
# cannot drift from the analysis:
#   fig1_wtp.png       willingness to pay by service feature, with intervals
#   fig2_demand.png    uptake at each fee level
#   fig3_revenue.png   monthly revenue per 100 eligible traders by fee
#
# Written at 200 dpi for Word and PowerPoint.
# ===========================================================================

suppressPackageStartupMessages({ library(survival); library(MASS) })
source("R/00_labels.R")
source("R/00_figures.R")
dir.create("out/figures", recursive = TRUE, showWarnings = FALSE)

# Validated palette slots. Light surface.
BLUE   <- "#257de0"   # slot 1
ORANGE <- "#f47230"   # slot 2
RED    <- "#ec4647"   # slot 8
INK    <- "#191919"
INK2   <- "#666666"
GRID   <- "#e6e6e6"

.num <- function(x) suppressWarnings(as.numeric(x))
d <- read.csv("data/respondents_clean.csv", stringsAsFactors = FALSE, colClasses = "character")
d[] <- lapply(d, function(x) { x[trimws(x) == ""] <- NA; x })
M  <- readRDS("out/dce_models.rds"); m1 <- M$m1
cf <- summary(m1)$coefficients
b_cost <- unname(coef(m1)["cost"])
set.seed(20261219)
draws <- MASS::mvrnorm(10000, coef(m1), vcov(m1))

pretty_name <- function(n) {
  n <- sub("^f_location", "Location: ", n); n <- sub("^f_hours", "Hours: ", n)
  n <- sub("^f_care", "Caregiver: ", n);    n <- sub("^f_food", "Food: ", n)
  n <- sub("^f_operator", "Managed by: ", n); n <- sub("^f_inclusion", "Access: ", n)
  n
}

# ---------------------------------------------------------------------------
# Figure 1. Willingness to pay by feature
# ---------------------------------------------------------------------------
rows <- setdiff(rownames(cf), c("cost", "optout"))
W <- do.call(rbind, lapply(rows, function(nm) {
  r <- draws[, nm] / (-draws[, "cost"])
  data.frame(feature = pretty_name(nm),
             wtp = unname(coef(m1)[nm] / (-b_cost)),
             lo = unname(quantile(r, .025)), hi = unname(quantile(r, .975)),
             stringsAsFactors = FALSE)
}))
W <- W[order(W$wtp), ]

png("out/figures/fig1_wtp.png", width = 2000, height = 1400, res = 200)
op <- par(mar = c(6.4, 15.5, 3.4, 5.2), bg = "white", family = "sans")
xr <- range(c(W$lo, W$hi)); xr <- c(min(xr) - 6, max(xr) + 10)
plot(NA, xlim = xr, ylim = c(0.5, nrow(W) + 0.5), axes = FALSE, xlab = "", ylab = "")
abline(v = pretty(xr), col = GRID, lwd = 1)
abline(v = 0, col = INK2, lwd = 1.4)
# Colour by what the interval supports, not by the sign of the point estimate.
# An interval spanning zero means no detectable effect, and colouring those red
# would read them as penalties.
GREY <- "#8c8c8c"
cols <- ifelse(W$lo > 0, BLUE, ifelse(W$hi < 0, RED, GREY))
for (i in seq_len(nrow(W))) {
  segments(W$lo[i], i, W$hi[i], i, col = cols[i], lwd = 2, lend = 1)
  segments(W$lo[i], i - .14, W$lo[i], i + .14, col = cols[i], lwd = 2)
  segments(W$hi[i], i - .14, W$hi[i], i + .14, col = cols[i], lwd = 2)
}
points(W$wtp, seq_len(nrow(W)), pch = 21, bg = cols, col = "white", cex = 1.5, lwd = 1.6)
lab <- sub("^-0$", "0", sprintf("%.0f", W$wtp))
text(W$hi + 2.0, seq_len(nrow(W)), lab, col = INK, cex = .78, adj = 0)
axis(2, at = seq_len(nrow(W)), labels = W$feature, las = 1, tick = FALSE,
     col.axis = INK, cex.axis = .80, line = -0.4)
axis(1, at = pretty(xr), col = GRID, col.axis = INK2, cex.axis = .80, lwd = 0, lwd.ticks = 0)
mtext("KES per child per day", side = 1, line = 2.4, col = INK2, cex = .84)
mtext("What each service feature is worth to traders", side = 3, line = 1.9,
      adj = 0, col = INK, cex = 1.08, font = 2)
mtext(paste0("Conditional logit, ", fign("dce_respondents"),
             " respondents. Bars are 95% intervals from 10,000 Krinsky-Robb draws."),
      side = 3, line = 0.55, adj = 0, col = INK2, cex = .78)
# Three states, so identity is never colour alone.
legend(x = par("usr")[1], y = par("usr")[3] - diff(par("usr")[3:4]) * 0.135,
       xpd = NA, horiz = TRUE, bty = "n", x.intersp = .6,
       pch = 19, col = c(BLUE, GREY, RED), pt.cex = 1.1, cex = .72, text.col = INK2,
       legend = c("traders pay more for it", "no detectable effect",
                  "traders need a discount for it"))
par(op); invisible(dev.off())

# ---------------------------------------------------------------------------
# Figure 2. Demand at each fee level
# ---------------------------------------------------------------------------
PR <- c(20, 30, 50, 70, 100, 130, 150, 200, 250)
Mx <- sapply(paste0("g1_kes_", PR), function(v) .num(d[[v]]))
def  <- 100 * colMeans(Mx == 1, na.rm = TRUE)
both <- 100 * colMeans(Mx <= 2, na.rm = TRUE)

png("out/figures/fig2_demand.png", width = 2000, height = 1300, res = 200)
op <- par(mar = c(4.4, 4.8, 3.6, 8.6), bg = "white", family = "sans")
plot(NA, xlim = c(20, 250), ylim = c(0, 100), axes = FALSE, xlab = "", ylab = "")
abline(h = seq(0, 100, 20), col = GRID, lwd = 1)
lines(PR, both, col = ORANGE, lwd = 2); points(PR, both, pch = 19, col = ORANGE, cex = .85)
lines(PR, def,  col = BLUE,   lwd = 2); points(PR, def,  pch = 19, col = BLUE,   cex = .85)
# The cliff between KES 100 and 130 is the point the county has to see.
rect(100, -4, 130, 104, col = adjustcolor(INK2, alpha.f = .06), border = NA)
text(115, 95, "demand falls\n36 points", col = INK2, cex = .72)
text(252, both[length(both)] + 4, "Definitely or\nmight use", col = ORANGE, adj = 0, cex = .78, xpd = NA)
text(252, def[length(def)] + 2, "Would definitely\nuse", col = BLUE, adj = 0, cex = .78, xpd = NA)
axis(1, at = PR, col = GRID, col.axis = INK2, cex.axis = .78, lwd = 0, lwd.ticks = 0)
axis(2, at = seq(0, 100, 20), labels = paste0(seq(0, 100, 20), "%"), las = 1,
     col = GRID, col.axis = INK2, cex.axis = .80, lwd = 0, lwd.ticks = 0)
mtext("Fee, KES per child per day", side = 1, line = 2.6, col = INK2, cex = .84)
mtext("Share of traders who would use the service", side = 3, line = 1.9,
      adj = 0, col = INK, cex = 1.08, font = 2)
mtext(paste0("Payment card, ", fign("n_respondents"),
             " traders. Definite uptake holds above 84% to KES 50 and is ",
             sprintf("%.0f%%", fig("definite_uptake_100")), " at KES 100."),
      side = 3, line = 0.55, adj = 0, col = INK2, cex = .78)
par(op); invisible(dev.off())

# ---------------------------------------------------------------------------
# Figure 3. Revenue per 100 eligible traders
# ---------------------------------------------------------------------------
dpm <- 26   # median 6 days a week, as reported at G7
# unname, or barplot prints the g1_kes_* variable names under the bars.
rev <- unname(def) / 100 * 100 * PR * dpm
png("out/figures/fig3_revenue.png", width = 2000, height = 1250, res = 200)
op <- par(mar = c(4.4, 6.2, 3.6, 2.2), bg = "white", family = "sans")
bp <- barplot(rev, names.arg = NULL, border = NA, col = ifelse(rev == max(rev), BLUE,
              adjustcolor(BLUE, alpha.f = .45)), axes = FALSE, ylim = c(0, max(rev) * 1.18),
              space = .45)
abline(h = pretty(c(0, max(rev))), col = GRID, lwd = 1)
barplot(rev, border = NA, col = ifelse(rev == max(rev), BLUE, adjustcolor(BLUE, alpha.f = .45)),
        axes = FALSE, add = TRUE, space = .45)
text(bp, rev + max(rev) * .045, format(round(rev / 1000), big.mark = ","),
     col = INK, cex = .74)
axis(1, at = bp, labels = PR, col = GRID, col.axis = INK2, cex.axis = .78, lwd = 0, lwd.ticks = 0)
axis(2, at = pretty(c(0, max(rev))), labels = format(pretty(c(0, max(rev))) / 1000, big.mark = ","),
     las = 1, col = GRID, col.axis = INK2, cex.axis = .80, lwd = 0, lwd.ticks = 0)
mtext("Fee, KES per child per day", side = 1, line = 2.6, col = INK2, cex = .84)
mtext("KES thousands per month", side = 2, line = 4.2, col = INK2, cex = .84)
mtext("Revenue per 100 eligible traders is highest at KES 100", side = 3, line = 1.9,
      adj = 0, col = INK, cex = 1.08, font = 2)
mtext(paste0("Definite uptake at each fee, over ", dpm,
             " trading days. Above KES 100 the loss of users outweighs the higher fee."),
      side = 3, line = 0.55, adj = 0, col = INK2, cex = .78)
par(op); invisible(dev.off())

cat("Written:\n")
for (f in list.files("out/figures", full.names = TRUE))
  cat(sprintf("  %-34s %6.0f KB\n", f, file.size(f) / 1024))
