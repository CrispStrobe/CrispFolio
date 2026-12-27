import 'dart:math';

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
  final shared = SharedStrings();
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
    if (naming.isNotEmpty) numbers[SharedStrings.apart(cells[id])] = result.pack.tokenCount;
    naming.forEach((name, i) => named[name]!.add(shared[cells[i]]));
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
  String place(String chapter, String verse) =>
      normaliseRef('${book.name} $chapter,$verse', 'bible').replaceAll(' ', '.');
  return [
    for (final (i, (chapter, verse, words)) in runs.indexed)
      (
        // What stands before verse 1, such as the title of a psalm, still has
        // the last verse number of the chapter before.
        i > 0 && runs[i - 1].$1 != chapter && runs[i - 1].$2 == verse && verse != '1'
            ? place(chapter, '0')
            : place(chapter, verse),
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

/// Adds the apparatus of the SBL Greek New Testament to its text in [result].
///
/// The [files] give for each verse what the text reads, which editions have
/// the same, and what the others read: `χριστοῦ WH ] + υἱοῦ θεοῦ Treg NA28`.
/// Every reading becomes a remark on the words it is about.
void addSblApparatus(ImportResult result, Iterable<String> files) {
  final pack = result.pack;
  final words = [for (final w in pack.words) _apparatusForm(w)];
  final verses = pack.places;
  for (final file in files) {
    String? ref;
    var from = 0, next = 0;
    for (final line in file.split('\n')) {
      final text = line.replaceAll('\u00A0', ' ').trim();
      if (!text.contains(' ] ')) {
        final heading = RegExp(r'^\d?\s?[A-Za-z]+ \d+:\d+$').hasMatch(text);
        if (heading) {
          ref = normaliseRef(text, 'bible');
          from = next = verses[ref]?.$1 ?? 0;
        }
        continue;
      }
      final verse = verses[ref];
      if (verse == null) {
        result.warn('variant without a verse in the text left out');
        continue;
      }
      final [ours, others] = text.replaceFirst(RegExp(r'^(•|[\d:–]+)\s*'), '').split(' ] ');
      final (lemma, support) = _reading(ours);
      final (start, end) =
          // They come in the order of the text: in Romans 5:6 the second is about the second ἔτι.
          _place(lemma, words, next, verse.$2) ??
          _place(lemma, words, from, verse.$2) ??
          _place(lemma, words, verse.$1, verse.$2) ??
          // Some go on in the next verses.
          _place(lemma, words, verse.$1, verse.$2, limit: verse.$2 + 200) ??
          (verse.$1, verse.$1);
      if (start == end) {
        result.warn('variant whose words are not in the verse kept as a remark on the verse');
      } else {
        // Two remarks can be about the same words, so look there again.
        from = start;
        next = end;
      }
      pack.annotations.add(
        Annotation('reading', start, end, {
          'text': lemma,
          'wit': support,
          'shown': 'yes',
          if (start == end) 'loose': 'yes',
        }),
      );
      for (final other in others.split(_nextReading)) {
        if (other.trim().isEmpty) continue;
        final (words, witnesses) = _reading(other);
        pack.annotations.add(
          Annotation('reading', start, end, {
            'text': words.startsWith('+ ')
                ? '$lemma ${words.substring(2)}'
                : _addsToo.contains(words)
                ? '$lemma $words'
                : words,
            if (witnesses.isNotEmpty) 'wit': witnesses,
          }),
        );
      }
    }
  }
}

/// Readings that follow one with a plus and add something as well, though they
/// have no plus of their own: in Mark 1:1 and 1:40 and in Hebrews 9:19.
const _addsToo = {'υἱοῦ τοῦ θεοῦ', 'αὐτὸν καὶ', 'καὶ τράγων'};

const _edition = r'⟦?(?:WH|Treg|NA2[78]|RP|NIV|TR|SBL|Holmes|Greeven)(?:marg|app)?⟧?(?!\w)';
final _editions = RegExp('((?:\\s+$_edition)+)\\.?\\s*\$', caseSensitive: false);

/// Ends a reading. A semicolon can also be a Greek question mark.
final _nextReading = RegExp('(?<=$_edition);', caseSensitive: false);

/// The words of a reading, and the editions that have it.
(String, String) _reading(String source) {
  final text = source.replaceAll(RegExp('[\u2E00-\u2E05]'), '').trim();
  final m = _editions.firstMatch(' $text');
  return m == null
      ? (text, '')
      : (' $text'.substring(0, m.start).trim(), m[1]!.trim().replaceAll(RegExp(r'\s+'), ' '));
}

String _apparatusForm(String word) =>
    fold(word, 'grc').replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');

/// Where the words of [lemma] stand between [from] and [to]. `…` in it is for
/// any words. They begin before [to], and end there too or at [limit].
(int, int)? _place(String lemma, List<String> words, int from, int to, {int? limit}) {
  final last = min(limit ?? to, words.length);
  final parts = [
    for (final part in lemma.split('…'))
      [
        for (final w in part.trim().split(RegExp(r'\s+')))
          if (_apparatusForm(w) case final form when form.isNotEmpty) form,
      ],
  ]..removeWhere((p) => p.isEmpty);
  if (parts.isEmpty) return null;
  int? find(List<String> part, int from, int to) {
    for (var i = from; i < to && i + part.length <= last; i++) {
      var same = 0;
      while (same < part.length && words[i + same] == part[same]) {
        same++;
      }
      if (same == part.length) return i;
    }
    return null;
  }

  final start = find(parts.first, from, to);
  if (start == null) return null;
  var end = start + parts.first.length;
  for (final part in parts.skip(1)) {
    final next = find(part, end, last);
    if (next == null) return null;
    end = next + part.length;
  }
  return (start, end);
}

/// STEP's amalgamated table contains mutually exclusive words. Its N/n rows
/// form the reading text. Other rows belong to the apparatus, never to the
/// running word counts. Retain the original sigla and disambiguated numbers.
ImportResult importTagnt(Iterable<String> lines, PackInfo info, {bool apparatus = false}) {
  final pack = PackBuilder(info), result = ImportResult(pack);
  final address = RegExp(
    r'^([1-3A-Za-z]{3}\.\d+\.\d+)(?:\[\d+\.\d+\]|\(\d+\.\d+\)|\{\d+\.\d+\})*#\d+=(.+)$',
  );
  final simple = RegExp(r'^G\d+');
  final suffix = RegExp(r'[^\p{L}\p{M}]+$', unicode: true);
  String? ref;
  var rows = <List<String>>[];
  void flush() {
    if (rows.isEmpty) return;
    bool base(List<String> r) => r.first.split('=').last.toUpperCase().startsWith('N');
    bool variant(List<String> r) => !base(r) || r[6].isNotEmpty || r[7].isNotEmpty;

    void evidence(List<String> r, int at, String surface) {
      void reading(String kind, String text, String? support, {String? analysis}) {
        final parts = analysis?.split('=');
        final strong = parts == null ? null : simple.firstMatch(parts.first)?[0];
        pack.annotations.add(
          Annotation('reading', at, at + 1, {
            'kind': kind,
            if (kind == 'base') 'shown': 'yes',
            'text': text,
            'wit': ?support,
            'position': r.first,
            'strong': ?strong,
            if (parts != null && parts.length > 1) 'morph': parts[1],
          }),
        );
      }

      reading(base(r) ? 'base' : 'additional', surface, r[5], analysis: r[3]);
      // A broken bar separates distinct alternatives, each with its own
      // support and parse. Preserve the full source wording for inspection.
      for (final raw in r[6].split('¦')) {
        final alt = raw.trim();
        if (alt.isEmpty) continue;
        final split = alt.lastIndexOf(' in: ');
        final text = split < 0 ? alt : alt.substring(0, split);
        final grammar = text.lastIndexOf(' - ');
        reading(
          'meaning',
          text,
          split < 0 ? null : alt.substring(split + 5),
          analysis: grammar < 0 ? null : text.substring(grammar + 3),
        );
      }
      for (final spelling in r[7].split(';')) {
        if (spelling.trim().isEmpty) continue;
        final split = spelling.indexOf(':');
        reading(
          'spelling',
          spelling.substring(split + 1).trim(),
          split < 0 ? null : spelling.substring(0, split).trim().replaceFirst(RegExp(r'^\+'), ''),
        );
      }
    }

    if (apparatus) {
      final variants = rows.where(variant).toList();
      if (variants.isEmpty) return;
      final text = StringBuffer(), marks = <int>[];
      for (final r in variants) {
        if (text.isNotEmpty) text.writeln();
        marks.add(text.length);
        text.write([r.first, r[1], r[3], r[5], r[6], r[7]].where((s) => s.isNotEmpty).join(' · '));
      }
      final positions = addPassage(pack, ref!, text.toString(), marks: marks);
      for (final (i, r) in variants.indexed) {
        evidence(r, positions[i], r[1].split(' (').first);
      }
      return;
    }
    if (!rows.any(base)) {
      result.warn('verse found only in the alternative traditions');
      return;
    }
    pack.passage(ref!);
    final first = pack.tokenCount;
    for (final r in rows) {
      final surface = r[1].split(' (').first;
      final sigla = r[5];
      if (!base(r)) {
        // Anchor an insertion to the preceding word (or first word at verse start).
        final at = max(first, pack.tokenCount - 1);
        evidence(r, at, surface);
        continue;
      }
      final start = pack.tokenCount;
      final parts = r[3].split('=');
      final number = simple.firstMatch(r[11])?[0] ?? simple.firstMatch(parts.first)?[0];
      final word = surface.replaceFirst(suffix, '');
      pack.token(
        word.isEmpty ? surface : word,
        after: word.isEmpty ? ' ' : '${surface.substring(word.length)} ',
        layers: {
          'lemma': r[4].split('=').first,
          'strong': ?number,
          'dstrong': parts.first,
          if (parts.length > 1) 'morph': parts[1],
          'gloss': r[2],
          'editions': sigla,
          'step': r.first,
        },
      );
      if (variant(r)) evidence(r, start, surface);
    }
  }

  for (final line in lines) {
    final cells = line.split('\t');
    final match = address.firstMatch(cells.first);
    if (match == null && !cells.first.contains(RegExp(r'#\d+='))) continue;
    if (match == null || cells.length < 12) {
      throw FormatException('The text differs from the verified copy of ${info.title}');
    }
    final next = match[1]!.toUpperCase();
    if (next != ref) {
      flush();
      ref = next;
      rows = [];
    }
    rows.add(cells);
  }
  flush();
  return result;
}
