# ===========================================================================
# 99_run_all.R   Run the whole analysis, in order, from the raw export
#
# From a clean checkout:
#   1. place the KoboToolbox export at data/raw/data_raw.json
#   2. open fullstudy/ as the working directory
#   3. source("R/99_run_all.R")
#
# Scripts run in dependency order. Each writes its own report to out/ and can
# also be run on its own once the ones before it have run. The script stops at
# the first failure rather than carrying on with stale output, and it records
# the R version and package versions used, so a result can be traced to the
# environment that produced it.
# ===========================================================================

t0 <- Sys.time()
stopifnot(dir.exists("R"), dir.exists("data"))
if (!file.exists("data/raw/data_raw.json"))
  stop("data/raw/data_raw.json is missing. See README.md for how to refresh the export.",
       call. = FALSE)

STEPS <- c(
  "R/01_clean.R"        , # cleaning, harmonisation, de-identification, quality report
  "R/02_dce.R"          , # design reconstruction, conditional logit, WTP, robustness
  "R/15_coverage.R"     , # objective coverage against the proposal
  "R/03_descriptives.R" , # descriptive analysis by objective
  "R/04_wtp_ladder.R"   , # payment card, demand and revenue schedules
  "R/05_reliability.R"  , # Cronbach's alpha and construct validity
  "R/14_figures.R"      , # the figure set
  "R/06_report.R"       , # findings report
  "R/07_inclusion_note.R",# note to the county on objective (iii)
  "R/08_section_h_addendum.R", # addendum protocol and instrument
  "R/10_qual_readiness.R",# readiness of the qualitative instruments
  "R/13_build_reports.R"  # a Word report per analysis
)
# Run once the data they need exists; skipped silently otherwise.
OPTIONAL <- c(
  "R/09_addendum_analysis.R", # needs data/raw/addendum_raw.json
  "R/11_qual_analysis.R"      # needs data/raw/qual/*.json
)

banner <- function(x) {
  cat("\n", strrep("-", 70), "\n", x, "\n", strrep("-", 70), "\n", sep = "")
}

# The optional scripts call quit() when their data is absent, which would end
# this session before the environment record is written. They are therefore run
# in a separate R process, where a quit affects only that process.
run_isolated <- function(f) {
  if (!file.exists(f)) return(invisible("missing"))
  banner(f)
  out <- suppressWarnings(system2("Rscript", f, stdout = TRUE, stderr = TRUE))
  cat(paste(out, collapse = "\n"), "\n")
  invisible("ok")
}

run <- function(f, optional = FALSE) {
  if (!file.exists(f)) {
    if (optional) return(invisible("missing"))
    stop("Script not found: ", f, call. = FALSE)
  }
  banner(f)
  t <- system.time(
    res <- tryCatch({ source(f, local = new.env(), echo = FALSE); "ok" },
                    error = function(e) conditionMessage(e)))
  if (!identical(res, "ok")) {
    if (optional) { cat("skipped: ", res, "\n", sep = ""); return(invisible("skipped")) }
    stop("\n", f, " failed:\n  ", res,
         "\n\nNothing after this point has been rebuilt, so the output in out/ is ",
         "a mix of old and new. Fix the error and run this script again.", call. = FALSE)
  }
  cat(sprintf("done in %.1fs\n", t[["elapsed"]]))
  invisible("ok")
}

for (f in STEPS)    run(f)
for (f in OPTIONAL) run_isolated(f)

# ---------------------------------------------------------------------------
banner("Environment")
# Recorded so a figure can be traced to the environment that produced it.
dir.create("out", showWarnings = FALSE)
si <- sessionInfo()
pk <- c("jsonlite", "survival", "sandwich", "lmtest", "psych", "MASS",
        "officer", "flextable", "png")
ver <- vapply(pk, function(p)
  tryCatch(as.character(utils::packageVersion(p)), error = function(e) "not installed"),
  character(1))
env <- c(
  paste0("Generated : ", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
  paste0("R         : ", si$R.version$version.string),
  paste0("Platform  : ", si$platform),
  paste0("Locale    : ", Sys.getlocale("LC_CTYPE")),
  "",
  "Packages:",
  paste0("  ", format(names(ver), width = 12), ver),
  "",
  "Seeds are fixed in the scripts that use randomness:",
  "  02_dce.R, 06_report.R, 14_figures.R   set.seed(20261219)  Krinsky-Robb draws",
  "  R/dce design generation               seed 20260918       coordinate exchange",
  "",
  "Given the same data/raw/data_raw.json, every number in out/ reproduces exactly."
)
writeLines(env, "out/environment.txt")
cat(paste(env, collapse = "\n"), "\n")

banner("Checking that the documents agree")
ok <- suppressWarnings(system2("python3", c("-I", "tools/check_alignment.py"),
                               stdout = TRUE, stderr = TRUE))
cat(tail(ok, 3), sep = "\n")

cat(sprintf("\nAll steps completed in %.1f minutes.\n",
            as.numeric(difftime(Sys.time(), t0, units = "mins"))))
cat("Reports and figures are in out/. Environment recorded in out/environment.txt.\n")
