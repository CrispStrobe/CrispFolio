import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// Builds a list of word forms for a [Lemmatizer] from [treebanks]: analysed
/// texts in the format CoNLL-U of Universal Dependencies. Each reference is a
/// word, its tokens are its forms, and the layer `n` says how often they came.
ImportResult importForms(PackInfo info, Iterable<String> treebanks) {
  final words = <String, Map<String, int>>{};
  for (final file in treebanks) {
    for (final w in readTreebank(file)) {
      if (w.lemma.contains(' ') || w.form.contains(' ')) continue;
      (words[w.lemma] ??= {}).update(w.form, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final pack = PackBuilder(info);
  for (final MapEntry(key: word, value: forms) in words.entries) {
    pack.passage(word);
    for (final MapEntry(key: form, value: n) in forms.entries) {
      pack.token(form, layers: {'n': '$n'});
    }
  }
  return ImportResult(pack);
}

/// The written words of a treebank with their dictionary forms.
///
/// Where a written word is several words, as in Arabic, the main one counts:
/// the noun, not its article, preposition or possessive.
Iterable<({String form, String lemma})> readTreebank(String file) sync* {
  const small = {'ADP', 'CCONJ', 'SCONJ', 'PART', 'PRON', 'DET', 'AUX'};
  const without = {'PUNCT', 'NUM', 'SYM', 'X'};
  String? whole;
  var last = 0, main = '', first = '';
  for (final line in file.split('\n')) {
    final c = line.split('\t');
    if (c.length < 5 || line.startsWith('#')) continue;
    final range = RegExp(r'^(\d+)-(\d+)$').firstMatch(c[0]);
    if (range != null) {
      whole = c[1];
      last = int.parse(range[2]!);
      main = first = '';
      continue;
    }
    final n = int.tryParse(c[0]);
    if (n == null) continue;
    // Some treebanks number words that are spelled alike, or mark doubts.
    final lemma = c[2].replaceAll(RegExp(r'\(.*?\)|[\d_]'), '');
    if (whole != null && n <= last) {
      if (small.contains(c[3])) {
        if (first.isEmpty) first = lemma;
      } else if (main.isEmpty && !without.contains(c[3])) {
        main = lemma;
      }
      if (n < last) continue;
      final word = main.isEmpty ? first : main;
      if (word.isNotEmpty) yield (form: whole, lemma: word);
      whole = null;
      continue;
    }
    if (!without.contains(c[3]) && lemma.isNotEmpty) yield (form: c[1], lemma: lemma);
  }
}
