part of 'pack.dart';

/// What a [TextState] is.
enum StateKind {
  /// A manuscript, a print or a translation that has the text.
  witness,

  /// One hand in a witness: the first scribe or a corrector.
  hand,

  /// A stage in the making of a text: a draft, a campaign of revision.
  stage,

  /// A person or an edition that proposes a reading.
  editor,
}

/// One shape in which a text exists or existed.
///
/// A manuscript, the corrector of a manuscript, the second draft of a novel and the edition
/// of a scholar have in common that each has a text of its own, which is the same as that of
/// the others except at some [VariationPlace]s. So they are the same thing here.
class TextState {
  const TextState(
    this.id, {
    this.kind = StateKind.witness,
    this.name,
    this.siglum,
    this.base,
    this.collated = false,
    this.sourceLinks = const [],
  });

  /// What the readings call it: `M`, `01C1`, `corrector2`.
  final String id;
  final StateKind kind;

  /// What it is in words, and the sign that the edition prints if that is not the [id].
  final String? name, siglum;

  /// The state that it changes. Where nothing is said about this one, it has the text of that: a
  /// corrector that of the scribe, a second draft that of the first.
  final String? base;

  /// Whether its whole text was compared with the edition. Then it has the words of the edition wherever
  /// nothing is said about it.
  final bool collated;

  /// External source references attached to the witness or editor in the edition header.
  final List<String> sourceLinks;

  String get sign => siglum ?? id;

  static final _letterOrNumber = RegExp(r'[\p{L}\p{N}]', unicode: true);

  static bool _startsWithSign(String name, String sign) {
    if (!name.startsWith(sign)) return false;
    if (name.length == sign.length) return true;
    final next = name.codeUnitAt(sign.length);
    if (next < 0x80) {
      final isAsciiAlnum =
          (next >= 0x30 && next <= 0x39) ||
          (next >= 0x41 && next <= 0x5A) ||
          (next >= 0x61 && next <= 0x7A);
      return !isAsciiAlnum;
    }
    return _letterOrNumber.matchAsPrefix(name, sign.length) == null;
  }

  /// Sign and name in one line: `M · Codex Mediceus`. Some names begin with the sign.
  String get label => switch (name) {
    null => sign,
    final name when _startsWithSign(name, sign) => name,
    final name => '$sign · $name',
  };

  Map<String, Object?> toJson() => {
    'id': id,
    if (kind != StateKind.witness) 'kind': kind.name,
    'name': ?name,
    'siglum': ?siglum,
    'base': ?base,
    if (collated) 'collated': true,
    if (sourceLinks.isNotEmpty) 'sourceLinks': sourceLinks,
  };

  static TextState fromJson(Map<String, Object?> j) => TextState(
    j['id']! as String,
    // A kind of a later version is a witness for us.
    kind: StateKind.values.asNameMap()[j['kind']] ?? StateKind.witness,
    name: j['name'] as String?,
    siglum: j['siglum'] as String?,
    base: j['base'] as String?,
    collated: j['collated'] == true,
    sourceLinks: (j['sourceLinks'] as List?)?.cast<String>() ?? const [],
  );
}

/// Kinds of readings that say nothing about the words of their witnesses.
abstract final class NoReading {
  /// The page is lost or cannot be read.
  static const missing = 'missing';

  /// The witness could stand for several readings.
  static const unclear = 'unclear';
}

/// Marks a reading that a reader added, and says when.
const ownMark = 'own';

/// The type of the mark in which a reader says which readings of a place arose from which. The edition may say
/// something else, which stays in its own marks.
const descentMark = 'descent';

/// What some states have at a [VariationPlace].
class VariantReading {
  const VariantReading(this.text, this.states, {this.shown = false, this.data = const {}});

  /// The words, or nothing where they are left out.
  final String text;
  final Set<String> states;

  /// Whether it stands in the text of the edition.
  final bool shown;

  /// What else is known: `kind`, `cause`, `by`, `cert`, `note`, `parent`. An empty `parent` means that
  /// somebody has thought about it, and leaves it open.
  final Map<String, String> data;

  /// Whether a reader added it, and not the edition.
  bool get isOwn => data[ownMark] != null;

  bool get isMissing => data['kind'] == NoReading.missing;

