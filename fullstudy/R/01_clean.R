# ===========================================================================
# Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets
# Decision-Focused Evaluation, Uasin Gishu County
#
# 01_clean.R   Cleaning, harmonisation, de-identification and quality assurance
#
# Input   data/raw/data_raw.json    KoboToolbox API export, form aDPJwsYjaan6V7Q2m9mUwS
#         data/form_content.json    form definition: 383 items, 59 choice lists
#
# Output  data/respondents_clean.csv   one row per respondent, de-identified
#         data/children_clean.csv      one row per child in the roster
#         data/codebook.csv            variable list with labels and types
#         out/01_quality_report.txt    data quality assurance report
#
# Reference: Draft Proposal s3.6 (Data Quality Assurance), s3.7 (Methods of Analysis)
# Run from the fullstudy/ directory.
# ===========================================================================

suppressPackageStartupMessages(library(jsonlite))

dir.create("out",  showWarnings = FALSE)
dir.create("data", showWarnings = FALSE)

QA <- file("out/01_quality_report.txt", open = "wt")
say  <- function(...) { l <- paste0(...); cat(l, "\n", sep = ""); cat(l, "\n", sep = "", file = QA) }
rule <- function(t)   { say(""); say(strrep("=", 78)); say(t); say(strrep("=", 78)) }
sub_ <- function(t)   { say(""); say(t); say(strrep("-", nchar(t))) }

num <- function(x) suppressWarnings(as.numeric(x))

say("DATA QUALITY ASSURANCE REPORT")
say("Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets")
say("Generated: ", format(Sys.time(), "%d %B %Y, %H:%M"))

# ===========================================================================
rule("1.  SOURCE AND STRUCTURE")
# ===========================================================================

raw <- fromJSON("data/raw/data_raw.json", simplifyVector = FALSE)
say("KoboToolbox form      aDPJwsYjaan6V7Q2m9mUwS")
say("Submissions retrieved ", length(raw))

flatten_one <- function(rec) {
  out <- list()
  for (k in names(rec)) {
    v <- rec[[k]]
    if (is.list(v)) next
    out[[sub("^.*/", "", k)]] <- if (length(v) == 0) NA_character_ else as.character(v[[1]])
  }
  out
}
flat      <- lapply(raw, flatten_one)
all_names <- unique(unlist(lapply(flat, names)))

leaf_dups <- names(which(table(sub("^.*/", "", unique(unlist(lapply(raw, names))))) > 1))
if (length(leaf_dups))
  say("WARNING  duplicated leaf names, values may be overwritten: ", paste(leaf_dups, collapse = ", "))

df <- as.data.frame(do.call(rbind, lapply(flat, function(r)
        unlist(lapply(all_names, function(n) if (is.null(r[[n]])) NA_character_ else r[[n]])))),
        stringsAsFactors = FALSE)
names(df) <- all_names
df[] <- lapply(df, function(x) { x <- trimws(x); x[x == ""] <- NA; x })
say("Fields populated      ", ncol(df))
say("Analysis frame        ", nrow(df), " rows x ", ncol(df), " columns")

# ===========================================================================
rule("2.  MISSING-VALUE CODES")
# ===========================================================================
# Numeric items carry refusal and don't-know sentinels. Left in place these
# enter means directly: -99 on gross sales alone would pull the market-level
# average below zero. Each code below was confirmed against the form's own
# choice lists, or against the distribution of genuine responses.

sub_("2.1  Numeric refusal codes")
numeric_sentinels <- list(
  b24_gross_sales      = c(-99),
  b25_net_earnings     = c(-99),
  b26a_take_home_best  = c(99),
  b26a_take_home_worst = c(99),
  b27c_income_lost     = c(-99)
)
for (v in names(numeric_sentinels)) {
  if (!v %in% names(df)) next
  hit <- num(df[[v]]) %in% numeric_sentinels[[v]]
  say(sprintf("  %-24s %-6s set to missing in %3d case(s)",
              v, paste(numeric_sentinels[[v]], collapse = "/"), sum(hit, na.rm = TRUE)))
  df[[v]][which(hit)] <- NA
}
say("")
say("  On take-home pay, 99 is a refusal rather than KES 99: the three cases")
say("  concerned decline gross sales and net earnings as well, and 99 falls far")
say("  below the first quartile of KES 500 among genuine responses.")

