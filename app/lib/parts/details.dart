import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show SynchronousFuture, kIsWeb, listEquals;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart'
    show
        Collection,
        catalogue,
        collectionsOf,
        manuscriptBooks,
        manuscriptDocId,
        manuscriptsAddress,
        noteOf,
        noteSourceOf,
        stateMark,
        quranMorphologyEdition,
        wrootEvidenceId,
        veteraCommentariesAt,
        veteraPrimaryLinks,
        ethicsLemmaLinks,
        neoplatonicLinks,
        VeteraCommentaryLink,
        EthicsLemmaLink,
        NeoplatonicLink,
        NeoplatonicRelation,
        collections,
        worksOf;
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/arabic_study.dart' show arabicStudyTerm, arabicStudyAssets, ArabicReading;
import '../data/arabic_letters.dart' show isArabic;
import '../data/bible_editions.dart';
import '../data/daf.dart' show Daf, knownDafWord;
import '../data/mark.dart';
import '../data/notices.dart' show NoticeKind;
import '../data/shelf.dart';
import '../pages/bilingual_concordance_page.dart'
    if (dart.library.js_interop) '../pages/bilingual_concordance_web.dart';
import '../pages/import_page.dart' if (dart.library.js_interop) '../pages/import_web.dart';
import '../pages/learn_page.dart' if (dart.library.js_interop) '../pages/learn_web.dart';
import '../pages/library_page.dart' show ScriptureSources;
import '../pages/lookup_page.dart' if (dart.library.js_interop) '../pages/lookup_web.dart';
import '../pages/meaning_page.dart' if (dart.library.js_interop) '../pages/meaning_web.dart';
import '../pages/names_page.dart' if (dart.library.js_interop) '../pages/names_web.dart';
import '../pages/order_page.dart' if (dart.library.js_interop) '../pages/order_web.dart';
import '../pages/reader_page.dart';
import '../pages/search_page.dart';
import '../pages/terminology_page.dart' deferred as terminology_page;
import '../pages/thematic_dossier_page.dart'
    if (dart.library.js_interop) '../pages/thematic_dossier_web.dart';
import '../theme.dart';
import '../pages/daf_page.dart' show dafWord;
import '../words/words.dart';
import 'arabic_dictionary.dart';
import 'arabic_root_summary.dart';
import 'bible_downloads.dart';
import 'edit_reading.dart';
import 'citations.dart';
import 'common.dart';
import 'deferred_page.dart';
import 'crisp_nlp.dart';
import 'entries.dart';
import 'latin_dictionary.dart';
import 'mark_note.dart';
import 'model_offer.dart' show showModelAbout;
import 'offers.dart';
import 'paradigm_view.dart';
import 'passage_text.dart';
import 'reading_grammar.dart';
import 'quick_translation.dart';
import 'save_file.dart';
import 'study_sections.dart';
import 'vowel_comparison.dart';
import 'typed.dart' show directionOf;

part 'details/chapter.dart';
part 'details/citations.dart';
part 'details/concordance.dart';
part 'details/citing_articles.dart';
part 'details/counterparts.dart';
part 'details/cross_references.dart';
part 'details/passage_details.dart';
part 'details/sentence.dart';
part 'details/similar.dart';
part 'details/study_export.dart';
part 'details/word_details.dart';
part 'details/word_tools.dart';
part 'details/wroot_sources.dart';

/// What the reader selected: a word, a single passage, or a cited range.
class Detail {
  Detail.word(this.pack, int this.token)
    : passage = pack.passageOf(token),
      endPassage = null,
      commentaryIds = null;
  Detail.passage(this.pack, this.passage, {this.commentaryIds}) : token = null, endPassage = null;
  Detail.range(this.pack, this.passage, int end, {this.commentaryIds})
    : token = null,
      endPassage = end > passage ? end : null;

  final Pack pack;
  final int passage;
  final int? endPassage;
  final int? token;

  /// Specific commentary pack IDs requested by a shareable link, if any.
  final List<String>? commentaryIds;

