import 'package:folio_core/folio_core.dart';

import 'lexical_annotations.dart';
import 'report.dart';

/// The stem fields of a dictionary line of Whitaker's WORDS.
const _stemWidth = 19;

/// Imports the dictionary of Whitaker's WORDS (`DICTLINE.GEN`).
///
/// The source only gives stems and the number of an inflection. The headword is
/// made from them, so that `am-` of the first conjugation is found as `amo`.
/// Each entry becomes a passage named by its headword and its word class.
ImportResult importWordsLexicon(String source, PackInfo info) {
  final pack = PackBuilder(info);
  final result = ImportResult(pack);
  void add(
    String headword,
    String pos,
    String number,
    String kind,
    String meaning, [
    String frequency = '',
  ]) {
    final start = pack.tokenCount;
    final ref = pack.passage('$headword#${pos.isEmpty ? 'x' : pos}$number');
    pack.annotations.add(
      Annotation('head', start, start, {
        'text': headword,
        'morph': [
          pos,
          number,
          if (!const {'X', 'POS'}.contains(kind)) kind,
        ].where((s) => s.isNotEmpty).join(' '),
        'gloss': meaning,
      }),
    );
    pack.token(
      headword,
      layers: {
        'lemma': headword,
        'pos': pos,
        'gloss': meaning,
        if (frequency.isNotEmpty) 'words-frequency': frequency,
      },
    );
    for (final m in RegExp(r'(\S+)(\s*)').allMatches(meaning)) {
      pack.token(m[1]!, after: m[2]!);
    }
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: headword,
      partOfSpeech: pos,
      senses: [LexicalSenseRecord(id: '$headword.s1', order: 1, definition: meaning)],
    );
  }

  final ordinals = <String>{};
  var any = false;
  for (final raw in source.split('\n')) {
    if (raw.trim().isEmpty) continue;
    final line = raw.padRight(110);
    final stems = [
      for (var i = 0; i < 4; i++) line.substring(i * _stemWidth, (i + 1) * _stemWidth).trim(),
    ];
    final codes = line.substring(4 * _stemWidth, 100).trim().split(RegExp(r'\s+'));
    final headword = headwordOf(stems, codes);
    if (headword.isEmpty) {
      result.warn('entry without a stem');
      continue;
    }
    final meaning = line.substring(110).trim();
    final pos = codes.first, inflected = const {'N', 'ADJ', 'V', 'PRON', 'NUM'}.contains(pos);
    final number = inflected ? codes.elementAtOrNull(1) ?? '' : '';
    // `N 1 F`: the variant of the inflection says nothing to a reader.
    final kind = codes.elementAtOrNull(inflected ? 3 : 1) ?? '';
    final frequency = line[106].trim();
    // In the pinned DICTLINE.GEN the two Greek loanwords have one another's
    // glosses. Correct only the two unmistakably transposed source records.
    final key = switch ((headword, meaning)) {
      ('Threnus', 'throne;') => 'thronus',
      ('thronus', final text) when text.startsWith('Lamentations (pl. of Jeremiah);') => 'threnus',
      _ => headword,
    };
    if (pos == 'NUM' && kind == 'X') {
      // WORDS records related forms under the cardinal, but a reader who
      // encounters tertia or semel looks up tertius or semel, not tres or unus.
      final value = int.tryParse(codes.last);
      if (value != null && value > 0) {
        final ordinal = stems[1];
        if (ordinal.isNotEmpty && ordinal != 'zzz' && ordinals.add('${ordinal}us')) {
          add('${ordinal}us', pos, number, 'ORD', _ordinal(value), frequency);
        }
        final adverb = switch (value) {
          1 || 2 || 3 => stems[3],
          4 => 'quater',
          _ => '${stems[3]}ies',
        };
        if (stems[3].isNotEmpty && stems[3] != 'zzz' || value == 4) {
          final times = switch (value) {
            1 => 'once',
            2 => 'twice',
            _ => '$value times',
          };
          add(adverb, 'ADV', '', '', times, frequency);
        }
        if (headword == 'sescenti') add('sexcenti', pos, number, 'CARD', meaning, frequency);
      }
    }
    if (pos == 'NUM' && kind == 'ORD' && !ordinals.add(key)) continue;
    if (key == 'uter' && pos == 'ADJ' && meaning.startsWith('|(w/que) ')) {
      add('uterque', pos, number, kind, meaning.substring('|(w/que) '.length), frequency);
    } else {
      add(key, pos, number, kind, meaning, frequency);
    }
    any = true;
    // Melior is not found under bonus by someone who does not know it.
    if (pos == 'ADJ' && kind == 'X' && stems.first != 'zzz') {
      for (final (stem, ending, degree) in [
        (stems[2], 'or', 'Comparative'),
        (stems[3], 'mus', 'Superlative'),
      ]) {
        if (stem.isEmpty || stem == 'zzz') continue;
        if (stem.startsWith(stems[0]) || stem.startsWith(stems[1])) continue;
        add('$stem$ending', pos, number, '', '$degree of $headword: $meaning');
      }
    }
  }
  // WORDS knows this verb by its program, not by its dictionary.
  if (any) add('sum', 'V', '5', '', 'be; exist');
  return result;
}

