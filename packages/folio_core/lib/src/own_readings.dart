import 'dart:convert';
import 'dart:typed_data';

import 'collate.dart';
import 'pack.dart';

/// Where a reading stands: at words of the edition, or between two of them.
class ReadingPlace {
  /// Instead of the words from [start] to [end].
  const ReadingPlace.of(this.start, this.end) : at = null, ref = null;

  /// Between the word [token] and the next one.
  ReadingPlace.behind(Pack pack, int token)
    : start = token,
      end = token,
      at = pack.layer('text')!.value(token).length,
      ref = null;

  /// Before the first word of a passage.
  const ReadingPlace.before(int token) : start = token, end = token, at = 0, ref = null;

  /// In a passage of which the edition only has the number.
  ReadingPlace.within(Pack pack, int passage)
    : start = pack.start(passage),
      end = pack.start(passage),
      at = null,
      ref = pack.refs[passage];

  /// Where the reading [a] stands that a reader added.
  ReadingPlace.at(Annotation a)
    : start = a.start,
      end = a.end,
      at = int.tryParse(a.data['at'] ?? ''),
      ref = a.data['in'];

  final int start, end;

  /// Characters after the beginning of [start], for words that stand between those of the edition.
  final int? at;

  /// The passage, if there are no words in it from which one could tell.
  final String? ref;

  bool holds(Annotation a) =>
      a.start == start &&
      a.end == end &&
      a.data['at'] == at?.toString() &&
      a.data['in'] == ref &&
      a.data['from'] == null &&
      a.data['to'] == null &&
      a.data['loose'] == null;
}

/// What a reader has found in witnesses at a [place].
class OwnReading {
  const OwnReading(this.place, this.text, this.states, {this.kind, this.note = '', this.by = ''});

  final ReadingPlace place;

  /// The words, or nothing if they are left out.
  final String text;
  final List<String> states;

  /// [NoReading.missing] where the page is lost or cannot be read; else any kind, such as `spelling`.
  final String? kind;
  final String note, by;
}

/// The signs in a line such as `M, P66 B`.
List<String> signsIn(String line) => [
  for (final s in line.split(RegExp(r'[\s,;]+')))
    if (s.isNotEmpty) s,
];

/// Why [sign] cannot be the sign of a witness, or null if it can.
///
/// In the data they stand one after the other, so there can be no spaces in them.
String? problemOfSign(String sign) {
  if (sign.trim().isEmpty) return 'A witness needs a sign, such as M or P66';
  if (sign.contains(RegExp(r'[\s+,;«»⟦⟧]'))) {
    return 'The sign of a witness can have no spaces, commas or semicolons: $sign';
  }
  if (const {TextStates.rest, TextStates.first, TextStates.last}.contains(sign)) {
    return 'The sign "$sign" has a meaning of its own here';
  }
  return null;
}

/// A copy of [pack] with [readings] beside those that the edition has, which stay as they are.
///
/// A witness has one reading at a place. So a new one replaces what the reader wrote before, and
/// stands above what the edition says. [states] describes witnesses that the edition does not know.
Uint8List withReadings(
  Pack pack,
  Iterable<OwnReading> readings, {
  Iterable<TextState> states = const [],
}) {
  final out = PackBuilder.from(pack), when = DateTime.now().toUtc().toIso8601String();
  for (final s in states) {
    if (problemOfSign(s.id) case final problem?) throw FormatException(problem);
    final known = out.states.indexWhere((o) => o.id == s.id);
    known < 0 ? out.states.add(s) : out.states[known] = s;
  }
  final kinds = {for (final s in out.states) s.id: s.kind};
  final apps = <String>{}, at = <(int, int), List<int>>{};
  for (final (i, a) in out.annotations.indexed) {
    if (a.type != 'reading') continue;
    if (a.data['app'] case final app?) apps.add(app);
    (at[(a.start, a.end)] ??= []).add(i);
  }
  final gone = <int>{};
  var number = 0;
  for (final r in readings) {
    final here = at[(r.place.start, r.place.end)] ??= [];
    final group = [
      for (final i in here)
        if (!gone.contains(i) && r.place.holds(out.annotations[i])) i,
    ];
    for (final s in r.states) {
      if (problemOfSign(s) case final problem?) throw FormatException(problem);
      if (!kinds.containsKey(s)) {
        kinds[s] = StateKind.witness;
        out.states.add(TextState(s));
      }
    }
    // What the reader wrote about them before.
    for (final i in group) {
      final left = _without(out.annotations[i], r.states);
      left == null ? gone.add(i) : out.annotations[i] = left;
    }
    Map<String, String> ofGroup;
    if (group.firstOrNull case final i?) {
      final data = out.annotations[i].data;
      ofGroup = {
        for (final key in const ['app', 'position', 'unit']) key: ?data[key],
      };
    } else {
      do {
        number++;
      } while (!apps.add('own$number'));
      ofGroup = {'app': 'own$number'};
      here.add(out.annotations.length);
      out.annotations.add(
        _mark(r.place, {
          ...ofGroup,
          'text': VariationPlace(r.place.start, r.place.end, const []).lemmaOf(pack),
          'shown': 'yes',
          ownMark: when,
        }),
      );
    }
    String names(bool Function(StateKind kind) which) =>
        r.states.where((s) => which(kinds[s]!)).join(' ');
    final data = {
      ...ofGroup,
      'text': r.text.trim(),
      for (final (key, value) in [
        ('wit', names((k) => k != StateKind.editor)),
        ('source', names((k) => k == StateKind.editor)),
        ('kind', r.kind ?? ''),
        ('note', r.note.trim()),
        ('by', r.by.trim()),
      ])
        if (value.isNotEmpty) key: value,
      ownMark: when,
    };
    here.add(out.annotations.length);
    out.annotations.add(_mark(r.place, data));
  }
  _drop(out, gone);
  return out.build();
}