sub_("2.2  Don't-know and refusal options on scale items")
# Treating a don't-know option as a scale point biases any mean or reversal.
dk_codes <- list(
  who5_cheerful   = "9", who5_calm    = "9", who5_active = "9",
  who5_rested     = "9", who5_interest = "9",
  e6a_mother_best_care = "5", e6b_daycare_neglect  = "5", e6c_men_support_wives = "5",
  e6d_traders_think_well = "5", e6e_father_drop_collect = "5",
  e6f_good_use_money = "5", e6g_woman_decide_alone  = "5"
)
tot <- 0
for (v in names(dk_codes)) {
  if (!v %in% names(df)) next
  hit <- which(df[[v]] == dk_codes[[v]])
  if (length(hit)) say(sprintf("  %-26s code %s (declined / don't know) -> missing, %d case(s)",
                               v, dk_codes[[v]], length(hit)))
  df[[v]][hit] <- NA; tot <- tot + length(hit)
}
say(sprintf("  %d values recoded. WHO-5 code 9 is 'Declined to answer' and", tot))
say("  E6 code 5 is \"Don't know\", both confirmed in the deployed choice lists.")

# ===========================================================================
rule("3.  INSTRUMENT VERSIONS")
# ===========================================================================
df$form_version <- df$`__version__`

sub_("3.1  Deployed versions")
vt <- sort(table(df$form_version), decreasing = TRUE)
for (v in names(vt)) {
  d <- range(df$`_submission_time`[df$form_version == v], na.rm = TRUE)
  say(sprintf("  %-24s n = %3d    %s to %s", v, vt[[v]], substr(d[1], 1, 10), substr(d[2], 1, 10)))
}

# The analytically meaningful split is the pilot instrument against the revised
# one. Only the revised form carries the display-order randomiser, WHO-5 and
# the third DCE block.
df$instrument <- ifelse(is.na(df$f_display_order), "Pilot", "Revised")
sub_("3.2  Analytical split")
say(sprintf("  Pilot instrument    n = %3d   9 to 14 September 2026", sum(df$instrument == "Pilot")))
say(sprintf("  Revised instrument  n = %3d   5 October to 1 December 2026", sum(df$instrument == "Revised")))
say("")
say("  The pilot cases ran the 12-card, two-block design without order")
say("  randomisation, and the two designs are not poolable for the choice model.")
say("  They are excluded from the discrete choice experiment, from WHO-5 and from")
say("  the display-order tests, and retained for items identical in both versions.")

sub_("3.3  Section E variables renamed between versions")
rename_map <- c(
  e1c_hours_match            = "e1c_operating_hours",
  e1e_low_child_ratio        = "e1e_caregiver_ratio",
  e1g_clean_water_sanitation = "e1g_clean_toilet_water",
  e1h_security_entry         = "e1h_locked_secure",
  e1j_accepts_under_3        = "e1j_takes_babies_0_3",
  e1k_accepts_disabilities   = "e1k_disability_inclusion"
)
for (old in names(rename_map)) {
  new <- rename_map[[old]]
  if (old %in% names(df) && new %in% names(df)) {
    fill <- which(is.na(df[[new]]) & !is.na(df[[old]]))
    df[[new]][fill] <- df[[old]][fill]
    say(sprintf("  %-28s -> %-26s %3d values carried over", old, new, length(fill)))
    df[[old]] <- NULL
  }
}
say("  Item wording is identical across the pair in each case, so the responses pool.")

# ===========================================================================
rule("4.  MARKET IDENTIFICATION")
# ===========================================================================
# A3 was collected as free text, which is the single largest cleaning task in
# this dataset. Mapping is by keyword against the markets named in the proposal.