  /// Whether we know the words that its states have here.
  bool get isText => !isMissing && data['kind'] != NoReading.unclear;

  /// The names of the readings from which this one arose, in the view of the edition.
  List<String> get parents => _split(data['parent']);

  static List<String> _split(String? names) => [...?names?.split(' ').where((n) => n.isNotEmpty)];
}

/// A stretch of the text where its states differ.
class VariationPlace {
  const VariationPlace(
    this.start,
    this.end,
    this.readings, {
    this.from,
    this.to,
    this.passage,
    this.loose = false,
    this.marked = false,
    this.group,
  });

  /// Token positions; both are the same where the text has nothing and others have something.
  final int start, end;

  /// Characters after the beginning of [start], where the place does not begin or end with a word.
  final int? from, to;

  /// The passage, if there are no words in it from which one could tell.
  final int? passage;

  /// Whether the edition does not say which of its words the readings replace.
  final bool loose;

  /// Whether deletions and additions in the text say it, and not an apparatus.
  final bool marked;

  /// What the marks of its readings have in common, so that more can be said about it. Null if it comes from
  /// other marks.
  final String? group;
  final List<VariantReading> readings;

  /// Pairs of a reading and an older one from which it arose, as the edition or a reader says.
  List<(String, String)> get order {
    final byKey = {for (final r in readings) ?r.data['key']: r};
    return [
      for (final r in readings)
        for (final name in r.parents)
          if (byKey[name] case final old? when old.isText && r.isText && old != r)
            (r.text, old.text),
    ];
  }

  /// The words of [pack] that stand here.
  String wordsOf(Pack pack) {
    if (end <= start) return '';
    final text = pack.text(start, end), last = pack._textLayer!.value(end - 1);
    final whole = text.lastIndexOf(last) + last.length;
    final first = (from ?? 0).clamp(0, whole);
    return text.substring(first, (to ?? whole).clamp(first, whole));
  }

  /// [wordsOf], but where half a book is lost only the first and last ones, as in print.
  String lemmaOf(Pack pack) => end - start <= 60
      ? wordsOf(pack)
      : '${VariationPlace(start, start + 3, const [], from: from).wordsOf(pack)} … '
            '${VariationPlace(end - 3, end, const []).wordsOf(pack)}';
}

/// How we know the words of a state at some place.
enum StateBasis {
  /// The edition notes nothing here, so all have its text, as far as it tells.
  common,

  /// The edition names the state for these words.
  attested,

  /// It names the state that this one changes, or the first hand of this one.
  inherited,

  /// The states differ here, and nothing is said about this one. The words are those of the edition.
  unrecorded,

  /// The state has a gap here, or what it has cannot be told.
  lacking,
}

/// A stretch of the text of one state. [at] is its place among the characters of the passage, with what stands
/// before the first word, if the words are those of the edition.
typedef StateRun = ({String text, StateBasis basis, VariationPlace? place, int? at});

/// A text that some states have in common.
typedef TextVersion = ({String text, List<String> states, List<StateRun> runs});

/// The states of a text and the places where they differ: what a critical apparatus says, and
/// what the deletions and additions in a draft say.
class TextStates {
  TextStates(Iterable<TextState> states, this.places) : states = {for (final s in states) s.id: s} {
    // Who is only named at a reading is a state as well.
    for (final p in places) {
      for (final r in p.readings) {
        for (final id in r.states) {
          if (id != rest) this.states[id] ??= TextState(id);
        }
      }
    }
    for (final s in this.states.values) {
      if (s.base case final base?) (_changed[base] ??= []).add(s);
    }
  }

  /// Stands for all witnesses that a place does not name.
  static const rest = '..';

  /// The state before all changes, and the one after them, in a text with deletions and additions.
  static const first = 'first', last = 'last';

  final Map<String, TextState> states;

  /// In the order of the text.
  final List<VariationPlace> places;
  final _changed = <String, List<TextState>>{};

  /// Reads the states and places of [pack].
  ///
  /// In an apparatus without its text, the readings stand at the entries. So there are no states.
  factory TextStates.of(Pack pack) => _known[pack] ??= pack.info.references == 'commentary'
      ? TextStates(const [], const [])
      : _statesOf(pack);