Annotation _mark(ReadingPlace place, Map<String, String> data) => Annotation(
  'reading',
  place.start,
  place.end,
  {...data, 'at': ?place.at?.toString(), 'in': ?place.ref},
);

/// The mark [a] of a reader without [states], or null if nobody is left. Those of the edition stay.
Annotation? _without(Annotation a, Iterable<String> states) {
  if (a.data[ownMark] == null || a.data['shown'] != null) return a;
  final left = {...a.data};
  for (final key in const ['wit', 'source']) {
    final names = [
      for (final s in (a.data[key] ?? '').split(' '))
        if (s.isNotEmpty && !states.contains(s)) s,
    ];
    names.isEmpty ? left.remove(key) : left[key] = names.join(' ');
  }
  if (left['wit'] == null && left['source'] == null) return null;
  return Annotation(a.type, a.start, a.end, left);
}

/// Takes out the marks [gone], and places of a reader at which nothing is left. The others stand in the
/// order of the text, whenever they were written.
void _drop(PackBuilder out, Set<int> gone) {
  final kept = [
    for (final (i, a) in out.annotations.indexed)
      if (!gone.contains(i)) a,
  ];
  bool isOwn(Annotation a) => a.type == 'reading' && a.data[ownMark] != null;
  final used = {
    for (final a in kept)
      if (isOwn(a) && a.data['shown'] == null) a.data['app'],
  };
  final own = [
    for (final (i, a) in kept.indexed)
      if (isOwn(a) && (a.data['shown'] == null || used.contains(a.data['app']))) (i, a),
  ]..sort((a, b) => a.$2.start != b.$2.start ? a.$2.start - b.$2.start : a.$1 - b.$1);
  final sorted = <Annotation>[];
  var next = 0;
  for (final a in kept) {
    if (isOwn(a)) continue;
    while (next < own.length && own[next].$2.start < a.start) {
      sorted.add(own[next++].$2);
    }
    sorted.add(a);
  }
  sorted.addAll([for (final (_, a) in own.skip(next)) a]);
  // Where the reader's readings are gone, their order is too.
  sorted.removeWhere((a) {
    final app = a.data['app'];
    return a.type == descentMark && app != null && app.startsWith('own') && !used.contains(app);
  });
  out.annotations
    ..clear()
    ..addAll(sorted);
}

/// A copy of [pack] in which the reader has said nothing about [states], at [place] or anywhere.
///
/// Witnesses are gone with their last reading, but at a [place] only those that have nothing but a sign.
Uint8List withoutReadings(Pack pack, Iterable<String> states, {ReadingPlace? place}) {
  final out = PackBuilder.from(pack), gone = <int>{};
  for (final (i, a) in out.annotations.indexed) {
    if (a.type != 'reading' || place != null && !place.holds(a)) continue;
    final left = _without(a, states);
    left == null ? gone.add(i) : out.annotations[i] = left;
  }
  _drop(out, gone);
  final named = {
    for (final a in out.annotations)
      if (a.type == 'reading')
        for (final key in const ['wit', 'source']) ...(a.data[key] ?? '').split(' '),
  };
  // A sign of which nothing else is known is not worth keeping.
  bool isBare(TextState s) =>
      !s.collated && s.name == null && s.siglum == null && s.kind == StateKind.witness;
  final bases = {for (final s in out.states) s.base};
  out.states.removeWhere(
    (s) =>
        states.contains(s.id) &&
        !named.contains(s.id) &&
        !bases.contains(s.id) &&
        (place == null || isBare(s)),
  );
  return out.build();
}