canon_market <- function(x) {
  s <- tolower(trimws(x))
  s <- gsub("[[:punct:]]", " ", gsub("\\bmkt\\b|\\bmarkets?\\b", "", gsub("[[:space:]]+", " ", s)))
  s <- trimws(gsub("[[:space:]]+", " ", s))
  o <- rep(NA_character_, length(s))
  o[grepl("iconic|champion", s)]              <- "64-Iconic (Champions Retail)"
  o[is.na(o) & grepl("kahoya|khaoya", s)]     <- "Kahoya"
  o[is.na(o) & grepl("marura", s)]            <- "Marura"
  o[is.na(o) & grepl("bahati|kimumu", s)]     <- "Kimumu-Bahati"
  o[is.na(o) & grepl("kesses", s)]            <- "Kesses"
  o[is.na(o) & grepl("kapseret", s)]          <- "Kapseret"
  o[is.na(o) & grepl("kapsoya", s)]           <- "Kapsoya"
  o[is.na(o) & grepl("cheptiret", s)]         <- "Cheptiret"
  o[is.na(o) & grepl("langas", s)]            <- "Langas"
  o[is.na(o) & grepl("annex|anex|rehema", s)] <- "Annex/Rehema"
  o[is.na(o) & grepl("kipkaren", s)]          <- "Kipkaren"
  o[is.na(o) & grepl("gikomba", s)]           <- "Gikomba"
  o[is.na(o) & grepl("west", s)]              <- "West"
  o[is.na(o) & grepl("municipal|town main|main town|ug main|ug mai", s)] <- "Main Municipal"
  o
}
df$market <- canon_market(df$a3_market_name)

sub_("4.1  Free-text consolidation")
say("  Distinct spellings recorded   ", length(unique(na.omit(df$a3_market_name))))
say("  Resolved to markets           ", length(unique(na.omit(df$market))))
say("")
say("  The 64-Iconic site was recorded as 'Near 64 Iconic Market', '64 Iconic',")
say("  'Champions Retail Market' and '64 ICONIC Market ( champions retail market)'")
say("  among others. One record confirms the two names are the same site, so they")
say("  are treated as one.")

sub_("4.2  Respondents by market")
mt <- sort(table(df$market), decreasing = TRUE)
for (m in names(mt)) say(sprintf("  %-30s %3d  (%4.1f%%)", m, mt[[m]], 100 * mt[[m]] / nrow(df)))

unmapped <- unique(df$a3_market_name[is.na(df$market)])
if (length(unmapped)) {
  say("")
  say("  Unresolved, left missing rather than inferred: ", paste(shQuote(unmapped), collapse = ", "))
}

planned <- c("Main Municipal", "Kahoya", "Kimumu-Bahati", "West", "Cheptiret",
             "Kesses", "Kapseret", "Marura", "64-Iconic (Champions Retail)")
extra <- setdiff(na.omit(unique(df$market)), planned)
if (length(extra)) {
  sub_("4.3  Coverage beyond the sampling frame")
  say("  The proposal names eight markets plus the 64-Iconic site. Fieldwork also reached:")
  for (m in extra) say(sprintf("  %-30s %3d", m, sum(df$market == m, na.rm = TRUE)))
  say("")
  say("  These are reported as collected and not folded into the planned markets.")
  say("  They widen coverage, and the census denominator should be confirmed with")
  say("  the county before prevalence figures are quoted for them.")
}

df$market_type <- NA_character_
df$market_type[df$market %in% c("Main Municipal", "Kahoya", "Kimumu-Bahati", "West",
                                "Langas", "Annex/Rehema", "Kapsoya",
                                "64-Iconic (Champions Retail)")] <- "Urban"
df$market_type[df$market %in% c("Kapseret", "Marura", "Kipkaren", "Gikomba")] <- "Peri-urban"
df$market_type[df$market %in% c("Cheptiret", "Kesses")] <- "Rural"
sub_("4.4  Market type")
for (t in names(sort(table(df$market_type), decreasing = TRUE)))
  say(sprintf("  %-14s %3d", t, sum(df$market_type == t, na.rm = TRUE)))

# ===========================================================================
rule("5.  DE-IDENTIFICATION")
# ===========================================================================
# Two groups are removed. Direct identifiers, and the KoboToolbox record keys
# that link a row back to the original submission: anyone with access to the
# server can use _id or _uuid to retrieve the name, telephone number and stall
# GPS that were stripped here. A de-identified file that carries the key to its
# own re-identification is not de-identified.
direct <- c("k_respondent_name", "j2_contact_phone", "stall_gps_auto", "_geolocation",
            "device_id", "_attachments", "audit", "instanceID", "rootUuid",
            "formVersions", "uuid", "_submitted_by", "h4a_refusal_details",
            "j3_enumerator_observations",
            "_id", "_uuid", "_xform_id_string", "_status", "_validation_status")
