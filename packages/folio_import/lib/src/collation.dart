import 'dart:convert';
import 'dart:math';

import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'documents.dart';
import 'report.dart';
import 'tei_states.dart';
import 'tokenise.dart';

/// What the witnesses of a text have at one place, in the order of [Collation.witnesses]: their words, nothing if
/// they leave them out, or null if the page is lost.
typedef CollatedPlace = List<String?>;

/// The texts of several witnesses side by side, as a program such as CollateX or an editor with a spreadsheet
/// writes them down.
class Collation {
  Collation(
    this.witnesses,
    this.passages, {
    this.edition,
    this.blanks = false,
    this.unnamed = false,
  });

  /// The signs of the witnesses. One of them can be the text of the edition.
  final List<String> witnesses;

  /// The reference of each passage and its places. The reference is empty if the table has none.
  final List<(String, List<CollatedPlace>)> passages;

  /// The number of the text that no manuscript has, but the editor made.
  final int? edition;

  /// Whether the words bring the blanks behind them along.
  final bool blanks;

  /// Whether there is a witness more, whose sign the file does not say.
  final bool unnamed;
}

/// Reads [source] if it is a collation: a table, the JSON or the XML of CollateX. Null if it is something else.
///
/// With [sure], a table in which the witnesses have little in common is one too.
Collation? readCollation(String source, {bool sure = false}) {
  final text = source.replaceAll('\uFEFF', '');
  final start = text.trimLeft();
  if (start.startsWith('<')) return _fromXml(start);
  if (start.startsWith('{')) {
    try {
      if (jsonDecode(start)
          case {'table': final List<Object?> table} && final Map<String, Object?> all) {
        return _fromJson(table, all['witnesses']);
      }
    } on FormatException {
      // A list of objects, one on each line.
    }
  }
  if (start.isEmpty) return null;
  try {
    return _fromTable(rowsOf(text), sure: sure);
  } on FormatException {
    return null;
  }
}

/// Whether [source] begins like a collation in XML or JSON. The content of tables must be looked at.
bool isCollateX(String source) {
  final start = source.substring(0, min(source.length, 2000));
  return RegExp(r'^\uFEFF?\s*(<\?xml[^>]*>\s*)?<(cx:apparatus\b|root>\s*<app>)').hasMatch(start) ||
      RegExp(r'^\uFEFF?\s*\{\s*"(table|witnesses)"\s*:\s*\[').hasMatch(start);
}

Collation? _fromXml(String source) {
  final XmlElement root;
  try {
    root = XmlDocument.parse(source).rootElement;
  } on XmlException catch (e) {
    throw FormatException('Malformed XML: ${e.message}');
  }
  final apps = root.childElements.where((e) => e.localName == 'app');
  if (!const {'apparatus', 'root'}.contains(root.localName) || apps.isEmpty) return null;
  final readings = [
    for (final app in apps)
      {
        for (final r in app.childElements)
          for (final w in TeiStates.pointers(r.getAttribute('wit'))) w: r.innerText,
      },
  ];
  final witnesses = {for (final r in readings) ...r.keys}.toList();
  // CollateX writes no reading for those that have nothing, so one that has nothing of its own is not named
  // in the whole file. Only that all others have something at a place betrays it.
  final unnamed =
      root.localName == 'apparatus' &&
      readings.any((r) => r.length == witnesses.length && r.values.toSet().length == 1);
  final places = <CollatedPlace>[];
  var next = 0;
  for (final node in root.children) {
    if (node is XmlElement && node.localName == 'app') {
      final here = readings[next++];
      // Those that are not named have nothing there.
      places.add([for (final w in witnesses) here[w] ?? '']);
    } else if (node.value case final common? when common.trim().isNotEmpty) {
      places.add([for (final _ in witnesses) common.trim()]);
    }
  }
  return Collation(
    witnesses,
    [('', places)],
    blanks: root.localName == 'root' && _keepsBlanks(places),
    unnamed: unnamed,
  );
}