/// A copy of [pack] in which a reader says which readings of [place] arose from which: pairs of a reading and
/// the older one. An empty list leaves the order open, and null takes back what the reader said.
///
/// What the edition says about it stays in the pack, but does not count.
Uint8List withDescent(Pack pack, VariationPlace place, List<(String, String)>? order) {
  final out = PackBuilder.from(pack);
  _setDescent(out, place, order);
  return out.build();
}

void _setDescent(PackBuilder out, VariationPlace place, List<(String, String)>? order) {
  final group = place.group;
  if (group == null) throw ArgumentError('Nothing can be said about the order of these readings');
  final words = {
    for (final r in place.readings)
      if (r.isText) r.text,
  };
  final older = <String, Set<String>>{};
  for (final (young, old) in order ?? const <(String, String)>[]) {
    for (final w in [young, old]) {
      if (!words.contains(w)) throw FormatException('No witness reads "$w" there');
    }
    (older[young] ??= {}).add(old);
  }
  bool leadsBack(String from, String to, Set<String> seen) =>
      from == to || seen.add(from) && (older[from] ?? const {}).any((o) => leadsBack(o, to, seen));
  for (final MapEntry(key: young, value: from) in older.entries) {
    if (from.any((o) => leadsBack(o, young, {}))) {
      throw FormatException('"$young" would have arisen from itself');
    }
  }
  out.annotations.removeWhere((a) => a.type == descentMark && a.data['app'] == group);
  if (order != null) {
    out.annotations.add(
      Annotation(descentMark, place.start, place.end, {
        'app': group,
        'order': jsonEncode([
          for (final (young, old) in order) [young, old],
        ]),
        ownMark: DateTime.now().toUtc().toIso8601String(),
      }),
    );
  }
}

/// What a reader said about the order of the readings of [place], in the form of [withDescent]. Null if nothing.
List<(String, String)>? ownDescent(Pack pack, VariationPlace place) {
  final mark = pack.annotations
      .where((a) => a.type == descentMark && a.data['app'] == place.group)
      .lastOrNull;
  if (mark == null || place.group == null) return null;
  return [
    for (final pair in jsonDecode(mark.data['order'] ?? '[]') as List)
      if (pair case [final String young, final String old]) (young, old),
  ];
}

/// Whether a reader has added readings to [pack], or said which arose from which.
bool hasOwnReadings(Pack pack) => pack.annotations.any(
  (a) => (a.type == 'reading' || a.type == descentMark) && a.data[ownMark] != null,
);

/// The readings that [witness] has where it differs from [base], another text of the same work.
///
/// Before its first word and after its last one, whole passages are lost in it. What it lacks between them
/// it leaves out. Differences of spelling only count with [spelling].
List<OwnReading> readingsOf(Pack base, Pack witness, String sign, {bool spelling = true}) {
  final report = collateWitnesses(base, witness, checkPunctuation: false);
  return ownReadingsIn(base, report, sign, spelling: spelling);
}

/// [readingsOf] from a comparison that is done already.
List<OwnReading> ownReadingsIn(
  Pack base,
  CollationReport report,
  String sign, {
  bool spelling = true,
}) {
  final flags = [
    for (final f in report.flags)
      if (f.kind != CollationKind.punctuation && f.words != null) f,
  ];
  final empty = {
    for (var p = 0; p < base.passageCount; p++)
      if (base.start(p) == base.end(p)) base.refs[p]: p,
  };
  final out = <OwnReading>[], states = [sign];
  // Words that are left out one after the other are one stretch, also beyond a chapter.
  final left = <(int, int)>[];
  for (final f in flags) {
    final (:start, :end, :behind) = f.words!;
    switch (f.kind) {
      case CollationKind.omission:
        left.isNotEmpty && _next(base, left.last.$2) == start
            ? left.last = (left.last.$1, end)
            : left.add((start, end));
      case CollationKind.insertion:
        out.add(
          OwnReading(
            switch (empty[f.witnessRef]) {
              final p? => ReadingPlace.within(base, p),
              _ when behind => ReadingPlace.behind(base, start),
              _ => ReadingPlace.before(start),
            },
            f.witnessText,
            states,
          ),
        );
      case CollationKind.spelling when !spelling:
        break;
      case _:
        out.add(
          OwnReading(
            ReadingPlace.of(start, end),
            f.witnessText,
            states,
            kind: f.kind == CollationKind.spelling ? 'spelling' : null,
          ),
        );
    }
  }
  final first = _next(base, 0), last = base.tokenCount;
  for (final (start, end) in left) {
    var from = start, to = end;
    if (start == first || _next(base, end) == last) {
      // The passages that are lost as a whole, and the rest of one that begins or ends in the middle.
      out.add(OwnReading(ReadingPlace.of(from, to), '', states, kind: NoReading.missing));
      continue;
    }
    while (from < end) {
      // Each passage on its own, so that it can be read there.
      to = base.end(base.passageOf(from));
      if (to > end) to = end;
      out.add(OwnReading(ReadingPlace.of(from, to), '', states));
      from = _next(base, to);
    }
  }
  return out..sort((a, b) => a.place.start - b.place.start);
}

