# Independent quanteda comparison on licensed pinned historical Latin sentences.
# Compare the original DFM, then selected columns; keyness must use full margins.
stopifnot(as.character(packageVersion("quanteda")) == "4.5.1",
          as.character(packageVersion("quanteda.textstats")) == "0.97.3")
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 3)
input <- jsonlite::fromJSON(args[1], simplifyVector = FALSE)
obs <- jsonlite::fromJSON(args[2], simplifyVector = FALSE)
corpus <- Filter(function(c) c$language == "la", input$corpora)[[1]]
stopifnot(length(corpus$forms) == length(corpus$sentence_index),
          obs$sample_sha256 == corpus$sample_sha256,
          obs$raw_sample_tokens == length(corpus$forms))
forms <- unlist(corpus$forms)
index <- unlist(corpus$sentence_index)
docs <- list()
# Independent explicit subset: ASCII alphabetic CoNLL-U FORM, no punctuation.
for (i in seq_along(corpus$refs) - 1L) {
  words <- forms[index == i & grepl("^[A-Za-z]+$", forms)]
  if (length(words)) docs[[paste0("sentence-", i)]] <- chartr("vj", "ui", tolower(words))
}
stopifnot(identical(names(docs), unlist(obs$documents)),
          obs$eligible_tokens == sum(lengths(docs)))
dfm <- quanteda::dfm(quanteda::as.tokens(docs), tolower=FALSE)
full <- as.matrix(dfm)
stopifnot(identical(as.integer(rowSums(full)), as.integer(lengths(docs))))
n <- nrow(full)
df <- colSums(full > 0)
maxdf <- n %/% 2L
# Frozen language preset copied into this external protocol intentionally.
# It is not inferred from the production output.
preset <- strsplit("et in ad ab a de ex e per cum ut ac atque aut vel sed qui quae quod est esse sunt", " ")[[1]]
preset_fold <- chartr("vj","ui",tolower(preset))
adaptive_excluded <- names(df)[df < 2L | df > maxdf]
groups <- rep("reference", n)
groups[seq_len(n %/% 2L)] <- "target"
aggregate <- quanteda::dfm_group(dfm, groups = groups)
external <- quanteda.textstats::textstat_keyness(aggregate, target = "target",
                                               measure = "lr", correction = "none", sort = FALSE)
stopifnot(!anyDuplicated(external$feature), setequal(external$feature,colnames(full)))
nt <- sum(aggregate["target",])
nr <- sum(aggregate["reference",])
receipt <- list()
policies <- vapply(obs$policies, function(p) p$policy, "")
stopifnot(identical(policies,c("none","preset","adaptive","combined")))
for (p in obs$policies) {
  use_preset <- p$policy %in% c("preset","combined")
  use_adaptive <- p$policy %in% c("adaptive","combined")
  expected_preset <- if (use_preset) preset else character()
  expected_excluded <- c(expected_preset, if (use_adaptive) adaptive_excluded else character())
  stopifnot(setequal(unlist(p$matrix_exclusions),expected_preset),
            setequal(unlist(p$resolved_keyness_exclusions),expected_excluded),
            p$min_docs == (if (use_adaptive) 2L else 1L))
  if (use_adaptive) stopifnot(p$max_docs == maxdf) else stopifnot(is.null(p$max_docs))
  selected <- dfm
  if (use_preset) selected <- quanteda::dfm_select(selected, pattern = preset_fold, selection="remove", valuetype="fixed")
  if (use_adaptive) selected <- quanteda::dfm_trim(selected, min_docfreq=2L, max_docfreq=maxdf, docfreq_type="count")
  feats <- unlist(p$features)
  stopifnot(!anyDuplicated(feats),setequal(feats,quanteda::featnames(selected)))
  expected <- full[,feats,drop=FALSE]
  stopifnot(identical(as.integer(unlist(p$doc_freq)),as.integer(df[feats])),
            identical(vapply(p$documents,function(d) d$id,""),rownames(full)),
            identical(as.integer(vapply(p$documents,function(d) d$tokens,0)),as.integer(rowSums(full))))
  rates <- sweep(expected,1,rowSums(full),"/")
  tfidf <- sweep(rates,2,1+log((n+1)/(df[feats]+1)),"*")
  matrices <- list(raw=expected,per10k=rates*10000,tfidf=tfidf)
  for (name in names(matrices)) {
    actual <- do.call(rbind,lapply(p$matrices[[name]],unlist))
    stopifnot(identical(dim(actual),dim(matrices[[name]])),
              all(is.finite(actual)),
              max(abs(actual-matrices[[name]])) < 1e-8)
  }
  items <- p$keyness$items
  terms <- vapply(items,function(x)x$term,"")
  stopifnot(!anyDuplicated(terms),setequal(terms,feats),
            p$keyness$target_tokens == nt,p$keyness$reference_tokens == nr)
  unsupported <- 0L
  for (r in items) {
    a <- as.numeric(aggregate["target",r$term]); b <- as.numeric(aggregate["reference",r$term])
    q <- external[external$feature==r$term,]
    cells <- matrix(c(a,nt-a,b,nr-b),2,byrow=TRUE)
    e <- outer(rowSums(cells),colSums(cells))/sum(cells)
    positive <- cells>0
    exact <- sign(a*nr-b*nt)*2*sum(cells[positive]*log(cells[positive]/e[positive]))
    ratio <- log2(((if(a==0)0.5 else a)/nt)/((if(b==0)0.5 else b)/nr))
    stopifnot(r$target_count==a,r$reference_count==b,q$n_target==a,q$n_reference==b,
              abs(r$g2-exact)<1e-9,abs(r$log_ratio-ratio)<1e-9)
    if (any(colSums(cells)==0)) {
      stopifnot(is.nan(q$G2))
      unsupported <- unsupported + 1L
    } else {
      stopifnot(is.finite(q$G2),abs(q$G2-exact)<=2e-9*sum(cells)+1e-9)
    }
  }
  receipt[[p$policy]] <- list(documents=n,features=length(feats),
    compared_matrix_cells=length(feats)*n*3L, compared_keyness_rows=length(terms),
    external_unsupported_zero_margin=unsupported, exact_preset=expected_preset,
    min_docs=p$min_docs,max_docs=p$max_docs,passed=TRUE)
}
jsonlite::write_json(list(protocol=obs$protocol,evidence="pinned historical ASCII Latin FORM subset",
  source=corpus$source,licence=corpus$licence,revision=corpus$revision,
  sample_sha256=obs$sample_sha256,raw_sample_tokens=obs$raw_sample_tokens,
  eligible_tokens=obs$eligible_tokens,quanteda="4.5.1",quanteda_textstats="0.97.3",
  tfidf_scope="CrispFolio smoothing formula independently calculated from quanteda counts; not quanteda default TF-IDF",
  policies=receipt,passed=TRUE),args[3],auto_unbox=TRUE,pretty=TRUE)
print(receipt)