  /// Whether there may be states in [pack]. Which ones, it takes longer to find.
  static bool mayBeIn(Pack pack) => _mayBeIn[pack] ??=
      pack.info.references != 'commentary' &&
      (pack.states.isNotEmpty ||
          pack.annotations.any(
            (a) =>
                const {'reading', 'added'}.contains(a.type) ||
                a.type == 'deleted' && !isStruckOut(a),
          ));

  /// Whether [passage] of [pack] has any apparatus annotations that can
  /// produce a [VariationPlace]. Avoids building full-pack [TextStates.of]
  /// when inspecting passages without variants.
  static bool hasPassageVariations(Pack pack, int passage) {
    if (!mayBeIn(pack)) return false;
    bool isVariant(Annotation a) =>
        a.type == 'reading' || a.type == 'added' || (a.type == 'deleted' && !isStruckOut(a));
    for (final a in pack.annotationsOf(passage)) {
      if (isVariant(a)) return true;
    }
    // A point annotation at the boundary between [passage] and [passage + 1]
    // may be indexed on [passage + 1] while belonging to the end of [passage].
    if (passage + 1 < pack.passageCount) {
      final end = pack.end(passage);
      for (final a in pack.annotationsOf(passage + 1)) {
        if (a.start == end && a.end == end && isVariant(a)) return true;
      }
    }
    return false;
  }

  /// It takes a moment to find them in a long text, and a page may ask often.
  static final _known = Expando<TextStates>();
  static final _mayBeIn = Expando<bool>();

  /// What [state] has at [place], and how we know it.
  (VariantReading?, StateBasis) readingOf(String state, VariationPlace place) {
    VariantReading? named(String id) =>
        place.readings.where((r) => r.isText && r.states.contains(id)).firstOrNull ??
        place.readings.where((r) => r.states.contains(id)).firstOrNull;
    (VariantReading?, StateBasis) known(VariantReading r, StateBasis basis) =>
        (r, r.isText ? basis : StateBasis.lacking);

    if (named(state) case final r?) return known(r, StateBasis.attested);
    // `M` where the edition has `Mac` and `Mc`: the scribe wrote the text of `M`.
    for (final hand in _changed[state] ?? const <TextState>[]) {
      if (_firstHand.hasMatch(hand.sign) || _firstHand.hasMatch(hand.id)) {
        if (named(hand.id) case final r?) return known(r, StateBasis.inherited);
      }
    }
    final seen = {state};
    for (var id = states[state]?.base; id != null && seen.add(id); id = states[id]?.base) {
      if (named(id) case final r?) return known(r, StateBasis.inherited);
      for (final hand in _changed[id]!) {
        if (hand.id != state && (_firstHand.hasMatch(hand.sign) || _firstHand.hasMatch(hand.id))) {
          if (named(hand.id) case final r?) return known(r, StateBasis.inherited);
        }
      }
    }
    // An editor who is not named has said nothing.
    if (states[state]?.kind != StateKind.editor) {
      if (named(rest) case final r?) return known(r, StateBasis.attested);
    }
    if (seen.any((id) => states[id]?.collated ?? false) ||
        // Where one has a gap and nobody has other words, the others do not differ. But if the edition names
        // those that have its words, it does not speak of the others.
        place.readings.every((r) => r.shown && r.states.isEmpty || !r.isText)) {
      return (null, StateBasis.common);
    }
    return (null, StateBasis.unrecorded);
  }

  /// The states that have the words of the edition at [place] without being named there, since all in which they
  /// differ from it is known, and they do not at any place that overlaps with this one.
  Iterable<String> silentAt(VariationPlace place) sync* {
    if (place.loose) return;
    for (final s in states.values) {
      final line = <String>{};
      for (TextState? o = s; o != null && line.add(o.id); o = states[o.base]) {}
      if (!line.any((id) => states[id]?.collated ?? false)) continue;
      if (readingOf(s.id, place) != (null, StateBasis.common)) continue;
      if (!line.any((id) => _differsNear(id, place))) yield s.id;
    }
  }

