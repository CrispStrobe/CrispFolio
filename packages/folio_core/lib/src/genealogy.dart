import 'dart:math';
import 'dart:typed_data';

import 'pack.dart';

/// Which of two readings is the older one where the edition does not say it.
enum Priority {
  /// Then nobody knows: only what the edition or the reader says about a place counts.
  stated,

  /// The one in the text of the edition: all others arose from it. That is what an editor means who prints it
  /// as the original text, but not what a reprint of one manuscript means.
  edition,
}

/// How two witnesses are related, counted in places at which we know the words of both.
class Kinship {
  const Kinship(
    this.witness,
    this.other, {
    required this.shared,
    required this.agreeing,
    required this.older,
    required this.younger,
    required this.siblings,
    required this.unclear,
    required this.steps,
  });

  final String witness, other;

  /// Places at which both have words, and those at which they have the same ones.
  final int shared, agreeing;

  /// Where [witness] has the reading from which that of [other] arose, and the other way round.
  final int older, younger;

  /// Where both readings arose from a third one, and where nothing is known about their order.
  final int siblings, unclear;

  /// How many changes lead from the readings of [other] to the younger ones of [witness].
  final int steps;

  double get agreement => shared == 0 ? 0 : agreeing / shared;

  /// Whether the text of [other] is on the whole older. That says nothing about the age of the manuscripts.
  bool get isDescent => younger > older;

  /// Tells of [other]: `older` counts where that one has the older reading.
  Map<String, Object?> toJson() => {
    'witness': other,
    'shared': shared,
    'agreeing': agreeing,
    'agreement': double.parse((agreement * 100).toStringAsFixed(1)),
    'older': younger,
    'younger': older,
    if (siblings > 0) 'siblings': siblings,
    if (unclear > 0) 'unclear': unclear,
  };
}

/// The fewest texts from which all of a witness can be explained.
class Descent {
  const Descent(
    this.witness,
    this.parents, {
    required this.steps,
    required this.unexplained,
    this.isExact = true,
  });

  final String witness;

  /// The one with which it agrees most comes first.
  final List<Kinship> parents;

  /// The changes that lead from them to this witness, all together.
  final int steps;

  /// Places at which no older witness has its reading or one from which it arose.
  final int unexplained;

  /// Whether no smaller answer exists. With very many witnesses the search ends before that is sure.
  final bool isExact;
}

/// From whom a witness has its reading at one place.
class Flow {
  const Flow(this.witness, this.from, {required this.rank, required this.same});

  final String witness, from;

  /// How many of its likely ancestors agree with it better on the whole, from 0.
  final int rank;

  /// Whether both have the same words here.
  final bool same;
}

/// One reading of a place, with those witnesses that did not have it from an older one.
typedef Origins = ({VariantReading reading, List<String> witnesses, List<String> first});

/// A witness in the family tree, below the older text with which it agrees most.
class Branch {
  Branch(this.descent);

  final Descent descent;
  final children = <Branch>[];

  String get witness => descent.witness;

  /// The other older texts that are needed to explain it.
  Iterable<Kinship> get mixedWith => descent.parents.skip(1);

  /// This branch and all below it, each with its depth.
  Iterable<(int, Branch)> walk([int depth = 0]) sync* {
    yield (depth, this);
    for (final c in children) {
      yield* c.walk(depth + 1);
    }
  }
}

/// The family relations of the witnesses of a text, after the Coherence-Based Genealogical Method of
/// Gerd Mink, as it is used for the great edition of the New Testament in Münster.
///
/// Most families of manuscripts are mixed: a scribe used several copies. So this does not look for a tree with
/// lost ancestors, but asks for each text which other ones explain it. It needs to know which reading
/// arose from which. The edition can say so for each place; if it does not, see [Priority].
///
/// The rules are those of open-cbgm by Joey McCollum (MIT), written anew.
class Genealogy {
  Genealogy._(this.witnesses, this.leftOut, this.places, this._readings, this._orders);