  bool get isRange => token == null && endPassage != null && endPassage! > passage;
  int get lastPassage => endPassage ?? passage;

  /// The written word with its text, if a word was selected.
  late final (Pack, int, int)? word = () {
    if (token == null) return null;
    final (from, to) = pack.writtenWord(token!);
    return (pack, from, to);
  }();
}

class DetailView extends StatefulWidget {
  const DetailView({
    super.key,
    required this.detail,
    required this.onSearch,
    this.following = false,
    this.rememberTask = false,
    this.onFollow,
    this.onClose,
    this.controller,
    this.onWord,
    this.onPassage,
    this.onCopyLink,
    this.onVisit,
    this.beside,
    this.onLinked,
  });

  final Detail detail;
  final bool following, rememberTask;
  final VoidCallback? onFollow, onClose;
  final void Function(String query) onSearch;
  final ScrollController? controller;

  /// Called to explain another word. Without it, this view changes itself.
  final void Function(int token)? onWord;
  final ValueChanged<Detail>? onPassage;

  /// Copies a shareable link for the currently selected passage or cited range.
  final ValueChanged<Detail>? onCopyLink;

  /// Called to show a passage in the text, too.
  final void Function(int passage)? onVisit;

  /// The text that is shown beside the given one, or null.
  final Pack? Function(Pack pack)? beside;

  /// Called after the links with the text beside were corrected.
  final VoidCallback? onLinked;

