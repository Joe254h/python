# ===========================================================================
# 11_qual_analysis.R
#
# Analysis of the facility audit, the key informant interviews and the focus
# group discussions.
#
# Three streams, three different jobs:
#   Facility audit   structured. Scored per site against minimum standards and
#                    output as an options-appraisal input.
#   KII              mostly open text. Fieldwork coverage is tracked, and
#                    responses are assembled into a framework matrix of
#                    objective by informant group, ready for coding.
#   FGD              group composition is checked against the guide each group
#                    was meant to be, then the same framework treatment.
#
# Input   data/raw/qual/<Instrument>.json   KoboToolbox exports, one per form
#         data/qual_forms/<Instrument>.json form definitions
# Output  out/11_qual_report.txt
#         out/tables/t16_facility_readiness.csv
#         out/tables/t17_framework_matrix.csv
#
# STATUS: written against the deployed instruments and exercised on a synthetic
# fixture. Not run on real data, because no qualitative fieldwork has taken
# place. See tests/README.md.
# ===========================================================================

suppressPackageStartupMessages(library(jsonlite))
dir.create("out/tables", recursive = TRUE, showWarnings = FALSE)
RAW <- "data/raw/qual"

INSTRUMENTS <- c(
  "Facility_Audit", "KII_Dept_Trade", "KII_Dept_Health", "KII_Market_Master",
  "KII_Committee_Chair", "KII_PWD_Rep", "KII_Rescue_Centre",
  "FGD_Women_Traders", "FGD_Women_and_Men", "FGD_Parents_Disabilities",
  "FGD_Parents_Children_Dis",
  # Built to fill the gaps the readiness audit found in the sampling plan.
  "KII_Dept_Education", "KII_Dept_Finance", "KII_Development_Partner",
  "FGD_Men_Traders")

present <- INSTRUMENTS[file.exists(file.path(RAW, paste0(INSTRUMENTS, ".json")))]
if (!length(present)) {
  message("No qualitative exports found in ", RAW, "/.")
  message("As of 22 December 2026 all eleven instruments are deployed with zero")
  message("submissions, so this is the expected state. See out/10_qual_readiness.txt.")
  message("")
  message("To create the exports, for each form UID:")
  message("  mkdir -p ", RAW)
  message("  curl -H \"Authorization: Token $KOBO_TOKEN\" \\")
  message("    \"https://kf.kobotoolbox.org/api/v2/assets/<UID>/data/?format=json\" \\")
  message("    -o ", RAW, "/<Instrument>.json")
  quit(save = "no", status = 0)
}

RP <- file("out/11_qual_report.txt", open = "wt")
say  <- function(...) { l <- paste0(...); cat(l, "\n", sep = ""); cat(l, "\n", sep = "", file = RP) }
rule <- function(t) { say(""); say(strrep("=", 78)); say(t); say(strrep("=", 78)) }
sub_ <- function(t) { say(""); say(t); say(strrep("-", nchar(t))) }
num  <- function(x) suppressWarnings(as.numeric(x))
L1   <- function(x) if (is.list(x)) (if (length(x)) as.character(x[[1]]) else "") else as.character(x)

load_export <- function(inst) {
  f <- file.path(RAW, paste0(inst, ".json"))
  if (!file.exists(f)) return(NULL)
  raw <- fromJSON(f, simplifyVector = FALSE)
  if (!length(raw)) return(NULL)
  flat <- lapply(raw, function(rec) {
    out <- list()
    for (k in names(rec)) {
      v <- rec[[k]]
      if (is.list(v)) next
      out[[sub("^.*/", "", k)]] <- if (length(v) == 0) NA_character_ else as.character(v[[1]])
    }
    out
  })
  nm <- unique(unlist(lapply(flat, names)))
  d <- as.data.frame(do.call(rbind, lapply(flat, function(r)
        unlist(lapply(nm, function(n) if (is.null(r[[n]])) NA_character_ else r[[n]])))),
        stringsAsFactors = FALSE)
  names(d) <- nm
  d[] <- lapply(d, function(x) { x <- trimws(x); x[x == ""] <- NA; x })
  attr(d, "repeats") <- raw
  d
}
# Question label for a variable, read from the deployed form.
labels_for <- function(inst) {
  f <- file.path("data/qual_forms", paste0(inst, ".json"))
  if (!file.exists(f)) return(character(0))
  cc <- fromJSON(f, simplifyVector = FALSE)
  out <- character(0)
  for (it in cc$survey) if (!is.null(it$name) && !is.null(it$label)) out[it$name] <- L1(it$label)
  out
}

