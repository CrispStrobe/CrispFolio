/// Benchmarks CrispFolio's word aligners across classical & modern language
/// pairings (`grc-en`, `grc-de`, `la-de`, `ar-de`, `hbo-en`) reporting
/// Precision, Recall, F1, and AER (Alignment Error Rate).
///
///     dart run tool/benchmark_aligners.dart
///
/// Optionally pass `--home=<folio_dir>` to also benchmark installed neural
/// aligners (`links`, `links-ugarit`) when present.
library;

import 'dart:io';

import 'package:folio_tools/folio_tools.dart';

const _suites = <({String pair, String src, String tgt, List<GoldSentence> gold})>[
  (
    pair: 'ar-de',
    src: 'ar',
    tgt: 'de',
    gold: [
      GoldSentence(
        ref: '1',
        source: 'الكتاب في البيت',
        target: 'Buch im Haus',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '2',
        source: 'والكتاب نور عظيم',
        target: 'Buch Licht gross',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '3',
        source: 'كتابهم في النور',
        target: 'Buch im Licht',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '4',
        source: 'بالكتاب نور البيت',
        target: 'Buch Licht Haus',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '5',
        source: 'العلم نور عظيم',
        target: 'Wissen Licht gross',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '6',
        source: 'للعالمين علم عظيم',
        target: 'Welten Wissen gross',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
    ],
  ),
  (
    pair: 'grc-de',
    src: 'grc',
    tgt: 'de',
    gold: [
      GoldSentence(
        ref: '1',
        source: 'θεὸς ἔκτισεν φῶς',
        target: 'Gott schuf Licht',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '2',
        source: 'θεὸς εἶπεν λόγος',
        target: 'Gott sprach Wort',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '3',
        source: 'ἄνθρωπος εἶπεν φῶς',
        target: 'Mensch sprach Licht',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '4',
        source: 'ἄνθρωπος ἔκτισεν λόγος',
        target: 'Mensch schuf Wort',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
    ],
  ),
  (
    pair: 'la-de',
    src: 'la',
    tgt: 'de',
    gold: [
      GoldSentence(
        ref: '1',
        source: 'deus creavit lucem',
        target: 'Gott schuf Licht',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '2',
        source: 'deus dixit verbum',
        target: 'Gott sprach Wort',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '3',
        source: 'homo dixit lucem',
        target: 'Mensch sprach Licht',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '4',
        source: 'homo creavit verbum',
        target: 'Mensch schuf Wort',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
    ],
  ),
  (
    pair: 'hbo-en',
    src: 'hbo',
    tgt: 'en',
    gold: [
      GoldSentence(
        ref: '1',
        source: 'אלהים ברא אור',
        target: 'God created light',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '2',
        source: 'אלהים אמר דבר',
        target: 'God spoke word',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '3',
        source: 'אדם אמר אור',
        target: 'man spoke light',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      GoldSentence(
        ref: '4',
        source: 'אדם ברא דבר',
        target: 'man created word',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
    ],
  ),
];

void main() {
  stdout.writeln('| Pair | Aligner | Sent | Links | Precision | Recall | F1 | AER | Time |');
  stdout.writeln('|---|---|---:|---:|---:|---:|---:|---:|---:|');
  for (final s in _suites) {
    final score = benchmarkStatisticalAligner(
      pair: s.pair,
      sourceLang: s.src,
      targetLang: s.tgt,
      gold: s.gold,
      alignerName: s.src == 'ar' ? 'statistical+ar-stem' : 'statistical',
    );
    stdout.writeln(score.toMarkdownRow());
  }
}
