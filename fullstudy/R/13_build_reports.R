# ===========================================================================
# 13_build_reports.R   A Word report for each analysis
#
# Each analysis script writes a plain-text report. This turns each into a
# formatted Word document with the same content, so every stream has a report
# that can be circulated, not only the findings report.
#
# Headings, subheadings and tabulated blocks are detected from the text
# structure the analysis scripts already use: a line of = marks a section, a
# line of - marks a subsection, and an indented block of aligned columns is a
# table and is set in a monospaced font so its alignment survives.
#
# Output  out/reports/<Name>.docx, one per analysis
# ===========================================================================

suppressPackageStartupMessages(library(officer))
dir.create("out/reports", recursive = TRUE, showWarnings = FALSE)

REPORTS <- list(
  list(src = "out/01_quality_report.txt",     out = "01_Data_Quality_Assurance",
       title = "Data quality assurance",
       sub   = "Cleaning, harmonisation and de-identification of the trader survey"),
  list(src = "out/02_dce_report.txt",         out = "02_Discrete_Choice_Experiment",
       title = "Discrete choice experiment",
       sub   = "Design reconstruction, estimation, willingness to pay and robustness"),
  list(src = "out/03_descriptives.txt",       out = "03_Descriptive_Findings",
       title = "Descriptive findings",
       sub   = "Trader and household profile, current care, unmet need and preferences"),
  list(src = "out/04_wtp_report.txt",         out = "04_Willingness_to_Pay_and_Demand",
       title = "Willingness to pay, demand and revenue",
       sub   = "Payment card, stated maximum, demand schedule and financing options"),
  list(src = "out/05_reliability_report.txt", out = "05_Reliability_and_Validity",
       title = "Reliability and validity",
       sub   = "Internal consistency and construct validity of the measurement scales"),
  list(src = "out/10_qual_readiness.txt",     out = "10_Qualitative_Readiness",
       title = "Qualitative and facility instruments",
       sub   = "Readiness, coverage against the sampling plan, and gaps"),
  list(src = "out/11_qual_report.txt",        out = "11_Facility_KII_and_FGD_Analysis",
       title = "Facility audit, key informant interviews and focus groups",
       sub   = "Physical readiness, fieldwork coverage and the framework matrix"),
  list(src = "out/09_addendum_report.txt",    out = "09_Section_H_Addendum_Analysis",
       title = "Section H addendum",
       sub   = "Design requirements from the purposive sample of caregivers")
)

# A run of two or more spaces between non-space text, on consecutive lines, is a
# tabulated block rather than prose.
is_tabular <- function(ln) {
  grepl("^\\s", ln) && grepl("\\S\\s{2,}\\S", ln)
}
is_ruleline <- function(ln) grepl("^\\s*[-=]{6,}\\s*$", ln)

build <- function(spec) {
  if (!file.exists(spec$src)) return(invisible(NULL))
  lines <- readLines(spec$src, warn = FALSE)
  doc <- read_docx()
  doc <- body_add_par(doc, spec$title, style = "heading 1")
  doc <- body_add_par(doc, spec$sub, style = "heading 2")
  doc <- body_add_par(doc,
    "Developing Gender-Responsive Childcare Services in Uasin Gishu County Markets",
    style = "Normal")
  doc <- body_add_par(doc, paste0("Generated ", format(Sys.Date(), "%d %B %Y")),
                      style = "Normal")
  doc <- body_add_par(doc, "", style = "Normal")

  i <- 1; n <- length(lines)
  # The analysis scripts write their own title block in the first few lines;
  # it is replaced by the heading above.
  while (i <= n && !grepl("^={6,}", lines[i])) i <- i + 1

  buf <- character(0)
  flush_prose <- function() {
    if (!length(buf)) return(invisible())
    txt <- paste(trimws(buf), collapse = " ")
    txt <- gsub("\\s+", " ", txt)
    if (nzchar(txt)) doc <<- body_add_par(doc, txt, style = "Normal")
    buf <<- character(0)
  }
  flush_table <- function(tl) {
    if (!length(tl)) return(invisible())
    for (l in tl) {
      p <- fpar(ftext(sub("^\\s{0,2}", "", l),
                      fp_text(font.family = "Consolas", font.size = 8.5)))
      doc <<- body_add_fpar(doc, p)
    }
    doc <<- body_add_par(doc, "", style = "Normal")
  }

  while (i <= n) {
    ln <- lines[i]
    if (grepl("^={6,}", ln)) {                       # section rule
      if (i + 1 <= n && nzchar(trimws(lines[i + 1])) && !grepl("^={6,}", lines[i + 1])) {
        flush_prose()
        doc <- body_add_par(doc, trimws(lines[i + 1]), style = "heading 1")
        i <- i + 2
        if (i <= n && grepl("^={6,}", lines[i])) i <- i + 1
        next
      }
      i <- i + 1; next
    }
    if (i + 1 <= n && grepl("^-{4,}\\s*$", lines[i + 1]) && nzchar(trimws(ln))) {
      flush_prose()
      doc <- body_add_par(doc, trimws(ln), style = "heading 2")
      i <- i + 2; next
    }
    if (is_tabular(ln) || is_ruleline(ln)) {         # tabulated block
      flush_prose()
      tl <- character(0)
      while (i <= n && (is_tabular(lines[i]) || is_ruleline(lines[i]) ||
                        (grepl("^\\s{2,}\\S", lines[i]) && nzchar(trimws(lines[i]))))) {
        tl <- c(tl, lines[i]); i <- i + 1
      }
      flush_table(tl); next
    }
    if (!nzchar(trimws(ln))) { flush_prose(); i <- i + 1; next }
    buf <- c(buf, ln); i <- i + 1
  }
  flush_prose()

  target <- file.path("out/reports", paste0(spec$out, ".docx"))
  print(doc, target = target)
  cat(sprintf("  %-44s from %s\n", basename(target), basename(spec$src)))
  invisible(target)
}

cat("Building a Word report per analysis:\n")
invisible(lapply(REPORTS, build))
cat("\nAlso in out/:\n")
cat("  Childcare_Study_Findings_Report.docx        the client-facing findings report\n")
cat("  Note_on_Objective_iii_Inclusion.docx        note to the county\n")
cat("  Addendum_Section_H_Purposive_Sample.docx    addendum protocol and instrument\n")
