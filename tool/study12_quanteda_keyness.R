# Independently verify the full vocabulary of the shared synthetic fixture.
# CrispFolio exports raw doubles; quanteda supplies an independent sparse DFM
# and likelihood-ratio implementation. The exact formula is also calculated
# from the DFM cells, without depending on either implementation.
stopifnot(
  as.character(packageVersion("quanteda")) == "4.5.1",
  as.character(packageVersion("quanteda.textstats")) == "0.97.3"
)

args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 3)
fixture <- jsonlite::fromJSON(args[1], simplifyVector = FALSE)
observed <- jsonlite::fromJSON(args[2])
out <- args[3]
dir.create(out, recursive = TRUE, showWarnings = FALSE)
stopifnot(fixture$schema_version == 1, fixture$evidence_kind == "synthetic_regression",
          fixture$normalization == "lowercase Latin v-to-u on these ASCII fixture forms")
# FeatureUnit.word reads CrispFolio's normalized Latin word layer. Preserve
# the original fixture forms and independently apply just the pinned rule
# needed for these ASCII tokens, including creavit -> creauit and
# verbum -> uerbum. Do not infer this mapping from the production output.
normalized_words <- function(words) chartr("v", "u", tolower(unlist(words, use.names = FALSE)))
options(digits = 17)

# quanteda.textstats src/keyness.cpp at 9fc2708 adds 1e-9 INSIDE every log,
# even with correction="none". For positive observed cells,
# O*log(1 + epsilon*E/O) <= epsilon*E. Therefore the change in the unsigned
# statistic is bounded by 2*epsilon*N (plus floating-point roundoff).
epsilon <- 1e-9
exact_tolerance <- 1e-10
key <- function(case_id, target, feature) paste(case_id, target, feature, sep = "|")
observed_keys <- with(observed, key(case_id, target, feature))
stopifnot(!anyDuplicated(observed_keys))
receipt <- list()
matrices <- list()

for (case in fixture$cases) {
  dfm <- quanteda::dfm(quanteda::as.tokens(list(
    target = normalized_words(case$target),
    reference = normalized_words(case$reference)
  )), tolower = FALSE)
  stopifnot(identical(as.integer(quanteda::ntoken(dfm)),
                      c(length(case$target), length(case$reference))))
  matrices[[case$id]] <- as.matrix(dfm)
  for (target_doc in c("target", "reference")) {
    other_doc <- setdiff(quanteda::docnames(dfm), target_doc)
    result <- quanteda.textstats::textstat_keyness(
      dfm, target = target_doc, measure = "lr", correction = "none", sort = FALSE
    )
    stopifnot(!anyDuplicated(result$feature),
              setequal(result$feature, quanteda::featnames(dfm)))
    n1 <- sum(dfm[target_doc, ])
    n2 <- sum(dfm[other_doc, ])
    for (i in seq_len(nrow(result))) {
      term <- result[i, ]
      a <- as.numeric(dfm[target_doc, term$feature])
      b <- as.numeric(dfm[other_doc, term$feature])
      o <- matrix(c(a, n1-a, b, n2-b), nrow = 2, byrow = TRUE)
      e <- outer(rowSums(o), colSums(o)) / sum(o)
      positive <- o > 0
      sign_exact <- sign(a*n2 - b*n1)
      exact <- sign_exact * 2 * sum(o[positive] * log(o[positive]/e[positive]))
      ratio <- log2(((if (a == 0) 0.5 else a)/n1) /
                    ((if (b == 0) 0.5 else b)/n2))
      # A zero column margin generates 0/0 in quanteda, but exact G2 is zero.
      # Record the unsupported external case; do not convert NaN into a score.
      degenerate <- any(colSums(o) == 0)
      expected_quanteda <- if (degenerate) NA_real_ else
        (if (a > e[1, 1]) 1 else -1) *
        2 * sum(o[positive] * log(o[positive]/e[positive] + epsilon))
      quanteda_ok <- if (degenerate) is.nan(term$G2) else
        is.finite(term$G2) &&
        abs(term$G2 - expected_quanteda) <= exact_tolerance &&
        abs(term$G2 - exact) <= 2*epsilon*sum(o) + exact_tolerance &&
        (sign_exact == 0 || sign(term$G2) == sign_exact)
      index <- match(key(case$id, target_doc, term$feature), observed_keys)
      if (is.na(index)) stop("Missing CrispFolio row: ", key(case$id, target_doc, term$feature))
      dart <- observed[index, ]
      counts_ok <- term$n_target == a && term$n_reference == b &&
        dart$target_tokens == n1 && dart$reference_tokens == n2 &&
        dart$target_count == a && dart$reference_count == b
      dart_ok <- is.finite(dart$g2) && is.finite(dart$log_ratio) &&
        abs(dart$g2 - exact) <= exact_tolerance &&
        abs(dart$log_ratio - ratio) <= exact_tolerance &&
        (sign_exact == 0 || sign(dart$g2) == sign_exact)
      receipt[[length(receipt)+1L]] <- data.frame(
        case_id = case$id, target = target_doc, feature = term$feature,
        target_tokens = n1, reference_tokens = n2,
        target_count = a, reference_count = b,
        g2_exact = exact, g2_crispfolio = dart$g2,
        g2_quanteda_expected = expected_quanteda, g2_quanteda_observed = term$G2,
        epsilon_bound = 2*epsilon*sum(o),
        quanteda_status = if (degenerate) "unsupported_zero_margin" else "compared",
        log_ratio_expected = ratio, log_ratio_crispfolio = dart$log_ratio,
        counts_passed = counts_ok, crispfolio_passed = dart_ok,
        quanteda_passed = quanteda_ok, passed = counts_ok && dart_ok && quanteda_ok
      )
    }
  }
}
receipt <- do.call(rbind, receipt)
receipt_keys <- with(receipt, key(case_id, target, feature))
stopifnot(!anyDuplicated(receipt_keys), setequal(receipt_keys, observed_keys))
write.csv(receipt, file.path(out, "keyness.csv"), row.names = FALSE)
for (id in names(matrices)) {
  write.csv(matrices[[id]], file.path(out, paste0("dfm-", id, ".csv")))
}
writeLines(capture.output(sessionInfo()), file.path(out, "session-info.txt"))
print(receipt[receipt$case_id == "starter" & receipt$feature == "in", ], row.names = FALSE)
print(table(receipt$quanteda_status, receipt$passed))
if (!all(receipt$passed)) print(receipt[!receipt$passed, ], row.names = FALSE)
stopifnot(all(receipt$passed))
