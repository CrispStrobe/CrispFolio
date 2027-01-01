# Execute the actual CWB CQP engine through its R bindings.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 1L)
out <- normalizePath(args[[1L]], mustWork = TRUE)
inputs <- jsonlite::fromJSON(file.path(out, "inputs.json"), simplifyVector = FALSE)
library(RcppCWB)
version <- as.character(packageVersion("RcppCWB"))
revision <- packageDescription("RcppCWB")$RemoteSha
stopifnot(identical(version, inputs$rcppcwb_version),
          identical(revision, inputs$rcppcwb_revision))
registry <- file.path(out, "registry")
dir.create(registry, showWarnings = FALSE)
# Index once before initializing CQP, so that all corpora are registered.
for (corpus in inputs$corpora) {
  name <- corpus$corpus
  data <- file.path(out, paste0(corpus$language, "-cwb"))
  dir.create(data, showWarnings = FALSE)
  cwb_encode(
    corpus = name, registry = registry, data_dir = data,
    vrt_dir = file.path(out, paste0(corpus$language, "-vrt")),
    p_attributes = c("word", "pos", "morph", "udcase"),
    s_attributes = list(s = character()), encoding = "utf8", xml = TRUE
  )
  for (attribute in c("word", "pos", "morph", "udcase")) {
    cwb_makeall(name, p_attribute = attribute, registry = registry)
  }
}
cqp_initialize(registry = registry)
cases <- list()
for (corpus in inputs$corpora) {
  name <- corpus$corpus
  n <- length(corpus$forms)
  positions <- seq.int(0L, n - 1L)
  stopifnot(cl_attribute_size(name, "word", "p", registry) == n,
            cl_attribute_size(name, "s", "s", registry) == length(corpus$refs))
  for (attribute in c("word", "pos", "morph", "udcase")) {
    expected <- switch(attribute, word = corpus$forms, pos = corpus$pos, morph = corpus$morph, udcase = corpus$udcase)
    encoded <- cl_cpos2str(name, attribute, registry = registry, cpos = positions)
    stopifnot(identical(enc2utf8(encoded), enc2utf8(unlist(expected))))
  }
  sentences <- cl_cpos2struc(name, "s", cpos = positions, registry = registry)
  stopifnot(identical(as.integer(sentences), as.integer(unlist(corpus$sentence_index))))
  for (i in seq_along(inputs$queries)) {
    query <- inputs$queries[[i]]
    subcorpus <- paste0("Match", i)
    result <- cqp_query(name, paste0(query$cqp, ";"), subcorpus = subcorpus)
    # A parser error returns NULL and must never be treated as a zero hit.
    if (is.null(result)) stop("CQP execution failed: ", query$id)
    size <- cqp_subcorpus_size(name, subcorpus)
    spans <- list()
    if (size > 0) {
      ranges <- cqp_dump_subcorpus(name, subcorpus)
      stopifnot(nrow(ranges) == size, ncol(ranges) == 2L)
      spans <- lapply(seq_len(size), function(j) {
        start <- as.integer(ranges[j, 1L])
        end <- as.integer(ranges[j, 2L]) + 1L
        # The CQP dump is zero-based and inclusive; normalize to [start, end).
        stopifnot(start >= 0L, end <= n, end > start,
                  sentences[start + 1L] == sentences[end])
        list(start = start, end = end, ref = corpus$refs[[sentences[start + 1L] + 1L]])
      })
    }
    cases[[length(cases) + 1L]] <- list(language = corpus$language, id = query$id, spans = spans)
  }
}
jsonlite::write_json(
  list(version = version, revision = revision, cases = cases),
  file.path(out, "cqp.json"), auto_unbox = TRUE, pretty = TRUE
)