  /// Whether the edition names [state] for other words than its own at a place that overlaps with [place].
  bool _differsNear(String state, VariationPlace place) {
    final spans = _own[state] ??= () {
      final out = [
        for (final p in places)
          if (!p.loose && p.readings.any((r) => !r.shown && r.states.contains(state))) _span(p),
      ]..sort((a, b) => a.$1 - b.$1);
      // How far those up to here reach, so that the first that can overlap is found at once.
      var reach = 0;
      return [for (final (from, to) in out) (from, to, reach = max(reach, to))];
    }();
    final (from, to) = _span(place);
    var low = 0, high = spans.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      spans[middle].$3 < from ? low = middle + 1 : high = middle;
    }
    for (var i = low; i < spans.length && spans[i].$1 <= to; i++) {
      final (a, b, _) = spans[i];
      if (a < to && from < b || a == from && b == to) return true;
    }
    return false;
  }

  final _own = <String, List<(int, int, int)>>{};

  /// Where [p] begins and ends, counted in halves: a word takes two, and what is added stands between them.
  static (int, int) _span(VariationPlace p) {
    if (p.end > p.start) return (2 * p.start, 2 * p.end);
    final at = 2 * p.start + ((p.from ?? 0) > 0 ? 2 : 0);
    return (at, at);
  }

  static final _firstHand = RegExp(r'(?:\*|ac|a\.c\.)$');

  /// How often each state is named, those that are named most often first.
  Map<String, int> get mentions {
    final out = {for (final id in states.keys) id: 0};
    for (final p in places) {
      for (final id in {for (final r in p.readings) ...r.states}) {
        if (id != rest) out.update(id, (n) => n + 1);
      }
    }
    return Map.fromEntries(out.entries.toList()..sort((a, b) => b.value - a.value));
  }

  /// The text that [state] has in a passage of [pack].
  ///
  /// It never pretends to know more than the edition says: see [StateBasis.unrecorded].
  List<StateRun> textOf(Pack pack, int passage, String state) {
    final start = pack.start(passage), end = pack.end(passage);
    final written = StringBuffer(pack.lead(passage)), at = <int>[], ends = <int>[];
    final words = pack._textLayer!, after = pack._afterLayer!;
    for (var t = start; t < end; t++) {
      at.add(written.length);
      written.write(words.value(t));
      ends.add(written.length);
      written.write(after.value(t));
    }
    final text = '$written';
    // Where a place begins and ends among the characters.
    (int, int) within(VariationPlace p) {
      if (p.start >= end) return (text.trimRight().length, text.trimRight().length);
      // It can have begun in the passage before.
      if (p.start < start) return (0, ends[(p.end - 1).clamp(start, end - 1) - start]);
      final word = at[p.start - start];
      final from = (word + (p.from ?? 0)).clamp(0, text.length);
      final to = switch (p.to) {
        final to? when p.end <= end => (word + to).clamp(from, text.length),
        _ => p.end > p.start ? ends[(p.end - 1).clamp(start, end - 1) - start] : from,
      };
      return (from, to);
    }

    final here = [
      for (final (i, p) in _placesIn(pack, passage).indexed)
        if (!p.loose) (place: p, at: within(p), order: i),
    ];
    bool isPoint((int, int) at) => at.$1 == at.$2;
    here.sort((a, b) {
      final first = a.at.$1 - b.at.$1;
      if (first != 0) return first;
      // Words that were deleted before others come before them, and a place before those in it.
      if (isPoint(a.at) != isPoint(b.at)) return isPoint(a.at) ? -1 : 1;
      final wider = b.at.$2 - a.at.$2;
      return wider != 0 ? wider : a.order - b.order;
    });
    final out = <StateRun>[];
    var done = 0;
    void common(int to) {
      if (to > done) {
        out.add((text: text.substring(done, to), basis: StateBasis.common, place: null, at: done));
        done = to;
      }
    }

    for (final (:place, at: (from, to), order: _) in here) {
      // Inside words that this state does not have.
      if (from < done) continue;
      final (reading, basis) = readingOf(state, place);
      final own = switch (basis) {
        StateBasis.unrecorded => null,
        StateBasis.lacking => '',
        _ => reading == null || reading.shown ? null : _partIn(place, reading.text, start, end),
      };
      // Nothing is said here. Another place can begin in this one and go beyond it.
      if (own == null && basis == StateBasis.common) continue;
      if (own == null) {
        // The text of the edition, in which there may be other places.
        final inner = here.any(
          (o) =>
              o.place != place &&
              o.at.$1 >= from &&
              o.at.$2 <= to &&
              // What is added at its edge does not cut it.
              !(isPoint(o.at) && (o.at.$1 == from || o.at.$1 == to)),
        );
        if (inner || to == from) continue;
        common(from);
        out.add((text: text.substring(from, to), basis: basis, place: place, at: from));
        done = to;
        continue;
      }
      common(from);
      final joins = reading?.data['joins'] ?? '';
      final before = out.where((r) => r.text.isNotEmpty).lastOrNull?.text ?? '';
      final apart = to == from && own.isNotEmpty;
      out.add((
        text: [
          if (apart && !joins.contains('<') && before.isNotEmpty && !_blankEnd.hasMatch(before))
            ' ',
          own,
          if (apart &&
              !joins.contains('>') &&
              from < text.length &&
              !_blankStart.hasMatch(text.substring(from)))
            ' ',
        ].join(),
        basis: basis,
        place: place,
        at: null,
      ));
      done = to;
    }
    common(text.length);
    return out;
  }

  /// The texts that a passage of [pack] has in the states that are named there, the one that most have first.
  ///
  /// States stand together if they have the same words, are silent at the same places and have the same gaps.
  List<TextVersion> versionsOf(Pack pack, int passage) {
    final named = {
      for (final p in _placesIn(pack, passage))
        if (!p.loose)
          for (final r in p.readings) ...r.states,
    }..remove(rest);
    final found = <String, TextVersion>{};
    for (final id in named) {
      final runs = textOf(pack, passage, id), text = markedStateText(runs);
      (found[text] ??= (text: text, states: [], runs: runs)).states.add(id);
    }
    final all = found.values.toList();
    final order = {for (final (i, v) in all.indexed) v: i};
    return all..sort((a, b) {
      final more = b.states.length - a.states.length;
      return more != 0 ? more : order[a]! - order[b]!;
    });
  }

  /// What of [text], which a state has at [place], belongs to the passage from [start] to [end]. If it
  /// has as many words as the edition, each stands for one; else all are where the place begins.
  static String _partIn(VariationPlace place, String text, int start, int end) {
    if (place.start >= start && place.end <= end || place.end <= place.start) return text;
    final words = text.split(' ');
    if (words.length != place.end - place.start) return place.start >= start ? text : '';
    return [
      for (final (i, w) in words.indexed)
        if (place.start + i >= start && place.start + i < end) w,
    ].join(' ');
  }

  static final _blankEnd = RegExp(r'[\s([{«„“]$'), _blankStart = RegExp(r'^[\s.,;:!?·)\]}»]');

  late final _starts = Int32List.fromList([for (final p in places) p.start]);

  /// How many words the longest place has: one can begin in the passage before.
  late final int _reach = [0, for (final p in places) p.end - p.start].reduce(max);

  /// The variation places belonging to [passage], using binary search over [places].
  Iterable<VariationPlace> placesIn(Pack pack, int passage) => _placesIn(pack, passage);

  /// The places of a passage, for which [places] must be in order.
  Iterable<VariationPlace> _placesIn(Pack pack, int passage) sync* {
    final start = pack.start(passage), end = pack.end(passage);
    var low = 0, high = places.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      _starts[middle] < start - _reach ? low = middle + 1 : high = middle;
    }
    for (var i = low; i < places.length && places[i].start <= end; i++) {
      final p = places[i];
      final here = p.passage != null
          ? p.passage == passage
          : p.end == p.start && p.from == null
          // Between two passages, a point belongs to the end of the earlier one.
          ? p.start > start || passage == 0
          : p.start < end && (p.start >= start || p.end > start);
      if (here) yield p;
    }
  }
}

