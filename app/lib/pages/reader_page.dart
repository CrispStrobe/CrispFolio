import 'dart:async';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show ValueListenable, compute, listEquals;
import 'package:flutter/rendering.dart'
    show
        ClearSelectionEvent,
        RenderAbstractViewport,
        RenderParagraph,
        ScrollDirection,
        Selectable,
        SelectionEvent,
        SelectionRegistrar,
        SelectionResult,
        SelectionStatus;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart'
    show
        CatalogueEntry,
        localQuranSource,
        quranEditions,
        quranMorphologyEdition,
        CorpusText,
        CitedCounterpartRange,
        citedCounterpartEditions,
        citedCounterpartRanges,
        counterpartCues,
        counterpartEdition,
        counterpartPassages,
        stateId,
        stateOfId;
import 'package:folio_import/latin_reading.dart' deferred as latin_reading_lib;
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart';
import '../data/daf.dart' show Daf;
import '../data/parsha.dart';
import '../data/mark.dart';
import '../data/notices.dart';
import '../data/read_aloud.dart' show supportsReading;
import '../data/reading_view.dart';
import '../data/reading_workspace.dart';
import '../data/word_alignment.dart';
import '../data/routes.dart';
import '../data/sessions.dart';
import '../data/arabic_letters.dart';
import '../data/diacritics_fonts.dart';
import '../data/shelf.dart';
import '../data/bible_editions.dart';
import '../parts/bible_downloads.dart';
import '../parts/citations.dart';
import '../parts/common.dart';
import '../parts/word_score.dart';
import '../parts/details.dart';
import '../parts/folio_scan.dart';
import '../parts/goto.dart';
import '../parts/interlinear_text.dart';
import '../parts/language_menu.dart';
import '../parts/mark_note.dart';
import '../parts/model_offer.dart';
import '../parts/offers.dart';
import '../parts/passage_text.dart';
import '../parts/deferred_page.dart';
import '../parts/quick_translation.dart';
import '../parts/token_reveal.dart';
import '../parts/quran_audio.dart';
import '../parts/read_aloud.dart';
import '../parts/reader_bar.dart';
import '../parts/status_bar.dart';
import '../parts/work_texts.dart';
import '../theme.dart';
import '../words/words.dart';
import 'authors_page.dart';
import 'bilingual_concordance_page.dart'
    if (dart.library.js_interop) 'bilingual_concordance_web.dart';
import 'citations_page.dart' if (dart.library.js_interop) 'citations_web.dart';
import 'collation_page.dart' if (dart.library.js_interop) 'collation_web.dart' as collation_page;
import 'collation_support.dart' show canCollate;
import 'collections_page.dart';
import 'contribute_page.dart' if (dart.library.js_interop) 'contribute_web.dart';
import 'corpus_graph_page.dart' deferred as corpus_graph_page;
import 'council_dialog.dart';
import 'daf_page.dart';
import 'export_page.dart' if (dart.library.js_interop) 'export_web.dart';
import 'eiw_witness_page.dart' if (dart.library.js_interop) 'eiw_witness_web.dart';
import 'reception_workbench_page.dart' deferred as reception_workbench_page;
import 'family_page.dart' deferred as family_page;
import 'medieval_sources_page.dart' show MedievalReading, medievalReadings;
import 'patristic_links_vm.dart'
    if (dart.library.js_interop) 'patristic_links_web.dart'
    as patristic_links;
import 'proofread_page.dart' deferred as proofread_page;
import 'reader/controller.dart';
import 'reading_plan_dialog.dart';
import 'import_page.dart' if (dart.library.js_interop) 'import_web.dart' show ImportPage;
import 'learn_page.dart' if (dart.library.js_interop) 'learn_web.dart';
import 'library_page.dart' show ScriptureSources;
import 'screen_page.dart' if (dart.library.js_interop) 'screen_web.dart';
import 'search_page.dart';
import 'sessions_page.dart';
import 'settings_page.dart' if (dart.library.js_interop) 'settings_web.dart';
import 'statistics_page.dart' deferred as statistics_page;
import 'terminology_page.dart' deferred as terminology_page;
import 'thematic_dossier_page.dart' if (dart.library.js_interop) 'thematic_dossier_web.dart';
import 'translate_page.dart' if (dart.library.js_interop) 'translate_web.dart';

