import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _makePack({
  required String id,
  required String title,
  String? author,
  String? edition,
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
      edition: edition,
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
  test('Hebrew citations preserve display offsets and require explicit addresses', () {
    const text = '📖 בְּרֵאשִׁית א, א; ישעי׳ סו, א. תהלים קי״ט, קעו';
    final hits = findCitations(text);
    expect(hits.map((h) => h.targetRef), ['GEN.1.1', 'ISA.66.1', 'PSA.119.176']);
    expect(hits.first.display, 'בְּרֵאשִׁית א, א');
    for (final h in hits) {
      expect(text.substring(h.start, h.end), h.display);
    }
    expect(
      hebrewBibleCitations('ברכות א, ב. שם א, ב. בראשית ב א. תהלים אי, ד. בראשית א, דבר'),
      isEmpty,
    );
    expect(hebrewBibleCitations('שמות ט״ו, טז'), {'EXO.15.16'});
  });
  test('A Hebrew verse in English prose uses Tanakh numbering', () {
    final src = _makePack(
      id: 'en',
      title: 'English',
      language: 'en',
      passages: {'1': 'See מלאכי ג, יט'},
    );
    final bible = _makePack(
      id: 'b',
      title: 'Bible',
      language: 'en',
      references: 'bible',
      numbering: 'eng',
      passages: {'MAL.4.1': 'one'},
    );
    final citation = findCitations(src.passageText(0)).single;
    expect(CitationMatcher(src.info).match(0, '1', citation, bible)?.targetRef, 'MAL.4.1');
  });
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
    expect(cited('Poetics', author: 'Aristotle', id: 'aristotle-poetics', language: 'en'), isTrue);
    expect(cited('Metaphysics', author: 'Aristotle', language: 'en'), isTrue);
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
    expect(found('Aristotle, Poetics 1447a8'), 'poetica 1447a8 (Aristotle, Poetics 1447a8)');
    expect(found('Aristotle, Categories 1a1'), 'categoriae 1a1 (Aristotle, Categories 1a1)');
    expect(
      found('Aristotle, Prior Analytics 24a10'),
      'analytica-priora 24a10 (Aristotle, Prior Analytics 24a10)',
    );
    expect(
      found('Augustine, Confessions X, 27'),
      'confessiones 10.27 (Augustine, Confessions X, 27)',
    );
  });

  test('the Patrologiae by volume and column', () {
    String found(String text) => [
      for (final c in findCitations(text))
        '${c.workHint} ${[c.targetRef, ?c.targetEndRef].join('-')} (${c.display})',
    ].join('; ');
    expect(found('vgl. PG 3, 585 B.'), 'pg3 585B (PG 3, 585 B)');
    expect(found('(PG 3, 585A-588C)'), 'pg3 585A-588 (PG 3, 585A-588C)');
    expect(found('PG 3, 585 A–C und'), 'pg3 585A (PG 3, 585 A–C)');
    expect(found('PG 3, 585 – und'), 'pg3 585 (PG 3, 585)');
    expect(
      found('Migne, P. G., t. LXXXVII, col. 2852'),
      'pg87 2852 (P. G., t. LXXXVII, col. 2852)',
    );
    expect(
      found('PG 87/3, 2852; PG 87³, 2853'),
      'pg87 2852 (PG 87/3, 2852); pg87 2853 (PG 87³, 2853)',
    );
    expect(found('MPL 32 col. 661'), 'pl32 32.661 (MPL 32 col. 661)');
    expect(found('PL 32,661sq. et'), 'pl32 32.661 (PL 32,661sq.)');
    expect(found('PG 3, 585 ff.)'), 'pg3 585 (PG 3, 585 ff.)');
    // No such volume, no column, and no Migne.
    expect(found('PL 222, 5; PG 162, 5; PG 3; OPG 3, 5; PG 3, 58599'), isEmpty);
  });

  test('columns of Migne lead to the work that has them', () {
    Pack greek(String id, String edition, String column) => _makePack(
      id: id,
      title: id,
      edition: edition,
      language: 'grc',
      passages: {'$column.1': 'λόγος ἦν', '$column.2': 'καὶ θεὸς'},
    );
    final heaven = greek('pg3.a', 'PG 3, 115–370', '300');
    final names = greek('pg3.b', 'PG 3, 585–998', '588');
    final third = greek('pg87-3.c', 'PG 87.3, 2851–3112', '2852');
    final sermons = PackBuilder(
      PackInfo(
        id: 'migne-latin.psalms',
        title: 'Enarrationes in Psalmos',
        edition: 'Migne, Patrologia Latina 36–37',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'test',
      ),
    );
    sermons
      ..passage('36.2.1')
      ..token('sermo')
      ..passage('37.1.1')
      ..token('psalmus');
    sermons.annotations.add(Annotation('milestone', 1, 1, {'unit': 'PL', 'n': '36.395'}));
    final library = [heaven, names, third, Pack.open(sermons.build())];
    expect(library.every((p) => canBeCited(p.info)), isTrue);

    final source = _makePack(
      id: 'book',
      title: 'Ein Buch',
      language: 'de',
      passages: {'1': 'PG 3, 588 B und PG 87, 2852 und PL 36, 395 aber PL 36, 2 und PG 3, 400'},
    );
    final (:resolved, :unresolved) = resolveCitations(source, library);
    expect(
      [for (final r in resolved) '${r.targetPackId} ${r.targetRef} ${r.targetPassages.length}'],
      ['pg3.b 588.1 2', 'pg87-3.c 2852.1 2', 'migne-latin.psalms 37.1.1 1'],
    );
    // `36.2` is a sermon here, not a column.
    expect([for (final (_, c) in unresolved) c.display], ['PL 36, 2', 'PG 3, 400']);
    // Nothing needs to be opened that does not have the column.
    final cited = findCitations('PG 3, 588').single, matcher = CitationMatcher(source.info);
    expect([for (final p in library) matcher.means(cited, p.info)], [false, true, false, false]);

    // A Latin PL edition with an explicit column range filters cleanly without throwing.
    final conf = PackBuilder(
      PackInfo(
        id: 'migne-latin.conf',
        title: 'Confessiones',
        edition: 'Migne, Patrologia Latina 32, 659–868',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'test',
      ),
    );
    conf
      ..passage('1.1.1')
      ..token('magnus');
    conf.annotations.add(Annotation('milestone', 0, 0, {'unit': 'PL', 'n': '32.661'}));
    final plPack = Pack.open(conf.build());
    final plSource = _makePack(
      id: 'note',
      title: 'Note',
      language: 'la',
      passages: {'1': 'PL 32, 661 et PL 32, 900'},
    );
    final plRes = resolveCitations(plSource, [plPack]);
    expect(plRes.resolved.map((r) => '${r.targetPackId} ${r.targetRef}'), [
      'migne-latin.conf 1.1.1',
    ]);
    expect(plRes.unresolved.map((u) => u.$2.display), ['PL 32, 900']);

    // The scan of the volume has every column, but what people have read comes first.
    final volume = PackBuilder(
      PackInfo(
        id: 'migne-latina.32',
        title: 'Patrologia Latina, vol. 32',
        edition: 'Migne, Patrologia Latina 32',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'test',
        notes: const [misreadNote],
      ),
    );
    volume
      ..passage('1')
      ..token('magnus')
      ..passage('2')
      ..token('retractationum');
    volume.annotations.addAll([
      Annotation('milestone', 0, 0, {'unit': 'PL', 'n': '32.661'}),
      Annotation('milestone', 1, 1, {'unit': 'PL', 'n': '32.900'}),
    ]);
    final both = resolveCitations(plSource, [Pack.open(volume.build()), plPack]);
    expect(both.unresolved, isEmpty);
    expect(both.resolved.map((r) => '${r.targetPackId} ${r.targetRef}'), [
      'migne-latin.conf 1.1.1',
      'migne-latina.32 2',
    ]);

    // The same for the Greek series, whose works count by the column alone.
    final graeca = PackBuilder(
      PackInfo(
        id: 'migne-graeca.160',
        title: 'Patrologia Graeca, vol. 160',
        edition: 'Migne, Patrologia Graeca 160',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'test',
        notes: const [misreadNote],
      ),
    );
    graeca
      ..passage('346')
      ..token('scholarius')
      ..passage('347')
      ..token('credimus');
    graeca.annotations.addAll([
      // The Greek column is left out: its number leads to the translation beside it.
      Annotation('milestone', 1, 1, {'unit': 'PG', 'n': '160.345'}),
      Annotation('milestone', 1, 1, {'unit': 'PG', 'n': '160.346'}),
    ]);
    final cites = _makePack(
      id: 'greek-note',
      title: 'Note',
      language: 'la',
      passages: {'1': 'PG 160, 346 B et PG 160, 345 et PG 160, 900'},
    );
    final inScan = resolveCitations(cites, [Pack.open(graeca.build())]);
    expect(inScan.resolved.map((r) => r.targetRef), ['347', '347']);
    expect(inScan.unresolved.map((u) => u.$2.display), ['PG 160, 900']);
  });
}
