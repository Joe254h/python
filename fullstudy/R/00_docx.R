# ===========================================================================
# 00_docx.R   Post-processing for the Word documents
#
# officer's default template is French, and its heading styles (Titre1, Titre2,
# Titre3) carry automatic numbering. The reports number their own headings,
# because the numbers are referred to in the text, so Word prints both and a
# heading reads "5. 4. Findings". This strips the automatic numbering from the
# heading styles and leaves the manual numbers alone.
#
# Sourced by the scripts that build Word documents and called after print().
# ===========================================================================

strip_heading_numbering <- function(path) {
  if (!file.exists(path)) return(invisible(FALSE))
  # Resolved before any setwd, or it would later resolve against the temp dir.
  out <- normalizePath(path, winslash = "/", mustWork = TRUE)
  if (nchar(Sys.which("unzip")) == 0 || nchar(Sys.which("zip")) == 0) {
    warning("unzip/zip not available; heading numbering left as the template set it.")
    return(invisible(FALSE))
  }
  tmp <- file.path(tempdir(), paste0("docxfix_", basename(path), "_", as.integer(runif(1, 1, 1e6))))
  unlink(tmp, recursive = TRUE); dir.create(tmp, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)

  if (system2("unzip", c("-qq", shQuote(out), "-d", shQuote(tmp))) != 0)
    return(invisible(FALSE))
  sfile <- file.path(tmp, "word", "styles.xml")
  if (!file.exists(sfile)) return(invisible(FALSE))

  x <- paste(readLines(sfile, warn = FALSE), collapse = "")
  # Remove the numPr block from each heading style, and nothing else.
  styles <- regmatches(x, gregexpr("<w:style\\b[^>]*?w:styleId=\"(Titre[123]|[Hh]eading[123])\"[^>]*?>.*?</w:style>", x))[[1]]
  changed <- 0
  for (st in styles) {
    if (!grepl("<w:numPr>", st, fixed = TRUE)) next
    new <- sub("<w:numPr>.*?</w:numPr>", "", st)
    x <- sub(st, new, x, fixed = TRUE)
    changed <- changed + 1
  }
  if (changed == 0) return(invisible(FALSE))
  writeLines(x, sfile, useBytes = TRUE)

  wd <- setwd(tmp); on.exit(setwd(wd), add = TRUE)
  file.remove(out)
  # mimetype-free format: a plain recursive zip is a valid docx.
  system2("zip", c("-qq", "-r", "-X", shQuote(out), "."), stdout = FALSE, stderr = FALSE)
  setwd(wd)
  invisible(TRUE)
}
