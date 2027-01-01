# STUDY-12: independently evaluate CrispFolio's two frozen synthetic token lists
# using quanteda.textstats, with its likelihood-ratio correction disabled.
# Exact package source revisions are pinned by the associated workflow.
stopifnot(
  as.character(packageVersion("quanteda")) == "4.5.1",
  as.character(packageVersion("quanteda.textstats")) == "0.97.3"
)

args <- commandArgs(trailingOnly = TRUE)
out <- if (length(args)) args[1] else "study12-quanteda-output"
dir.create(out, recursive = TRUE, showWarnings = FALSE)

target <- c("in", "principio", "creavit", "magnus", "deus", "caelum",
            "bono", "verbum", "dixit", "lux", "fulget", "in", "tenebris",
            "semper", "et", "sapientia", "manet")
reference <- c("rex", "senatus", "populus", "legem", "scripsit", "in", "urbe", "antiqua")
dfm <- quanteda::dfm(quanteda::as.tokens(list(target = target, reference = reference)),
                    tolower = FALSE)
stopifnot(identical(as.integer(quanteda::ntoken(dfm)), c(17L, 8L)))

# Both directions must be checked; a row-count test cannot find a sign reversal.
compare <- function(target_doc, expected_g2, expected_ratio, expected_counts) {
  result <- quanteda.textstats::textstat_keyness(
    dfm, target = target_doc, measure = "lr", correction = "none", sort = FALSE
  )
  term <- result[result$feature == "in", ]
  stopifnot(nrow(term) == 1)
  target_n <- sum(dfm[target_doc, ])
  reference_n <- sum(dfm[setdiff(quanteda::docnames(dfm), target_doc), ])
  ratio <- log2((term$n_target / target_n) / (term$n_reference / reference_n))
  data.frame(
    target = target_doc, feature = "in", target_tokens = target_n,
    reference_tokens = reference_n, target_count = term$n_target,
    reference_count = term$n_reference,
    g2_expected = expected_g2, g2_observed = term$G2,
    log_ratio_expected = expected_ratio, log_ratio_observed = ratio,
    passed = all(as.integer(c(term$n_target, term$n_reference)) == expected_counts) &&
      abs(term$G2 - expected_g2) <= 1e-8 && abs(ratio - expected_ratio) <= 1e-8
  )
}
receipt <- rbind(
  compare("target", -0.0027680409272292372, -0.08746284125033943, c(2L, 1L)),
  compare("reference", 0.0027680409272292372, 0.08746284125033943, c(1L, 2L))
)
write.csv(receipt, file.path(out, "keyness.csv"), row.names = FALSE)
write.csv(as.matrix(dfm), file.path(out, "dfm.csv"))
writeLines(capture.output(sessionInfo()), file.path(out, "session-info.txt"))
print(receipt)
stopifnot(all(receipt$passed))