/// The endings of the headword for each inflection and its variant. Where there
/// is none, the first stem is the headword already, as in `rex` and `puer`.
const _endings = {
  'N 1 1': 'a', 'N 1 6': 'e', 'N 1 7': 'es', 'N 1 8': 'as', //
  'N 2 1': 'us', 'N 2 2': 'um', 'N 2 4': 'us', 'N 2 5': 'us', 'N 2 6': 'os', 'N 2 7': 'os',
  'N 2 8': 'on', 'N 2 9': 'us', 'N 4 1': 'us', 'N 4 2': 'u', 'N 4 3': 'us', 'N 5 1': 'es',
  'ADJ 1 1': 'us', 'ADJ 1 3': 'us', 'ADJ 1 5': 'us', 'ADJ 2 6': 'os', 'ADJ 2 7': 'os',
  'ADJ 2 8': 'os', 'ADJ 3 2': 'is',
  'V 1 1': 'o', 'V 2 1': 'eo', 'V 3 1': 'o', 'V 3 2': 'o', 'V 3 3': 'o', 'V 3 4': 'o',
  'V 5 1': 'um', 'V 5 2': 'um', 'V 6 1': 'o', 'V 6 2': 'o', 'V 7 1': 'o',
  'V 7 3': 'o', 'V 8 1': 'o', 'V 8 2': 'eo', 'V 8 3': 'o',
  'NUM 1 1': 'us', 'NUM 1 2': 'o', 'NUM 1 3': 'es', 'NUM 1 4': 'i',
  'PRON 3 1': 'ic', 'PRON 4 1': 's', 'PRON 4 2': 'dem', 'PRON 5 3': 'os', 'PRON 6 1': 'e',
  'PRON 6 2': 'e',
};
const _impersonal = {'1': 'at', '2': 'et', '3': 'it', '6': 'it', '7': 't'};

/// The form under which a dictionary has the word, from its four [stems] and
/// the codes for its class, inflection, variant and kind: `N 1 1 F`.
String headwordOf(List<String> stems, List<String> codes) {
  final first = stems.where((s) => s.isNotEmpty && s != 'zzz').firstOrNull ?? '';
  if (first.isEmpty) return '';
  final kind = codes.elementAtOrNull(3) ?? '';
  final way = codes.take(3).join(' ');
  if (codes.first == 'ADJ' && kind == 'COMP') return '${first}or';
  if (codes.first == 'ADJ' && kind == 'SUPER') return '${first}mus';
  if (way == 'N 2 4' && kind == 'N') return '${first}um';
  if (codes.first == 'ADJ' && stems.first == 'zzz') return '${first}or';
  if (codes.first == 'NUM' && kind == 'ORD') return '${first}us';
  if (codes.first == 'NUM' && kind == 'DIST') return '${first}i';
  // Qui, quis and their like: the source counts their cases as inflections.
  if (way.startsWith('PRON 1 ')) {
    final asks = kind == 'INTERR' || kind == 'INDEF' && first == 'aliqu';
    return '$first${asks ? 'is' : 'i'}';
  }
  if (way == 'PRON 5 4') return '${first}ui';
  if (codes.first != 'V') return '$first${_endings[way] ?? ''}';
  // The usual form of this verb is the perfect, the other one is rare.
  if (first == 'coepi' && stems.elementAtOrNull(2) == 'coep') return first;
  // Memini and its like have only the perfect.
  if (kind == 'PERFDEF' || stems.first == 'zzz') {
    return stems.length > 2 && stems[2].isNotEmpty && stems[2] != 'zzz' ? '${stems[2]}i' : first;
  }
  if (kind == 'IMPERS') return '$first${_impersonal[codes[1]] ?? ''}';
  if (way == 'V 7 2') return '${stems[1]}am';
  final ending = _endings[way] ?? '';
  return '$first$ending${kind == 'DEP' && ending.endsWith('o') ? 'r' : ''}';
}

String _ordinal(int n) {
  final suffix = switch (n % 100) {
    11 || 12 || 13 => 'th',
    _ => switch (n % 10) {
      1 => 'st',
      2 => 'nd',
      3 => 'rd',
      _ => 'th',
    },
  };
  return '$n$suffix';
}
