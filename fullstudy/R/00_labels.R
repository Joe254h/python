# ===========================================================================
# 00_labels.R   Choice-list decoding, shared by the analysis scripts
#
# Kobo stores select_one and select_multiple answers as codes. The deployed
# form carries the labels, so they are read from there rather than retyped,
# which keeps the output in step with the instrument.
# ===========================================================================

suppressPackageStartupMessages(library(jsonlite))

.fc <- fromJSON("data/form_content.json", simplifyVector = FALSE)
.lab1 <- function(x) {
  if (is.list(x)) return(if (length(x)) as.character(x[[1]]) else NA_character_)
  as.character(x)
}

# variable -> choice list
VAR_LIST <- local({
  out <- character(0)
  for (it in .fc$survey) {
    if (!is.null(it$name) && !is.null(it$select_from_list_name))
      out[it$name] <- it$select_from_list_name
  }
  out
})

# choice list -> named vector of labels
LISTS <- local({
  out <- list()
  for (r in .fc$choices) {
    ln <- r$list_name
    if (is.null(out[[ln]])) out[[ln]] <- character(0)
    out[[ln]][as.character(r$name)] <- .lab1(r$label)
  }
  out
})

# variable -> question type, so single and multiple answers are never confused
VAR_TYPE <- local({
  out <- character(0)
  for (it in .fc$survey) if (!is.null(it$name) && !is.null(it$type)) out[it$name] <- it$type
  out
})
is_multi <- function(v) isTRUE(grepl("select_multiple", VAR_TYPE[[v]] %||% ""))
`%||%` <- function(a, b) if (is.null(a) || is.na(a)) b else a

# variable -> question label
VAR_LABEL <- local({
  out <- character(0)
  for (it in .fc$survey)
    if (!is.null(it$name) && !is.null(it$label)) out[it$name] <- .lab1(it$label)
  out
})

# Strip the leading "B12." style prefix and any numeric prefix in a choice label.
clean_label <- function(x) trimws(sub("^[0-9]+\\s*[-\u2013]\\s*", "", x))
q_label <- function(v) {
  l <- VAR_LABEL[[v]]
  if (is.null(l) || is.na(l)) return(v)
  trimws(sub("^[A-Za-z]*[0-9]+[a-z]?\\.\\s*", "", l))
}

# Decode a single-answer variable to its labels.
decode <- function(x, var) {
  if (!var %in% names(VAR_LIST)) return(x)   # not a coded question
  ln <- VAR_LIST[[var]]
  if (is.null(ln) || is.null(LISTS[[ln]])) return(x)
  out <- clean_label(unname(LISTS[[ln]][as.character(x)]))
  out[is.na(out) & !is.na(x)] <- paste0("[code ", x[is.na(out) & !is.na(x)], "]")
  out
}

# Tabulate a single-answer variable: count and valid per cent.
# A select_multiple variable is sent to tabmulti instead, because tabulating it
# as if it were single-answer prints each combination of codes as its own row.
tab1 <- function(d, var, min_pct = 0) {
  if (!var %in% names(d)) return(NULL)
  if (var %in% names(VAR_TYPE) && is_multi(var)) return(tabmulti(d, var))
  x <- decode(d[[var]], var)
  x <- x[!is.na(x)]
  if (!length(x)) return(NULL)
  tb <- sort(table(x), decreasing = TRUE)
  data.frame(response = names(tb), n = as.integer(tb),
             pct = round(100 * as.integer(tb) / length(x), 1),
             row.names = NULL, stringsAsFactors = FALSE)
}

# Tabulate a select_multiple variable, where answers are space separated.
# The denominator is respondents asked, so percentages exceed 100 in total.
tabmulti <- function(d, var) {
  if (!var %in% names(d) || !var %in% names(VAR_LIST)) return(NULL)
  ln <- VAR_LIST[[var]]
  if (is.null(LISTS[[ln]])) return(NULL)
  x  <- d[[var]][!is.na(d[[var]])]
  if (!length(x)) return(NULL)
  codes <- names(LISTS[[ln]])
  rows <- lapply(codes, function(cd) {
    n <- sum(grepl(paste0("(^| )", cd, "( |$)"), x))
    data.frame(response = clean_label(unname(LISTS[[ln]][cd])), n = n,
               pct = round(100 * n / length(x), 1), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  out <- out[out$n > 0, ]
  out <- out[order(-out$n), ]
  attr(out, "base") <- length(x)
  rownames(out) <- NULL
  out
}

# ---------------------------------------------------------------------------
# Resolving a code from its label
#
# tab1() sorts by frequency, so the order it prints is not the code order. Any
# logic written against a code read off that output can silently invert: on
# h17_ncpwd_registration, "Neither" is code 4 and appears first because 329
# respondents chose it. These helpers take the label instead, so the code is
# looked up in the deployed form and cannot be transposed.
# ---------------------------------------------------------------------------

# Codes in `var` whose label matches `pattern` (a case-insensitive regex).
code_of <- function(var, pattern) {
  if (!var %in% names(VAR_LIST)) stop(var, " is not a coded question")
  lv <- LISTS[[VAR_LIST[[var]]]]
  hit <- names(lv)[grepl(pattern, clean_label(lv), ignore.case = TRUE)]
  if (!length(hit)) stop("No label in ", var, " matches ", sQuote(pattern),
                         ". Labels: ", paste(clean_label(lv), collapse = " | "))
  hit
}

# Share of valid answers to `var` whose label matches `pattern`.
# `exclude` drops answers before taking the denominator, e.g. "Don't know".
share_of <- function(d, var, pattern, exclude = NULL) {
  x <- decode(d[[var]], var)
  x <- x[!is.na(x)]
  if (!is.null(exclude)) x <- x[!grepl(exclude, x, ignore.case = TRUE)]
  if (!length(x)) return(NA_real_)
  mean(grepl(pattern, x, ignore.case = TRUE))
}

# Count of answers to `var` whose label matches `pattern`.
count_of <- function(d, var, pattern) {
  x <- decode(d[[var]], var)
  sum(grepl(pattern, x, ignore.case = TRUE), na.rm = TRUE)
}
