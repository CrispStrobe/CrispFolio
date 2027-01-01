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

  test('SCH-09 detects transpositions, overlapping spans, and uncertain classifications', () {
    final b = PackBuilder(_info('ms-sch09', 'Codex Q'));
    b.passage('1');
    final t0 = b.tokenCount;
    b.token('causa', after: ' ');
    final t1 = b.tokenCount;
    b.token('prima', after: ' ');
    final t2 = b.tokenCount;
    b.token('est', after: ' ');
    final t3 = b.tokenCount;
    b.token('bona', after: '.');

    b.annotations.addAll([
      // Transposition spanning [t0, t2) ("causa prima" -> "prima causa")
      Annotation('reading', t0, t2, {'wit': '#A', 'text': 'prima causa'}),
      // Overlapping uncertain substitution on [t1, t2) ("prima" -> "summa", cert=low)
      Annotation('reading', t1, t2, {'wit': '#B', 'text': 'summa', 'cert': 'low'}),
      // Non-overlapping adjacent omission on [t2, t3) ("est" -> "")
      Annotation('reading', t2, t3, {'wit': '#C', 'text': ''}),
      // Paleographically uncertain reading on [t3, t3 + 1)
      Annotation('unclear', t3, t3 + 1, {'reason': 'damaged margin'}),
    ]);

    final pack = Pack.open(b.build());
    final entries = extractApparatus(pack, 0);
    expect(entries.map((e) => e.kind), [
      VariantKind.transposition,
      VariantKind.substitution,
      VariantKind.omission,
      VariantKind.unclear,
    ]);
    expect(entries.map((e) => e.certainty), ['attested', 'uncertain', 'attested', 'uncertain']);

    // Overlapping spans: [0, 2) and [1, 2) overlap; [2, 3) and [3, 4) are adjacent, not overlapping.
    expect(overlappingApparatusIndices(entries), {0, 1});
    expect(apparatusEntriesOverlap(entries[0], entries[1]), isTrue);
    expect(apparatusEntriesOverlap(entries[1], entries[2]), isFalse);
    expect(apparatusEntriesOverlap(entries[2], entries[3]), isFalse);

    // Filtering by kind, certainty, and overlap.
    expect(filterApparatus(entries, kinds: {VariantKind.transposition}).map((e) => e.reading), [
      'prima causa',
    ]);
    expect(filterApparatus(entries, includeUncertain: false).map((e) => e.kind), [
      VariantKind.transposition,
      VariantKind.omission,
    ]);
    expect(filterApparatus(entries, onlyOverlapping: true).map((e) => e.kind), [
      VariantKind.transposition,
      VariantKind.substitution,
    ]);
    expect(
      filterApparatus(entries, onlyOverlapping: true, includeUncertain: false).map((e) => e.kind),
      [VariantKind.transposition],
    );
  });

  test('SCH-09 detects Arabic diacritic-insensitive transposition without false positives', () {
    final b = PackBuilder(
      PackInfo(
        id: 'ar-ms',
        title: 'Arabic MS',
        language: 'ar',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test',
        references: 'plain',
      ),
    );
    b.passage('1');
    final t0 = b.tokenCount;
    b.token('العقل', after: ' ');
    b.token('الفعّال', after: ' ');
    final t2 = b.tokenCount;
    b.annotations.addAll([
      Annotation('reading', t0, t2, {'wit': '#M', 'text': 'الفعال العقل'}),
      Annotation('reading', t0, t2, {'wit': '#N', 'text': 'العقل الفعال'}),
      Annotation('reading', t0, t2, {'wit': '#P', 'text': 'العقل الهيولاني'}),
    ]);

    final pack = Pack.open(b.build());
    final entries = extractApparatus(pack, 0);
    expect(entries.map((e) => e.kind), [
      VariantKind.transposition,
      VariantKind.orthography,
      VariantKind.substitution,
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

  test('MED-32: FolioAnchor parses IIIF #xywh and explicit region coordinates safely', () {
    final b = PackBuilder(
      PackInfo(
        id: 'ms-iiif',
        title: 'Codex IIIF',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Ed.',
        source: 'test',
        references: 'numbers',
      ),
    );
    b.passage('1');
    b.token('In', after: ' ');
    b.token('principio', after: '.');
    b.annotations.add(
      Annotation('page', 0, 0, {
        'folio': '12r',
        'column': 'b',
        'canvas': 'https://example.org/iiif/ms/canvas/12r#xywh=100,200,400,60',
      }),
    );

    final pack = Pack.open(b.build());
    final anchor = folioAnchorAt(pack, 0);
    expect(anchor.citation, 'fol. 12r, col. b');
    expect(anchor.iiifRegion, (x: 100.0, y: 200.0, width: 400.0, height: 60.0));
    expect(parseIiifRegion('10,20,300,40'), (x: 10.0, y: 20.0, width: 300.0, height: 40.0));
    expect(parseIiifRegion('10,20,0,40'), isNull);
    expect(parseIiifRegion('not-a-region'), isNull);
  });

  test(
    'SCH-09: multi-witness medieval apparatus evaluates folded omissions/additions, triple overlaps, siglum filtering, and summarizeApparatus',
    () {
      Pack make(String id, String title, String text) {
        final b = PackBuilder(_info(id, title));
        b.passage('q1.a1');
        final parts = text.split(' ');
        for (var i = 0; i < parts.length; i++) {
          b.token(parts[i], after: i + 1 < parts.length ? ' ' : '');
        }
        return Pack.open(b.build());
      }

      // Witness B omits "Deus" while differing in capitalization & trailing punctuation.
      // Witness C adds "omnipotens" while differing in capitalization & u/v spelling.
      // Witness D differs only in punctuation (orthography).
      final base = make('ms-base', 'Base', 'In principio creavit Deus caelum.');
      final witB = make('ms-b', 'MS B', 'in principio creavit caelum,');
      final witC = make('ms-c', 'MS C', 'in principio creauit omnipotens Deus caelum');
      final witD = make('ms-d', 'MS D', 'In principio, creavit Deus caelum;');

      final parallel = compareWitnessPassages([base, witB, witC, witD], 'q1.a1');
      expect(parallel.divergences.map((d) => (d.witnessId, d.kind)), [
        ('ms-b', VariantKind.omission),
        ('ms-c', VariantKind.addition),
        ('ms-d', VariantKind.orthography),
      ]);

      // Multi-passage critical edition with triple-overlapping span:
      // transposition [0, 3) + insertion strictly inside at boundary 2 + uncertain lacuna [1, 2).
      final b = PackBuilder(_info('schol-crit', 'Scholastic Apparatus'));
      b
        ..passage('1')
        ..token('prima', after: ' ')
        ..token('causa', after: ' ')
        ..token('movet', after: ' ')
        ..token('omnia', after: '.')
        ..passage('2')
        ..token('mens', after: ' ')
        ..token('humana', after: '.');
      b.annotations.addAll([
        Annotation('reading', 0, 3, {'wit': '#P #V', 'text': 'causa prima movet'}),
        Annotation('reading', 2, 2, {'wit': '#O', 'text': 'semper'}),
        Annotation('supplied', 1, 2, {'wit': '#P', 'reason': 'erased'}),
        Annotation('reading', 3, 4, {'wit': '#V', 'text': 'universa'}),
        Annotation('reading', 4, 6, {'wit': '#O', 'text': 'humana mens'}),
      ]);
      final pack = Pack.open(b.build());

      final p0 = extractApparatus(pack, 0);
      expect(overlappingApparatus(p0), hasLength(3));
      expect(filterApparatus(p0, witnesses: const {'#V'}).map((e) => e.kind), [
        VariantKind.transposition,
        VariantKind.substitution,
      ]);
      expect(
        filterApparatus(p0, witnesses: const {'o'}, onlyOverlapping: true).single.kind,
        VariantKind.addition,
      );

      final summary = summarizeApparatus(pack);
      expect(summary.passageCount, 2);
      expect(summary.passagesWithApparatus, 2);
      expect(summary.totalEntries, 5);
      expect(summary.overlappingEntries, 3);
      expect(summary.uncertainEntries, 1);
      expect(summary.countsByKind[VariantKind.transposition], 2);
      expect(summary.countsByKind[VariantKind.addition], 1);
      expect(summary.countsByKind[VariantKind.lacuna], 1);
      expect(summary.countsByKind[VariantKind.substitution], 1);
      expect(summary.witnessSigla, ['O', 'P', 'V']);

      // Critical-apparatus formatter, TSV & Markdown exports.
      final formatted = p0.map(formatCriticalApparatusEntry).toList();
      expect(formatted.first, contains('prima causa movet ] tr. causa prima movet  P V'));
      final tsv = exportApparatusTsv(pack, witnesses: const {'V'});
      expect(tsv, startsWith('ref\tkind\tstart\tend\tlemma\treading\twitnesses\t'));
      expect(tsv, contains('transposition'));
      expect(tsv, contains('universa'));
      expect(tsv, isNot(contains('humana mens')));
      final md = exportApparatusMarkdown(pack, passage: 0);
      expect(md, contains('### 1'));
      expect(md, contains('] add. semper  O'));

      // Pairwise witness agreement matrix separates exact, orthographic, and substantive matches.
      final matrix = witnessAgreementMatrix([base, witB, witD]);
      expect(matrix, hasLength(3));
      final baseVsD = matrix.singleWhere((m) => m.witnessA == 'ms-base' && m.witnessB == 'ms-d');
      expect(baseVsD.orthographicOnlyMatches, 1);
      expect(baseVsD.substantiveAgreement, 1.0);
      final baseVsB = matrix.singleWhere((m) => m.witnessA == 'ms-base' && m.witnessB == 'ms-b');
      expect(baseVsB.substantiveDivergences, 1);
      expect(baseVsB.substantiveAgreement, 0.0);

      final agTsv = exportWitnessAgreementTsv(matrix);
      expect(
        agTsv,
        startsWith(
          'witness_a\twitness_b\tshared_passages\texact\torthographic_only\t'
          'substantive_divergences\tsubstantive_agreement\n',
        ),
      );
      expect(agTsv, contains('ms-base\tms-d\t1\t0\t1\t0\t1.0000'));

      final agMd = exportWitnessAgreementMarkdown(matrix);
      expect(agMd, contains('# Witness Agreement Matrix'));
      expect(agMd, contains('| `ms-base` | `ms-d` | 1 | 0 | 1 | 0 | 100.0% |'));
    },
  );
}