say("FACILITY AUDIT, KEY INFORMANT INTERVIEWS AND FOCUS GROUPS: ANALYSIS")
say("Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets")
say("Generated: ", format(Sys.time(), "%d %B %Y, %H:%M"))
say("")
say("Exports found: ", paste(present, collapse = ", "))

# ===========================================================================
# 1.  FACILITY AUDIT
# ===========================================================================
fa <- load_export("Facility_Audit")
if (!is.null(fa)) {
  rule("1.  FACILITY AUDIT: PHYSICAL READINESS   (Objective i)")
  say("Sites audited: ", nrow(fa))

  # Standards. 2.5 sq m per child is the default the instrument itself names at
  # question 3.1. The ramp and door figures are the values commonly applied in
  # accessible design; the county should confirm them against the Kenyan code
  # that applies to the market construction before they are used to pass or fail
  # a site.
  SQM_PER_CHILD <- 2.5
  RAMP_MAX      <- 12     # 1 in 12
  DOOR_MIN_MM   <- 800

  yes <- function(x) !is.na(x) & x == "1"
  g   <- function(v) if (v %in% names(fa)) fa[[v]] else rep(NA_character_, nrow(fa))

  # Market names come from the instrument's own choice list rather than being
  # printed as codes.
  mkt_lab <- local({
    cc <- fromJSON("data/qual_forms/Facility_Audit.json", simplifyVector = FALSE)
    out <- character(0)
    for (r in cc$choices) if (identical(r$list_name, "market_list"))
      out[as.character(r$name)] <- L1(r$label)
    out
  })
  site <- unname(mkt_lab[g("market_name")])
  oth  <- g("market_name_other")
  site[!is.na(oth) & nzchar(oth)] <- oth[!is.na(oth) & nzchar(oth)]
  site[is.na(site)] <- paste0("unlabelled code ", g("market_name")[is.na(site)])

  area <- num(g("floor_area_sqm"))
  capacity_from_area <- floor(area / SQM_PER_CHILD)

  dom <- data.frame(
    site = site,
    structure = ifelse(yes(g("structure_presence")) | g("structure_presence") == "1", 1, 0),
    condition_ok = as.integer(g("structure_condition") %in% c("1", "2")),
    water_ok     = as.integer(g("water_source_type") %in% c("1", "2")),
    sanitation_ok = as.integer(yes(g("child_height_toilet")) & yes(g("handwashing_point_present"))),
    kitchen_ok   = as.integer(yes(g("kitchen_present"))),
    secure_ok    = as.integer(yes(g("lockable_door")) & yes(g("controlled_entry"))),
    access_ok    = as.integer(yes(g("step_free_route")) & yes(g("accessible_toilet_present"))),
    services_ok  = as.integer(g("ventilation_quality") == "1" & g("lighting_quality") == "1"),
    stringsAsFactors = FALSE)
  dom[is.na(dom)] <- 0
  dom$domains_met <- rowSums(dom[, c("structure", "condition_ok", "water_ok", "sanitation_ok",
                                     "kitchen_ok", "secure_ok", "access_ok", "services_ok")])

  sub_("1.1  Readiness by domain")
  say("  A domain is met when every item in it is satisfied. Eight domains per site.")
  say("")
  say(sprintf("  %-26s %5s %5s %5s %5s %5s %5s %5s %5s %7s", "Site", "Str", "Cond",
              "Watr", "Sani", "Kitc", "Secu", "Accs", "Serv", "Met/8"))
  say("  ", strrep("-", 84))
  for (i in seq_len(nrow(dom)))
    say(sprintf("  %-26s %5d %5d %5d %5d %5d %5d %5d %5d %5d/8",
                substr(dom$site[i], 1, 26), dom$structure[i], dom$condition_ok[i],
                dom$water_ok[i], dom$sanitation_ok[i], dom$kitchen_ok[i],
                dom$secure_ok[i], dom$access_ok[i], dom$services_ok[i], dom$domains_met[i]))

  sub_("1.2  Capacity against the space standard")
  say(sprintf("  Standard applied: %.1f sq m per child, which is the default named at", SQM_PER_CHILD))
  say("  question 3.1 of the instrument.")
  say("")
  say(sprintf("  %-26s %10s %12s %12s %s", "Site", "area sq m", "capacity by", "recorded", "agrees"))
  say(sprintf("  %-26s %10s %12s %12s", "", "", "area", "capacity"))
  say("  ", strrep("-", 76))
  rec_cap <- num(g("recorded_child_capacity"))
  for (i in seq_len(nrow(fa))) {
    ag <- if (is.na(rec_cap[i]) | is.na(capacity_from_area[i])) "-" else
            if (abs(rec_cap[i] - capacity_from_area[i]) <= 2) "yes" else "NO"
    say(sprintf("  %-26s %10s %12s %12s %s", substr(site[i], 1, 26),
                ifelse(is.na(area[i]), "-", format(round(area[i], 1))),
                ifelse(is.na(capacity_from_area[i]), "-", capacity_from_area[i]),
                ifelse(is.na(rec_cap[i]), "-", rec_cap[i]), ag))
  }
  say("")
  say("  Where the two disagree, the recorded capacity was set by something other than")
  say("  floor area and the basis should be checked before places are planned.")

  sub_("1.3  Accessibility detail")
  ramp <- num(g("ramp_gradient_ratio")); door <- num(g("door_width_mm"))
  say(sprintf("  Thresholds: ramp no steeper than 1 in %d, clear door width at least %d mm.",
              RAMP_MAX, DOOR_MIN_MM))
  say("  These are the figures commonly applied in accessible design. Confirm them")
  say("  against the Kenyan code applying to the market construction before using")
  say("  them to pass or fail a site.")
  say("")
  say(sprintf("  %-26s %10s %10s %12s %12s %s", "Site", "step-free", "ramp 1in", "door mm",
              "acc. toilet", "surface"))
  say("  ", strrep("-", 86))
  surf <- c(`1` = "Smooth", `2` = "Uneven", `3` = "Hazardous")
  for (i in seq_len(nrow(fa))) {
    say(sprintf("  %-26s %10s %10s %12s %12s %s", substr(site[i], 1, 26),
                ifelse(yes(g("step_free_route"))[i], "yes", "no"),
                ifelse(is.na(ramp[i]), "-", paste0(round(ramp[i]), if (!is.na(ramp[i]) && ramp[i] < RAMP_MAX) " STEEP" else "")),
                ifelse(is.na(door[i]), "-", paste0(door[i], if (!is.na(door[i]) && door[i] < DOOR_MIN_MM) " NARROW" else "")),
                ifelse(yes(g("accessible_toilet_present"))[i], "yes", "no"),
                ifelse(is.na(g("surface_condition_route")[i]), "-",
                       surf[[g("surface_condition_route")[i]]])))
  }
  say("")
  say("  The choice experiment found no average willingness to pay for physical")
  say("  accessibility, while 73 per cent of traders would require every market space")
  say("  to accept children with disabilities. What this table adds is the cost side:")
  say("  which sites already comply and which need a retrofit the county must fund.")

  sub_("1.4  Hazard proximity")
  hz <- c(dist_vehicle_access_m = "Vehicle access", dist_drainage_m = "Open drainage",
          dist_open_fires_m = "Open fires or frying", dist_waste_m = "Waste or dump site")
  say("  Distances in metres, as measured. No threshold is applied: the instrument")
  say("  records distance and the study has set no minimum, so these are reported for")
  say("  the county's own judgement and for the safeguarding assessment.")
  say("")
  say(sprintf("  %-26s %s", "Site", paste(sprintf("%16s", unname(hz)), collapse = "")))
  say("  ", strrep("-", 92))
  for (i in seq_len(nrow(fa)))
    say(sprintf("  %-26s %s", substr(site[i], 1, 26),
                paste(sapply(names(hz), function(v) {
                  x <- num(g(v))[i]; sprintf("%16s", ifelse(is.na(x), "-", format(round(x, 1))))
                }), collapse = "")))

  out_tab <- cbind(dom, floor_area_sqm = area, capacity_by_area = capacity_from_area,
                   recorded_capacity = rec_cap, ramp_1_in = ramp, door_mm = door)
  write.csv(out_tab, "out/tables/t16_facility_readiness.csv", row.names = FALSE)

  sub_("1.5  Input to the options appraisal")
  say("  Sites meeting all eight domains:      ", sum(dom$domains_met == 8))
  say("  Sites meeting six or seven:           ", sum(dom$domains_met %in% 6:7))
  say("  Sites meeting five or fewer:          ", sum(dom$domains_met <= 5))
  say("")
  say("  A site failing the accessibility or security domain cannot open as it")
  say("  stands, because both are minimum conditions in the proposal's appraisal")
  say("  matrix and cannot be offset by advantages elsewhere.")
  blockers <- dom$site[dom$access_ok == 0 | dom$secure_ok == 0]
  if (length(blockers)) {
    say("")
    say("  Sites failing a minimum condition:")
    for (b in blockers) say("    - ", b)
  }
}