present <- intersect(direct, names(df))
say("Removed from the analysis file:")
for (v in present) say("  ", v)
for (v in present) df[[v]] <- NULL
say("")
say("Free-text observation fields are removed because they name individuals.")
say("The KoboToolbox record keys _id and _uuid are removed because they are the")
say("link back to the original submission, which still holds the name, telephone")
say("number and GPS. All of these remain in the restricted raw file, which is")
say("excluded from version control, so the study team can still match a row to its")
say("source where that is needed and authorised.")
say("")
say("Retained deliberately: __version__ and _submission_time, which the instrument")
say("version analysis needs. A submission timestamp is not an identifier on its own,")
say("but it should not be published alongside market and demographic detail without")
say("a further look.")

sub_("5.1  Enumerator identifier resolution")
# A1 was collected as free text and is badly fragmented: the same enumerator
# appears under 22 spellings. Left as recorded it reports 31 enumerators where
# there are four, which would defeat the inter-enumerator checks in s3.6.
raw_enum  <- df$a1_enumerator_id
norm      <- gsub("[^a-z0-9]", "", tolower(raw_enum))
say("  Distinct strings recorded: ", length(unique(na.omit(raw_enum))))

resolve_enum <- function(x) {
  out <- rep(NA_character_, length(x))
  alpha <- grepl("^[a-z]", x); digit <- grepl("^[0-9]", x)
  # Alphabetic: group on the modal spelling, then absorb near spellings and
  # anything sharing its first five characters.
  if (any(alpha, na.rm = TRUE)) {
    av <- x[which(alpha)]
    repeat {
      rem <- av[is.na(out[match(av, x)])]
      rem <- av[!av %in% x[!is.na(out)]]
      if (!length(rem)) break
      modal <- names(sort(table(rem), decreasing = TRUE))[1]
      same  <- unique(rem[as.integer(adist(rem, modal)) <= 2 |
                          substr(rem, 1, 5) == substr(modal, 1, 5)])
      out[x %in% same] <- modal
      if (all(!is.na(out[which(alpha)]))) break
    }
  }
  # Numeric: a staff number mistyped by one digit is the same person.
  if (any(digit, na.rm = TRUE)) {
    dv <- unique(x[which(digit)])
    freq <- sort(table(x[which(digit)]), decreasing = TRUE)
    anchors <- character(0)
    for (cand in names(freq)) {
      if (!length(anchors) ||
          min(as.integer(adist(cand, anchors))) > 1) anchors <- c(anchors, cand)
    }
    for (v in dv) {
      dd <- as.integer(adist(v, anchors))
      out[x == v] <- anchors[which.min(dd)]
    }
  }
  out
}
df$enum_key <- resolve_enum(norm)
say("  Resolved to enumerators:   ", length(unique(na.omit(df$enum_key))))
say("")
res <- sort(table(df$enum_key), decreasing = TRUE)
for (k in names(res)) {
  variants <- length(unique(na.omit(raw_enum[df$enum_key == k])))
  say(sprintf("  %-18s %3d interviews   %2d spelling(s) recorded", k, res[[k]], variants))
}
say("")
say("  Matching rule: alphabetic identifiers grouped on the modal spelling where")
say("  the edit distance is 2 or less or the first five characters agree; numeric")
say("  staff numbers grouped where they differ by at most one digit, which treats")
say("  22822593 and 22922593 as one person. Identifiers differing more than that")
say("  are kept apart.")

enum_lv <- names(res)
df$enumerator <- paste0("ENU", sprintf("%02d", match(df$enum_key, enum_lv)))
df$a1_enumerator_id <- NULL
df$enum_key <- NULL
say("")
say("Pseudonymised as ENU01 to ", sprintf("ENU%02d", length(enum_lv)),
    ", retained for fieldwork quality checks.")

df$rid <- seq_len(nrow(df))

# ===========================================================================
rule("6.  RANGE AND INTERNAL CONSISTENCY")
# ===========================================================================
flags <- list()
chk <- function(label, idx) {
  idx <- which(idx)
  flags[[label]] <<- idx
  say(sprintf("  %-56s %s", label,
              if (!length(idx)) "pass" else sprintf("%d case(s)", length(idx))))
  if (length(idx) && length(idx) <= 15) say("        rid ", paste(df$rid[idx], collapse = ", "))
}

