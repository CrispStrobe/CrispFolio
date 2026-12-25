import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _makePack({
  required String id,
  required String title,
  String? author,
  String language = 'la',
  String references = 'plain',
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
}
