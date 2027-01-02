import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  group('CAT-09: GuidedQuerySpec structured builder & Arabic pack audit', () {
    test('compiles mixed form/lemma/root/exact, alternatives, wildcards, and proximity modes', () {
      const samePassage = GuidedQuerySpec(
        terms: [
          GuidedQueryTerm(field: QueryTermField.lemma, alternatives: ['λόγος', 'ῥῆμα']),
          GuidedQueryTerm(field: QueryTermField.form, alternatives: ['ἀρχ'], wildcardSuffix: true),
          GuidedQueryTerm(field: QueryTermField.exact, alternatives: ['θεός'], negated: true),
        ],
        proximity: QueryProximityMode.samePassage,
      );
      expect(samePassage.buildQueryString(), 'lemma:λόγος|ῥῆμα ἀρχ* -text=θεός');
      expect(samePassage.parse().layers, {'lemma', 'text'});

      const ordered = GuidedQuerySpec(
        terms: [
          GuidedQueryTerm(field: QueryTermField.root, alternatives: ['علم', 'عقل']),
          GuidedQueryTerm(field: QueryTermField.lemma, alternatives: ['نفس']),
        ],
        proximity: QueryProximityMode.orderedProximity,
        maxGap: 2,
      );
      expect(ordered.buildQueryString(), '"root:علم|عقل ..2 lemma:نفس"');
      expect(ordered.parse().layers, {'root', 'lemma'});

      const unordered = GuidedQuerySpec(
        terms: [
          GuidedQueryTerm(field: QueryTermField.form, alternatives: ['عقل']),
          GuidedQueryTerm(field: QueryTermField.form, alternatives: ['نفس']),
        ],
        proximity: QueryProximityMode.unorderedProximity,
        maxGap: 4,
      );
      expect(unordered.buildQueryString(), 'عقل NEAR/4 نفس');
    });

    test(
      'Arabic clitic-aware matching hits unsegmented proclitics while preserving exact originals and layer warnings',
      () {
        final b = PackBuilder(
          PackInfo(
            id: 'ar-unsegmented',
            title: 'Kitab al-Nafs',
            author: 'Ibn Sina',
            language: 'ar',
            references: 'plain',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Fixture',
            source: 'fixture',
            revision: 'rev-ar-1',
          ),
        );
        b
          ..passage('1')
          ..token('والعلم', after: ' ')
          ..token('بالعقل', after: ' ')
          ..token('شريف', after: '');
        final pack = Pack.open(b.build());

        // Clitic-aware ordered proximity query matches "والعلم" ..1 "بالعقل" even without lemma/root layers.
        const spec = GuidedQuerySpec(
          terms: [
            GuidedQueryTerm(alternatives: ['علم'], cliticAware: true),
            GuidedQueryTerm(alternatives: ['عقل'], cliticAware: true),
          ],
          proximity: QueryProximityMode.orderedProximity,
          maxGap: 1,
        );
        final hits = spec.parse().run(pack);
        expect(hits, hasLength(1));
        expect(
          pack.text(hits.single.spans.first.start, hits.single.spans.first.end).trim(),
          'والعلم بالعقل',
        );

        // Auditing a root+lemma query against a pack lacking those layers emits explicit non-silent warnings.
        const rootSpec = GuidedQuerySpec(
          terms: [
            GuidedQueryTerm(field: QueryTermField.root, alternatives: ['علم']),
            GuidedQueryTerm(field: QueryTermField.lemma, alternatives: ['عقل']),
          ],
        );
        final audit = rootSpec.auditPack(pack);
        expect(audit.supported, isFalse);
        expect(audit.missingLayers, containsAll(['root', 'lemma']));
        expect(audit.warnings.single, contains('ar-unsegmented'));
      },
    );

    test(
      'cross-page/volume phrase matching works across page annotations and flags crossesPageBoundary',
      () {
        final b = PackBuilder(
          PackInfo(
            id: 'ar-paged-vol',
            title: 'al-Shifa',
            author: 'Ibn Sina',
            language: 'ar',
            references: 'plain',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Cairo 1952',
            source: 'https://example.org/shifa',
            revision: 'rev-52',
          ),
        );
        b
          ..passage('1')
          ..token('العقل', after: ' ')
          ..token('الفعال', after: ' ')
          ..token('واحد', after: '');
        b.annotations.add(
          Annotation('page', 0, 0, {'n': 'vol. I, p. 12', 'edition': 'Cairo 1952'}),
        );
        b.annotations.add(
          Annotation('page', 1, 2, {'n': 'vol. I, p. 13', 'edition': 'Cairo 1952'}),
        );
        final pack = Pack.open(b.build());

        const spec = GuidedQuerySpec(
          terms: [
            GuidedQueryTerm(alternatives: ['العقل']),
            GuidedQueryTerm(alternatives: ['الفعال']),
          ],
          proximity: QueryProximityMode.orderedProximity,
          maxGap: 0,
        );
        final hits = spec.parse().run(pack);
        expect(hits, hasLength(1));

        final bundle = buildSearchResultExport([(pack, hits)], query: spec.buildQueryString());
        expect(bundle.rows, hasLength(1));
        expect(bundle.rows.single.crossesPageBoundary, isTrue);
        expect(bundle.rows.single.originalVolumePage, 'vol. I, p. 12–vol. I, p. 13');
      },
    );
  });

  group('CAT-09: Formula-safe TSV & OOXML XLSX search-result export', () {
    test(
      'neutralizes spreadsheet formulas, preserves Unicode, reports truncation, and produces valid XLSX ZIP',
      () {
        final b = PackBuilder(
          PackInfo(
            id: 'formula-ed',
            title: '=HYPERLINK("http://evil","Title")',
            author: '+Author',
            language: 'ar',
            references: 'plain',
            licence: Licence.parse('CC-BY-4.0'),
            attribution: '@Attr',
            source: 'https://example.org/src',
            revision: 'rev-9',
          ),
        );
        b
          ..passage('1')
          ..token('=علم', after: ' ')
          ..token('المبادئ', after: '')
          ..passage('2')
          ..token('=علم', after: ' ')
          ..token('النهاية', after: '');
        b.annotations.add(Annotation('page', 0, 1, {'n': 'p. 44', 'edition': 'Beirut 1964'}));
        final pack = Pack.open(b.build());

        final q = Query.parse('text==علم');
        final hits = q.run(pack);
        expect(hits, hasLength(2));

        // Limit to 1 row to verify explicit truncation & partial disclosure.
        final bundle = buildSearchResultExport(
          [(pack, hits)],
          query: 'text==علم',
          maxRows: 1,
          scopeSummary: 'Test scope',
          warnings: const ['Skipped 1 pack lacking lemma layer'],
        );
        expect(bundle.exportedRows, 1);
        expect(bundle.totalMatchingPassages, 2);
        expect(bundle.totalMatchingSpans, 2);
        expect(bundle.truncated, isTrue);
        expect(bundle.rows.single.originalVolumePage, 'p. 44');
        expect(bundle.rows.single.sourceVersion, 'rev-9');

        // TSV neutralizes leading =, +, @ formula triggers and preserves Arabic Unicode.
        final tsv = exportSearchResultsTsv(bundle);
        final lines = tsv.trim().split('\n');
        expect(lines, hasLength(2));
        expect(lines.first, contains('edition_id\tref\tmatched_span'));
        expect(lines[1], contains("'=علم"));
        expect(lines[1], contains("'=HYPERLINK("));
        expect(lines[1], contains("'+Author"));
        expect(lines[1], contains("'@Attr"));
        expect(lines[1], contains('المبادئ'));

        // XLSX bytes start with PK\x03\x04 ZIP magic and embed both Results & Info sheets with escaped formula prefix.
        final xlsx = exportSearchResultsXlsx(bundle);
        expect(xlsx.sublist(0, 4), [0x50, 0x4B, 0x03, 0x04]);
        final rawText = latin1.decode(xlsx);
        expect(rawText, contains('xl/worksheets/sheet1.xml'));
        expect(rawText, contains('xl/worksheets/sheet2.xml'));
        expect(rawText, contains('name="Results"'));
        expect(rawText, contains('name="Info"'));
        expect(rawText, contains('&apos;=HYPERLINK'));
        expect(rawText, contains('truncated'));
      },
    );
  });
}