/// The first word from [token] on that counts in a comparison.
int _next(Pack pack, int token) {
  final text = pack.layer('text')!;
  var t = token;
  while (t < pack.tokenCount && !_letters.hasMatch(text.value(t))) {
    t++;
  }
  return t;
}

final _letters = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// The readings that a reader added to [old], in a newer version [pack] of the same text, and how many
/// could not be kept because their words are not there any more. Null if there is nothing to keep.
({Uint8List bytes, int kept, int lost})? keepOwnReadings(Pack old, Pack pack) {
  final own = [
    for (final a in old.annotations)
      if (a.type == 'reading' && a.data[ownMark] != null && a.data['shown'] == null) a,
  ];
  final orders = [
    for (final a in old.annotations)
      if (a.type == descentMark) a,
  ];
  if (own.isEmpty && orders.isEmpty || hasOwnReadings(pack)) return null;
  final passages = {for (var p = 0; p < pack.passageCount; p++) pack.refs[p]: p};
  final readings = <OwnReading>[];
  var lost = 0;
  // Where a passage begins now, if it has not changed.
  int? moved(int p, int end) {
    final now = passages[old.refs[p]];
    return now == null ||
            end > old.end(p) ||
            old.passageText(p) != pack.passageText(now) ||
            old.end(p) - old.start(p) != pack.end(now) - pack.start(now)
        ? null
        : pack.start(now);
  }

  for (final a in own) {
    final p = old.emptyPassage(a.data['in']) ?? old.passageOf(a.start);
    final from = a.start - old.start(p), to = a.end - old.start(p);
    final start = moved(p, a.end);
    if (start == null) {
      lost++;
      continue;
    }
    final now = passages[old.refs[p]]!;
    final place = switch (a.data['at']) {
      _ when a.data['in'] != null => ReadingPlace.within(pack, now),
      null => ReadingPlace.of(start + from, start + to),
      '0' => ReadingPlace.before(start + from),
      _ => ReadingPlace.behind(pack, start + from),
    };
    readings.add(
      OwnReading(
        place,
        a.data['text'] ?? '',
        [
          for (final key in const ['wit', 'source'])
            for (final s in (a.data[key] ?? '').split(' '))
              if (s.isNotEmpty) s,
        ],
        kind: a.data['kind'],
        note: a.data['note'] ?? '',
        by: a.data['by'] ?? '',
      ),
    );
  }
  final known = {for (final s in pack.states) s.id};
  var bytes = withReadings(
    pack,
    readings,
    states: [
      for (final s in old.states)
        if (!known.contains(s.id)) s,
    ],
  );
  var kept = readings.length;
  if (orders.isNotEmpty) {
    final next = Pack.open(bytes), out = PackBuilder.from(next);
    final before = {for (final p in TextStates.of(old).places) ?p.group: p};
    final after = <(int, int), List<VariationPlace>>{};
    for (final p in TextStates.of(next).places) {
      if (p.group != null) (after[(p.start, p.end)] ??= []).add(p);
    }
    for (final a in orders) {
      final place = before[a.data['app']];
      final p = place?.passage ?? old.passageOf(a.start), start = moved(p, a.end);
      final order = place == null ? null : ownDescent(old, place);
      final words = {
        for (final (young, from) in order ?? const <(String, String)>[]) ...[young, from],
      };
      final same = start == null || order == null
          ? null
          : after[(start + a.start - old.start(p), start + a.end - old.start(p))]
                ?.where(
                  (o) =>
                      o.from == place!.from &&
                      o.to == place.to &&
                      words.every((w) => o.readings.any((r) => r.isText && r.text == w)),
                )
                .firstOrNull;
      if (same == null) {
        lost++;
      } else {
        _setDescent(out, same, order);
        kept++;
      }
    }
    bytes = out.build();
  }
  return (bytes: bytes, kept: kept, lost: lost);
}