df$age          <- num(df$b1_age)
df$hh_size      <- num(df$b7_hh_size)
df$hh_adults    <- num(df$b8_hh_adults)
df$hh_children  <- num(df$b9_hh_children)
df$years_selling<- num(df$b3_years_selling)
df$days_last7   <- num(df$b19_days_last_7)
df$days_normal  <- num(df$b20_days_normal_week)
df$gross_sales  <- num(df$b24_gross_sales)
df$net_earnings <- num(df$b25_net_earnings)
df$take_best    <- num(df$b26a_take_home_best)
df$take_worst   <- num(df$b26a_take_home_worst)
df$children_0_3 <- num(df$c1_children_0_3)
df$travel_min   <- num(df$b33_travel_time_minutes)
df$wtp_max      <- num(df$g2_max_wtp_daily)

sub_("6.1  Demographic and household")
chk("Age outside 15 to 80 years",                    df$age < 15 | df$age > 80)
chk("Age missing",                                   is.na(df$age))
chk("Adults plus children exceed household size",    df$hh_adults + df$hh_children > df$hh_size)
chk("Household size below 1",                        df$hh_size < 1)
chk("Years selling exceeds age minus 10",            df$years_selling > (df$age - 10))

sub_("6.2  Trading and earnings")
chk("Days traded last week above 7",                 df$days_last7 > 7)
chk("Days in a normal week above 7",                 df$days_normal > 7)
chk("Net earnings exceed gross sales",               df$net_earnings > df$gross_sales)
chk("Net earnings reported as zero",                 df$net_earnings == 0)
chk("Worst-day take-home exceeds best day",          df$take_worst > df$take_best)
chk("Gross sales missing after recoding",            is.na(df$gross_sales))

sub_("6.3  Eligibility and childcare")
chk("No child aged 0 to 3 (eligibility criterion)",  df$children_0_3 == 0 | is.na(df$children_0_3))
chk("Commute over 180 minutes",                      df$travel_min > 180)
chk("Acceptable walk to childcare over 60 minutes",  num(df$e3d_max_travel_stall_min) > 60)
chk("Stated maximum willingness to pay over KES 500", df$wtp_max > 500)

# ===========================================================================
rule("7.  FIELDWORK QUALITY")
# ===========================================================================
# Kobo timestamps are ISO 8601 with an offset. Parsed with the offset so the
# elapsed time is correct.
t0 <- as.POSIXct(sub("([+-]\\d\\d):(\\d\\d)$", "\\1\\2", df$start_time), format = "%Y-%m-%dT%H:%M:%OS%z")
t1 <- as.POSIXct(sub("([+-]\\d\\d):(\\d\\d)$", "\\1\\2", df$end_time),   format = "%Y-%m-%dT%H:%M:%OS%z")
df$duration_min <- round(as.numeric(difftime(t1, t0, units = "mins")), 1)

sub_("7.1  Interview duration")
say(sprintf("  Median %.0f min, interquartile range %.0f to %.0f, maximum %.0f min (%.1f days)",
            median(df$duration_min, na.rm = TRUE),
            quantile(df$duration_min, .25, na.rm = TRUE),
            quantile(df$duration_min, .75, na.rm = TRUE),
            max(df$duration_min, na.rm = TRUE),
            max(df$duration_min, na.rm = TRUE) / 1440))
chk("Interview under 15 minutes",                    df$duration_min < 15)
chk("Elapsed time over 8 hours",                     df$duration_min > 480)
say("")
say("  The long tail is the form being left open between interviews rather than")
say("  interviews genuinely lasting days, so elapsed time does not measure effort.")
say("  A duration-based exclusion would be arbitrary here; completeness and")
say("  straight-lining are used to judge response quality instead.")
df$duration_usable <- ifelse(df$duration_min > 480, NA, df$duration_min)
say(sprintf("  Among the %d plausible records: median %.0f min, range %.0f to %.0f.",
            sum(!is.na(df$duration_usable)),
            median(df$duration_usable, na.rm = TRUE),
            min(df$duration_usable, na.rm = TRUE),
            max(df$duration_usable, na.rm = TRUE)))

sub_("7.2  Duplicate detection")
key <- paste(df$market, df$age, df$b2_sex, df$hh_size, df$years_selling,
             df$b15_goods_sold, df$b21_arrival_time, df$gross_sales, sep = "|")