Collation? _fromJson(List<Object?> table, Object? names) {
  final rows = table.whereType<List<Object?>>().toList();
  if (rows.isEmpty || rows.length != table.length) return null;
  final spaced = RegExp(r'"t"\s*:\s*"[^"]*\s"').hasMatch(jsonEncode(table));
  String word(Object? token) => switch (token) {
    {'t': final String t} => t,
    final String t => t,
    _ => '',
  };
  final cells = [
    for (final row in rows)
      [
        for (final cell in row)
          if (cell is List) cell.map(word).join(spaced ? '' : ' ') else word(cell),
      ],
  ];
  // One program has a row for each witness, the other one for each place.
  String? sign(List<Object?> row) {
    for (final cell in row.whereType<List<Object?>>()) {
      if (cell.firstOrNull case {'_sigil': final Object s}) return '$s';
    }
    return null;
  }

  final given = names is List ? [for (final n in names) '$n'] : [for (final r in rows) ?sign(r)];
  final wide = rows.map((r) => r.length).reduce(max);
  final byRow =
      given.length == rows.length &&
      (given.length != wide || sign(rows.first) == given.first || _down(cells) > _across(cells));
  if (given.isEmpty || !byRow && given.length != wide) {
    throw const FormatException('The table does not say which witness has which words');
  }
  return Collation(given, [('', byRow ? _turned(cells) : _filled(cells))], blanks: spaced);
}

const _editionNames = {
  'text',
  'edition',
  'lemma',
  'lem',
  'base',
  'base text',
  'basis',
  'basistext',
  'leittext',
  'ausgabe', //
};

Collation? _fromTable(List<List<String>> all, {required bool sure}) {
  if (all.length < 2) return null;
  final rows = _filled(all);
  final names = [for (final n in rows.first) n.trim()];
  // `N` can be a manuscript.
  int column(Set<String> of) => names.indexWhere(
    (n) => n.length > 1 ? of.contains(n.toLowerCase()) : n == 'n' && of.contains(n),
  );
  var ref = column(refNames);
  final note = column(noteNames);
  // Programs leave the name of the first column empty.
  if (ref < 0 && names.first.isEmpty) ref = 0;
  final columns = [
    for (var i = 0; i < names.length; i++)
      if (i != ref && i != note) i,
  ];
  final signs = [for (final c in columns) names[c]];
  final body = [
    for (final row in rows.skip(1)) [for (final c in columns) row[c]],
  ];
  final side = [
    for (final row in rows)
      if (row.length > 1) row.sublist(1),
  ];
  final across = _areSigns(signs) ? _across(body) : 0.0;
  final sides = [for (final row in rows) row.first.trim()];
  final down = ref < 0 && _areSigns(sides) ? _down(side) : 0.0;
  // If the columns could be a text and its translations, it takes more to believe that they are witnesses.
  final least = sure
      ? 0.05
      : names.any((n) => n == 'text' || languageName.hasMatch(n))
      ? 0.35
      : 0.1;
  if (max(across, down) < least) return null;
  // Two texts in one language, side by side.
  if (!sure && across >= down && signs.every(languageName.hasMatch)) return null;

  if (down > across) {
    return Collation(
      sides,
      [('', _marked(_turned(side), null))],
      blanks: _keepsBlanks(_turned(side)),
      edition: _editionIn(sides),
    );
  }
  final edition = _editionIn(signs);
  final refs = [for (final row in rows.skip(1)) ref < 0 ? '' : row[ref].trim()];
  // Numbers of the rows are no references if each has only a word or two.
  final words = [
    for (final row in body)
      for (final c in row)
        if (c.trim().isNotEmpty) c.trim().split(_blank).length,
  ];
  final counted =
      refs.indexed.every((r) => r.$2 == '${r.$1}') ||
      refs.indexed.every((r) => r.$2 == '${r.$1 + 1}') &&
          words.fold(0, (a, b) => a + b) < 2.5 * words.length;
  final passages = <(String, List<CollatedPlace>)>[], places = _marked(body, edition);
  final seen = <String>{};
  var last = '';
  for (final (i, place) in places.indexed) {
    // An empty cell means the same passage as above.
    final said = counted ? '' : refs[i].replaceAll(_blank, '_');
    if (passages.isEmpty || said.isNotEmpty && said != last) {
      var own = last = said;
      for (var n = 2; own.isNotEmpty && !seen.add(own); n++) {
        own = '$said-$n';
      }
      passages.add((own, []));
    }
    passages.last.$2.add(place);
  }
  // Whole verses that nobody has divided are put side by side word by word.
  final varied = [
    for (final place in places)
      if (place.nonNulls.toSet().length > 1)
        place.nonNulls.map((c) => _wordsIn(c).length).reduce(max),
  ]..sort();
  final whole = varied.isNotEmpty && varied[varied.length ~/ 2] >= 5;
  return Collation(
    signs,
    [
      for (final (ref, places) in passages)
        (ref, whole ? [for (final p in places) ..._divided(p, edition ?? 0)] : places),
    ],
    edition: edition,
    blanks: !whole && _keepsBlanks(places),
  );
}