  @override
  State<DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends State<DetailView> {
  late Detail _detail = widget.detail;
  late _StudyTask _task = widget.rememberTask && _detail.commentaryIds == null
      ? _StudyTask.values.asNameMap()[ShelfScope.read(context).studyTasks[_detail.pack.info.id]] ??
            _StudyTask.all
      : _StudyTask.all;

  void _selectTask(_StudyTask task) {
    setState(() => _task = task);
    if (widget.rememberTask) {
      ShelfScope.read(context).rememberStudyTask(_detail.pack.info.id, task.name);
    }
  }

  Detail? _origin;
  Detail? _lastPassageDetail;
  Detail? _lastWordDetail;
  int? _resumeWordPassage;
  ScrollController? _ownController;

  ScrollController get _scrollController =>
      widget.controller ?? (_ownController ??= ScrollController());

  static Object _detailKey(Detail d) =>
      (d.pack, d.passage, d.endPassage, d.token, d.commentaryIds?.join(','));

  void _resetScroll() {
    final controller = widget.controller ?? _ownController;
    if (controller != null && controller.hasClients && controller.offset > 0) {
      controller.jumpTo(0);
    }
  }

  void _word(int token) {
    if (_detail.token == null) _origin = _detail;
    if (widget.onWord != null) {
      widget.onWord!(token);
    } else {
      setState(() => _detail = Detail.word(_detail.pack, token));
      _resetScroll();
    }
  }

  void _back() {
    _resumeWordPassage = _origin?.isRange == true ? _detail.passage : null;
    final passage = _origin ?? Detail.passage(_detail.pack, _detail.passage);
    if (widget.onPassage != null) {
      widget.onPassage!(passage);
    } else {
      setState(() => _detail = passage);
      _resetScroll();
    }
  }

  @override
  void didUpdateWidget(DetailView old) {
    super.didUpdateWidget(old);
    if (old.controller == null && widget.controller != null) {
      _ownController?.dispose();
      _ownController = null;
    }
    if (!identical(old.detail, widget.detail)) {
      final packChanged = !identical(old.detail.pack, widget.detail.pack);
      final changed = _detailKey(_detail) != _detailKey(widget.detail);
      _detail = widget.detail;
      if (packChanged) {
        _task = widget.rememberTask && _detail.commentaryIds == null
            ? _StudyTask.values.asNameMap()[ShelfScope.read(context)
                      .studyTasks[_detail.pack.info.id]] ??
                  _StudyTask.all
            : _StudyTask.all;
      }
      if (_detail != _origin) _resumeWordPassage = null;
      if (_origin == null ||
          _detail.token == null ||
          _detail.pack != _origin?.pack ||
          _detail.passage < _origin!.passage ||
          _detail.passage > _origin!.lastPassage) {
        _origin = null;
      }
      if (changed) {
        final controller = widget.controller ?? _ownController;
        if (controller != null && controller.hasClients && controller.offset > 0) {
          // jumpTo dispatches notifications to the enclosing AppBar. Wait until
          // the new detail has been laid out so the bar can rebuild safely.
          final target = _detailKey(_detail);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && target == _detailKey(_detail)) _resetScroll();
          });
        }
      }
    }
  }

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.read(context);
    final showingPassage = _detail.token == null;
    final canGoBack =
        !showingPassage &&
        (_origin != null || _detail.pack.info.references == 'bible' || isQuran(_detail.pack));
    // Keep the other mode warm only while it belongs to this selection.
    // Switching editions must release the old pack and its dictionary jobs.
    final previous = showingPassage ? _lastWordDetail : _lastPassageDetail;
    if (previous != null &&
        (!identical(previous.pack, _detail.pack) ||
            previous.lastPassage < _detail.passage ||
            previous.passage > _detail.lastPassage)) {
      _lastPassageDetail = null;
      _lastWordDetail = null;
    }
    if (showingPassage) {
      _lastPassageDetail = _detail;
    } else {
      _lastWordDetail = _detail;
    }
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        if (widget.onClose != null || canGoBack)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (canGoBack)
                Flexible(
                  child: TextButton.icon(
                    onPressed: _back,
                    icon: const Icon(Icons.arrow_back),
                    label: Text(
                      _origin == null ? tr('Study current passage') : tr('Back to passage'),
                    ),
                  ),
                )
              else if (widget.onFollow != null)
                Flexible(
                  child: TextButton.icon(
                    onPressed: widget.onFollow,
                    icon: Icon(widget.following ? Icons.push_pin_outlined : Icons.sync),
                    label: Text(widget.following ? tr('Pin passage') : tr('Follow reading')),
                  ),
                ),
              if (widget.onClose != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: tr('Close'),
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close),
                ),
              ],
            ],
          ),
        if (_lastPassageDetail case final passageDetail?)
          Offstage(
            offstage: !showingPassage,
            child: TickerMode(
              enabled: showingPassage,
              child: ListenableBuilder(
                listenable: shelf.library,
                builder: (_, _) => _PassageDetails(
                  passageDetail,
                  items: shelf.items,
                  resumeWordPassage: _resumeWordPassage,
                  onWord: _word,
                  onCopyLink: widget.onCopyLink == null
                      ? null
                      : () => widget.onCopyLink!(passageDetail),
                  task: _task,
                  onTask: _selectTask,
                ),
              ),
            ),
          ),
        if (_lastWordDetail case final wordDetail?)
          Offstage(
            offstage: showingPassage,
            child: TickerMode(
              enabled: !showingPassage,
              child: _WordDetails(
                wordDetail,
                beside: widget.beside,
                onLinked: widget.onLinked,
                onSearch: widget.onSearch,
                onWord: _word,
                onVisit: (token) {
                  widget.onVisit?.call(wordDetail.pack.passageOf(token));
                  _word(token);
                },
                onChanged: (pack) {
                  setState(() => _detail = Detail.word(pack, wordDetail.token!));
                  _resetScroll();
                },
              ),
            ),
          ),
      ],
    );
  }
}

final _strongPattern = RegExp(r'^[GH]\d+[a-z]?$');
final _lemmaMetaPattern = RegExp(r'[\s"|&*?]');

/// A query for every form of a word, or null if it cannot be written.
String? _formsQuery(Map<String, String> token) {
  final strong = token['strong'], lemma = token['lemma'];
  if (strong != null && _strongPattern.hasMatch(strong)) return 'strong:$strong';
  if (lemma != null && !_lemmaMetaPattern.hasMatch(lemma)) return 'lemma=$lemma';
  return null;
}
