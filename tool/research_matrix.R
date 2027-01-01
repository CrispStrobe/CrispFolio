# Rscript tool/research_matrix.R --per-10k pos.csv > rates.csv
#
# Or compute median verb rates across annotated passages of each pack
# source("tool/research_matrix.R")
# x <- research_matrix("pos.csv", per_10k = TRUE)
# tapply(x[["pos=VERB"]], x$pack, median, na.rm = TRUE)

research_matrix <- function(path, per_10k = FALSE) {
  ids <- c("pack", "unit", "ref", "layer")
  totals <- c("tokens", "observed", "missing")
  fields <- c(ids, totals, "value", "count", "per_10k", "coverage")
  x <- read.csv(path, colClasses = "character", na.strings = character(),
                row.names = NULL, check.names = FALSE, fill = FALSE,
                fileEncoding = "UTF-8-BOM")
  if (!identical(sort(names(x)), sort(fields)) || nrow(x) == 0L)
    stop("Expected one nonempty features table without a reference comparison")
  if (length(unique(x$unit)) != 1L || !x$unit[1] %in% c("pack", "part", "passage") ||
      length(unique(x$layer)) != 1L || !nzchar(x$layer[1]) || any(!nzchar(x$pack)))
    stop("Use one unit and one layer per matrix, with nonempty pack IDs")
  for (name in c(totals, "count")) {
    if (any(!grepl("^[0-9]+$", x[[name]]))) stop("Invalid counts")
    x[[name]] <- as.numeric(x[[name]])
  }
  if (any(x$tokens != x$observed + x$missing)) stop("Inconsistent totals")
  if (any(nzchar(x$value) != (x$observed > 0) | (x$count > 0) != (x$observed > 0)))
    stop("Invalid missing-value row")

  # Numeric codes avoid ambiguity when pack names and references contain separators.
  code <- function(v) match(v, unique(v))
  groups <- code(paste(code(x$pack), code(x$ref)))
  metadata <- x[!duplicated(groups), c(ids, totals), drop = FALSE]
  for (name in totals) {
    if (any(metadata[[name]][groups] != x[[name]])) stop("Inconsistent denominators")
  }
  if (anyDuplicated(data.frame(groups, code(x$value)))) stop("Duplicate feature in unit")

  present <- nzchar(x$value)
  vocab <- sort(unique(x$value[present]), method = "radix")
  counts <- matrix(0, nrow = nrow(metadata), ncol = length(vocab))
  if (length(vocab)) {
    colnames(counts) <- paste0(x$layer[1], "=", vocab)
    cells <- cbind(groups[present], match(x$value[present], vocab))
    counts[cells] <- x$count[present]
  }
  if (any(rowSums(counts) != metadata$observed))
    stop("Incomplete or inconsistent counts")
  if (length(vocab)) {
    counts[metadata$observed == 0, ] <- NA_real_
    if (per_10k) counts <- 10000 * counts / metadata$observed
    metadata <- data.frame(metadata, counts, check.names = FALSE)
  }
  rownames(metadata) <- NULL
  metadata
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  per_10k <- "--per-10k" %in% args
  paths <- args[args != "--per-10k"]
  if (length(paths) != 1L) stop("Usage: Rscript research_matrix.R [--per-10k] features.csv")
  write.csv(research_matrix(paths, per_10k), row.names = FALSE)
}
