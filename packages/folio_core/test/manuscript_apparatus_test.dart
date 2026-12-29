import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(String id, String title) => PackInfo(
  id: id,
  title: title,
  language: 'la',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test',
  source: 'test',
  references: 'numbers',
);

void main() {
  test(
    'extractApparatus classifies omissions, additions, substitutions, expansions and anchors',
    () {
      final b = PackBuilder(_info('ms-a', 'Codex A'));
      b.passage('1');
      final t0 = b.tokenCount;
      b.token('In', after: ' ');
      final t1 = b.tokenCount;
      b.token('pncipio', after: ' ');
      final t2 = b.tokenCount;
      b.token('erat', after: ' ');
      final t3 = b.tokenCount;
      b.token('uerbum', after: '.');

      b.annotations.addAll([
        Annotation('page', t0, t0, {
          'folio': '12r',
          'column': 'a',
          'canvas': 'https://iiif.example.org/canvas/12r',
        }),
        Annotation('alternative', t1, t2, {'kind': 'expan', 'text': 'principio'}),
        Annotation('reading', t2, t3, {'wit': '#B #C', 'text': ''}), // omission
        Annotation('reading', t3, t3, {'wit': '#D', 'text': 'etiam'}), // addition
        Annotation('reading', t3, t3 + 1, {'wit': '#E', 'text': 'sermo'}), // substitution
        Annotation('reading', t3, t3 + 1, {'wit': '#F', 'text': 'verbum'}), // orthography (u/v)
        Annotation('unclear', t1, t2, {'reason': 'faded ink'}),
      ]);

      final pack = Pack.open(b.build());
      // Diplomatic base text is never mutated.
      expect(pack.passageText(0), 'In pncipio erat uerbum.');
      expect(renderDiplomaticView(pack, 0), 'In pncipio erat uerbum.');
      expect(renderDiplomaticView(pack, 0, expandAbbreviations: true), 'In principio erat uerbum.');

      final app = extractApparatus(pack, 0);
      expect(app.map((e) => e.kind), [
        VariantKind.expansion,
        VariantKind.omission,
        VariantKind.addition,
        VariantKind.substitution,
        VariantKind.orthography,
        VariantKind.unclear,
      ]);
      expect(app[1].witnesses, ['B', 'C']);
      expect(app[1].anchor.folio, '12r');
      expect(app[1].anchor.column, 'a');
      expect(app[1].anchor.canvas, 'https://iiif.example.org/canvas/12r');
      expect(app[1].anchor.citation, 'fol. 12r, col. a');
      expect(app[5].certainty, 'uncertain');
    },
  );

  test('compareWitnessPassages compares manuscript, print and critical witnesses side-by-side', () {
    Pack make(String id, String title, String text) {
      final b = PackBuilder(_info(id, title));
      b.passage('1.1');
      final parts = text.split(' ');
      for (var i = 0; i < parts.length; i++) {
        b.token(parts[i], after: i + 1 < parts.length ? ' ' : '');
      }
      return Pack.open(b.build());
    }

    final ms = make('ms-1', 'MS Paris', 'In principio erat uerbum');
    final printEd = make('print-1514', 'Paris 1514', 'In principio erat verbum');
    final om = make('ms-2', 'MS Vat', 'In principio uerbum');
    final add = make('crit-1', 'Critical Ed.', 'In principio quidem erat uerbum');
    final tr = make('ms-3', 'MS Oxford', 'In principio uerbum erat');

    final view = compareWitnessPassages([ms, printEd, om, add, tr], '1.1');
    expect(view.witnesses, hasLength(5));
    expect(view.divergences.map((d) => (d.witnessId, d.kind)), [
      ('print-1514', VariantKind.orthography),
      ('ms-2', VariantKind.omission),
      ('crit-1', VariantKind.addition),
      ('ms-3', VariantKind.transposition),
    ]);
  });

  test('SCH-09: detects transpositions, overlapping spans, uncertain readings and filters', () {
    final b = PackBuilder(_info('ms-tr', 'Codex T'));
    b.passage('1');
    b.token('verbum', after: ' ');
    b.token('erat', after: ' ');
    b.token('apud', after: ' ');
    b.token('Deum', after: '.');
    b.annotations.addAll([
      Annotation('reading', 0, 2, {'wit': '#A', 'text': 'erat verbum'}), // transposition on [0,2)
      Annotation('unclear', 1, 2, {'reason': 'erased'}), // overlaps [0,2) at token 1
      Annotation('reading', 3, 4, {'wit': '#B', 'text': 'Dominum'}), // non-overlapping substitution
    ]);

    final pack = Pack.open(b.build());
    final app = extractApparatus(pack, 0);
    expect(app[0].kind, VariantKind.transposition);
    expect(app[1].kind, VariantKind.unclear);
    expect(app[2].kind, VariantKind.substitution);

    final overlapping = overlappingApparatus(app);
    expect(overlapping, hasLength(2));
    expect(overlapping.map((e) => e.kind), [VariantKind.transposition, VariantKind.unclear]);

    expect(
      filterApparatus(app, kinds: const {VariantKind.transposition}).single.reading,
      'erat verbum',
    );
    expect(filterApparatus(app, onlyUncertain: true).single.kind, VariantKind.unclear);
    expect(filterApparatus(app, onlyOverlapping: true), hasLength(2));
  });
}