final _stateSpaces = RegExp(r'\s+');

/// The words of [runs] one after the other, with single spaces.
String stateText(Iterable<StateRun> runs) =>
    runs.map((r) => r.text).join().replaceAll(_stateSpaces, ' ').trim();

/// [stateText] with signs: `⟨?words⟩` where the edition does not say what the state has, `⟨…⟩` for a gap.
String markedStateText(Iterable<StateRun> runs) => stateText([
  for (final r in runs)
    (
      text: switch (r.basis) {
        StateBasis.unrecorded => '⟨?${r.text}⟩',
        StateBasis.lacking => ' ⟨…⟩ ',
        _ => r.text,
      },
      basis: r.basis,
      place: r.place,
      at: r.at,
    ),
]);

TextStates _statesOf(Pack pack) {
  final places = <VariationPlace>[];
  final groups = <String, List<Annotation>>{};
  final changes = <Annotation>[];
  final orders = <String, String>{};
  for (final a in pack.annotations) {
    if (a.type == descentMark) {
      orders[a.data['app'] ?? ''] = a.data['order'] ?? '';
    } else if (a.type == 'reading') {
      // Editions without numbered places have one at the same words.
      final own = a.data['position'] ?? a.data['unit'] ?? '';
      (groups[a.data['app'] ?? '${a.start}-${a.end}-$own'] ??= []).add(a);
    } else if (a.type == 'deleted' && a.data['kind'] == surplus) {
      // In a place with readings, those say who has the words.
      if (a.data['app'] != null) continue;
      // An editor holds these to be spurious, but they are in the text of all.
      if (isStruckOut(a)) continue;
      places.add(
        _place(pack, a, [
          const VariantReading('', {}, shown: true),
          VariantReading(a.data['text'] ?? '', const {TextStates.rest}, data: a.data),
        ], marked: true),
      );
    } else if (a.type == 'deleted' || a.type == 'added') {
      changes.add(a);
    }
  }
  final step = pack.layer('step');
  for (final MapEntry(key: name, value: group) in groups.entries) {
    final a = group.first;
    final readings = [
      for (final r in group)
        VariantReading(
          _wordsOf(r),
          {
            ..._sigla(r.data['wit']),
            ...VariantReading._split(r.data['source']),
            ?r.data['witness'],
          },
          shown: r.data['shown'] != null || r.data['kind'] == 'base',
          data: r.data,
        ),
    ];
    final row = a.data['position'];
    if (row != null && a.data['kind'] == 'additional') {
      // STEP: a word that is not in the text, with the word before it, or the first of a verse.
      final before = (step?.value(a.start) ?? '').compareTo(row) > 0;
      places.add(
        VariationPlace(
          a.start,
          a.start,
          _ordered([const VariantReading('', {}, shown: true), ...readings], orders[name]),
          from: before ? 0 : pack.text(a.start, a.start + 1).length,
          group: name,
        ),
      );
      continue;
    }
    // What a reader has found stands above what the edition says of the same witness.
    final found = {
      for (final r in readings)
        if (r.isOwn) ...r.states,
    };
    if (found.isNotEmpty) {
      for (final r in readings) {
        if (!r.isOwn) r.states.removeAll(found);
      }
      // One of these can be that a witness has the words of the edition.
      if (readings.where((r) => r.shown).firstOrNull case final shown?) {
        for (final r in [...readings]) {
          if (!r.isOwn || r.shown || !r.isText || r.text != shown.text) continue;
          shown.states.addAll(r.states);
          readings.remove(r);
        }
      }
    }
    if (row != null) {
      // STEP: an edition with another spelling of the word is also among those that have the word.
      final others = {
        for (final r in readings)
          if (!r.shown) ...r.states,
      };
      for (final r in readings) {
        if (r.shown) r.states.removeAll(others);
      }
    }
    places.add(_place(pack, a, _ordered(_filled(pack, a, readings), orders[name]), group: name));
  }
  if (pack.layer(_editionsLayer) case final editions?) _addSupport(pack, editions, places);
  final states = [...pack.states];
  if (changes.isNotEmpty) _addChanges(changes, states, places, pack);
  final order = [for (final (i, p) in places.indexed) (i, p)]
    ..sort((a, b) {
      final c = a.$2.start - b.$2.start;
      return c != 0 ? c : a.$1 - b.$1;
    });
  return TextStates(states, [for (final (_, p) in order) p]);
}

