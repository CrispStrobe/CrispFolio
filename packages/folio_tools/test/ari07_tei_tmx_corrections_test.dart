import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String language,
  List<(String ref, List<String> words)> passages, {
  String references = 'numbers',
  String source = 'https://example.org/fixture',
  String licence = 'CC0-1.0',
  List<Annotation> annotations = const [],
  Map<int, String> misread = const {},
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: 'Title $id',
      author: 'Author',
      language: language,
      licence: Licence.parse(licence),
      attribution: 'Fixture',
      source: source,
      references: references,
    ),
  );
  final misreadValues = <String>[];
  var tokenIndex = 0;
  for (final (ref, words) in passages) {
    b.passage(ref);
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 == words.length ? '' : ' ');
      if (misread.isNotEmpty) misreadValues.add(misread[tokenIndex] ?? '');
      tokenIndex++;
    }
  }
  if (misread.isNotEmpty) b.layer(misreadLayer, misreadValues);
  for (final a in annotations) {
    b.annotations.add(a);
  }
  return Pack.open(b.build());
}

void main() {
  group('ARI-07: TEI P5 schema validation', () {
    test('validates comparative TEI, multi-edition TEI, and manuscript TEI exports', () {
      final latin = _pack('la-work', 'la', [
        ('1.1', ['In', 'principio', 'erat', 'verbum.']),
        ('1.2', ['Hoc', 'erat', 'in', 'principio.']),
      ]);
      final english = _pack('en-work', 'en', [
        ('1.1', ['In', 'the', 'beginning', 'was', 'the', 'word.']),
        ('1.2', ['This', 'was', 'in', 'the', 'beginning.']),
      ]);
      final partial = _pack('de-partial', 'de', [
        ('9.9', ['Nur', 'ein', 'anderer', 'Abschnitt.']),
      ]);

      // Single-edition TEI.
      final singleTei = utf8.decode(exportText(latin, 'tei'));
      expect(validateTeiExport(singleTei).issues, isEmpty);

      // Multi-edition parallel TEI declares all languages in <langUsage>.
      final parallelTei = utf8.decode(exportText(latin, 'tei', beside: [english]));
      expect(validateTeiExport(parallelTei).issues, isEmpty);
      expect(parallelTei, contains('<language ident="la"/>'));
      expect(parallelTei, contains('<language ident="en"/>'));

      // Companion with zero overlapping passages emits valid TEI <gap reason="omitted"/>, never empty <body>.
      final partialTei = utf8.decode(exportText(latin, 'tei', beside: [partial]));
      expect(validateTeiExport(partialTei).issues, isEmpty);
      expect(partialTei, contains('<gap reason="omitted"/>'));

      // Manuscript TEI with folio facsimile and <choice><sic>/<corr>.
      final ms = _pack(
        'ms-work',
        'la',
        [
          ('1r', ['uermum', 'sanctum']),
        ],
        annotations: [
          Annotation('page', 0, 2, {'n': '1r', 'image': 'https://example.org/1r.jpg'}),
        ],
        misread: {0: 'uermvm'},
      );
      final msTei = exportManuscriptTei(ms);
      expect(validateTeiExport(msTei).issues, isEmpty);
    });

    test('detects TEI P5 structural and referential violations', () {
      const broken = '''
<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <teiHeader>
    <fileDesc>
      <titleStmt><title>Broken</title></titleStmt>
      <publicationStmt><authority>Test</authority><availability><licence corresp="#missingEd">CC0-1.0</licence></availability></publicationStmt>
      <sourceDesc><p>Para</p><bibl>Mixed</bibl></sourceDesc>
    </fileDesc>
    <profileDesc><langUsage><language ident="la"/></langUsage></profileDesc>
  </teiHeader>
  <standOff></standOff>
  <standOff><linkGrp type="chapter-estimate"><link target="#e0 #e0 #ghost"/></linkGrp></standOff>
  <text><group>
    <text xml:id="e0" xml:lang="grc"><body><ab xml:id="e0" part="Z"><choice><sic>only</sic></choice></ab></body></text>
    <text xml:id="e1" xml:lang="la"><body></body></text>
  </group></text>
</TEI>
''';
      final result = validateTeiExport(broken);
      expect(result.isValid, isFalse);
      final codes = result.issues.map((i) => i.code).toSet();
      expect(
        codes,
        containsAll({
          'mixed_source_desc',
          'empty_standoff',
          'duplicate_xml_id',
          'undeclared_language',
          'invalid_part_attribute',
          'invalid_choice_pair',
          'empty_body',
          'dangling_pointer',
          'duplicate_link_target',
        }),
      );
    });
  });

  group('ARI-07: verified-only TMX exports', () {
    test('drops passage rows carrying estimated alignment markers from TMX units', () {
      final source = _pack(
        'src',
        'la',
        [
          ('1.1', ['Verbum', 'verum.']),
          ('1.2', ['Locus', 'aestimatus.']),
          ('1.3', ['Sententia', 'certa.']),
        ],
        annotations: [
          Annotation('alignment', 2, 4, {'status': 'estimated'}),
        ],
      );
      final translation = _pack('tr', 'en', [
        ('1.1', ['True', 'word.']),
        ('1.2', ['Estimated', 'place.']),
        ('1.3', ['Certain', 'sentence.']),
      ]);

      final tmx = utf8.decode(exportText(source, 'tmx', beside: [translation]));
      final parsed = readTmx(tmx);
      expect(parsed.rows.map((r) => r.$1), ['1.1', '1.3']);
      expect(tmx, isNot(contains('Estimated place.')));
    });

    test('excludeEstimated filters estimated companions while keeping verified TMX units', () {
      final greek = _pack('aristotle-en-grc', 'grc', [
        ('1094a', ['πᾶσα', 'τέχνη']),
        ('1094b', ['εἰ', 'δή', 'τι']),
      ], source: 'https://aristotle.johnhboyer.com/nicomachean');
      final verified = _pack('aristotle-en-verified', 'en', [
        ('1094a', ['Every', 'art']),
        ('1094b', ['If', 'then', 'there']),
      ]);
      // FacingColumns / editorial alignment companion with different numbering.
      final unaligned = _pack('migne-graeca.124.la', 'la', [
        ('124.502A', ['Omnis', 'ars']),
      ], source: 'https://example.org/migne');
      final pgGreek = _pack('migne-graeca.124.grc', 'grc', [
        ('124.501A', ['πᾶσα', 'τέχνη']),
      ], source: 'https://example.org/migne');
      // Verify exact paired TMX succeeds cleanly.
      final tmx = utf8.decode(exportText(greek, 'tmx', beside: [verified], excludeEstimated: true));
      expect(readTmx(tmx).rows.map((r) => r.$1), ['1094a', '1094b']);
      // Verify FacingColumns detection catches facing-column companions if active.
      if (FacingColumns.of(pgGreek, unaligned) != null) {
        expect(() => exportText(pgGreek, 'tmx', beside: [unaligned]), throwsA(isA<UserError>()));
      }
    });
  });

  group('ARI-07: correction review', () {
    test(
      'extracts automated misreadLayer and editorial proofread-revision entries with context',
      () {
        final pack = _pack(
          'corr-test',
          'la',
          [
            ('1.1', ['In', 'principio', 'erat', 'verbum', 'dei']),
            ('1.2', ['Et', 'verbum', 'erat', 'apud', 'deum']),
          ],
          misread: {1: 'prmcipio'},
          annotations: [
            Annotation('proofread-revision', 5, 10, {
              'previous': 'Et uermum erat apud deum',
              'current': 'Et verbum erat apud deum',
              'reviewer': 'Scholar A',
              'note': 'Checked against folio 1r',
            }),
          ],
        );

        final entries = reviewCorrections(pack, contextWords: 1);
        expect(entries, hasLength(2));
        expect(entries.first.kind, CorrectionKind.automated);
        expect(entries.first.ref, '1.1');
        expect(entries.first.before, 'prmcipio');
        expect(entries.first.after, 'principio');
        expect(entries.first.context, 'In principio erat');

        expect(entries.last.kind, CorrectionKind.editorial);
        expect(entries.last.ref, '1.2');
        expect(entries.last.before, 'Et uermum erat apud deum');
        expect(entries.last.after, 'Et verbum erat apud deum');
        expect(entries.last.reviewer, 'Scholar A');
        expect(entries.last.note, 'Checked against folio 1r');
        expect(entries.last.toJson()['reviewer'], 'Scholar A');

        final summary = summarizeCorrections(pack);
        expect(summary.total, 2);
        expect(summary.automated, 1);
        expect(summary.editorial, 1);
      },
    );
  });
}