  /// [least] is the part of all places at which a witness must have words. A small fragment agrees with nearly
  /// everybody and would be taken for an ancestor of all.
  factory Genealogy.of(
    TextStates states, {
    Priority priority = Priority.stated,
    double least = 1 / 3,
    bool hands = false,
    bool Function(VariationPlace place)? where,
  }) {
    final places = <VariationPlace>[], orders = <_Order>[];
    for (final p in states.places) {
      if (p.loose || !(where?.call(p) ?? true)) continue;
      final order = _Order(p, priority);
      // Where all have the same words but for spelling, nothing can be learned.
      if (order.isVaried) {
        places.add(p);
        orders.add(order);
      }
    }
    final ids = [
      for (final s in states.states.values)
        if (s.kind == StateKind.witness ||
            s.kind == StateKind.stage ||
            hands && s.kind == StateKind.hand)
          s.id,
    ];
    final rows = {for (final id in ids) id: Int16List(places.length)};
    final rowList = [for (final id in ids) rows[id]!];
    for (final (i, p) in places.indexed) {
      final silent = {...states.silentAt(p)}, order = orders[i];
      final seen = <String>{};
      final ambiguous = <String>{};
      for (final r in p.readings) {
        for (final id in r.states) {
          if (!seen.add(id)) ambiguous.add(id);
        }
      }
      for (var k = 0; k < ids.length; k++) {
        final id = ids[k];
        if (silent.contains(id)) {
          rowList[k][i] = order.shown;
          continue;
        }
        // Named for two readings of one place: which one it has cannot be told.
        if (ambiguous.contains(id)) {
          rowList[k][i] = -1;
          continue;
        }
        final (reading, basis) = states.readingOf(id, p);
        rowList[k][i] = reading != null && basis != StateBasis.lacking
            ? order.readings.indexOf(reading)
            : -1;
      }
    }
    // The text of the edition is a text as well: often the one that stands above all others. Some editions
    // list it as a witness, like the `A` of the great edition of the New Testament.
    final printed = Int16List.fromList([for (final o in orders) o.shown]);
    bool isPrinted(Int16List row) {
      var known = 0;
      for (final (i, r) in row.indexed) {
        if (r < 0) continue;
        if (r != printed[i]) return false;
        known++;
      }
      return known * 10 >= places.length * 9;
    }

    if (!rows.containsKey(edition) &&
        printed.isNotEmpty &&
        !printed.contains(-1) &&
        !rows.values.any(isPrinted)) {
      rows[edition] = printed;
    }
    final minKnown = least * places.length;
    final kept = <String>[];
    final leftOut = <String, int>{};
    for (final MapEntry(key: id, value: row) in rows.entries) {
      var count = 0;
      for (var i = 0; i < row.length; i++) {
        if (row[i] >= 0) count++;
      }
      if (count > 0 && count >= minKnown) {
        kept.add(id);
      } else {
        leftOut[id] = count;
      }
    }
    return Genealogy._(kept, leftOut, places, [for (final id in kept) rows[id]!], orders);
  }

  /// Stands for the text of the edition itself.
  static const edition = '=';

  /// The states that are compared, in the order of the edition.
  final List<String> witnesses;

  /// Those with too few words, and at how many places they have some.
  final Map<String, int> leftOut;

  /// Where the witnesses differ in more than spelling.
  final List<VariationPlace> places;

  /// For each witness the number of its reading at each place, or -1.
  final List<Int16List> _readings;
  final List<_Order> _orders;

  late final _index = {for (final (i, id) in witnesses.indexed) id: i};

  /// Whether we know of any two readings which one is older. If not, there are only agreements.
  late final bool hasDirection = _orders.any((o) => o.hasDirection);

  /// At how many places the edition or the reader says in which order the readings arose.
  int get statedPlaces => _orders.where((o) => o.isStated).length;

  final _compared = <int, List<Kinship>>{};

  /// How [witness] is related to all others, in the order of the edition.
  List<Kinship> kinOf(String witness) => _kin(_index[witness]!);

  List<Kinship> _kin(int w) => _compared[w] ??= [
    for (var o = 0; o < witnesses.length; o++)
      if (o != w) _compare(w, o),
  ];

  Kinship _compare(int w, int o) {
    final mine = _readings[w], other = _readings[o];
    var shared = 0, agreeing = 0, older = 0, younger = 0, siblings = 0, unclear = 0, steps = 0;
    for (var i = 0; i < mine.length; i++) {
      final a = mine[i], b = other[i];
      if (a < 0 || b < 0) continue;
      shared++;
      if (a == b) {
        agreeing++;
        continue;
      }
      final order = _orders[i];
      switch (order.relation(a, b)) {
        case _Relation.same:
          agreeing++;
        case _Relation.older:
          older++;
        case _Relation.younger:
          younger++;
          steps += order.steps(b, a);
        case _Relation.siblings:
          siblings++;
        case _Relation.unclear:
          unclear++;
      }
    }
    return Kinship(
      witnesses[w],
      witnesses[o],
      shared: shared,
      agreeing: agreeing,
      older: older,
      younger: younger,
      siblings: siblings,
      unclear: unclear,
      steps: steps,
    );
  }

