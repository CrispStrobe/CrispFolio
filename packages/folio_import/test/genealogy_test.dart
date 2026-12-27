import 'dart:math';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

/// One place: the readings with those that have them, and `b<a` where b arose from a.
String place(Map<String, String> readings, String arcs, {Map<String, String> types = const {}}) => [
  '<app>',
  for (final MapEntry(key: n, value: wit) in readings.entries)
    '<rdg n="$n" ${types[n] == null ? '' : 'type="${types[n]}"'} wit="$wit">word$n</rdg>',
  '<note><graph type="directed">',
  for (final n in readings.keys) '<node n="$n"/>',
  for (final a in arcs.split(' ').where((a) => a.isNotEmpty))
    '<arc from="${a.split('<').last}" to="${a.split('<').first}"/>',
  '</graph></note></app>',
].join();

TextStates states(Iterable<String> witnesses, Iterable<String> places) => TextStates.of(
  Pack.open(
    importTei(
      '<TEI><teiHeader><listWit>${witnesses.map((w) => '<witness n="$w"/>').join()}</listWit></teiHeader>'
      '<text><body><p n="1">${places.join(' ')}</p></body></text></TEI>',
      PackInfo(
        id: 't',
        title: 'T',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'x',
        source: 'x',
      ),
    ).pack.build(),
  ),
);