part 'reader/body.dart';
part 'reader/echoes.dart';
part 'reader/counterpart.dart';
part 'reader/parallel_panes.dart';
part 'reader/menu.dart';
part 'reader/missing.dart';
part 'reader/next_book.dart';
part 'reader/row.dart';
part 'reader/shared_citations.dart';
part 'reader/states.dart';
part 'reader/tafsir.dart';
part 'reader/quran_study.dart';
part 'reader/view_bar.dart';
part 'reader/workspaces.dart';

/// Opens a text at [ref] (or cited range `[ref]..[endRef]`), or where the
/// reader left it. [compared] opens parallel editions alongside it; [query]
/// marks its matches in the text.
Future<void> openReader(
  BuildContext context,
  String id, {
  List<String> compared = const [],
  String? ref,
  String? endRef,
  String? parallelRef,
  String? paneSessionId,
  ({MeaningSearchModel? model})? parallelMatch,
  Query? query,
  PassageTokenAnchor? word,
  ReadingWorkspace? workspace,
}) async {
  assert(workspace == null || workspace.source == id);
  final shelf = context.getInheritedWidgetOfExactType<ShelfScope>()!.notifier!;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: RouteSettings(
        name: readerRouteName(
          id,
          compared: compared,
          ref: ref,
          endRef: endRef,
          parallelRef: parallelRef,
        ),
      ),
      builder: (_) => ReaderPage(
        id: id,
        compared: compared,
        ref: ref,
        endRef: endRef,
        parallelRef: parallelRef,
        paneSessionId: paneSessionId,
        parallelMatch: parallelMatch,
        query: query,
        word: word,
        workspace: workspace,
      ),
    ),
  );
  // The library shows the place that was reached.
  await shelf.saveSettings();
}

class ReaderPage extends StatefulWidget {
  const ReaderPage({
    super.key,
    required this.id,
    this.compared = const [],
    this.ref,
    this.endRef,
    this.parallelRef,
    this.paneSessionId,
    this.parallelMatch,
    this.query,
    this.word,
    this.workspace,
  });

  final String id;
  final List<String> compared;
  final String? ref;
  final String? endRef;
  final String? parallelRef, paneSessionId;
  final ({MeaningSearchModel? model})? parallelMatch;
  final Query? query;
  final PassageTokenAnchor? word;
  final ReadingWorkspace? workspace;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late Future<Pack> _pack;

  @override
  void didUpdateWidget(ReaderPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id != oldWidget.id) _pack = ShelfScope.of(context).open(widget.id);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shelf holds another pack once something was added to the text.
    _pack = ShelfScope.of(context).open(widget.id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Pack>(
    key: ValueKey(widget.id),
    future: _pack,
    builder: (context, s) =>
        s.hasData && widget.parallelRef != null && widget.ref != null && widget.compared.length == 1
        ? _ReopenPanes(
            source: s.data!,
            targetId: widget.compared.single,
            sourceRef: widget.ref!,
            targetRef: widget.parallelRef!,
            sessionId: widget.paneSessionId,
            matching: widget.parallelMatch,
          )
        : s.hasData
        ? _Reader(
            pack: s.data!,
            compared: widget.compared,
            ref: widget.ref,
            endRef: widget.endRef,
            query: widget.query,
            word: widget.word,
            workspace: widget.workspace,
          )
        : !ShelfScope.of(context).has(widget.id)
        ? _MissingText(widget.id, ref: widget.ref, compared: widget.compared)
        : Scaffold(
            appBar: AppBar(),
            body: s.hasError
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Message(explain(s.error!), icon: Icons.error_outline),
                  )
                : const Center(child: CircularProgressIndicator()),
          ),
  );
}

/// The entry of the menu that opens the page for translating.
const _machine = '\x00machine';

/// The entry that offers what can be downloaded.
const _more = '\x00more';

/// Choice in the menu of texts to compare with: the manuscripts and stages of this one.
const _states = '\x00states';