int? _editionIn(List<String> signs) {
  final i = signs.indexWhere((s) => _editionNames.contains(s.toLowerCase()));
  return i < 0 ? null : i;
}

bool _areSigns(List<String> names) =>
    names.length > 1 &&
    names.toSet().length == names.length &&
    names.every((n) => n.isNotEmpty && n.length <= 40);

/// How much cells beside each other have in common, from 0 to 1.
double _across(List<List<String>> rows) {
  var sum = 0.0, count = 0;
  // Those of a long table say no more than a few thousand.
  for (final row in rows.take(2000)) {
    Set<String>? before;
    for (final cell in row) {
      final mark = cell.trim();
      if (_ditto.contains(mark)) {
        sum++;
        count++;
        continue;
      }
      // Where one has nothing, nothing can be compared.
      if (_omitted.contains(mark) || _missing.contains(mark)) continue;
      final words = _wordsIn(mark.toLowerCase()).toSet();
      if (words.isEmpty) continue;
      if (before != null) {
        sum += 2 * before.intersection(words).length / (before.length + words.length);
        count++;
      }
      before = words;
    }
  }
  return count == 0 ? 0 : sum / count;
}

double _down(List<List<String>> rows) => _across(_turned(_filled(rows)));

List<List<String>> _turned(List<List<String>> rows) {
  final all = _filled(rows);
  return [
    for (var i = 0; i < (all.firstOrNull?.length ?? 0); i++) [for (final row in all) row[i]],
  ];
}

/// All rows with as many cells as the longest.
List<List<String>> _filled(List<List<String>> rows) {
  final width = rows.fold(0, (n, r) => max(n, r.length));
  return [
    for (final r in rows) [...r, for (var i = r.length; i < width; i++) ''],
  ];
}

bool _keepsBlanks(List<CollatedPlace> places) =>
    places.any((p) => p.nonNulls.any((c) => c.endsWith(' ') && c.trim().isNotEmpty));

const _omitted = {'-', '–', '—', '∅', 'om.', '[om.]', '(om.)'};
const _missing = {'lac.', '[lac.]', '(lac.)', '[...]', '[…]', 'illeg.'};
const _ditto = {'=', '"', '〃', '″'};

/// What editors write into a cell instead of words. [edition] is the text that `=` stands for, else the first.
List<CollatedPlace> _marked(List<List<String>> rows, int? edition) => [
  for (final row in rows)
    [
      for (final cell in row)
        switch (cell.trim()) {
          // Without words in the whole passage, the witness lacks it. See [_lost].
          '' => _empty,
          final c when _omitted.contains(c) => '',
          final c when _missing.contains(c) => null,
          final c when _ditto.contains(c) => _same(row[edition ?? 0]),
          _ => cell,
        },
    ],
];