  final _older = <int, List<Kinship>>{};

  /// The witnesses whose text is on the whole older than that of [witness], those that agree with it most first.
  List<Kinship> ancestorsOf(String witness) => _ancestors(_index[witness]!);

  List<Kinship> _ancestors(int w) => _older[w] ??= () {
    final order = {for (final (i, k) in _kin(w).indexed) k: i};
    return [
      for (final k in _kin(w))
        if (k.isDescent) k,
    ]..sort((a, b) {
      final more = b.agreeing - a.agreeing;
      return more != 0 ? more : order[a]! - order[b]!;
    });
  }();

  final _descents = <int, Descent>{};

  /// The fewest older texts that explain [witness]: at each place, one of them has its reading or one from which
  /// it arose. Of several answers, that with the fewest changes counts.
  Descent descentOf(String witness) => _descent(_index[witness]!);

  Descent _descent(int w) => _descents[w] ??= () {
    final witness = witnesses[w], mine = _readings[w];
    final rows = <_Row>[], all = _Bits(places.length), covered = _Bits(places.length);
    for (var i = 0; i < mine.length; i++) {
      if (mine[i] >= 0) all.add(i);
    }
    for (final k in _ancestors(w)) {
      final other = _readings[_index[k.other]!], bits = _Bits(places.length);
      for (var i = 0; i < mine.length; i++) {
        if (mine[i] < 0 || other[i] < 0) continue;
        final r = _orders[i].relation(mine[i], other[i]);
        if (r == _Relation.same || r == _Relation.younger) bits.add(i);
      }
      covered.addAll(bits);
      rows.add(_Row(k, bits));
    }
    // What nobody explains is said, and does not keep us from explaining the rest.
    final (found, isExact) = _Cover(rows, covered).solve();
    return Descent(
      witness,
      [for (final r in found) r.kin]..sort((a, b) => b.agreeing - a.agreeing),
      steps: found.fold(0, (n, r) => n + r.kin.steps),
      unexplained: all.count - covered.count,
      isExact: isExact,
    );
  }();

  /// From whom each witness has its reading at the place [number] of [places]: the nearest ancestor that has the
  /// same words, or, if there is none among the first [connectivity], the nearest one with other words.
  ///
  /// If many witnesses have a reading from ancestors with other words, it arose several times. In Münster they
  /// begin with the ten nearest of over a hundred. Among five witnesses that would be everybody, so without
  /// [connectivity] it is a tenth of them.
  List<Flow> flowAt(int number, {int? connectivity}) {
    connectivity ??= (witnesses.length / 10).round().clamp(1, 10);
    final order = _orders[number], out = <Flow>[];
    for (final (w, id) in witnesses.indexed) {
      final mine = _readings[w][number];
      if (mine < 0) continue;
      Flow? other;
      var rank = -1, agreeing = -1;
      for (final k in _ancestors(w)) {
        if (k.agreeing != agreeing) {
          agreeing = k.agreeing;
          if (++rank >= connectivity) break;
        }
        final theirs = _readings[_index[k.other]!][number];
        if (theirs < 0) continue;
        if (theirs == mine || order.relation(mine, theirs) == _Relation.same) {
          other = Flow(id, k.other, rank: rank, same: true);
          break;
        }
        other ??= Flow(id, k.other, rank: rank, same: false);
      }
      if (other != null) out.add(other);
    }
    return out;
  }

  /// The readings of the place [number], each with the witnesses that have it and those among them whose nearest
  /// ancestors have other words. Where these are many, the same change was made several times, or the order
  /// of the readings is another one than was supposed.
  List<Origins> originsAt(int number, {int? connectivity}) {
    final flow = {for (final f in flowAt(number, connectivity: connectivity)) f.witness: f};
    final order = _orders[number];
    return [
      for (final (i, r) in order.readings.indexed)
        if ([
              for (final (w, id) in witnesses.indexed)
                if (_readings[w][number] == i) id,
            ]
            case final having when having.isNotEmpty)
          (
            reading: r,
            witnesses: having,
            first: [
              for (final id in having)
                if (flow[id] case final f? when !f.same) id,
            ],
          ),
    ];
  }

