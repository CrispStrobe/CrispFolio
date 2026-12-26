/// Compares the Greek and Latin texts of authors by their words, to find works that stand
/// apart in the corpus though they have the same text, and texts that stand together though
/// they share nothing. What it finds goes into `folio_core/lib/src/work_titles.dart`, once
/// somebody has looked at it.
///
///     folio get …        # the texts of these authors, first
///     dart run packages/folio_tools/tool/compare_works.dart Augustine Jerome
///
/// Prints for each pair how many percent of the word sequences of the first and of the second
/// text the other has, too. Two editions of one work share 40 to 97, other works 0 to 5.
/// Translations of the same work share next to nothing.
library;

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_tools/folio_tools.dart';

typedef _Text = ({WorkGroup<CorpusText> work, CorpusText text, int size});

Future<void> main(List<String> names) async {
  final library = FolderLibrary.standard();
  final here = {for (final p in library.packs) p.id};
  final corpus = corpusOf(await corpusTexts(collections));
  for (final author in corpus.authors.where((a) => names.contains(a.author))) {
    final texts = <_Text>[], having = <int, List<int>>{};
    for (final work in author.works) {
      for (final text in work.variants) {
        if (text.isScan || !here.contains(text.id)) continue;
        // It is under its own work, too, and known to hold this one.
        if (work.holdsMore(text.id)) continue;
        if (!const {'la', 'grc'}.contains(text.language)) continue;
        final some = _sequences(await openOnce(library, text.id));
        if (some.length < 8) continue;
        for (final s in some) {
          (having[s] ??= []).add(texts.length);
        }
        texts.add((work: work, text: text, size: some.length));
      }
    }
    final shared = <(int, int), int>{};
    for (final list in having.values) {
      for (var i = 0; i < list.length; i++) {
        for (final j in list.skip(i + 1)) {
          shared.update((list[i], j), (n) => n + 1, ifAbsent: () => 1);
        }
      }
    }
    for (var i = 0; i < texts.length; i++) {
      for (var j = i + 1; j < texts.length; j++) {
        final a = texts[i], b = texts[j], n = shared[(i, j)] ?? 0;
        if (a.text.language != b.text.language || a.text.id == b.text.id) continue;
        final ofA = 100 * n ~/ a.size, ofB = 100 * n ~/ b.size;
        final verdict = identical(a.work, b.work)
            ? ofA < 15 && ofB < 15 && !a.work.areApart(a.text.id, b.text.id)
                  ? 'together, but share nothing'
                  : null
            : ofA >= 35 && ofB >= 35
            ? 'apart, but the same'
            : ofA >= 50 || ofB >= 50
            ? 'one in the other'
            : null;
        if (verdict == null) continue;
        print('$verdict\t$ofA\t$ofB\t${author.author}\t${_name(a)}\t${_name(b)}');
      }
    }
  }
}

String _name(_Text t) => '${t.work.title} [${t.text.id}]';

/// One in four of the sequences of four words, without the differences of spelling.
Set<int> _sequences(Pack pack) {
  final language = pack.info.language, words = <int>[];
  for (var i = 0; i < pack.passageCount; i++) {
    for (final w in wordsOf(pack.text(pack.start(i), pack.end(i)), language)) {
      final word = plainName(fold(w, language)).replaceAll('ae', 'e').replaceAll('oe', 'e');
      if (word.isNotEmpty) words.add(word.hashCode);
    }
  }
  return {
    for (var i = 0; i + 4 <= words.length; i++)
      if (Object.hash(words[i], words[i + 1], words[i + 2], words[i + 3]) case final s
          when s % 4 == 0)
        s,
  };
}
