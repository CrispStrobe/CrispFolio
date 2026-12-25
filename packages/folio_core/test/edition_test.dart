import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String language, List<(String ref, List<(String text, String after)>)> ps) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.known.first,
      attribution: 'Test',
      source: 'test',
    ),
  );
  for (final (ref, tokens) in ps) {
    b.passage(ref);
    for (final (text, after) in tokens) {
      b.token(text, after: after);
    }
  }
  return Pack.open(b.build());
}

void main() {
  group('abbreviation table and expansion', () {
    test('parses literal, token, and regex rules with comments and header', () {
      const tsv = '''
# Medieval Latin abbreviations
pattern\texpansion\tkind\tnote
ꝑ\tper\tliteral\tbarred p
dñs\tdominus\ttoken\tnomen sacrum
^(\\p{L}+)q;\$	\${1}que	regex	enclitic que
''';
      final rules = parseAbbreviationTable(tsv);
      expect(rules, hasLength(3));
      expect(rules[0].apply('ꝑsona'), 'persona');
      expect(rules[1].apply('dñs'), 'dominus');
      expect(rules[1].apply('Dñs'), 'Dominus');
      expect(rules[1].apply('DÑS'), 'DOMINUS');
      expect(rules[2].apply('atq;'), 'atque');
      expect(rules[2].apply('itaq;'), 'itaque');
    });

    test('rejects bad kind or invalid regex', () {
      expect(() => parseAbbreviationTable('a\tb\tunknown'), throwsFormatException);
      expect(() => parseAbbreviationTable('[\tb\tregex'), throwsFormatException);
      expect(() => parseAbbreviationTable('only_one_column'), throwsFormatException);
    });
  });

  group('house spelling map', () {
    test('longest-match KEEP shields longer stem from shorter prefix rule', () {
      final rules = parseSpellingMap('''
form\tedition\treason
coeter\tceter\tmedieval oe→e
coetern\tKEEP\tkeep coeternus
Sylvi\tKEEP\tproper name Sylvius
sylvi\tsilvi\tclassicise y→i
iusticia\$\tiustitia\tti before vowel
''');
      final pack = _pack('la-ed', 'la', [
        (
          '1',
          [
            ('Coeteris', ' '),
            ('coeternus', ' '),
            ('Sylvius', ' '),
            ('sylvis', ' '),
            ('iusticia', ' '),
            ('iusticiae', ' '),
            ('Cajetanus', ' '),
          ],
        ),
      ]);
      final res = expandDiplomatic(
        pack,
        spelling: rules,
        allowNames: parseAllowList('Cajetanus\n# comment'),
        normaliseLongS: false,
        expandLigatures: false,
      );
      final edition = res.pack.layer(editionLayer)!;
      final diplomatic = res.pack.layer('text')!;
      // Diplomatic text is strictly untouched.
      expect(
        [for (var i = 0; i < pack.tokenCount; i++) diplomatic.value(i)],
        ['Coeteris', 'coeternus', 'Sylvius', 'sylvis', 'iusticia', 'iusticiae', 'Cajetanus'],
      );
      // Edition layer reflects house rules, KEEP shield, case sensitivity, and whole-word $.
      expect(
        [for (var i = 0; i < pack.tokenCount; i++) edition.value(i)],
        ['Ceteris', 'coeternus', 'Sylvius', 'silvis', 'iustitia', 'iusticiae', 'Cajetanus'],
      );
      expect(res.changes, hasLength(3));
      expect(res.changes[0].reason, 'spelling: medieval oe→e');
      expect(res.pack.info.notes.last, contains('Edition layer expanded deterministically'));
    });
  });

  group('expandDiplomatic pipeline', () {
    test('applies long-s, ligatures, abbreviations, capital-v, and spelling in order', () {
      final pack = _pack('schol', 'la', [
        (
          '1.1',
          [
            ('ſcientia', ' '),
            ('quæſtio', ' '),
            ('ÆTERNVS', ' '),
            ('PROBATVR', ' '),
            ('IV', ' '),
            ('DIVINVS', ' '),
            ('ꝑfectio', ' '),
            ('dñs', ' '),
          ],
        ),
      ]);
      final res = expandDiplomatic(
        pack,
        abbreviations: parseAbbreviationTable('ꝑ\tper\tliteral\tbarred p\ndñs\tdominus\ttoken'),
        normaliseLongS: true,
        expandLigatures: true,
        normaliseCapitalV: true,
      );
      final ed = res.pack.layer(editionLayer)!;
      expect(
        [for (var i = 0; i < res.pack.tokenCount; i++) ed.value(i)],
        [
          'scientia',
          'quaestio',
          'AETERNUS',
          'PROBATUR',
          'IV', // Roman numeral preserved!
          'DIVINUS', // consonantal V kept, vocalic V -> U!
          'perfectio',
          'dominus',
        ],
      );
      // Diplomatic layer unchanged.
      expect(res.pack.layer('text')!.value(0), 'ſcientia');
      expect(res.pack.layer('text')!.value(1), 'quæſtio');
      // Re-running replaces the provenance note rather than duplicating it.
      final rerun = expandDiplomatic(res.pack);
      expect(
        rerun.pack.info.notes.where((n) => n.startsWith('Edition layer expanded')),
        hasLength(1),
      );
      // Edition layer is clean under screenPack.
      final clean = screenPack(res.pack, layer: editionLayer);
      expect(clean.findings, isEmpty);
    });
  });

  group('screenPack mechanical QA checks', () {
    test('flags abbrev marks, long-s, ligatures, stray script, hyphen seams, and capital-V', () {
      final pack = _pack('qa', 'la', [
        (
          'f1r.1',
          [
            ('ſumma', ' '),
            ('quæ', ' '),
            ('ꝑsona', ' '),
            ('atq', '; '),
            ('tāquam', ' '),
            ('ecclesię', ' '),
            ('De\u0430', ' '), // Latin De + Cyrillic а
            ('PROBATVR', ' '),
            ('XIV', ' '),
            ('incom-', ''),
          ],
        ),
        ('f1r.2', [('prehenſibilis', ' '), ('finis', '-\n')]),
      ]);

      final report = screenPack(pack);
      expect(report.counts[ScreenKind.longS], 2);
      expect(report.counts[ScreenKind.ligature], 1);
      expect(report.counts[ScreenKind.abbrevMark], 4); // ꝑsona, atq;, tāquam, ecclesię
      expect(report.counts[ScreenKind.strayScript], 1); // Deа
      expect(report.counts[ScreenKind.capitalV], 1); // PROBATVR (XIV ignored!)
      expect(report.counts[ScreenKind.hyphenSeam], 2); // incom-, finis-

      // Allowlist suppresses specific tokens.
      final filtered = screenPack(pack, allow: {'PROBATVR', 'quæ'});
      expect(filtered.counts[ScreenKind.capitalV], isNull);
      expect(filtered.counts[ScreenKind.ligature], isNull);
    });
  });

  group('spellingCandidates', () {
    test('groups intra-text spelling variants using historical spellingKey', () {
      final pack = _pack('var', 'la', [
        (
          '1',
          [
            for (var i = 0; i < 4; i++) ('inhaerentia', ' '),
            for (var i = 0; i < 2; i++) ('inherentia', ' '),
            for (var i = 0; i < 3; i++) ('iustitia', ' '),
            for (var i = 0; i < 3; i++) ('iusticia', ' '),
            ('michi', ' '), // below floor=2
            ('mihi', ' '),
            ('mihi', ' '),
          ],
        ),
      ]);
      final candidates = spellingCandidates(pack, floor: 2);
      expect(candidates, hasLength(2));
      // Sorted by secondary count descending: iustitia/iusticia (3) before inhaerentia/inherentia (2).
      expect(candidates[0].forms, [('iusticia', 3), ('iustitia', 3)]);
      expect(candidates[1].forms, [('inhaerentia', 4), ('inherentia', 2)]);

      // Lowering floor to 1 surfaces michi/mihi as well.
      final all = spellingCandidates(pack, floor: 1);
      expect(all, hasLength(3));
    });
  });
}