void main() {
  // The places of the example that open-cbgm (MIT) is tested with, and the numbers that its tests expect.
  final example = states('ABCDE'.split(''), [
    place({'a': 'A B C', 'b': 'D E'}, 'b<a'),
    place({'a': 'A B', 'b': 'C', 'c': 'D', 'd': 'E'}, 'b<a c<a d<c'),
    place(
      {'a': 'A', 'b': 'B', 'bf1': 'C', 'bf2': '', 'c': 'D', 'co': 'E'},
      'b<a c<a bf1<b bf2<b co<c',
      types: {'bf1': 'defective', 'bf2': 'defective', 'co': 'orthographic'},
    ),
    place({'a': '', 'b': 'B', 'c': 'D', 'c2': 'C'}, 'c<a c2<b', types: {'c2': 'split'}),
  ]);

  test('two witnesses are compared by which reading arose from which', () {
    final g = Genealogy.of(example, least: 0);
    Kinship of(String a, String b) => g.kinOf(a).firstWhere((k) => k.other == b);
    final bd = of('B', 'D');
    expect(
      [bd.shared, bd.agreeing, bd.older, bd.younger, bd.siblings, bd.unclear, bd.steps],
      [4, 0, 2, 0, 1, 1, 0],
    );
    final ea = of('E', 'A');
    expect([ea.shared, ea.agreeing, ea.younger, ea.steps], [3, 0, 3, 4]);
    // `bf1` is only a slip in writing `b`.
    expect(of('C', 'B').agreeing, 2);
    expect(g.statedPlaces, 4);
  });

  test('older texts explain a witness', () {
    final g = Genealogy.of(example, least: 0);
    List<String> older(String w) => [
      for (final k in g.ancestorsOf(w))
        if (k.other != Genealogy.edition) k.other,
    ];
    expect(older('A'), isEmpty);
    expect(older('E'), ['D', 'A', 'B', 'C']);
    final c = g.descentOf('C');
    expect((c.parents.single.other, c.steps, c.unexplained), ('B', 2, 0));
    final tree = Genealogy.treeOf(['A', 'B', 'C', 'E', 'D'].map(g.descentOf));
    expect([
      for (final t in tree)
        for (final (depth, b) in t.walk()) '$depth${b.witness}',
    ], containsAllInOrder(['0A', '1B', '2C']));
  });

  test('a change that was made twice is found', () {
    // C and E go with A and D everywhere else, and share one word.
    final g = Genealogy.of(
      states('ABCDE'.split(''), [
        for (var i = 0; i < 6; i++) place({'a': 'A B C', 'b': 'D E'}, 'b<a'),
        place({'a': 'A C D E', 'b': 'B'}, 'b<a'),
        place({'a': 'A B D', 'b': 'C E'}, 'b<a'),
      ]),
    );
    final last = g.originsAt(g.places.length - 1);
    expect(
      [for (final o in last) (o.reading.text, o.witnesses.join(), o.first.join())],
      [('worda', 'ABD', ''), ('wordb', 'CE', 'CE')],
    );
    // The first witness is the text of the edition, which is not listed twice.
    expect(g.witnesses, 'ABCDE'.split(''));
  });

  test('who has too little, or two readings at once, does not disturb', () {
    final g = Genealogy.of(
      states('ABCF'.split(''), [
        for (var i = 0; i < 4; i++) place({'a': 'A C', 'b': 'B'}, 'b<a'),
        place({'a': 'A C F', 'b': 'B C'}, 'b<a'),
      ]),
    );
    expect(g.leftOut, {'F': 1});
    expect(g.readingAt('C', 4), isNull);
    expect(g.kinOf('C').firstWhere((k) => k.other == 'A').shared, 4);
  });

  test('without the order of the readings only agreements are known, unless one supposes it', () {
    final all = states('ABC'.split(''), [
      '<app><lem wit="A B">unus</lem><rdg wit="C">duo</rdg></app>',
      '<app><lem wit="A">tres</lem><rdg wit="B C">quattuor</rdg></app>',
    ]);
    final known = Genealogy.of(all);
    expect((known.hasDirection, known.statedPlaces), (false, 0));
    expect(known.kinOf('C').map((k) => (k.other, k.agreeing, k.unclear)), [
      ('A', 0, 2),
      ('B', 1, 1),
    ]);
    expect(known.descentOf('C').parents, isEmpty);
    final supposed = Genealogy.of(all, priority: Priority.edition);
    expect((supposed.hasDirection, supposed.statedPlaces), (true, 0));
    expect(supposed.descentOf('C').parents.map((k) => k.other), ['B']);
    // Where an editor drew the readings without an arrow, the order is open and stays so.
    final open = Genealogy.of(
      states('AB'.split(''), [
        place({'a': 'A', 'b': 'B'}, ''),
        place({'a': 'A', 'b': 'B'}, 'b<a'),
      ]),
      priority: Priority.edition,
    );
    expect(open.kinOf('B').single.unclear, 1);
  });

  test('a part of the text can be looked at alone', () {
    final all = states('AB'.split(''), [
      place({'a': 'A', 'b': 'B'}, 'b<a'),
      place({'a': 'A', 'b': 'B'}, 'b<a'),
    ]);
    expect(Genealogy.of(all, where: (p) => p.start == 0).places, hasLength(1));
  });

  test('no smaller answer exists', () {
    // Tries all sets of ancestors, for texts that were copied and mixed at random.
    final random = Random(7);
    var mixed = 0;
    for (var round = 0; round < 60; round++) {
      final names = [for (var i = 0; i < 9; i++) 'W$i'];
      final has = <List<int>>[];
      final next = List.filled(24, 0);
      for (var w = 0; w < names.length; w++) {
        has.add([
          for (var p = 0; p < 24; p++)
            w == 0
                ? 0
                : random.nextInt(4) == 0
                ? ++next[p]
                : has[random.nextInt(w)][p],
        ]);
      }
      final from = [
        for (var p = 0; p < 24; p++) [-1, for (var r = 1; r <= next[p]; r++) random.nextInt(r)],
      ];
      bool leadsTo(int p, int r, int older) => r == older || r > 0 && leadsTo(p, from[p][r], older);
      final g = Genealogy.of(
        states(names, [
          for (var p = 0; p < 24; p++)
            place({
              for (var r = 0; r <= next[p]; r++)
                'r$r': [
                  for (final (w, n) in names.indexed)
                    if (has[w][p] == r) n,
                ].join(' '),
            }, [for (var r = 1; r <= next[p]; r++) 'r$r<r${from[p][r]}'].join(' ')),
        ]),
      );
      for (final (w, n) in names.indexed) {
        final found = g.descentOf(n), older = g.ancestorsOf(n);
        Set<int> explained(Kinship k) => {
          for (var p = 0; p < 24; p++)
            if (next[p] > 0 && leadsTo(p, has[w][p], has[names.indexOf(k.other)][p])) p,
        };
        final sets = [for (final k in older) explained(k)], all = {for (final s in sets) ...s};
        (int, int)? best;
        for (var choice = 0; choice < 1 << older.length; choice++) {
          final taken = [
            for (var i = 0; i < older.length; i++)
              if (choice & (1 << i) != 0) i,
          ];
          if ({for (final i in taken) ...sets[i]}.length < all.length) continue;
          final cost = (taken.fold(0, (s, i) => s + older[i].steps), taken.length);
          if (best == null || cost.$1 < best.$1 || cost.$1 == best.$1 && cost.$2 < best.$2) {
            best = cost;
          }
        }
        expect((found.steps, found.parents.length), best, reason: '$n in round $round');
        expect(found.isExact, isTrue);
        if (found.parents.length > 1) mixed++;
      }
    }
    expect(mixed, greaterThan(20));
  });
}
