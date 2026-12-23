import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// Reads the token tables of MACULA Greek and MACULA Hebrew.
///
/// The tables also carry semantic domains and word senses of the United Bible
/// Societies, which are "used with permission" and not under the licence of
/// the rest. Only the columns listed below are taken.
ImportResult importMacula(Iterable<String> lines, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final rows = lines.iterator;
  if (!rows.moveNext()) throw const FormatException('Empty table');
  final header = rows.current.replaceAll('\uFEFF', '').split('\t');
  int column(String name) => header.indexOf(name);
  final ref = column('ref'), text = column('text'), after = column('after');
  if (ref < 0 || text < 0 || after < 0) throw const FormatException('Not a MACULA table');
  final hebrew = column('strongnumberx') >= 0;
  final layers = {
    for (final e in (hebrew ? _hebrewLayers : _greekLayers).entries)
      if (column(e.value) case final i when i >= 0) e.key: i,
  };
  String? current;
  while (rows.moveNext()) {
    if (rows.current.isEmpty) continue;
    final cells = rows.current.split('\t');
    if (cells.length != header.length) {
      result.warn('row with ${cells.length} instead of ${header.length} cells');
      continue;
    }
    // Hebrew has rows for articles that exist only in the vowels of the
    // preposition before them. They print nothing.
    if (cells[text].isEmpty) {
      result.warn('unwritten word (elided article) left out');
      continue;
    }
    final verse = cells[ref].split('!').first.replaceAll(RegExp('[ :]'), '.');
    if (verse != current) result.pack.passage(current = verse);
    result.pack.token(
      cells[text],
      // The Greek table gives the punctuation without the space behind it.
      after: hebrew ? cells[after] : '${cells[after].trim()} ',
      layers: {
        for (final e in layers.entries)
          e.key: e.key == 'strong' ? _strong(cells[e.value], hebrew ? 'H' : 'G') : cells[e.value],
      },
    );
  }
  return result;
}

const _greekLayers = {
  'lemma': 'lemma',
  'pos': 'class',
  'morph': 'morph',
  'strong': 'strong',
  'gloss': 'gloss',
};
const _hebrewLayers = {
  'lemma': 'lemma',
  'pos': 'pos',
  'morph': 'morph',
  'strong': 'strongnumberx',
  'gloss': 'gloss',
  'greek': 'greek',
};

/// `G0976` for `976`: the form that the lexicons use.
String _strong(String numbers, String letter) =>
    numbers.replaceAllMapped(RegExp(r'\d+'), (m) => '$letter${m[0]!.padLeft(4, '0')}');

/// Reads the Septuagint morphology of QuantForgeSoftware/lxx. [books] is the
/// content of `books.tsv`, [files] the content of the book files in order.
ImportResult importLxx(String books, Iterable<String> files, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final names = <int, String>{};
  for (final line in books.split('\n').skip(1)) {
    final cells = line.split('\t');
    if (cells.length > 1) names[int.parse(cells[0])] = bookCode(cells[1]) ?? cells[1];
  }
  String? current;
  for (final file in files) {
    for (final line in file.split('\n')) {
      if (line.isEmpty) continue;
      final cells = line.split(' ');
      if (cells.length < 9) {
        result.warn('line with ${cells.length} instead of 9 fields left out');
        continue;
      }
      final id = cells[0];
      final book = names[int.parse(id.substring(0, 3))];
      final verse = '$book.${int.parse(id.substring(3, 6))}.${int.parse(id.substring(6, 9))}';
      if (verse != current) result.pack.passage(current = verse);
      // Column 4 is printed, column 5 the same word without punctuation and
      // with Latin look-alike letters repaired.
      final printed = cells[3], word = cells[4];
      final trailing = RegExp(r'[^\p{L}\p{M}\p{N}᾽’ʼ]+$', unicode: true).stringMatch(printed) ?? '';
      result.pack.token(
        word,
        after: '$trailing ',
        layers: {
          // A few lemmas were broken apart by stray spaces before an accent.
          'lemma': cells.sublist(6, cells.length - 2).join(),
          'pos': _mgntPos[cells[1]] ?? cells[1],
          'morph': cells[2] == '--------' ? '' : cells[2],
          if (cells.last != 'morpheus') 'guess': 'yes',
        },
      );
    }
  }
  return result;
}

const _mgntPos = {
  'N-': 'noun',
  'NP': 'noun',
  'V-': 'verb',
  'RA': 'det',
  'C-': 'conj',
  'P-': 'prep',
  'A-': 'adj',
  'D-': 'adv',
  'X-': 'ptcl',
  'I-': 'intj',
  'RP': 'pron',
  'RR': 'pron',
  'RD': 'pron',
  'RI': 'pron',
};