/// The layer in which STEP says for each word which editions have it.
const _editionsLayer = 'editions';

/// Adds the words that not all editions have, and about which there is no reading. What the others
/// have there is not said, so for them it is [StateBasis.unrecorded].
void _addSupport(Pack pack, Layer editions, List<VariationPlace> places) {
  final known = {
    for (final p in places)
      if (p.end > p.start) p.start,
  };
  final sets = <String, Set<String>>{};
  Set<String> of(int t) => sets[editions.value(t)] ??= {..._sigla(editions.value(t))};
  // Some are named only where they are remarkable, such as a single manuscript.
  final counts = <String, int>{};
  for (var t = 0; t < pack.tokenCount; t++) {
    for (final id in of(t)) {
      counts.update(id, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final all = [
    for (final MapEntry(:key, :value) in counts.entries)
      if (value * 2 > pack.tokenCount) key,
  ];
  for (var t = 0; t < pack.tokenCount; t++) {
    final own = of(t);
    if (own.isEmpty || all.every(own.contains) || known.contains(t)) continue;
    places.add(VariationPlace(t, t + 1, [VariantReading(pack.text(t, t + 1), own, shown: true)]));
  }
}

/// Puts words of the text for the `…` in [readings], as in `Βόες … Βόες ] Βοὸζ … Βοὸζ`.
List<VariantReading> _filled(Pack pack, Annotation a, List<VariantReading> readings) {
  final lemma = readings.where((r) => r.shown).firstOrNull?.text;
  if (lemma == null || !lemma.contains(_between)) return readings;
  final language = pack.info.language;
  String form(String w) => fold(w, language).replaceAll(_noLetters, '');
  List<String> formsOf(String s) => [
    for (final w in s.split(' '))
      if (form(w) case final f when f.isNotEmpty) f,
  ];
  final words = [for (var t = a.start; t < a.end; t++) form(pack.text(t, t + 1))];
  final gaps = <String>[];
  var from = 0, before = 0;
  for (final (i, part) in lemma.split(_between).indexed) {
    final own = formsOf(part);
    var at = from;
    while (at + own.length <= words.length &&
        [for (final (k, w) in own.indexed) words[at + k] == w].contains(false)) {
      at++;
    }
    if (own.isEmpty || at + own.length > words.length) return readings;
    if (i > 0) gaps.add(at > before ? pack.text(a.start + before, a.start + at) : '');
    before = from = at + own.length;
  }
  return [
    for (final r in readings)
      if (r.text.split(_between) case final parts when parts.length == gaps.length + 1)
        VariantReading(
          [
            for (final (i, part) in parts.indexed) ...[if (i > 0) gaps[i - 1], part.trim()],
          ].where((s) => s.isNotEmpty).join(' '),
          r.states,
          shown: r.shown,
          data: r.data,
        )
      else
        r,
  ];
}

final _between = RegExp('…'), _noLetters = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// The kind of a deletion that is that of an editor: the witnesses have the words.
const surplus = 'surplus';

/// Whether [a] marks words that the editor holds to be spurious but leaves in the text.
bool isStruckOut(Annotation a) =>
    a.type == 'deleted' && a.data['kind'] == surplus && a.end > a.start;

/// The kind of a reading that is damage: an error of the digital text that we took, which is mended here.
const damaged = 'damaged';

/// The words of a reading. STEP has their meaning and analysis after them, and the SBL edition a
/// dash where there are none.
String _wordsOf(Annotation a) {
  final text = a.data['text'] ?? '';
  if (text == '–') return '';
  return a.data['position'] == null ? text : text.split(_afterWords).first.trim();
}

final _afterWords = RegExp(r' \(| - G\d');

VariationPlace _place(
  Pack pack,
  Annotation a,
  List<VariantReading> readings, {
  bool marked = false,
  String? group,
}) {
  int? number(String key) => int.tryParse(a.data[key] ?? '');
  return VariationPlace(
    a.start,
    a.end,
    readings,
    from: number(a.end > a.start ? 'from' : 'at'),
    to: number('to'),
    passage: a.end > a.start ? null : pack.emptyPassage(a.data['in'] ?? a.data['sourceRef']),
    loose: a.data['loose'] != null,
    marked: marked,
    group: group,
  );
}

/// [readings] with what a reader says about their [order]: pairs of a reading and the one from which it arose.
List<VariantReading> _ordered(List<VariantReading> readings, String? order) {
  if (order == null) return readings;
  final pairs = <(String, String)>[];
  try {
    for (final p in jsonDecode(order) as List) {
      if (p case [final String young, final String old]) pairs.add((young, old));
    }
  } on FormatException {
    return readings;
  }
  final used = {for (final r in readings) ?r.data['key']};
  final names = <String>[];
  for (final (i, r) in readings.indexed) {
    var name = r.data['key'] ?? 'r${i + 1}';
    while (r.data['key'] == null && !used.add(name)) {
      name = '${name}r';
    }
    names.add(name);
  }
  // Where two have the same words, the first is meant.
  String? named(String text) {
    final i = readings.indexWhere((r) => r.isText && r.text == text);
    return i < 0 ? null : names[i];
  }

  return [
    for (final (i, r) in readings.indexed)
      VariantReading(
        r.text,
        r.states,
        shown: r.shown,
        data: {
          ...r.data,
          'key': names[i],
          'parent': {
            for (final (young, old) in pairs)
              if (named(young) == names[i]) ?named(old),
          }.join(' '),
        },
      ),
  ];
}

/// The names in `TR+Byz` and `WH Treg; NIV`. STEP writes `TR»05` for an edition that has the word at
/// another place of the verse. So it does not have it here, and what it has here is not said.
Iterable<String> _sigla(String? support) => [
  for (final id in (support ?? '').split(_betweenSigla))
    if (id.isNotEmpty && !id.contains(_elsewhere)) id,
];

final _betweenSigla = RegExp(r'[+,;⟦⟧\s]+'), _elsewhere = RegExp('[«»]');

/// What a mark says for programs only: where exactly it stands, and what belongs together.
const placementKeys = {
  ownMark,
  'app',
  'key',
  'at',
  'from',
  'to',
  'joins',
  'in',
  'since',
  'before',
  'loose',
  'targets',
  'seq', //
  'requires', 'excludes', 'parent',
};

/// The names in [ids] as the edition prints them: `ϛ` for `stigma`.
String signsOf(Pack pack, String ids) {
  final signs = {for (final s in pack.states) s.id: ?s.siglum};
  return signs.isEmpty ? ids : ids.split(' ').map((id) => signs[id] ?? id).join(' ');
}

/// Makes places of the deletions and additions in a manuscript, and the states of its text: before
/// all changes, after those of each stage or hand, and after all.
///
/// Stages that follow each other have what those before them did. Of hands we do not know which came
/// first, so each has only its own changes, on the text as its writer had left it.
void _addChanges(
  List<Annotation> changes,
  List<TextState> states,
  List<VariationPlace> places,
  Pack pack,
) {
  final known = {for (final s in states) s.id: s};
  final stages = [
    for (final s in states)
      if (s.kind == StateKind.stage) s.id,
  ];
  String layerOf(Annotation a) => a.data['change'] ?? a.data['hand'] ?? '';
  final layers = {for (final c in changes) layerOf(c)}..remove('');
  states.insert(0, const TextState(TextStates.first, kind: StateKind.stage));
  for (final l in layers) {
    if (!known.containsKey(l)) states.add(TextState(l, kind: StateKind.hand));
  }
  states.add(const TextState(TextStates.last, kind: StateKind.stage));
  final all = {TextStates.first, ...stages, ...layers, TextStates.last};
  Set<String> after(String layer) {
    if (layer.isEmpty) return all.difference({TextStates.first});
    final out = {layer, TextStates.last};
    // Those that are said to change this one, and those that change them.
    for (var grown = true; grown;) {
      grown = false;
      for (final s in known.values) {
        if (s.base != null && out.contains(s.base)) grown = out.add(s.id) || grown;
      }
    }
    return out;
  }

  for (final a in changes) {
    final has = after(layerOf(a)), before = all.difference(has);
    final added = a.type == 'added';
    final words = added ? '' : a.data['before'] ?? a.data['text'] ?? '';
    // Who does not have an addition does not have what was deleted in it either.
    final within = switch (a.data['since']) {
      final since? => after(since),
      _ => null,
    };
    places.add(
      _place(pack, a, [
        VariantReading(
          added && a.end > a.start ? pack.text(a.start, a.end) : '',
          has,
          shown: true,
          data: a.data,
        ),
        if (within == null)
          VariantReading(words, before, data: a.data)
        else ...[
          VariantReading(words, before.intersection(within), data: a.data),
          VariantReading('', before.difference(within), data: a.data),
        ],
      ], marked: true),
    );
  }
}
