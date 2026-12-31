# ===========================================================================
# 15_coverage.R   Objective coverage against the proposal
#
# Scores how much of the evidence each objective was promised actually exists.
# The components are the OUTPUTS named in Table 1.1 of the Draft Proposal, not
# a list invented here, and each is scored 1 (delivered), 0.5 (partly) or 0
# (absent) with the reason recorded. The working is printed so the figure can
# be argued with rather than taken on trust.
#
# Output  out/15_coverage_report.txt
#         out/tables/t18_objective_coverage.csv
#         data/coverage.rds   (read by the report and the deck)
# ===========================================================================

dir.create("out/tables", recursive = TRUE, showWarnings = FALSE)
RP <- file("out/15_coverage_report.txt", open = "wt")
say  <- function(...) { l <- paste0(...); cat(l, "\n", sep = ""); cat(l, "\n", sep = "", file = RP) }
rule <- function(t) { say(""); say(strrep("=", 78)); say(t); say(strrep("=", 78)) }
sub_ <- function(t) { say(""); say(t); say(strrep("-", nchar(t))) }

say("OBJECTIVE COVERAGE AGAINST THE PROPOSAL")
say("Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets")
say("Generated: ", format(Sys.time(), "%d %B %Y, %H:%M"))

# ---------------------------------------------------------------------------
# Components are the outputs Table 1.1 of the proposal promises per objective.
# ---------------------------------------------------------------------------
C <- function(objective, component, score, basis)
  data.frame(objective, component, score, basis, stringsAsFactors = FALSE)

cov <- rbind(
  # ---- Objective (i) ----
  C("(i) Feasibility and implementation readiness",
    "Infrastructure readiness profile per market", 0,
    "Needs the facility audit of 9 spaces. No audit has been carried out."),
  C("(i) Feasibility and implementation readiness",
    "Regulatory gaps", 0,
    "Needs the review of ECDE, public health, finance and county by-laws. No review matrix exists."),
  C("(i) Feasibility and implementation readiness",
    "Workforce capacity", 0,
    "Needs the county officer and provider interviews. None conducted."),
  C("(i) Feasibility and implementation readiness",
    "Management capacity per operator model", 0.5,
    paste0("Traders' preference between operator models is measured, and it is one ",
           "input. Whether each operator could actually run the service needs the ",
           "market master, committee chair and provider interviews, which are absent.")),

  # ---- Objective (ii) ----
  C("(ii) Demand, preferences and willingness to pay",
    "Share of traders who would use the service", 0.5,
    paste0("Uptake is measured at nine fee levels. The census screening was not ",
           "recorded, so there is no denominator and no response rate: the share is ",
           "of those interviewed, not of eligible traders.")),
  C("(ii) Demand, preferences and willingness to pay",
    "Preference weights", 1,
    "Conditional logit on 315 respondents, 1,890 choice tasks, clustered standard errors."),
  C("(ii) Demand, preferences and willingness to pay",
    "Willingness to pay for each attribute", 1,
    paste0("Cost coefficient negative and precisely estimated, so WTP is reported for ",
           "all seven attributes with Krinsky-Robb intervals.")),
  C("(ii) Demand, preferences and willingness to pay",
    "Uptake simulation", 1,
    "Demand and revenue schedules at each fee level from the payment card."),

  # ---- Objective (iii) ----
  C("(iii) Inclusion for caregivers and children with disabilities",
    "Barriers and design requirements", 0.5,
    paste0("Barriers are measured on all 338 respondents. Design requirements need ",
           "the two caregiver focus groups and the disability representative ",
           "interviews, none of which were held.")),
  C("(iii) Inclusion for caregivers and children with disabilities",
    "Subgroup willingness to pay for accessible, disability-trained care", 0,
    paste0("4 respondents met the disability threshold and 5 reported a child with one. ",
           "No subgroup model is estimable. 161 of 351 children were never screened, ",
           "because the child screen opens only at age 2.")),
  C("(iii) Inclusion for caregivers and children with disabilities",
    "Inclusion standards", 0,
    "Needs the accessibility audit and the disability representative interviews. Neither exists."),

  # ---- Objective (iv) ----
  C("(iv) Models balancing feasibility, demand and sustainability",
    "Cost per child-day", 0,
    paste0("Needs the costing template, completed per market and per provider from ",
           "records. Drafted as Section L but never fielded, and it depends on the ",
           "facility audit for capital figures.")),
  C("(iv) Models balancing feasibility, demand and sustainability",
    "Subsidy needed at KES 30, 60, 100 and 150", 0.5,
    paste0("The revenue side is known at each fee. The cost side is not, and subsidy ",
           "is the difference, so the figure cannot be completed.")),
  C("(iv) Models balancing feasibility, demand and sustainability",
    "Ranked policy options", 0.5,
    paste0("Options can be ranked on trader demand and acceptability. Ranking on ",
           "feasibility and cost needs objectives (i) and (iv), which are absent."))
)