  /// Puts each witness below the older one with which it agrees most, of those in its [Descent].
  ///
  /// Whoever has no older text stands at the top. The relation "older on the whole" can run in a circle, since
  /// every pair is compared at other places. Then the first of the circle stands at the top too.
  static List<Branch> treeOf(Iterable<Descent> descents) {
    final branches = {for (final d in descents) d.witness: Branch(d)}, tops = <Branch>[];
    final above = <String, String>{};
    for (final b in branches.values) {
      final parent = b.descent.parents.firstOrNull?.other;
      var circle = parent == null || !branches.containsKey(parent);
      for (var up = parent; !circle && up != null; up = above[up]) {
        circle = up == b.witness;
      }
      if (circle) {
        tops.add(b);
      } else {
        above[b.witness] = parent!;
        branches[parent]!.children.add(b);
      }
    }
    return tops;
  }

  /// The reading that [witness] has at the place [number], or null if nothing is known.
  VariantReading? readingAt(String witness, int number) {
    final r = _readings[_index[witness]!][number];
    return r < 0 ? null : _orders[number].readings[r];
  }
}

enum _Relation { same, older, younger, siblings, unclear }

/// Which readings of a place arose from which.
class _Order {
  factory _Order(VariationPlace place, Priority priority) {
    final readings = [
      for (final r in place.readings)
        if (r.isText) r,
    ];
    final n = readings.length, shown = readings.indexWhere((r) => r.shown);
    final byKey = {for (final (i, r) in readings.indexed) ?r.data['key']: i};
    final steps = Int32List(n * n)..fillRange(0, n * n, _far);
    for (var i = 0; i < n; i++) {
      steps[i * n + i] = 0;
    }
    var stated = false;
    for (final (i, r) in readings.indexed) {
      // An empty one says that the order is open, and that is a judgement too.
      stated |= r.data.containsKey('parent');
      for (final name in r.parents) {
        final from = byKey[name];
        if (from == null || from == i) continue;
        steps[from * n + i] = _isSpelling(r) ? 0 : 1;
      }
    }
    // An editor who has drawn the order of a place has left out nothing by mistake.
    if (!stated && shown >= 0) {
      for (final (i, r) in readings.indexed) {
        if (i == shown) continue;
        if (_isSpelling(r)) {
          steps[shown * n + i] = 0;
        } else if (priority == Priority.edition) {
          steps[shown * n + i] = 1;
        }
      }
    }
    for (var via = 0; via < n; via++) {
      for (var a = 0; a < n; a++) {
        for (var b = 0; b < n; b++) {
          final way = steps[a * n + via] + steps[via * n + b];
          if (way < steps[a * n + b]) steps[a * n + b] = way;
        }
      }
    }
    return _Order._(readings, shown, steps, stated);
  }

  _Order._(this.readings, this.shown, this._steps, this.isStated)
    : _relations = Uint8List(readings.length * readings.length) {
    final n = readings.length;
    for (var a = 0; a < n; a++) {
      for (var b = 0; b < n; b++) {
        _relations[a * n + b] = _find(a, b).index;
      }
    }
  }

  final List<VariantReading> readings;

  /// The number of the reading in the text, or -1.
  final int shown;

  /// Whether the edition or a reader says what arose from what.
  final bool isStated;

  /// How many changes lead from one reading to another.
  final Int32List _steps;
  final Uint8List _relations;

  static const _far = 1 << 20;

  static bool _isSpelling(VariantReading r) =>
      const {'spelling', 'orthographic', 'defective'}.contains(r.data['kind']);

  int steps(int from, int to) => _steps[from * readings.length + to];

  _Relation relation(int a, int b) => _Relation.values[_relations[a * readings.length + b]];

  _Relation _find(int a, int b) {
    final down = steps(a, b), up = steps(b, a);
    if (a == b || down == 0 || up == 0) return _Relation.same;
    var siblings = false;
    for (var r = 0; r < readings.length; r++) {
      if (steps(r, a) == 0 && steps(r, b) == 0) return _Relation.same;
      if (steps(r, a) < _far && steps(r, b) < _far) siblings = true;
    }
    if (down < _far) return _Relation.older;
    if (up < _far) return _Relation.younger;
    return siblings ? _Relation.siblings : _Relation.unclear;
  }

  bool get isVaried => _relations.any((r) => r != _Relation.same.index);

  late final bool hasDirection = _relations.any((r) => r == _Relation.older.index);
}

class _Row {
  _Row(this.kin, this.explained);

  final Kinship kin;
  final _Bits explained;
}

/// A set of small numbers.
class _Bits {
  _Bits(int size) : _words = Uint32List((size + 31) >> 5);
  _Bits._(this._words);

  final Uint32List _words;

  void add(int i) => _words[i >> 5] |= 1 << (i & 31);