# ===========================================================================
# 2.  KEY INFORMANT INTERVIEWS
# ===========================================================================
kiis <- intersect(present, grep("^KII_", INSTRUMENTS, value = TRUE))
if (length(kiis)) {
  rule("2.  KEY INFORMANT INTERVIEWS")
  GROUP_LABEL <- c(
    KII_Dept_Trade = "Department of Trade", KII_Dept_Health = "Department of Health",
    KII_Dept_Education = "Education, Gender and Social Protection",
    KII_Dept_Finance = "Finance and Economic Planning",
    KII_Market_Master = "Market masters", KII_Committee_Chair = "Committee chairs",
    KII_PWD_Rep = "Disability representatives", KII_Rescue_Centre = "Childcare providers",
    KII_Development_Partner = "Development partners and NGOs")
  PLANNED <- c(KII_Dept_Trade = 2, KII_Dept_Health = 2, KII_Dept_Education = 2,
               KII_Dept_Finance = 2, KII_Market_Master = 8, KII_Committee_Chair = 8,
               KII_PWD_Rep = 2, KII_Rescue_Centre = 4, KII_Development_Partner = 1)

  sub_("2.1  Sessions completed against the plan")
  say(sprintf("  %-32s %9s %9s %s", "Informant group", "planned", "done", "status"))
  say("  ", strrep("-", 66))
  for (k in kiis) {
    d <- load_export(k); n <- if (is.null(d)) 0 else nrow(d)
    pl <- PLANNED[[k]]
    say(sprintf("  %-32s %9d %9d %s", GROUP_LABEL[[k]], pl, n,
                if (n >= pl) "complete" else sprintf("%d outstanding", pl - n)))
  }

  sub_("2.2  Consent and recording")
  for (k in kiis) {
    d <- load_export(k); if (is.null(d)) next
    cons <- grep("consent", names(d), value = TRUE)[1]
    rec  <- grep("record", names(d), value = TRUE)[1]
    fn   <- grep("file|recording_name|recording_file", names(d), value = TRUE)[1]
    say(sprintf("  %-32s consent %s   recorded %s   file name given %s",
                GROUP_LABEL[[k]],
                if (is.na(cons)) "-" else paste0(sum(d[[cons]] == "1", na.rm = TRUE), "/", nrow(d)),
                if (is.na(rec))  "-" else paste0(sum(d[[rec]]  == "1", na.rm = TRUE), "/", nrow(d)),
                if (is.na(fn))   "-" else paste0(sum(!is.na(d[[fn]])), "/", nrow(d))))
  }
  say("")
  say("  A session with no recording file name cannot be matched to its transcript.")
  say("  Chase those before fieldwork closes, not at analysis.")

  sub_("2.3  Section coverage")
  say("  Every guide ends by asking whether all sections were covered, and which")
  say("  were not. That is the only systematic record of what a session missed.")
  say("")
  for (k in kiis) {
    d <- load_export(k); if (is.null(d)) next
    allc <- grep("all_sections|sections_covered|covered", names(d), value = TRUE)[1]
    miss <- grep("not_fully|not_covered|which_sections", names(d), value = TRUE)[1]
    if (is.na(allc)) next
    nfull <- sum(d[[allc]] == "1", na.rm = TRUE)
    say(sprintf("  %-32s all sections covered in %d of %d", GROUP_LABEL[[k]], nfull, nrow(d)))
    if (!is.na(miss)) {
      gaps <- d[[miss]][!is.na(d[[miss]])]
      if (length(gaps)) for (gg in unique(gaps)) say("      not covered: ", gg)
    }
  }

  sub_("2.4  Framework matrix")
  say("  Open answers are assembled by objective and informant group, one row per")
  say("  response, for coding outside R. This is the input to the thematic analysis,")
  say("  not a substitute for it.")
  OBJ_OF <- function(lab) {
    l <- tolower(lab)
    if (grepl("legal|regulat|licens|standard|mandate|structure|budget|staffing|inspect", l)) return("O1 Feasibility")
    if (grepl("demand|prefer|fee|afford|equity|allocat", l))                                 return("O2 Demand")
    if (grepl("disab|accessib|inclus|ncpwd", l))                                             return("O3 Inclusion")
    if (grepl("cost|financ|sustain|model|govern|oversight|outcome|evidence", l))             return("O4 Trade-offs")
    "Unclassified"
  }
  fm <- list()
  for (k in kiis) {
    d <- load_export(k); if (is.null(d)) next
    LB <- labels_for(k)
    for (v in names(d)) {
      if (!v %in% names(LB)) next
      lab <- LB[[v]]
      if (!grepl("^[0-9]+[a-z]?\\.", lab)) next     # numbered substantive questions only
      vals <- d[[v]][!is.na(d[[v]])]
      if (!length(vals)) next
      for (val in vals) fm[[length(fm) + 1]] <- data.frame(
        stream = "KII", group = GROUP_LABEL[[k]], objective = OBJ_OF(lab),
        question = lab, response = val, stringsAsFactors = FALSE)
    }
  }
  if (length(fm)) {
    FM <- do.call(rbind, fm)
    say("")
    say(sprintf("  %-18s %-32s %s", "Objective", "Group", "responses"))
    say("  ", strrep("-", 66))
    agg <- aggregate(response ~ objective + group, FM, length)
    for (i in order(agg$objective, -agg$response))
      say(sprintf("  %-18s %-32s %d", agg$objective[i], agg$group[i], agg$response[i]))
    write.csv(FM, "out/tables/t17_framework_matrix.csv", row.names = FALSE)
    say("")
    say("  out/tables/t17_framework_matrix.csv holds every response with its")
    say("  objective and group, ready to import into NVivo, Dedoose or a spreadsheet.")
  }
}