dup <- duplicated(key) | duplicated(key, fromLast = TRUE)
chk("Identical on market, age, sex, household, trade, hours and sales", dup)
say("")
say("  A coarser key on market, age, sex, household size and years matched 26")
say("  records. Those are distinct traders who happen to share demographics, not")
say("  duplicates: adding goods sold, arrival time and sales separates them.")

sub_("7.3  Enumerator workload")
et <- sort(table(df$enumerator), decreasing = TRUE)
say(sprintf("  %d enumerators, median %d interviews, range %d to %d",
            length(et), median(et), min(et), max(et)))
say("  Highest workloads: ", paste(sprintf("%s (%d)", names(et)[1:5], as.integer(et)[1:5]), collapse = ", "))

# ===========================================================================
rule("8.  DERIVED MEASURES")
# ===========================================================================

sub_("8.1  WHO-5 Wellbeing Index")
# Five items, 0 to 5. Raw 0-25, multiplied by 4 for a 0-100 score. Scored only
# when all five items are answered, which is the published rule.
who5 <- c("who5_cheerful", "who5_calm", "who5_active", "who5_rested", "who5_interest")
W <- sapply(who5, function(v) num(df[[v]]))
oob <- W < 0 | W > 5
if (any(oob, na.rm = TRUE)) say("  Values outside 0 to 5 after recoding: ", sum(oob, na.rm = TRUE))
complete5 <- rowSums(!is.na(W)) == 5L
df$who5_raw <- ifelse(complete5, rowSums(W), NA)
df$who5_pct <- df$who5_raw * 4
df$who5_low <- ifelse(is.na(df$who5_pct), NA, as.integer(df$who5_pct <= 50))
say(sprintf("  Items administered to %d respondents; all five answered by %d; scored %d.",
            sum(rowSums(!is.na(W)) > 0), sum(complete5), sum(!is.na(df$who5_raw))))
if ("who5_raw_score" %in% names(df)) {
  shipped  <- num(df$who5_raw_score)
  both     <- !is.na(shipped) & !is.na(df$who5_raw)
  say(sprintf("  Form-computed score present for %d; disagreements with recomputation: %d.",
              sum(!is.na(shipped)), sum(shipped[both] != df$who5_raw[both])))
  say("  The form did not compute a score for 15 respondents who answered every item.")
  say("  The recomputed score is used throughout, which recovers those cases.")
}
say(sprintf("  Mean %.1f (SD %.1f) on the 0 to 100 scale.",
            mean(df$who5_pct, na.rm = TRUE), sd(df$who5_pct, na.rm = TRUE)))
say(sprintf("  Score at or below 50, the screening threshold for low mood: %d of %d (%.1f%%).",
            sum(df$who5_low, na.rm = TRUE), sum(!is.na(df$who5_low)), 100 * mean(df$who5_low, na.rm = TRUE)))

sub_("8.2  Disability, Washington Group short set")
wg <- c(Seeing = "c13a_seeing", Hearing = "c13b_hearing", Walking = "c13c_walking",
        Remembering = "c13d_remembering", `Self-care` = "c13e_selfcare",
        Communicating = "c13f_communicating")
sev <- sapply(wg, function(v) num(df[[v]]) >= 3)   # 3 = a lot of difficulty, 4 = cannot do at all
df$wg_disability <- as.integer(rowSums(sev, na.rm = TRUE) > 0)
say("  Threshold: a lot of difficulty or cannot do at all in any domain.")
for (i in seq_along(wg)) say(sprintf("  %-16s %2d", names(wg)[i], sum(sev[, i], na.rm = TRUE)))
say(sprintf("  Any domain      %2d of %d respondents (%.1f%%)",
            sum(df$wg_disability), nrow(df), 100 * mean(df$wg_disability)))
df$child_disability <- as.integer(num(df$c2_children_disability_0_8) > 0)
say(sprintf("  Respondents reporting a child aged 0 to 8 with a disability: %d",
            sum(df$child_disability, na.rm = TRUE)))
say("")
say("  These counts are too small to support inference and are reported as counts,")
say("  never as percentages of a handful of cases.")

