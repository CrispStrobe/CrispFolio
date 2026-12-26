import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import '../pages/collections_page.dart' show collectionsHere;
import '../words/words.dart';
import 'shelf.dart';

typedef CorpusWork = CorpusWorkGroup<CorpusText>;

// Keep the same future across rebuilds. Only a failed load is evicted.
// Each edition of the app has its own catalogue, including during tests.
final _catalogues = <bool, Future<Corpus<CorpusText>>>{};

Future<Corpus<CorpusText>> corpusFor(Shelf shelf) {
  final restricted = storeBuild || shelf.forStore;
  return _catalogues.putIfAbsent(restricted, () => _loadCorpus(restricted));
}

Future<Corpus<CorpusText>> _loadCorpus(bool restricted) async {
  try {
    final texts = await corpusTexts(collectionsHere);
    final corpus = corpusOf([
      for (final t in texts)
        if (!restricted || t.licence.storeSafe) t,
    ]);
    // From now on it is there at once: a page does not begin with a circle.
    _catalogues[restricted] = SynchronousFuture(corpus);
    return corpus;
  } catch (_) {
    unawaited(_catalogues.remove(restricted));
    rethrow;
  }
}

/// The work that [info] is a text of, with all its texts, or null.
Future<CorpusWork?> workWith(Shelf shelf, PackInfo info) async =>
    (await corpusFor(shelf)).workOf(factsOf(info));

/// What is known of the text with [id], which is not installed: its work and,
/// if it can be downloaded, the text. An id with the numbers of a work tells
/// that much even where nobody offers the edition.
Future<(CorpusWork, CorpusText?)?> knownText(Shelf shelf, String id) async {
  final work = (await corpusFor(shelf))
      .workOf((id: id, author: null, title: '', language: '', references: 'plain', book: null));
  return work == null ? null : (work, work.variants.where((t) => t.id == id).firstOrNull);
}

extension ShownWork on CorpusWork {
  String get shownTitle => switch (book) {
    final book? => bookName(book, language: appLanguage),
    null => title == bibleAuthor || title == quranAuthor ? shownAuthor(title) : trTitle(title),
  };

  /// Its languages in the order of use: those that the reader reads first, and
  /// [last], which is that of the text on the page, at the end.
  List<CorpusLanguageGroup<CorpusText>> languagesFor(Shelf shelf, {String? last}) {
    // Who has chosen a language for the app wants that one before all.
    final reads = [
      if (shelf.language != null) shelf.activeLanguage,
      ...shelf.readers,
      shelf.activeLanguage,
    ];
    int rank(String language) {
      if (language == last) return 100;
      final at = reads.indexOf(language);
      return at < 0 ? 50 : at;
    }

    final ranked = [for (final (i, l) in languages.indexed) (rank(l.language), i, l)]
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return [for (final r in ranked) r.$3];
  }
}

/// `Bible` and `Qur'an` have names of their own in each language; the names of
/// authors stay. Texts of unknown authors have an empty one.
String shownAuthor(String author) => switch (author) {
  '' => tr('Without an author'),
  bibleAuthor => tr('Bible'),
  quranAuthor => tr("Qur'an"),
  _ => author,
};

extension ShownText on CorpusText {
  /// Where it comes from.
  String get shownSource => switch (collection) {
    final c? => trMessage(c.title),
    null => tr('Catalogue'),
  };

  /// What tells it from other texts of the same work and language.
  String get shownVariant => info.shownEdition ?? info.shownTitle;
}