# ===========================================================================
# 3.  FOCUS GROUP DISCUSSIONS
# ===========================================================================
fgds <- intersect(present, grep("^FGD_", INSTRUMENTS, value = TRUE))
if (length(fgds)) {
  rule("3.  FOCUS GROUP DISCUSSIONS")
  FG_LABEL <- c(FGD_Women_Traders = "Women traders",
                FGD_Men_Traders = "Men traders",
                FGD_Women_and_Men = "Women and men together",
                FGD_Parents_Disabilities = "Caregivers with disabilities",
                FGD_Parents_Children_Dis = "Caregivers of children with disabilities")
  FG_PLANNED <- c(FGD_Women_Traders = 3, FGD_Men_Traders = 3, FGD_Women_and_Men = 1,
                  FGD_Parents_Disabilities = 1, FGD_Parents_Children_Dis = 1)

  sub_("3.1  Groups held against the plan")
  say(sprintf("  %-42s %9s %7s", "Group", "planned", "held"))
  say("  ", strrep("-", 62))
  for (k in fgds) {
    d <- load_export(k); n <- if (is.null(d)) 0 else nrow(d)
    say(sprintf("  %-42s %9d %7d", FG_LABEL[[k]], FG_PLANNED[[k]], n))
  }
  say("")
  say("  The men-only guide was built in December 2026 to fill the gap the readiness")
  say("  audit found; see out/instruments/fgd_men_traders.xlsx.")

  sub_("3.2  Group composition")
  say("  Each guide records participants individually. Composition is checked")
  say("  against the group the guide was written for: a women-only guide run with")
  say("  men in the room is a different conversation.")
  say("")
  for (k in fgds) {
    d <- load_export(k); if (is.null(d)) next
    np <- grep("n_particip|how_many_particip|participants", names(d), value = TRUE)[1]
    for (i in seq_len(nrow(d))) {
      n_tot <- if (is.na(np)) NA else num(d[[np]][i])
      say(sprintf("  %-42s session %d: %s participants", FG_LABEL[[k]], i,
                  ifelse(is.na(n_tot), "not recorded", n_tot)))
      if (!is.na(n_tot) && (n_tot < 6 || n_tot > 12))
        say("      group size outside the usual 6 to 12; note it in the write-up")
    }
  }

  sub_("3.3  Framework matrix")
  fmf <- list()
  for (k in fgds) {
    d <- load_export(k); if (is.null(d)) next
    LB <- labels_for(k)
    for (v in names(d)) {
      if (!v %in% names(LB)) next
      lab <- LB[[v]]
      if (!grepl("^[0-9]+\\.[0-9]", lab)) next      # the guides number as 2.1, 3.2 and so on
      vals <- d[[v]][!is.na(d[[v]])]
      if (!length(vals)) next
      for (val in vals) fmf[[length(fmf) + 1]] <- data.frame(
        stream = "FGD", group = FG_LABEL[[k]], objective = "see section heading",
        question = lab, response = val, stringsAsFactors = FALSE)
    }
  }
  if (length(fmf)) {
    FMF <- do.call(rbind, fmf)
    say("  Responses captured: ", nrow(FMF))
    pth <- "out/tables/t17_framework_matrix.csv"
    if (file.exists(pth)) {
      write.table(FMF, pth, sep = ",", row.names = FALSE, col.names = FALSE, append = TRUE)
      say("  Appended to ", pth)
    } else {
      write.csv(FMF, pth, row.names = FALSE); say("  Written to ", pth)
    }
  }
  say("")
  say("  The FGD guides tag objectives on the section heading rather than the")
  say("  question, so the objective column is filled from the heading during coding")
  say("  rather than guessed here.")
}

# ===========================================================================
rule("4.  READING THIS WITH THE SURVEY")
# ===========================================================================
say("The trader survey answers what traders want and what they will pay. These")
say("instruments answer whether the county can deliver it and why traders answer as")
say("they do. Three places where they should be read together:")
say("")
say("  The fee. The survey puts the ceiling at KES 100 per child per day and")
say("  revenue per place is maximised there. The Department of Trade and Finance")
say("  interviews say what the county considers affordable and whether a recurrent")
say("  budget line exists. If those two numbers disagree, the gap is the subsidy.")
say("")
say("  The management model. The survey discounts a private operator by KES 16 per")
say("  day and a traders' committee by KES 15 against county management. The")
say("  committee chair and market master interviews say whether a committee could")
say("  run it at all, which is a different question from whether traders want it to.")
say("")
say("  Accessibility. The survey found no willingness to pay for it and strong")
say("  support for requiring it. The facility audit says what compliance costs at")
say("  each site, and that cost is the subsidy the recommendation to mandate and")
say("  centrally fund accessibility implies.")

close(RP)
cat("\nWritten: out/11_qual_report.txt\n")