String? _same(String cell) => switch (cell.trim()) {
  final c when _omitted.contains(c) => '',
  final c when _missing.contains(c) => null,
  _ => cell,
};

/// A cell in which nothing stands: the words are left out, or the whole passage is lost.
const _empty = ' ';

final _blank = RegExp(r'\s+');
final _punctuation = RegExp(r'[.,;:·!?؟،؛⁏]');
final _before = RegExp(r'^[\s.,;:·!?؟،؛⁏]*');
final _behind = RegExp(r'[\s.,;:·!?؟،؛⁏]+$');

List<String> _wordsIn(String cell) => [
  for (final w in cell.replaceAll(_punctuation, ' ').split(_blank))
    if (w.isNotEmpty) w,
];

/// The places at which the witnesses differ within [place], a whole passage in each of them, and what is
/// between these. The words are compared with those of the witness number [base].
List<CollatedPlace> _divided(CollatedPlace place, int base) {
  // Another one if this has nothing there.
  final lead = [
    base,
    for (var i = 0; i < place.length; i++) i,
  ].where((i) => (place[i] ?? '').trim().isNotEmpty).firstOrNull;
  if (lead == null) return [place];
  List<String> split(String cell) => [
    for (final w in cell.trim().split(_blank))
      if (w.isNotEmpty) w,
  ];
  // Without a language, its habits of spelling are not known. Case and accents do not count.
  List<String> keys(List<String> words) => [
    for (final w in words) fold(w.replaceAll(_punctuation, ''), 'und'),
  ];
  final own = split(place[lead]!), ownKeys = keys(own);
  // What each witness has for the words of the leading one: where they begin and end, and its own.
  final changes = <List<({int from, int to, List<String> words})>>[];
  for (final cell in place) {
    final out = <({int from, int to, List<String> words})>[];
    if (cell != null && cell.trim().isNotEmpty) {
      final words = split(cell), hits = sameWords(ownKeys, keys(words));
      var a = 0, b = 0;
      void gap(int toA, int toB) {
        if (a == toA && b == toB) return;
        // As many words on both sides stand for each other.
        final each = toA - a == toB - b;
        while (a < toA || b < toB) {
          final nextA = each ? a + 1 : toA, nextB = each ? b + 1 : toB;
          out.add((from: a, to: nextA, words: words.sublist(b, nextB)));
          (a, b) = (nextA, nextB);
        }
      }

      for (var i = 0; i < own.length; i++) {
        final hit = hits[i];
        if (hit == null) continue;
        final (at, count) = hit;
        if (at < b) continue;
        gap(i, at);
        var end = i + 1;
        while (end < own.length && hits[end] == hit) {
          end++;
        }
        final there = words.sublist(at, at + count);
        if (_plain(there.join(' ')) != _plain(own.sublist(i, end).join(' '))) {
          out.add((from: i, to: end, words: there));
        }
        a = end;
        b = at + count;
      }
      gap(own.length, words.length);
    }
    changes.add(out);
  }
  final spans = {
    for (final c in changes)
      for (final x in c) (x.from, x.to),
  }.toList()..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
  // Those that overlap are one place.
  final joined = <(int, int)>[];
  for (final (from, to) in spans) {
    if (joined.isNotEmpty && from < joined.last.$2) {
      joined.last = (joined.last.$1, max(joined.last.$2, to));
    } else {
      joined.add((from, to));
    }
  }
  final out = <CollatedPlace>[];
  void common(int from, int to) {
    if (from == to) return;
    final words = own.sublist(from, to).join(' ');
    out.add([for (final cell in place) cell == null || cell.trim().isEmpty ? cell : words]);
  }

  var done = 0;
  for (final (from, to) in joined) {
    common(done, from);
    out.add([
      for (final (i, cell) in place.indexed)
        if (cell == null || cell.trim().isEmpty)
          cell
        else
          () {
            final words = <String>[];
            var at = from;
            for (final c in changes[i]) {
              if (c.from < from || c.to > to) continue;
              // What stands before or behind the words of this place is a place of its own.
              if (from != to && c.from == c.to && (c.from == from || c.from == to)) continue;
              words
                ..addAll(own.sublist(at, max(at, c.from)))
                ..addAll(c.words);
              at = max(at, c.to);
            }
            return [...words, ...own.sublist(at, to)].join(' ');
          }(),
    ]);
    done = to;
  }
  common(done, own.length);
  return out;
}

