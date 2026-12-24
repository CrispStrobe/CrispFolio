import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Reads the token tables of MACULA Greek and MACULA Hebrew.
///
/// The tables also carry semantic domains and word senses of the United Bible
/// Societies, which are "used with permission" and not under the licence of
/// the rest. Only the columns listed below are taken. The societies publish
/// these data themselves, see `importUbs`.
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
  final language = hebrew ? column('lang') : -1;
  final id = column('xml:id');
  // Columns that name other words: which the pronoun means, who does what.
  final naming = {
    'subject': column('subjref'),
    'refers': column(hebrew ? 'participantref' : 'referent'),
    'frame': column('frame'),
  }..removeWhere((_, i) => i < 0 || id < 0);
  final numbers = <String, int>{};
  final named = {for (final name in naming.keys) name: <String>[]};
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
    if (id >= 0) numbers[cells[id]] = result.pack.tokenCount;
    naming.forEach((name, i) => named[name]!.add(cells[i]));
    result.pack.token(
      cells[text],
      // The tables give punctuation without the space behind it.
      after: hebrew ? _hebrewGap(cells[after]) : '${cells[after].trim()} ',
      layers: {
        for (final e in layers.entries)
          e.key: e.key == 'strong' ? _strong(cells[e.value], hebrew ? 'H' : 'G') : cells[e.value],
        // Parts of Daniel, Ezra and Jeremiah. Their verb codes differ.
        if (language >= 0 && cells[language] == 'A') 'lang': 'arc',
      },
    );
  }
  named.forEach((name, values) {
    if (values.every((v) => v.isEmpty)) return;
    result.pack.layer(name, [
      for (final v in values)
        v.isEmpty ? '' : (name == 'frame' ? _frame(v, numbers) : _numbers(v, numbers)),
    ]);
  });
  return result;
}

String _numbers(String ids, Map<String, int> numbers) =>
    [for (final id in ids.split(RegExp('[ ;]+'))) ?(numbers[id] ?? numbers['o$id'])].join(' ');

/// `A0:12,15 A1:20`, from `A0:n43013023006;n43014009014 A1:n43014014002`.
/// Hebrew ends each part with a semicolon and has no spaces.
String _frame(String source, Map<String, int> numbers) => [
  for (final m in RegExp(r'(A\w+):([^:]*?)(?=[; ]*(?:A\w+:|$))').allMatches(source))
    if (_numbers(m[2]!, numbers) case final found when found.isNotEmpty)
      '${m[1]}:${found.replaceAll(' ', ',')}',
].join(' ');

/// Paseq, and the letters that mark an open or closed paragraph, stand apart
/// from the next word.
String _hebrewGap(String after) => after
    .replaceAll('\u05C0', '\u05C0 ')
    .replaceAllMapped(RegExp('[\u05E1\u05E4]'), (m) => ' ${m[0]} ');

const _greekLayers = {
  'lemma': 'lemma',
  'pos': 'class',
  'morph': 'morph',
  'strong': 'strong',
  'gloss': 'gloss',
  'role': 'role',
};
const _hebrewLayers = {
  'lemma': 'lemma',
  'pos': 'pos',
  'morph': 'morph',
  'strong': 'strongnumberx',
  'gloss': 'gloss',
  'greek': 'greek',
  'translit': 'transliteration',
};

/// `G0976` for `976`: the form that the lexicons use.
String _strong(String numbers, String letter) =>
    numbers.replaceAllMapped(RegExp(r'\d+'), (m) => '$letter${m[0]!.padLeft(4, '0')}');

/// A book of Swete's Septuagint: [text] from nathans/lxx-swete, one word per
/// line, and [analysis] from QuantForgeSoftware/lxx.
typedef LxxBook = ({String name, String text, String analysis});

typedef _Analysis = Map<String, String>;

/// Puts together the text and the analysis of the Septuagint. They come from
/// two transcriptions of the same print, and the analysed one lacks one word in
/// twenty-five. So the text is taken from the other, and the analysis goes to
/// the words that both have. For the rest, the most frequent analysis of the
/// same form is given and marked as a guess.
ImportResult importLxx(Iterable<LxxBook> books, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final byForm = <String, Map<String, (int, _Analysis)>>{};
  final analysed = <List<(String, _Analysis)>>[];
  for (final book in books) {
    final words = <(String, _Analysis)>[];
    for (final line in book.analysis.split('\n')) {
      if (line.isEmpty) continue;
      final cells = line.split(' ');
      if (cells.length < 9) {
        result.warn('analysis with ${cells.length} instead of 9 fields left out');
        continue;
      }
      final layers = {
        // A few lemmas were broken apart by stray spaces before an accent.
        'lemma': cells.sublist(6, cells.length - 2).join(),
        'pos': _mgntPos[cells[1]] ?? cells[1],
        'morph': cells[2] == '--------' ? '' : cells[2],
        if (cells.last != 'morpheus') 'guess': 'yes',
      };
      words.add((cells[4], layers));
      (byForm[_plainForm(cells[4])] ??= {}).update(
        '$layers',
        (known) => (known.$1 + 1, layers),
        ifAbsent: () => (1, layers),
      );
    }
    analysed.add(words);
  }
  final usual = {
    for (final MapEntry(key: form, value: found) in byForm.entries)
      form: {...found.values.reduce((a, b) => b.$1 > a.$1 ? b : a).$2, 'guess': 'yes'},
  };

  var index = 0;
  for (final book in books) {
    final passages = _sweteVerses(book, result);
    final words = [
      for (final (_, text) in passages)
        for (final m in wordPattern.allMatches(text)) m[0]!,
    ];
    final known = analysed[index++];
    final partners = _align(
      [for (final w in words) fold(w, 'grc')],
      [for (final (word, _) in known) fold(word, 'grc')],
    );
    var word = 0;
    for (final (ref, text) in passages) {
      addPassage(
        result.pack,
        ref,
        text,
        fixed: [
          for (final m in wordPattern.allMatches(text))
            (
              start: m.start,
              end: m.end,
              layers: switch (partners[word++]) {
                final partner? => known[partner].$2,
                null => usual[_plainForm(m[0]!)] ?? const {},
              },
            ),
        ],
      );
    }
  }
  return result;
}