# ---------------------------------------------------------------------------
rule("1.  METHOD")
# ---------------------------------------------------------------------------
say("Each objective in Table 1.1 of the proposal promises a set of outputs. Those")
say("outputs are the components scored here, so the list is the proposal's and not")
say("one chosen afterwards to suit the result.")
say("")
say("  1    the output exists and is defensible")
say("  0.5  part of it exists, and what is missing is stated")
say("  0    no evidence for it was collected")
say("")
say("An objective's coverage is the mean of its components. The study figure is the")
say("mean across the four objectives, which weights each objective equally rather")
say("than by how many outputs it happens to have.")
say("")
say("This measures evidence that exists, not work done. The analysis on what was")
say("collected is complete; the gap is fieldwork.")

# ---------------------------------------------------------------------------
rule("2.  COMPONENT SCORES")
# ---------------------------------------------------------------------------
for (o in unique(cov$objective)) {
  s <- cov[cov$objective == o, ]
  sub_(o)
  for (i in seq_len(nrow(s))) {
    say(sprintf("  [%3s]  %s", format(s$score[i], nsmall = 1), s$component[i]))
    say(sprintf("         %s", s$basis[i]))
  }
  say(sprintf("  ---- coverage %.0f%% (%.1f of %d) ----",
              100 * mean(s$score), sum(s$score), nrow(s)))
}

# ---------------------------------------------------------------------------
rule("3.  SUMMARY")
# ---------------------------------------------------------------------------
agg <- aggregate(score ~ objective, cov, function(x) c(mean = mean(x), n = length(x)))
summ <- data.frame(objective = agg$objective,
                   pct = round(100 * agg$score[, "mean"]),
                   components = agg$score[, "n"],
                   stringsAsFactors = FALSE)
summ <- summ[order(-summ$pct), ]
say(sprintf("  %-58s %8s %12s", "Objective", "coverage", "components"))
say("  ", strrep("-", 80))
for (i in seq_len(nrow(summ)))
  say(sprintf("  %-58s %7d%% %12d", substr(summ$objective[i], 1, 58),
              summ$pct[i], summ$components[i]))
overall <- round(mean(summ$pct))
say("  ", strrep("-", 80))
say(sprintf("  %-58s %7d%%", "Study as a whole", overall))
say("")
say(sprintf("  One of the six data sources in the proposal has been collected. The"))
say(sprintf("  trader survey answers objective (ii) almost fully and contributes to the"))
say(sprintf("  trader side of (iii) and (iv). Objective (i) rests almost entirely on"))
say(sprintf("  fieldwork that has not happened: its only score comes from traders'"))
say(sprintf("  stated preference between operator models, which is one input to"))
say(sprintf("  management capacity and not a reading of whether any operator could run"))
say(sprintf("  the service."))

write.csv(cov,  "out/tables/t18_objective_coverage.csv", row.names = FALSE)
saveRDS(list(components = cov, summary = summ, overall = overall), "data/coverage.rds")
say("")
say("out/tables/t18_objective_coverage.csv   component scores with reasons")
say("data/coverage.rds                       read by the report and the deck")
close(RP)
cat("\nOverall coverage:", overall, "%\n")