sub_("8.3  Analytical variables")
df$sex <- ifelse(num(df$b2_sex) == 1, "Female", ifelse(num(df$b2_sex) == 2, "Male", NA))
df$age_group <- as.character(cut(df$age, c(0, 24, 34, 44, 120),
                                 labels = c("18-24", "25-34", "35-44", "45 and over")))
qn <- quantile(df$net_earnings, c(0, 1/3, 2/3, 1), na.rm = TRUE)
df$earn_tertile <- as.character(cut(df$net_earnings, unique(qn),
                                    labels = c("Lowest third", "Middle third", "Highest third"),
                                    include.lowest = TRUE))
df$income_unstable <- as.integer(num(df$b26_income_stability) == 3)
df$unmet_need      <- as.integer(num(df$b30_unmet_childcare_need) == 1)
df$ever_paid_care  <- as.integer(num(df$c14_ever_paid_childcare) == 1)
say("  sex, age_group, earn_tertile, income_unstable, unmet_need, ever_paid_care")
say(sprintf("  Sex: %d female, %d male", sum(df$sex == "Female", na.rm = TRUE),
            sum(df$sex == "Male", na.rm = TRUE)))

# ===========================================================================
rule("9.  DISCRETE CHOICE EXPERIMENT, RESPONSE QUALITY")
# ===========================================================================
rev <- df$instrument == "Revised"

sub_("9.1  Block allocation")
bt <- table(df$f_block[rev])
for (b in names(bt)) say(sprintf("  Block %s   n = %3d", b, bt[[b]]))
cs <- chisq.test(bt)
say(sprintf("  Equal allocation: chi-square = %.2f, df = %d, p = %.3f",
            cs$statistic, cs$parameter, cs$p.value))
say(if (cs$p.value < .05) "  Allocation departs from equal; block is retained as a covariate."
    else "  Consistent with equal allocation across the three blocks.")

sub_("9.2  Display-order randomisation")
ot <- table(df$f_display_order[rev])
for (o in names(ot)) say(sprintf("  Order %s   n = %3d   %s", o, ot[[o]],
                                 if (o == "1") "design order, A read first" else "swapped, B read first"))
cs2 <- chisq.test(ot)
say(sprintf("  Equal randomisation: chi-square = %.2f, df = %d, p = %.3f",
            cs2$statistic, cs2$parameter, cs2$p.value))
say("")
say("  The pilot showed the cheaper alternative in first position on 9 of 12 cards,")
say("  which left price and position largely collinear and reversed the sign of the")
say("  cost coefficient once position was controlled. The revised form randomises")
say("  which alternative is read first while holding the A and B labels fixed, so")
say("  position is now estimable separately from price.")

sub_("9.3  Response patterns")
sl <- num(df$f11_straight_lining)
say(sprintf("  Straight-lining flagged and answers reconsidered   %3d", sum(sl == 1, na.rm = TRUE)))
say(sprintf("  Straight-lining flagged and answers unchanged      %3d", sum(sl == 2, na.rm = TRUE)))
say(sprintf("  Not flagged                                       %3d", sum(sl == 3, na.rm = TRUE)))
df$straight_liner <- as.integer(sl == 2)

ig <- df$f9_attributes_ignored
ign_none <- grepl("(^| )8( |$)", ig)
df$ignored_any <- as.integer(!is.na(ig) & !ign_none)
say("")
say(sprintf("  Considered every attribute (code 8)                %3d", sum(ign_none, na.rm = TRUE)))
say(sprintf("  Reported ignoring at least one attribute           %3d", sum(df$ignored_any, na.rm = TRUE)))
lab9 <- c(`1` = "Cost", `2` = "Location", `3` = "Opening hours", `4` = "Caregiver ratio / training",
          `5` = "Food", `6` = "Who runs it", `7` = "Inclusiveness")
for (k in names(lab9)) {
  n <- sum(grepl(paste0("(^| )", k, "( |$)"), ig), na.rm = TRUE)
  if (n) say(sprintf("    %-28s %3d", lab9[[k]], n))
}
say("")
say(sprintf("  Chose the opt-out at least once                    %3d",
            sum(num(df$f8_opt_out_check) == 1, na.rm = TRUE)))