/// [cell] without the stops around and within it, and with single blanks.
String _plain(String cell) => _wordsIn(cell).join(' ');

/// Makes a text of [collation]. It has the words of the witness [base], and those of the others as readings.
/// Without [base], these are the words of the edition, or of the first witness.
///
/// The stops are those of that witness. If the others have different ones, it is not said, as in the
/// comparison of two texts.
ImportResult importCollation(Collation collation, PackInfo info, {String? base}) {
  final signs = collation.witnesses;
  var lead = collation.edition ?? 0;
  if (base != null && base.trim().isNotEmpty) {
    lead = signs.indexOf(base.trim());
    if (lead < 0) {
      throw FormatException('No witness is called "$base". There are: ${signs.join(', ')}');
    }
  }
  final ids = <String>[];
  for (final (i, s) in signs.indexed) {
    // An id has no blanks and commas, and is not there twice.
    var id = s.trim().replaceAll(RegExp(r'[\s+,;«»⟦⟧]+'), '_');
    if (id.isEmpty || problemOfSign(id) != null) id = 'W${i + 1}';
    while (ids.contains(id)) {
      id = '${id}_';
    }
    ids.add(id);
  }
  // What the editor made is no witness, unless another text is read instead.
  final witnesses = [
    for (var i = 0; i < signs.length; i++)
      if (i != collation.edition || i != lead) i,
  ];
  final states = handsAmong({
    for (final i in witnesses)
      ids[i]: TextState(
        ids[i],
        siglum: signs[i].trim() == ids[i] ? null : signs[i].trim(),
        collated: true,
      ),
  });
  final before = {for (final s in states) s.id: s.base};
  bool isHandOf(int hand, int scribe) {
    final seen = <String>{};
    for (var id = before[ids[hand]]; id != null && seen.add(id); id = before[id]) {
      if (id == ids[scribe]) return true;
    }
    return false;
  }

  final result = ImportResult(PackBuilder(info)), pack = result.pack;
  var number = 0, stops = 0;
  String plain(String text) => fold(text.replaceAll(' ', ''), info.language);

  for (final (ref, all) in _numbered(collation, lead)) {
    final gone = {
      for (final i in witnesses)
        if (all.every((p) => p[i] == null || p[i] == _empty) && all.any((p) => p[i] == _empty)) i,
    };
    // A corrector has the text of the scribe wherever it is not named. So if only the scribe lacks the
    // passage, both are named at each place, and else the loss is said once.
    final each = gone.any((i) => witnesses.any((j) => !gone.contains(j) && isHandOf(j, i)));
    final lost = each ? const <int>{} : gone;
    final text = StringBuffer();
    final marks = <({int start, int end, String type, Map<String, String> data})>[];
    for (final place in all) {
      final cells = [
        for (final (i, c) in place.indexed)
          c != _empty
              ? c
              : each && gone.contains(i)
              ? null
              : '',
      ];
      final own = cells[lead] ?? '', shown = _plain(own);
      final trimmed = own.trim();
      if (!collation.blanks &&
          text.isNotEmpty &&
          trimmed.isNotEmpty &&
          !trimmed.startsWith(RegExp(r'[.,;:·!?؟،؛⁏)\]]'))) {
        text.write(' ');
      }
      final before = text.length;
      text.write(collation.blanks ? own.replaceAll(_blank, ' ') : trimmed.replaceAll(_blank, ' '));

      final have = <String, List<int>>{}, missing = <int>[];
      for (final i in witnesses) {
        if (lost.contains(i)) continue;
        cells[i] == null ? missing.add(i) : (have[_plain(cells[i]!)] ??= []).add(i);
      }
      if (cells.nonNulls.map((c) => c.replaceAll(_blank, '')).toSet().length > 1 &&
          have.length < 2) {
        stops++;
      }
      if (have.keys.every((t) => t == shown) && (missing.isEmpty || shown.isEmpty)) continue;
      // The words without the stops around them.
      final now = '$text';
      var from = before, to = now.length;
      if (shown.isEmpty) {
        from = to = before;
      } else {
        from += _before.firstMatch(now.substring(before))![0]!.length;
        to = from + now.substring(from).replaceFirst(_behind, '').length;
      }
      final app = '${++number}';
      void add(String words, List<int> who, {String? kind, bool isShown = false}) => marks.add((
        start: from,
        end: to,
        type: 'reading',
        data: {
          'text': words,
          if (who.isNotEmpty) 'wit': [for (final i in who) ids[i]].join(' '),
          'app': app,
          if (isShown) 'shown': 'yes',
          'kind': ?kind,
        },
      ));
      if (cells[lead] == null && missing.contains(lead)) {
        // The leading one has a gap, so its text has no words of its own.
        add('', const [], isShown: true);
      } else {
        add(now.substring(from, to), have.remove(shown) ?? const [], isShown: true);
      }
      for (final MapEntry(key: words, value: who) in have.entries) {
        final spelling =
            words.isNotEmpty &&
            shown.isNotEmpty &&
            similar(plain(words), plain(shown), info.language);
        add(words, who, kind: spelling ? 'spelling' : null);
      }
      if (missing.isNotEmpty) add('', missing, kind: NoReading.missing);
    }
    final shown = '$text'.trimRight();
    if (shown.isEmpty && marks.isEmpty) {
      result.warn('passage without words left out');
      continue;
    }
    if (lost.isNotEmpty) {
      final app = '${++number}';
      for (final data in [
        {'text': shown, 'app': app, 'shown': 'yes'},
        {
          'text': '',
          'wit': [for (final i in lost) ids[i]].join(' '),
          'app': app,
          'kind': NoReading.missing,
        },
      ]) {
        marks.add((start: 0, end: shown.length, type: 'reading', data: data));
      }
    }
    final first = pack.tokenCount, spans = tokenSpans(shown);
    addPassage(pack, ref, shown);
    for (final m in marks) {
      pack.annotations.add(exactMark(m, first, spans, shown, ref));
    }
  }
  if (collation.unnamed) result.warn('witness that the file does not name');
  if (stops > 0) result.warn('place at which only the punctuation differs, not taken over', stops);
  pack.states.addAll(states);
  return result;
}

/// The passages of [collation]. Without references they are counted, and end with a sentence.
Iterable<(String, List<CollatedPlace>)> _numbered(Collation collation, int lead) sync* {
  var number = 0;
  final cited = collation.passages.any((p) => p.$1.isNotEmpty);
  for (final (ref, places) in collation.passages) {
    // What stands above the first reference is no passage 1.
    if (cited) {
      yield (ref.isEmpty ? '0' : ref, places);
      continue;
    }
    var part = <CollatedPlace>[], words = 0;
    for (final place in places) {
      part.add(place);
      final own = (place[lead] ?? '').trim();
      words += _wordsIn(own).length;
      if (words >= 40 && own.endsWith('.') || words >= 200) {
        yield ('${++number}', part);
        part = [];
        words = 0;
      }
    }
    if (part.isNotEmpty) yield ('${++number}', part);
  }
}
