import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _makePack({
  required String id,
  required String title,
  String? author,
  String language = 'la',
  String references = 'plain',
  String? numbering,
  required Map<String, String> passages,
}) {
  final builder = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      author: author,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
      references: references,
      numbering: numbering,
    ),
  );
  for (final MapEntry(:key, :value) in passages.entries) {
    builder.passage(key);
    final words = value.split(' ');
    for (var i = 0; i < words.length; i++) {
      builder.token(words[i], after: i + 1 == words.length ? '' : ' ');
    }
  }
  return Pack.open(builder.build());
}

void main() {
  group('findCitations', () {
    test('parses Scripture citations across Latin, German, English, and Roman chapters', () {
      const text =
          'Ut dicit Apostolus Rom. 5, 12 et I Cor. 13, 4-7; '
          'cf. Gen. I, 1, Joh 1:1–5, Mk 1,1 et Apoc. 21, 1.';
      final found = findCitations(text);
      expect(
        [for (final c in found) (c.kind, c.display, c.targetRef, c.targetEndRef)],
        [
          (CitationKind.scripture, 'Rom. 5, 12', 'ROM.5.12', null),
          (CitationKind.scripture, 'I Cor. 13, 4-7', '1CO.13.4', '1CO.13.7'),
          (CitationKind.scripture, 'Gen. I, 1', 'GEN.1.1', null),
          (CitationKind.scripture, 'Joh 1:1–5', 'JHN.1.1', 'JHN.1.5'),
          (CitationKind.scripture, 'Mk 1,1', 'MRK.1.1', null),
          (CitationKind.scripture, 'Apoc. 21, 1', 'REV.21.1', null),
        ],
      );
    });

    test('avoids false positives on common Latin, English, and German words', () {
      const prose = 'Is 2, 3 is not Isaiah; Est 4, 1 is not Esther; In 1, 2; Si 5, 6; Am 3, 4.';
      expect(findCitations(prose), isEmpty);
      // With explicit period it does match:
      final withDot = findCitations('Ex. 3, 14');
      expect(withDot.single.targetRef, 'EXO.3.14');
    });

    test('parses Summa Theologiae and Summa Contra Gentiles citations', () {
      const text =
          'Vide ST I q. 14 a. 13, Ia-IIae q. 90 a. 4, 2a-2ae q. 23 a. 1, '
          '1. p. q. 2. a. 3 et Contra Gent. III, c. 48.';
      final found = findCitations(text);
      expect(
        [for (final c in found) (c.workHint, c.targetRef)],
        [
          ('summa-theologiae', '1.14.13'),
          ('summa-theologiae', '1-2.90.4'),
          ('summa-theologiae', '2-2.23.1'),
          ('summa-theologiae', '1.2.3'),
          ('summa-contra-gentiles', '3.48'),
        ],
      );
    });

    test('respects attribution guards for commentators and shared titles', () {
      // Commentator citations must not be misattributed to Thomas or Aristotle.
      expect(findCitations('Ut dicit Caietanus 1. p. q. 14 a. 13.'), isEmpty);
      expect(findCitations('Sic Scotus 1. p. q. 2 a. 1.'), isEmpty);
      expect(findCitations('Phil. nat. 1. p. q. 3 a. 1.'), isEmpty);
      expect(findCitations('Ut dicit Commentator in Arist. De Anima III, 4.'), isEmpty);
      // Shared title without author must not guess Augustine.
      expect(findCitations('Vide De Trinitate V, 3.'), isEmpty);
      // Explicit author attribution does match.
      final aug = findCitations('Ut dicit Aug. De Trin. V, 3 et Arist. Metaph. IV, 2.');
      expect(
        [for (final c in aug) (c.authorHint, c.workHint, c.targetRef)],
        [('augustine', 'de-trinitate', '5.3'), ('aristotle', 'metaphysica', '4.2')],
      );
    });
  });

  List<(String, String?)> refs(String text) => [
    for (final c in findCitations(text)) (c.targetRef, c.targetEndRef),
  ];

  test('all ways to write a part of the Summa', () {
    expect(
      [
        for (final part in [
          'I', 'Ia', '1a', 'ST 1,', 'I-II', 'Ia-IIae', '1a2ae', '1-2', '1. 2.', 'Ia IIae', //
          'II-II', 'IIa-IIae', '2a2ae', '2-2', 'III', '3. p.', 'Suppl.',
        ])
          refs('Cf. $part q. 2, a. 3.').single.$1,
      ],
      [
        for (final part in [1, 1, 1, 1, '1-2', '1-2', '1-2', '1-2', '1-2', '1-2']) '$part.2.3', //
        for (final part in ['2-2', '2-2', '2-2', '2-2', 3, 3, 'suppl']) '$part.2.3',
      ],
    );
    expect(refs('Quodl. III, q. 2, a. 3'), isEmpty);
    expect(refs('De Verit. I, q. 2, a. 3'), isEmpty);
    expect(refs('Vide 2 q. 3 a. 1'), isEmpty);
  });

  test('numbers are not cut in two', () {
    expect(refs('Aug. De civ. Dei 19.4'), [('19.4', null)]);
    expect(refs('Aug. Conf. 10.27'), [('10.27', null)]);
    expect(refs('Arist. Metaph. 1003a21'), [('1003a21', null)]);
    expect(refs('Arist. Metaph. 1003'), isEmpty);
    expect(refs('CG 25'), isEmpty);
    expect(refs('CG 2.25'), [('2.25', null)]);
    expect(refs('Boeth. Cons. Phil. III, pr. 9'), [('3.9', null)]);
    expect(refs('Ps 11, 1234'), isEmpty);
  });

  test('ranges of verses, also into the next chapter', () {
    expect(refs('Gen 1,1-2,4'), [('GEN.1.1', 'GEN.2.4')]);
    expect(refs('Gen 1:1–2:4a'), [('GEN.1.1', 'GEN.2.4')]);
    expect(refs('Mt 5,3-12'), [('MAT.5.3', 'MAT.5.12')]);
    expect(refs('Mt 5,3-12,17'), [('MAT.5.3', 'MAT.5.12')]);
    expect(refs('Mt 5,3f. und Mt 6,1ff.'), [('MAT.5.3', 'MAT.5.4'), ('MAT.6.1', null)]);
    expect(findCitations('Mt 6,1ff. sagt').single.display, 'Mt 6,1ff.');
    expect(findCitations('Mt 6,1 fragt').single.display, 'Mt 6,1');
    expect(findCitations('Mt 6,12-3').single.display, 'Mt 6,12');
  });

  test('biblical books as old and new editions write them', () {
    expect(
      [
        for (final written in [
          '1. Rom. 5, 12', 'Matth. xvi. 18', 'Ps. CXVIII, 105', 'Ephes. 3, 14', 'Isai. 7, 14', //
          'Cantique des cantiques 1, 2', 'Song of Songs 1:2', 'Ex 3,14', 'Esaïe 7,14',
          'Rom.5,12', 'I Cor. 13, 4', 'Mal 3,5',
        ])
          refs(written).single.$1,
      ],
      [
        'ROM.5.12', 'MAT.16.18', 'PSA.118.105', 'EPH.3.14', 'ISA.7.14', //
        'SNG.1.2', 'SNG.1.2', 'EXO.3.14', 'ISA.7.14',
        'ROM.5.12', '1CO.13.4', 'MAL.3.5',
      ],
    );
    expect(findCitations('1. Rom. 5, 12').single.start, 3);
    expect(findCitations('10 Mal 3,5 Millionen'), isEmpty);
    expect(findCitations('Mark mi, 4'), isEmpty);
  });

  test('names of books are known without accents', () {
    for (final (name, code) in [
      ('Esaïe', 'ISA'), ('Ezéchiel', 'EZK'), ('Ephésiens', 'EPH'), ('Romer', 'ROM'), //
      ('Gene\u0300se', 'GEN'), ('Cantique des cantiques', 'SNG'), ('Song of Songs', 'SNG'),
    ]) {
      expect(normaliseRef('$name 1,2', 'bible'), '$code.1.2', reason: name);
    }
    expect(normaliseRef('1 Kön 2', 'bible'), '1KI.2');
  });

  test('works are known by their titles, and commentaries on them are not', () {
    bool cited(String title, {String? author, String language = 'la', String id = 'x'}) =>
        canBeCited(
          PackInfo(
            id: id,
            title: title,
            author: author,
            language: language,
            licence: Licence.parse('CC0-1.0'),
            attribution: 'test',
            source: 'test',
          ),
        );
    expect(cited('De Civitate Dei', author: 'Augustinus'), isTrue);
    expect(cited('City of God', author: 'Augustine', language: 'en'), isTrue);
    expect(cited('Physica', author: 'Aristoteles'), isTrue);
    expect(cited('Μετὰ τὰ φυσικά', author: 'Ἀριστοτέλης', language: 'grc'), isTrue);
    expect(cited('Summa', author: 'Thomas Aquinas', id: 'aquinas-st'), isTrue);
    expect(cited('Aristotelis Physica', author: 'Simplicius'), isFalse);
    expect(cited('Augsburg Confession', author: 'Philipp Melanchthon', language: 'en'), isFalse);
    expect(cited('Poetics', author: 'Aristotle', id: 'aristotle-poetics', language: 'en'), isFalse);
  });

  group('resolveCitations & citationGraph', () {
    final vulgate = _makePack(
      id: 'vulgata',
      title: 'Biblia Sacra Vulgata',
      language: 'la',
      references: 'bible',
      passages: {'ROM.5.12': 'Per unum hominem peccatum intravit', 'GEN.1.1': 'In principio'},
    );
    final kjv = _makePack(
      id: 'kjv',
      title: 'King James Version',
      language: 'en',
      references: 'bible',
      passages: {'ROM.5.12': 'Wherefore as by one man sin entered'},
    );
    final summa = _makePack(
      id: 'st',
      title: 'Summa Theologiae',
      author: 'Thomas Aquinas',
      language: 'la',
      passages: {
        '1.2.3': 'Utrum Deus sit. Cf. Rom. 5, 12 et Ex. 3, 14.',
        '1.14.13': 'Utrum scientia Dei sit futurorum contingentium.',
      },
    );
    final cajetan = _makePack(
      id: 'cajetan',
      title: 'Commentaria in Summam',
      author: 'Tommaso de Vio Cajetan',
      language: 'la',
      passages: {'1': 'De hoc videndum est ST I q. 14 a. 13 et Rom. 5, 12.'},
    );

    test(
      'verifies targets exist, prefers matching language, and leaves missing refs unresolved',
      () {
        final res = resolveCitations(summa, [kjv, vulgate]);
        // Rom. 5, 12 resolves to Latin Vulgate (same language), Ex. 3, 14 is absent -> unresolved.
        expect(res.resolved, hasLength(1));
        expect(res.resolved.single.targetPackId, 'vulgata');
        expect(res.resolved.single.targetRef, 'ROM.5.12');
        expect(res.unresolved, hasLength(1));
        expect(res.unresolved.single.$2.targetRef, 'EXO.3.14');
      },
    );

    test('verses are counted as the source counts them', () {
      const psalm = {'PSA.50.1': 'fifty', 'PSA.51.1': 'title', 'PSA.51.3': 'fifty-one'};
      final hebrew = _makePack(
        id: 'heb',
        title: 'Hebrew',
        language: 'hbo',
        references: 'bible',
        passages: psalm,
      );
      final latin = _makePack(id: 'l', title: 'L', passages: {'1': 'Miserere. Ps. 50, 3.'});
      final german = _makePack(
        id: 'g',
        title: 'G',
        language: 'de',
        passages: {'1': 'Vgl. Ps 51,3.'},
      );
      for (final source in [latin, german]) {
        expect(resolveCitations(source, [hebrew]).resolved.single.targetRef, 'PSA.51.3');
      }
      // A Bible in Latin that counts as the Vulgate does has it at its own place.
      final vulgate = _makePack(
        id: 'vul',
        title: 'Vulgate',
        references: 'bible',
        numbering: 'vul',
        passages: {'PSA.50.3': 'Miserere mei'},
      );
      final hit = resolveCitations(latin, [hebrew, vulgate]).resolved.single;
      expect((hit.targetPackId, hit.targetRef), ('vul', 'PSA.50.3'));
    });

    test('a range leads to its first verse if the last is missing', () {
      final source = _makePack(id: 's', title: 'S', passages: {'1': 'Rom. 5, 12-14'});
      final hit = resolveCitations(source, [vulgate]).resolved.single;
      expect(hit.targetRef, 'ROM.5.12');
      expect(hit.targetPassages, [0]);
    });

    test('an edition of one part of a work is cited without the number of the part', () {
      final part = _makePack(
        id: 'vetera-novis.summa-theologiae-prima-secundae',
        title: 'Summa Theologiae, Prima Secundae',
        author: 'Thomas Aquinas',
        passages: {'90.4': 'Utrum promulgatio', '2.3': 'Utrum beatitudo'},
      );
      final source = _makePack(
        id: 's',
        title: 'S',
        passages: {'1': 'I-II, q. 90, a. 4; I, q. 2, a. 3.'},
      );
      final result = resolveCitations(source, [part]);
      expect(result.resolved.single.targetRef, '90.4');
      expect(result.unresolved.single.$2.targetRef, '1.2.3');
    });

    test('computes both outgoing citations and incoming backlinks across library', () {
      final all = [vulgate, kjv, summa, cajetan];
      final graph = citationGraph(summa, all);
      expect(graph.outgoing.map((e) => (e.toPack, e.toRef)), [('vulgata', 'ROM.5.12')]);
      expect(graph.incoming.map((e) => (e.fromPack, e.fromRef, e.toRef)), [
        ('cajetan', '1', '1.14.13'),
      ]);

      final vulgateGraph = citationGraph(vulgate, all);
      expect(vulgateGraph.outgoing, isEmpty);
      expect(vulgateGraph.incoming.map((e) => e.fromPack).toSet(), {'st', 'cajetan'});
    });
  });

  test('Plato by pages of Stephanus, Aristotle by pages of Bekker', () {
    String found(String text) => [
      for (final c in findCitations(text)) '${c.workHint} ${c.targetRef} (${c.display})',
    ].join('; ');
    expect(found('ut Plat. Rep. V, 473d4 docet'), 'respublica 473d (Plat. Rep. V, 473d4)');
    expect(found('Plato, Republic 473c-d'), 'respublica 473c (Plato, Republic 473c-d)');
    expect(found('cf. Plat. Tim. 27d–28a.'), 'timaeus 27d (Plat. Tim. 27d–28a)');
    expect(found('Plat. Rep. II 368a'), 'respublica 368a (Plat. Rep. II 368a)');
    expect(found('Plato, Hippias Major 281a'), 'hippias-maior 281a (Plato, Hippias Major 281a)');
    expect(found('Plato says in 473d that'), isEmpty);
    expect(
      found('Aristotle, De anima III, 5, 430a10'),
      'de-anima 430a10 (Aristotle, De anima III, 5, 430a10)',
    );
    expect(
      found('Aristotle, Nicomachean Ethics 2.1'),
      'ethica-nicomachea 2.1 (Aristotle, Nicomachean Ethics 2.1)',
    );
    expect(
      found('Augustine, Confessions X, 27'),
      'confessiones 10.27 (Augustine, Confessions X, 27)',
    );
  });
}
