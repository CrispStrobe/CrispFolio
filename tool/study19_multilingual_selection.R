# Independent quanteda comparison on four frozen, licensed UD test FORM subsets.
# No production normalization, vocabulary or scores are inputs to the reference.
stopifnot(as.character(packageVersion("quanteda")) == "4.5.1",
          as.character(packageVersion("quanteda.textstats")) == "0.97.3")
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 3)
input <- jsonlite::fromJSON(args[1], simplifyVector = FALSE)
obs <- jsonlite::fromJSON(args[2], simplifyVector = FALSE)
stopifnot(input$protocol == "study19-multilingual-form-selection-v1",
          obs$protocol == input$protocol)
presets <- list(
  grc = "ὁ ἡ τό τοῦ τῆς τῷ τῇ τόν τήν οἱ αἱ τά τῶν τοῖς ταῖς τούς τάς καί δέ τε μέν γάρ ἐν εἰς ἐκ ἐξ ἀπό πρός διά",
  ar = "في من على إلى عن مع بين الذي التي",
  de = "der die das den dem des ein eine einer eines und oder von zu mit in auf für ist sind",
  en = "a an the and or of to in on at for by with from as is are be was were that which"
)
normalize <- function(words, language) {
  # ICU canonical decomposition/case normalization, independently implemented.
  value <- stringi::stri_trans_nfd(stringi::stri_trans_tolower(words, locale = "en"))
  value <- stringi::stri_replace_all_regex(value, "[\\p{Mn}\\p{Me}]", "")
  # Apostrophe-like/format characters and tatweel; the FORM subset excludes
  # ordinary punctuation but tatweel is classified as a letter.
  value <- stringi::stri_replace_all_regex(value, "[ʼʾʿ’‘᾽᾿ـ'\\u00ad\\u200b-\\u200f\\u2060\\ufeff]", "")
  if (language == "grc") value <- chartr("ς", "σ", value)
  if (language == "ar") value <- stringi::stri_replace_all_fixed(
    value, c("ٱ","ى","ی","ک","ة","ە","ہ","ھ"), c("ا","ي","ي","ك","ه","ه","ه","ه"),
    vectorize_all = FALSE)
  if (language %in% c("de", "en")) value <- chartr("ſꝛ", "sr", value)
  if (language == "de") value <- gsub("ß", "ss", value, fixed = TRUE)
  value
}
identical_terms <- function(a,b) identical(sort(as.character(unlist(a)), method="radix"),
                                           sort(as.character(unlist(b)), method="radix"))
observed_languages <- vapply(obs$corpora, function(x) x$language, "")
stopifnot(!anyDuplicated(observed_languages), setequal(observed_languages, names(presets)),
          setequal(vapply(input$corpora, function(x) x$language, ""), names(presets)))
reports <- list()
for (corpus in input$corpora) {
  lang <- corpus$language
  o <- obs$corpora[[match(lang, observed_languages)]]
  stopifnot(o$sample_sha256 == corpus$sample_sha256, length(corpus$documents)==64)
  docs <- list()
  raw_tokens <- 0L
  for (i in seq_along(corpus$documents)) {
    doc <- corpus$documents[[i]]
    forms <- unlist(doc$forms)
    # Independently recompute the declared Unicode letter/mark selection.
    eligible <- stringi::stri_detect_regex(forms, "^[\\p{L}\\p{M}]+$") &
                stringi::stri_detect_regex(stringi::stri_replace_all_regex(forms, "[ـʼʾʿ᾽᾿]", ""), "\\p{L}")
    stopifnot(identical(eligible, unlist(doc$eligible)))
    raw_tokens <- raw_tokens + length(forms)
    if (any(eligible)) docs[[paste0("sentence-", i-1L)]] <- normalize(forms[eligible], lang)
  }
  stopifnot(raw_tokens == corpus$raw_sample_tokens,
            sum(lengths(docs)) == corpus$lexical_tokens,
            length(docs) == corpus$eligible_documents,
            identical(names(docs), unlist(o$documents)),
            o$eligible_tokens == sum(lengths(docs)),
            all(nzchar(unlist(docs))))
  dfm <- quanteda::dfm(quanteda::as.tokens(docs), tolower=FALSE)
  full <- as.matrix(dfm)
  stopifnot(identical(as.integer(rowSums(full)),as.integer(lengths(docs))))
  n <- nrow(full)
  df <- colSums(full > 0)
  maxdf <- n %/% 2L
  preset <- strsplit(presets[[lang]], " ", fixed=TRUE)[[1]]
  preset_fold <- normalize(preset,lang)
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
  policies <- vapply(o$policies, function(p) p$policy, "")
  stopifnot(identical(policies,c("none","preset","adaptive","combined")))
  for (p in o$policies) {
    use_preset <- p$policy %in% c("preset","combined")
    use_adaptive <- p$policy %in% c("adaptive","combined")
    expected_preset <- if (use_preset) preset else character()
    expected_excluded <- c(expected_preset, if (use_adaptive) adaptive_excluded else character())
    stopifnot(identical_terms(p$matrix_exclusions,expected_preset),
              identical_terms(p$resolved_keyness_exclusions,expected_excluded),
              p$min_docs == (if (use_adaptive) 2L else 1L))
    if (use_adaptive) stopifnot(p$max_docs == maxdf) else stopifnot(is.null(p$max_docs))
    selected <- dfm
    if (use_preset) selected <- quanteda::dfm_select(selected, pattern = preset_fold,
                                                    selection="remove", valuetype="fixed")
    if (use_adaptive) selected <- quanteda::dfm_trim(selected, min_docfreq=2L,
                                                     max_docfreq=maxdf, docfreq_type="count")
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
      resolved_exclusion_count=length(expected_excluded),
      min_docs=p$min_docs,max_docs=p$max_docs,passed=TRUE)
    cat(lang, p$policy, length(feats), "features passed\n")
  }
  reports[[lang]] <- list(treebank=corpus$treebank, source=corpus$source,
      licence=corpus$licence,revision=corpus$revision,source_sha256=corpus$source_sha256,
      sample_sha256=corpus$sample_sha256,raw_sample_tokens=raw_tokens,
      eligible_tokens=o$eligible_tokens,policies=receipt,passed=TRUE)
}
jsonlite::write_json(list(protocol=input$protocol, selection=input$selection,
  quanteda="4.5.1",quanteda_textstats="0.97.3",
  tfidf_scope="CrispFolio smoothing formula independently calculated from quanteda counts; not quanteda default TF-IDF",
  scope="pretokenized letter/mark FORM only, not automatic tokenization or tagger accuracy",
  corpora=reports,passed=TRUE),args[3],auto_unbox=TRUE,pretty=TRUE)
