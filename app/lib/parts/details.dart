import 'dart:convert';
import 'dart:math' as math;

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
        noteSourceOf;
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/arabic_letters.dart' show isArabic;
import '../data/mark.dart';
import '../data/notices.dart' show NoticeKind;
import '../data/shelf.dart';
import '../pages/lookup_page.dart';
import '../pages/meaning_page.dart';
import '../pages/names_page.dart';
import '../pages/reader_page.dart';
import '../pages/search_page.dart';
import '../theme.dart';
import '../words/words.dart';
import 'citations.dart';
import 'common.dart';
import 'crisp_nlp.dart';
import 'entries.dart';
import 'mark_note.dart';
import 'offers.dart';
import 'paradigm_view.dart';
import 'passage_text.dart';
import 'quick_translation.dart';
import 'save_file.dart';
import 'typed.dart' show directionOf;

part 'details/citations.dart';
part 'details/concordance.dart';
part 'details/citing_articles.dart';
part 'details/counterparts.dart';
part 'details/cross_references.dart';
part 'details/passage_details.dart';
part 'details/sentence.dart';
part 'details/similar.dart';
part 'details/word_details.dart';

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
    this.controller,
    this.onWord,
    this.onCopyLink,
    this.onVisit,
    this.beside,
    this.onLinked,
  });

  final Detail detail;
  final void Function(String query) onSearch;
  final ScrollController? controller;

  /// Called to explain another word. Without it, this view changes itself.
  final void Function(int token)? onWord;

  /// Copies a shareable link for the currently selected passage or cited range.
  final VoidCallback? onCopyLink;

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

  void _word(int token) => widget.onWord != null
      ? widget.onWord!(token)
      : setState(() => _detail = Detail.word(_detail.pack, token));

  @override
  void didUpdateWidget(DetailView old) {
    super.didUpdateWidget(old);
    if (!identical(old.detail, widget.detail)) _detail = widget.detail;
  }

  @override
  Widget build(BuildContext context) => ListView(
    key: ValueKey((_detail.passage, _detail.endPassage, _detail.token)),
    controller: widget.controller,
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
    children: [
      if (_detail.token == null)
        _PassageDetails(_detail, onWord: _word, onCopyLink: widget.onCopyLink)
      else
        _WordDetails(
          _detail,
          key: ObjectKey(_detail.pack),
          beside: widget.beside,
          onLinked: widget.onLinked,
          onSearch: widget.onSearch,
          onWord: _word,
          onVisit: (token) {
            widget.onVisit?.call(_detail.pack.passageOf(token));
            _word(token);
          },
          onChanged: (pack) => setState(() => _detail = Detail.word(pack, _detail.token!)),
        ),
    ],
  );
}

/// A query for every form of a word, or null if it cannot be written.
String? _formsQuery(Map<String, String> token) {
  final strong = token['strong'], lemma = token['lemma'];
  if (strong != null && RegExp(r'^[GH]\d+[a-z]?$').hasMatch(strong)) return 'strong:$strong';
  if (lemma != null && !RegExp(r'[\s"|&*?]').hasMatch(lemma)) return 'lemma=$lemma';
  return null;
}
