# Shared command index

Generated from the Dart registry by [document_commands.dart](../tool/document_commands.dart). For CLI-only operations and worked examples, see the [command guide](CLI_REFERENCE.md).

The registry contains 153 shared commands. An asterisk marks a required argument. Defaults appear after an equals sign. Use `folio help NAME` or MCP `tools/list` for descriptions and types.

| CLI | MCP tool | Parameters |
|---|---|---|
| `folio add-marks` | `store_marks` | `text*`, `from`, `model=yes` |
| `folio adjudicate` | `adjudicate_annotations` | `action=agreement`, `text`, `reviews`, `other_reviews`, `mode=hybrid`, `seed=42`, `include_notes=no`, `format=text` |
| `folio aggregate` | `aggregate_tei_structure` | `text*`, `tag=*`, `group_by=tag`, `col_by`, `limit=50`, `samples=3`, `format=text` |
| `folio aids` | `list_reading_aids` | `text*`, `for=de,en` |
| `folio align` | `align_translation` | `text*`, `translation*`, `model`, `semantic`, `morphology`, `anchors` |
| `folio alignment-export` | `export_alignment_exchange` | `text*`, `target*`, `limit=50` |
| `folio analyse` | `analyse_words` | `text*`, `model`, `from` |
| `folio annotate-apparatus` | `edit_critical_apparatus` | `text*`, `stream*`, `body*`, `passage`, `token`, `end_token`, `witnesses`, `source_ref`, `category`, `note` |
| `folio apparatus` | `critical_apparatus` | `text*`, `ref`, `kind`, `witness`, `overlapping=no`, `uncertain=include`, `agreement=no`, `format=text` |
| `folio appendix` | `methods_appendix` | `text*`, `title=CrispFolio Reproducible Methods Appendix`, `script`, `format=markdown`, `base_url=http://127.0.0.1:7420` |
| `folio arabic-names` | `search_arabic_names` | `query`, `kunya`, `ism`, `nasab`, `laqab`, `nisba`, `alias`, `mode=loose`, `death_from`, `death_through`, `era=ce`, `text` |
| `folio arose` | `set_reading_descent` | `text*`, `ref*`, `reading*`, `from`, `words`, `open=no`, `remove=no` |
| `folio attested` | `find_articles_citing` | `text*`, `ref*`, `dictionary`, `limit=50` |
| `folio authorship` | `corpus_authorship` | `mode*`, `target*`, `candidates*`, `impostors`, `metric=cosine`, `feature=auto`, `mfw=200`, `mfw_bands=50,100,150,200,300`, `slice_tokens=200`, `iterations=80`, `feature_fraction=0.5`, `low_threshold=0.35`, `high_threshold=0.65`, `limit=25`, `seed=42`, `format=text` |
| `folio check` | `check_translation` | `text*`, `translation*`, `glossary`, `minutes=10`, `limit=20` |
| `folio choose-reading` | `choose_reading` | `text*`, `ref*`, `reading`, `which`, `everywhere=no` |
| `folio citation` | `format_citation` | `text*`, `ref*`, `end_ref`, `style=all`, `native_title`, `transliterated_title` |
| `folio citation-graph` | `corpus_citation_graph` | `text*`, `include_reuse=no`, `format=text` |
| `folio citations` | `find_citations` | `text*`, `ref`, `direction=both`, `with`, `limit=50` |
| `folio cluster` | `corpus_cluster` | `text*`, `method=ward`, `k=3`, `unit=auto`, `weighting=tfidf`, `by_part=no`, `max_features=250`, `seed=42`, `format=text` |
| `folio collate` | `collate_witnesses` | `text*`, `witness*`, `ref`, `witness_ref`, `layer=text`, `witness_layer`, `spelling=yes`, `punctuation=yes`, `limit=50` |
| `folio collate-multi` | `collate_multiple_witnesses` | `text*`, `ref`, `refs`, `spelling=yes`, `format=table` |
| `folio commentary-map` | `commentary_map` | `action=auto`, `map`, `id`, `ref`, `from`, `group`, `gaps_only=no`, `reviews`, `attest=yes`, `pack`, `work`, `format=text` |
| `folio compact-define` | `look_up_compact_lexicon` | `word*`, `dictionary*`, `field=lemma`, `exact=no`, `offset=0`, `limit=50` |
| `folio compare` | `compare_editions` | `ref*`, `numbering=original` |
| `folio concordance` | `corpus_kwic_concordance` | `text*`, `query*`, `sort=right1`, `window=5`, `structure`, `graph_node`, `sample=0`, `seed=42`, `breakdown=`, `limit=50`, `format=text` |
| `folio corpus` | `browse_corpus` | `query`, `language`, `limit=60` |
| `folio correct` | `correct_misreadings` | `text*`, `from`, `id` |
| `folio correct-token` | `correct_ud_token` | `text*`, `token*`, `lemma`, `pos`, `xpos`, `morph`, `head`, `relation`, `ner` |
| `folio crossrefs` | `find_cross_references` | `text*`, `ref*`, `votes=1`, `limit=20` |
| `folio define` | `look_up_lexicon` | `word*`, `fallbacks`, `dictionary`, `language`, `field=auto`, `places=no` |
| `folio dependence` | `search_dependence` | `query*`, `text`, `source`, `match_all=no`, `min_tokens=4`, `min_lemmas=3`, `limit=25` |
| `folio diachronic` | `corpus_diachronic` | `text*`, `queries*`, `bin_years=100`, `from_year`, `to_year`, `language`, `author`, `contrast_split`, `format=text` |
| `folio diplomatic` | `diplomatic_sync` | `text*`, `ref`, `folio`, `scan`, `limit=5`, `rules`, `summary=no`, `format=text` |
| `folio doc` | `document_corpus` | `text*`, `service`, `format=markdown` |
| `folio dossier` | `author_edition_dossier` | `text`, `author` |
| `folio edition-concordance` | `edition_concordance` | `action=auto`, `concordance`, `id`, `title`, `author`, `ref`, `from`, `to`, `query`, `pack`, `author_id`, `work`, `format=text` |
| `folio editions` | `find_editions` | `text*`, `language`, `installed=no`, `published=yes` |
| `folio eval-reuse` | `evaluate_text_reuse` | `text`, `rankings`, `split=test`, `gold*`, `mode=hybrid`, `feature=auto`, `min_tokens=4`, `directed=no`, `limit=100`, `format=text` |
| `folio eval-ud` | `evaluate_ud_annotations` | `predicted`, `gold`, `predicted_conllu`, `gold_conllu`, `manifest`, `alignment=pretokenized`, `max_mismatches=30`, `format=text` |
| `folio expand` | `expand_diplomatic` | `text*`, `from`, `abbreviations`, `spelling`, `allow`, `long_s=yes`, `ligatures=yes`, `capital_v=no`, `limit=50` |
| `folio family` | `witness_family` | `text*`, `witness`, `ref`, `within`, `original=no`, `hands=no`, `least=33`, `limit=20` |
| `folio features` | `list_features` | `text*`, `kind=all` |
| `folio grammar-profile` | `corpus_grammar_profile` | `text*`, `reference`, `verb`, `include_punct=no`, `max_frames=20`, `max_contrasts=25`, `format=text` |
| `folio graph-aggregate` | `aggregate_graph` | `text*`, `query*`, `group_by*`, `cross_by`, `node_index=0`, `cross_node_index`, `format=text` |
| `folio graph-search` | `search_graph` | `text*`, `query*`, `count_only=no`, `dry_run=no`, `offset=0`, `limit=25`, `format=text`, `fmt`, `features` |
| `folio historical-dict` | `historical_dictionary` | `query`, `text`, `language`, `target_language`, `citations`, `limit=20`, `format=text` |
| `folio hypotheses` | `suggest_research_hypotheses` | `text*`, `reference*`, `kinds=all`, `fdr_alpha=0.05`, `budget=20`, `bin_years=100`, `common_source`, `assistant_model`, `gold_keys`, `format=text` |
| `folio identity` | `scholarly_identity` | `text`, `query`, `kind=works`, `format=text` |
| `folio index` | `manage_corpus_indexes` | `action=status`, `kind=all`, `text=all`, `query`, `feature=auto`, `limit=50` |
| `folio inspect` | `inspect_words` | `language*`, `words*`, `mixed=no` |
| `folio interlinear` | `read_interlinear` | `text*`, `ref*`, `with`, `marks=no`, `case_endings=yes`, `limit=10` |
| `folio intertext-discover` | `intertext_discover` | `query=`, `text=`, `ref=`, `language=en`, `targets=`, `semantic=no`, `model=`, `limit=10`, `format=text` |
| `folio intertext-graph` | `intertext_graph` | `ref=`, `tuk`, `sefaria`, `biblindex`, `chains=yes`, `corpora=no`, `format=text` |
| `folio intertext-network` | `corpus_intertext_network` | `text*`, `evidence=all`, `mode=hybrid`, `common_source`, `reviews`, `min_weight=0.0`, `uncertain_only=no`, `include_unmatched=yes`, `guardrails=no`, `chains=no`, `format=text` |
| `folio isnad` | `quran_isnad` | `ref=`, `arabic=`, `from=`, `to=`, `format=text` |
| `folio keyness` | `corpus_keyness` | `text*`, `reference=all`, `unit=auto`, `structure`, `graph_node`, `sort=ll`, `exclude_terms`, `limit=30` |
| `folio kwic` | `corpus_concordance` | `text*`, `word*`, `mode=form`, `language`, `morph`, `section`, `limit=5`, `offset=0` |
| `folio learn-answer` | `learning_answer` | `text*`, `editions`, `same_author`, `ref`, `profile`, `id*`, `skill`, `context`, `answer=`, `mode=typed` |
| `folio learn-coverage` | `learning_coverage` | `text*`, `editions`, `same_author`, `ref`, `profile`, `limit=10` |
| `folio learn-deck` | `learning_deck` | `text*`, `editions`, `same_author`, `ref`, `limit=100` |
| `folio learn-preferences` | `learning_preferences` | `profile`, `skill`, `new`, `multiple` |
| `folio learn-review` | `learning_review` | `text*`, `editions`, `same_author`, `ref`, `profile`, `skill`, `saved_only`, `new`, `multiple`, `limit=20` |
| `folio learn-sections` | `learning_sections` | `text*`, `ref`, `profile`, `depth=2`, `limit=20`, `suggestions=5` |
| `folio learn-tsv` | `learning_tsv` | `text*`, `editions`, `same_author`, `ref`, `identity=basic` |
| `folio lemmas` | `assign_lemmas` | `text*` |
| `folio lexicon` | `corpus_lexicon` | `text`, `language`, `query`, `pos`, `min_count=1`, `limit=50` |
| `folio lexicon-search` | `search_lexicon_lemmas` | `query*`, `dictionary`, `language`, `pos`, `offset=0`, `limit=50` |
| `folio lexicon-senses` | `search_lexicon_senses` | `query*`, `dictionary`, `language`, `pos`, `offset=0`, `limit=50` |
| `folio lxx` | `septuagint_correspondences` | `book`, `lxx_ref=no`, `hebrew`, `greek`, `query`, `direction=he_to_grc`, `cooccurrence=yes`, `limit=10` |
| `folio manuscripts` | `manuscript_readings` | `ref*`, `witness`, `witnesses=20`, `whole=no` |
| `folio marks` | `add_marks` | `words`, `text`, `ref`, `language`, `from`, `accents=no`, `case_endings=yes`, `model=yes`, `limit=20` |
| `folio marks-evidence` | `diacritic_evidence` | `text`, `language`, `author`, `genre`, `century_min`, `century_max`, `transcription` |
| `folio matrix` | `corpus_dfm` | `text*`, `unit=auto`, `weighting=raw`, `by_part=no`, `min_freq=1`, `max_features=250`, `structure`, `graph_node`, `queries`, `exclude_terms`, `min_docs=1`, `max_docs`, `format=summary` |
| `folio meaning` | `search_by_meaning` | `text*`, `query`, `from`, `ref`, `limit=10`, `model` |
| `folio meanings` | `add_meanings` | `text*`, `for=en` |
| `folio metre` | `scan_metre` | `text*`, `ref*`, `mixed=no`, `limit=20` |
| `folio mutashabihat` | `quran_mutashabihat` | `ref*`, `text`, `ngram=3`, `by_rasm=no`, `limit=20`, `format=text` |
| `folio names` | `list_names` | `text*`, `kind`, `within`, `limit=50` |
| `folio ngrams` | `corpus_ngrams` | `text*`, `n=3`, `skip=0`, `contains`, `starts_with`, `exclude_terms`, `structure`, `graph_node`, `min_freq=2`, `min_range=1`, `limit=40`, `format=text` |
| `folio node` | `inspect_node` | `text*`, `node`, `context=yes`, `ref`, `type`, `limit=50`, `fmt`, `features` |
| `folio notebook` | `research_notebook` | `action=export`, `notebook`, `text`, `title=Research Notebook`, `name=selected_subcorpus`, `query`, `include_private=no`, `format=text` |
| `folio notes` | `read_commentary` | `ref*`, `text`, `numbering=original`, `sources` |
| `folio overlays` | `list_graph_overlays` | `text*`, `remove` |
| `folio paradigm` | `word_paradigm` | `text*`, `word*` |
| `folio parallels` | `find_parallel_passages` | `text*`, `ref`, `with`, `mode=auto`, `limit=20` |
| `folio phrases` | `find_phrases` | `text*`, `against`, `length`, `min_count=2`, `find`, `sort=score`, `limit=50` |
| `folio plan` | `reading_plan` | `text*`, `days=30` |
| `folio prepare` | `prepare_meaning_search` | `text*`, `minutes=10`, `model` |
| `folio profile` | `describe_corpus` | `text*`, `top=10`, `samples=3`, `format=json` |
| `folio prosody-overlay` | `prosody_overlay` | `text*`, `overlay_id`, `mixed=no`, `arud_json`, `attach=yes`, `materialize=no` |
| `folio publish` | `publish_critical_edition` | `text*`, `translation`, `format=web-edition` |
| `folio qiraat` | `qiraat` | `ref=`, `apparatus`, `readers=no`, `agreement=no`, `format=text` |
| `folio quotations` | `find_quotation_candidates` | `text*`, `source*`, `min_tokens=4`, `limit=50`, `proclitics=no`, `format=text` |
| `folio quote` | `check_quotation` | `quote*`, `text` |
| `folio quran` | `quran` | `ref=`, `text`, `rasm=no`, `roots=no`, `presets=no`, `format=text` |
| `folio quran-parallels` | `quran_parallels` | `ref=`, `tradition`, `format=text` |
| `folio quran-research` | `quran_research` | `ref*`, `text`, `format=markdown` |
| `folio quran-witnesses` | `quran_witnesses` | `url=`, `year_ce`, `year_ah`, `format=text` |
| `folio read` | `read_passage` | `text*`, `ref*`, `with`, `view=columns`, `marks=no`, `case_endings=yes`, `limit=50` |
| `folio reading` | `set_reading` | `text*`, `ref*`, `witnesses*`, `words`, `after`, `before`, `nth`, `reading`, `lost=no`, `kind`, `note`, `by`, `remove=no` |
| `folio reception` | `trace_reception` | `query`, `trace=no`, `reviewed=no`, `direction=all`, `relation`, `save_scope`, `terms`, `format=text` |
| `folio reconcile-corpus` | `reconcile_arabic_corpus` | `manifest_json*`, `for_store=no`, `format=json` |
| `folio related-passages` | `related_passages` | `text*`, `ref*`, `targets=`, `mode=related`, `model=`, `limit=5`, `minimum=0`, `same_language=auto`, `window=0`, `format=text` |
| `folio renderings` | `word_renderings` | `text*`, `word*`, `with`, `limit=12`, `places=2000` |
| `folio research` | `corpus_research` | `recipe*`, `table`, `format=run` |
| `folio reuse` | `corpus_text_reuse` | `text*`, `against`, `directed=no`, `ranking=no`, `mode=hybrid`, `tesserae_stopword_count=10`, `tesserae_exclude_terms`, `anchor_profile`, `tesserae_max_source_df_ratio`, `feature=auto`, `min_tokens=4`, `unattributed=no`, `common_source`, `min_cosine=0.72`, `cluster=yes`, `min_overlap=0.35`, `cluster_align=no`, `verify_ai=no`, `align=no`, `promote=no`, `heatmap=no`, `use_index=no`, `limit=30` |
| `folio reuse-budget` | `reuse_budget_eval` | `dataset=builtin`, `external=builtin`, `budget=10`, `seed=42`, `format=text` |
| `folio rolling-style` | `corpus_rolling_stylometry` | `target*`, `references*`, `window=500`, `step=250`, `mfw=100`, `metric=cosine`, `format=text` |
| `folio scopes` | `search_scopes` | `action=list`, `name`, `editions`, `excluded`, `languages`, `authors`, `licences`, `sources`, `title_contains`, `require_lemmas=no`, `query`, `label` |
| `folio screen` | `screen_text` | `text*`, `layer=text`, `kind`, `allow`, `variants=2`, `limit=50` |
| `folio search` | `search_text` | `text*`, `query*`, `within`, `limit`, `offset=0`, `order=text` |
| `folio search-export` | `export_search_results` | `text*`, `query*`, `format=tsv`, `limit=200`, `context=8`, `clitic_aware=no` |
| `folio semitic-cognates` | `semitic_cognates` | `text_a*`, `lang_a=ar`, `text_b*`, `lang_b=hbo`, `lexicon=no`, `format=text` |
| `folio shelfmarks` | `reconcile_shelfmarks` | `references*`, `conflicts_only=no`, `format=text` |
| `folio sketch` | `word_sketch` | `text*`, `word*`, `limit=15`, `pos=`, `structure=`, `graph_node=`, `grammar=`, `gdex=yes`, `over_time=no`, `bins=3`, `network=no` |
| `folio sketch-diff` | `word_sketch_diff` | `text*`, `word*`, `other*`, `against`, `limit=15` |
| `folio standoff-align` | `manage_standoff_alignments` | `action=list`, `alignment`, `pair`, `source`, `target`, `all`, `revision`, `sure_threshold=0.65` |
| `folio states` | `read_text_state` | `text*`, `state`, `ref`, `limit=50` |
| `folio stemma` | `witness_stemma` | `text`, `graphml`, `method=splits`, `ignore_orthographic=yes`, `bootstrap=0`, `export=summary` |
| `folio stemma-diagnostics` | `stemma_diagnostics` | `text*`, `root=midpoint`, `bootstrap=0`, `format=text` |
| `folio study` | `word_study` | `text*`, `word*`, `samples=10`, `offset=0`, `section`, `form`, `morph`, `anchor` |
| `folio study-benchmark` | `run_study_benchmark` | `suite=builtin`, `manifest`, `manifest_path`, `seed=42`, `timings=yes`, `format=text` |
| `folio study-diff` | `study_diff` | `baseline*`, `candidate*`, `baseline_label`, `candidate_label`, `tolerance=0.0001`, `changed_only=no`, `format=text` |
| `folio study-job` | `manage_study_jobs` | `action=list`, `job_id`, `recipe`, `table`, `format=run`, `memory_budget_mb=128`, `batch_size=0`, `max_steps=0`, `force_restart=no` |
| `folio study-scale` | `study_scale` | `scales=10000,100000`, `text`, `query=pos=VERB & feat.Tense=Past`, `samples=9`, `seed=42`, `check_cancel=yes`, `format=text` |
| `folio stylometry` | `corpus_stylometry` | `text*`, `target`, `mfw=100`, `metric=cosine`, `by_part=no`, `format=text` |
| `folio syntax` | `read_syntax` | `text*`, `ref*`, `limit=5` |
| `folio tafsir` | `tafsir` | `ref*`, `tradition`, `century`, `tier=all`, `analyze=yes`, `format=text` |
| `folio tajwid` | `quran_tajwid` | `ref=`, `text`, `arabic=`, `format=text` |
| `folio tei-extract` | `extract_tei_elements` | `text*`, `selector=cit`, `children=quote,bibl,ref`, `where_attr`, `where_pattern`, `limit=100`, `format=table` |
| `folio tei-network` | `tei_cooccurrence_network` | `text*`, `tag=persName`, `group_by=auto`, `unit=passage`, `min_weight=1`, `format=table` |
| `folio terms` | `terminology_concordance` | `query`, `domain`, `language`, `text`, `ref`, `with`, `profile_with`, `glossary`, `progression`, `bins=8`, `matrix`, `per_thousand=no`, `similar=no`, `format=text` |
| `folio textometry` | `corpus_textometry` | `text*`, `query`, `part`, `exclude_terms`, `structure`, `graph_node`, `metric=logdice`, `window=5`, `min_freq=2`, `opportunity=token-context`, `ca=no`, `ca_max_rows=0`, `ca_max_columns=100`, `limit=25` |
| `folio texts` | `list_texts` | — |
| `folio themes` | `thematic_dossiers` | `topic` |
| `folio thesaurus` | `word_thesaurus` | `text*`, `word*`, `window=3`, `limit=20` |
| `folio topic-model` | `corpus_topic_model` | `text*`, `algorithm=lda`, `topics=5`, `unit=auto`, `feature=auto`, `chunk_tokens=120`, `min_df=2`, `max_df_ratio=0.85`, `min_length=3`, `stopwords=yes`, `extra_stopwords`, `vocabulary_profile`, `pos`, `iterations=80`, `seed=42`, `top_words=10`, `top_docs=5`, `date_bin=100`, `format=text` |
| `folio topics` | `list_topics` | `text`, `ref`, `query` |
| `folio translate` | `machine_translate` | `text*`, `ref*`, `to=en`, `model`, `limit=5`, `save` |
| `folio translate-text` | `translate_whole_texts` | `text*`, `to=en`, `model`, `ref`, `redo=nothing`, `notes`, `glossary`, `wishes`, `minutes=10`, `parallel`, `only_count` |
| `folio traverse` | `traverse_graph` | `text*`, `node*`, `relation*`, `direction=out`, `type`, `limit=50`, `fmt`, `features` |
| `folio trends` | `word_trends` | `text*`, `words*`, `segments=10`, `by_part=no` |
| `folio usage` | `edition_usage` | `text*`, `provider` |
| `folio values` | `feature_values` | `text*`, `feature*`, `type`, `limit=30` |
| `folio variant-passages` | `research_variant_passages` | `text*`, `required`, `optional`, `layer=surface`, `min_coverage=60`, `window=25`, `order=unordered`, `clitic_aware=yes`, `cross_passage=no`, `limit=20` |
| `folio variants` | `find_variant_readings` | `text*`, `within`, `witness`, `kind`, `strong`, `morph`, `offset=0`, `limit=50` |
| `folio vocab-growth` | `corpus_vocab_growth` | `text*`, `structure`, `graph_node`, `steps=20`, `format=text` |
| `folio witness` | `add_witness` | `text*`, `sign*`, `transcript`, `name`, `spelling=yes`, `remove=no` |
| `folio woerterbuch` | `german_dictionary` | `word*`, `dictionary=DWB` |
| `folio word` | `analyse_word` | `text*`, `ref*`, `word`, `readings` |
| `folio words` | `word_statistics` | `text*`, `query`, `within`, `against`, `limit=25` |
| `folio works` | `find_works` | `query`, `collection`, `language`, `limit=30` |