/// A form without the differences that depend on its place in the sentence.
String _plainForm(String word) =>
    String.fromCharCodes(decompose(word.toLowerCase()).map((c) => c == 0x300 ? 0x301 : c));

/// The verses of a book as reference and text.
List<(String, String)> _sweteVerses(LxxBook book, ImportResult result) {
  final code = bookCode(book.name) ?? book.name;
  final runs = <(String chapter, String verse, List<String> words)>[];
  for (final line in book.text.split('\n')) {
    if (line.isEmpty) continue;
    final space = line.indexOf(' ');
    final parts = line.substring(0, space < 0 ? 0 : space).split('.');
    if (parts.length != 3) {
      result.warn('line without a reference left out');
      continue;
    }
    if (runs.isEmpty || runs.last.$1 != parts[1] || runs.last.$2 != parts[2]) {
      runs.add((parts[1], parts[2], []));
    }
    final word = line.substring(space + 1);
    if (RegExp(r'^[A-Za-z]+$').hasMatch(word)) result.warn('word in Latin letters kept as it is');
    runs.last.$3.add(word);
  }
  return [
    for (final (i, (chapter, verse, words)) in runs.indexed)
      (
        // What stands before verse 1, such as the title of a psalm, still has
        // the last verse number of the chapter before.
        i > 0 && runs[i - 1].$1 != chapter && runs[i - 1].$2 == verse && verse != '1'
            ? '$code.$chapter.0'
            : '$code.$chapter.$verse',
        words.join(' '),
      ),
  ];
}

/// For each word of [a], the same word of [b], where the order agrees.
List<int?> _align(List<String> a, List<String> b) {
  final ids = <String, int>{};
  final x = [for (final w in a) ids[w] ??= ids.length],
      y = [for (final w in b) ids[w] ??= ids.length];
  final partners = List<int?>.filled(a.length, null);
  // Three equal words in a row show that both are at the same place again.
  bool meet(int i, int j) {
    for (var k = 0; k < 3; k++) {
      if (i + k >= x.length || j + k >= y.length) return k > 0;
      if (x[i + k] != y[j + k]) return false;
    }
    return true;
  }

  var i = 0, j = 0;
  outer:
  while (i < x.length && j < y.length) {
    if (x[i] == y[j]) {
      partners[i++] = j++;
      continue;
    }
    for (var distance = 1; distance <= 400; distance++) {
      for (var skip = 0; skip <= distance; skip++) {
        if (!meet(i + skip, j + distance - skip)) continue;
        i += skip;
        j += distance - skip;
        continue outer;
      }
    }
    i++;
    j++;
  }
  return partners;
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

/// Reads the table of the Nestle edition of 1904: verse, word, its class and
/// form by function and by shape, number in Strong's dictionary and lemma.
ImportResult importNestle(Iterable<String> lines, PackInfo info) {
  final result = ImportResult(PackBuilder(info)), pack = result.pack;
  final sign = RegExp(r'[\p{P}\p{S}]+$', unicode: true);
  String? current;
  for (final line in lines.skip(1)) {
    if (line.trim().isEmpty) continue;
    final cells = line.split('\t');
    if (cells.length < 6) {
      result.warn('row with ${cells.length} cells left out');
      continue;
    }
    final [place, written, morph, _, strong, lemma, ...] = cells;
    if (place != current) pack.passage(normaliseRef(current = place, 'bible'));
    // An apostrophe belongs to the word.
    final end = sign.firstMatch(written)?[0]!.replaceFirst(RegExp("^['’ʼ᾽]"), '') ?? '';
    pack.token(
      written.substring(0, written.length - end.length),
      after: '$end ',
      layers: {
        'lemma': lemma,
        'pos': ?_robinson[morph.split('-').first],
        'morph': morph,
        'strong': _strong(strong.replaceAll('&', ' '), 'G'),
      },
    );
  }
  return result;
}

/// Word classes of Robinson's codes.
const _robinson = {
  'N': 'noun', 'A': 'adj', 'T': 'det', 'V': 'verb', 'ADV': 'adv', 'PREP': 'prep', //
  'CONJ': 'conj', 'COND': 'conj', 'PRT': 'ptcl', 'INJ': 'intj', 'P': 'pron', 'R': 'pron',
  'C': 'pron', 'D': 'pron', 'K': 'pron', 'I': 'pron', 'X': 'pron', 'Q': 'pron', 'F': 'pron',
  'S': 'pron',
};