  bool contains(int i) => _words[i >> 5] & (1 << (i & 31)) != 0;

  void addAll(_Bits other) {
    for (var w = 0; w < _words.length; w++) {
      _words[w] |= other._words[w];
    }
  }

  _Bits without(_Bits other) {
    final out = Uint32List(_words.length);
    for (var w = 0; w < out.length; w++) {
      out[w] = _words[w] & ~other._words[w];
    }
    return _Bits._(out);
  }

  _Bits and(_Bits other) {
    final out = Uint32List(_words.length);
    for (var w = 0; w < out.length; w++) {
      out[w] = _words[w] & other._words[w];
    }
    return _Bits._(out);
  }

  bool isIn(_Bits other) {
    for (var w = 0; w < _words.length; w++) {
      if (_words[w] & ~other._words[w] != 0) return false;
    }
    return true;
  }

  bool get isEmpty => _words.every((w) => w == 0);

  int get count {
    var n = 0;
    for (var w in _words) {
      w -= (w >> 1) & 0x55555555;
      w = (w & 0x33333333) + ((w >> 2) & 0x33333333);
      w = (w + (w >> 4)) & 0x0f0f0f0f;
      w += w >> 8;
      n += (w + (w >> 16)) & 63;
    }
    return n;
  }

  Iterable<int> get all sync* {
    for (var w = 0; w < _words.length; w++) {
      for (var b = 0; _words[w] >> b != 0 && b < 32; b++) {
        if (_words[w] & (1 << b) != 0) yield (w << 5) + b;
      }
    }
  }
}

/// Finds the cheapest rows that together explain all places: fewest changes first, then fewest witnesses, then
/// those that agree most.
class _Cover {
  _Cover(List<_Row> rows, this._all) : _rows = [...rows] {
    final order = {for (final (i, r) in rows.indexed) r: i};
    _rows.sort((a, b) {
      final cheaper = a.kin.steps - b.kin.steps;
      if (cheaper != 0) return cheaper;
      final more = b.kin.agreeing - a.kin.agreeing;
      return more != 0 ? more : order[a]! - order[b]!;
    });
  }

  final List<_Row> _rows;
  final _Bits _all;

  /// Some thousand steps a millisecond: this ends in a second or two.
  static const _most = 400000;

  List<_Row>? _best;
  var _bestSteps = 0, _bestAgreeing = 0, _tried = 0;

  (List<_Row>, bool isExact) solve() {
    if (_all.isEmpty) return (const [], true);
    // Whoever explains no more than another one, and is not cheaper, is never needed.
    final useful = <_Row>[];
    for (final r in _rows) {
      final own = r.explained.and(_all);
      if (own.isEmpty || useful.any((o) => _isBetter(o, r, own))) continue;
      useful.add(_Row(r.kin, own));
    }
    _search(useful, _all, const [], 0, 0);
    return (_best!, _tried < _most);
  }

  static bool _isBetter(_Row a, _Row b, _Bits explained) =>
      a.kin.steps <= b.kin.steps && a.kin.agreeing >= b.kin.agreeing && explained.isIn(a.explained);

  void _search(List<_Row> rows, _Bits open, List<_Row> taken, int steps, int agreeing) {
    if (open.isEmpty) {
      final best = _best;
      if (best == null ||
          steps < _bestSteps ||
          steps == _bestSteps &&
              (taken.length < best.length ||
                  taken.length == best.length && agreeing > _bestAgreeing)) {
        _best = taken;
        _bestSteps = steps;
        _bestAgreeing = agreeing;
      }
      return;
    }
    if (_best != null && ++_tried >= _most) return;
    // The place that the fewest explain leaves the fewest ways to go on.
    List<_Row>? ways;
    for (final i in open.all) {
      final some = [
        for (final r in rows)
          if (r.explained.contains(i)) r,
      ];
      if (ways == null || some.length < ways.length) ways = some;
      if (some.length <= 1) break;
      // Each open place must be paid for.
      if (_best != null && steps + some.map((r) => r.kin.steps).reduce(min) > _bestSteps) return;
    }
    final left = [...rows];
    for (final r in ways!) {
      if (_best case final best?) {
        final sum = steps + r.kin.steps;
        if (sum > _bestSteps || sum == _bestSteps && taken.length + 1 > best.length) continue;
      }
      // Answers with this one are all looked at now.
      left.remove(r);
      _search(
        left,
        open.without(r.explained),
        [...taken, r],
        steps + r.kin.steps,
        agreeing + r.kin.agreeing,
      );
    }
  }
}
