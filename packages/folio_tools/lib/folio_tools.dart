/// Commands for readers and assistants. No `dart:io`, so the app can use them
/// on every platform, the web included.
library;

export 'package:folio_translate/folio_translate.dart' show WordMatching;

export 'src/aids.dart';
export 'src/align_benchmark.dart';
export 'src/alignment_calibration.dart';
export 'src/ugarit_benchmark.dart';
export 'src/analysis.dart';
export 'src/arabic_principal.dart';
export 'src/arabic_typing/latin_arabic.dart';
export 'src/font_rules/rule_marker.dart';
export 'src/cancel.dart';
export 'src/commands.dart';
export 'src/contribution.dart';
export 'src/compact_lexical_assets.dart';
export 'src/compact_lexical_examples.dart';
export 'src/corpus.dart';
export 'src/corpus_doc.dart';
export 'src/corrections.dart';
export 'src/crisp_nlp.dart';
export 'src/download.dart';
export 'src/edition_switch.dart';
export 'src/evaluate_translation.dart';
export 'src/export.dart';
export 'src/guide.dart';
export 'src/historical_ocr.dart';
export 'src/iiif_fetch.dart';
export 'src/import_text.dart';
export 'src/lemmas.dart';
export 'src/lexical_structure.dart';
export 'src/meanings.dart';
export 'src/library.dart';
export 'src/link_models.dart';
export 'src/machine.dart';
export 'src/marks.dart';
export 'src/mcp.dart';
export 'src/alignment_semantics.dart';
export 'src/meaning.dart';
export 'src/models.dart';
export 'src/ocr_service.dart';
export 'src/parallels.dart';
export 'src/services.dart';
export 'src/text_translation.dart';
export 'src/translation.dart';
export 'src/version.dart';
export 'src/witness_ocr.dart';
export 'src/whole_texts.dart' show Listener, machinesFor, placesOf;
export 'src/parallel_navigation.dart';
export 'src/parallel_history.dart';
export 'src/parallel_refinement.dart';

export 'src/library_concordance.dart';

export 'src/parallel_scroll.dart';
export 'src/script_runner.dart';
export 'src/sidecar_manager.dart';
export 'src/standoff_alignment_remote.dart';
export 'src/standoff_alignment_store.dart';
export 'src/statistics_receipt.dart';
export 'src/commentary_map_store.dart';
export 'src/edition_concordance_store.dart';
export 'src/study_job_store.dart';