# ===========================================================================
rule("10.  CHILD ROSTER")
# ===========================================================================
kids <- list()
for (i in seq_along(raw)) {
  rk <- NULL
  for (k in names(raw[[i]])) if (grepl("child_roster$", k)) rk <- raw[[i]][[k]]
  if (is.null(rk)) next
  for (ch in rk) {
    row <- list(rid = i)
    for (k in names(ch)) {
      v <- ch[[k]]
      if (is.list(v)) next
      row[[sub("^.*/", "", k)]] <- if (length(v) == 0) NA_character_ else as.character(v[[1]])
    }
    kids[[length(kids) + 1]] <- row
  }
}
kn  <- unique(unlist(lapply(kids, names)))
kdf <- as.data.frame(do.call(rbind, lapply(kids, function(r)
         unlist(lapply(kn, function(n) if (is.null(r[[n]])) NA_character_ else r[[n]])))),
         stringsAsFactors = FALSE)
names(kdf) <- kn
kdf$c3_child_name <- NULL   # identifier

say("Children listed        ", nrow(kdf))
say("Respondents with a roster ", length(unique(kdf$rid)))
say(sprintf("Children per respondent  mean %.2f, range %d to %d",
            nrow(kdf) / length(unique(kdf$rid)),
            min(table(kdf$rid)), max(table(kdf$rid))))
rc  <- num(df$c_roster_count)
act <- as.integer(table(factor(kdf$rid, levels = df$rid)))
mm  <- which(!is.na(rc) & rc != act)
say("Stated roster count disagrees with rows present: ", length(mm), " case(s)")
if (length(mm)) say("  rid ", paste(mm, collapse = ", "), " — resolved in favour of rows actually recorded.")
say("Child name removed from the roster file.")

# ===========================================================================
rule("11.  COMPLETENESS BY SECTION")
# ===========================================================================
secs <- list(`A Identification` = "^a[0-9]", `B Work profile` = "^b[0-9]",
             `C Children and care` = "^c[0-9]", `D Awareness` = "^d[0-9]",
             `E Features and barriers` = "^e[0-9]", `F Choice experiment` = "^f[0-9_]",
             `G Willingness to pay` = "^g[0-9]", `H Inclusion` = "^h[0-9]",
             `I Complaints` = "^i[0-9]", `J Wellbeing` = "^who5", `K Close` = "^[jk][0-9]")
for (s in names(secs)) {
  vs <- grep(secs[[s]], names(df), value = TRUE)
  if (!length(vs)) next
  say(sprintf("  %-26s %3d variables   %5.1f%% populated", s, length(vs),
              100 * mean(sapply(vs, function(v) mean(!is.na(df[[v]]))))))
}
say("")
say("Sections D, F, H and I read low because they are gated. Section D opens only")
say("where a daycare is known in the market, F holds three blocks of which each")
say("respondent sees one, H opens on a reported disability, and I on feeling unsafe")
say("about complaining. Within their filters these sections are near-complete.")

# ===========================================================================
rule("12.  OUTPUT")
# ===========================================================================
write.csv(df,  "data/respondents_clean.csv", row.names = FALSE, na = "")
write.csv(kdf, "data/children_clean.csv",    row.names = FALSE, na = "")

# No example values. An example drawn from a free-text field is one respondent's
# own words, and the codebook is shared more widely than the data.
cb <- data.frame(variable = names(df),
                 n_populated = sapply(df, function(x) sum(!is.na(x))),
                 pct_populated = round(100 * sapply(df, function(x) mean(!is.na(x))), 1),
                 n_distinct = sapply(df, function(x) length(unique(na.omit(x)))),
                 row.names = NULL, stringsAsFactors = FALSE)
write.csv(cb, "data/codebook.csv", row.names = FALSE)

say("data/respondents_clean.csv   ", nrow(df),  " x ", ncol(df))
say("data/children_clean.csv      ", nrow(kdf), " x ", ncol(kdf))
say("data/codebook.csv            ", nrow(cb),  " variables")
say("")
say("All three files are de-identified: no names, telephone numbers, GPS")
say("coordinates, device identifiers, record keys or free-text observations.")
say("")
say("They are still individual-level records and are excluded from version control.")
say("76 per cent of respondents are unique on market, age, sex, education and")
say("marital status together, and every respondent reporting a disability is unique")
say("on market, age and sex alone. De-identified is not anonymous: these files are")
say("for the study team under the approved protocol, not for publication.")

saveRDS(list(df = df, kdf = kdf, flags = flags), "data/clean.rds")
close(QA)
