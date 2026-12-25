import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show addPassage;
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _pack(String id, String language, Map<String, String> passages, {String? numbering}) {
  final builder = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
      references: 'bible',
      numbering: numbering,
    ),
  );
  for (final MapEntry(:key, :value) in passages.entries) {
    addPassage(builder, key, value);
  }
  return Pack.open(builder.build());
}

void main() {
  group('chrfScore and wordF1Score', () {
    test('returns 1 for identical texts and 0 for disjoint texts', () {
      expect(chrfScore('Im Anfang war das Wort.', 'Im Anfang war das Wort.'), closeTo(1.0, 1e-9));
      expect(chrfScore('abc', 'xyz'), 0.0);
      expect(chrfScore('', ''), 1.0);
      expect(chrfScore('abc', ''), 0.0);
      expect(
        wordF1Score('Im Anfang war das Wort', 'Im Anfang war das Wort', 'de'),
        closeTo(1.0, 1e-9),
      );
      expect(wordF1Score('Haus Baum', 'Vogel Stein', 'de'), 0.0);
    });

    test('a letter counts the same whether its accent is a character of its own', () {
      expect(chrfScore('Go\u0308tter', 'G\u00F6tter'), closeTo(1.0, 1e-9));
    });

    test('ranks closer morphological variant higher than distant translation', () {
      const ref = 'Im Anfang war das Wort, und das Wort war bei Gott.';
      const close = 'Am Anfang war das Wort, und das Wort war bei Gott.';
      const distant = 'Zu Beginn bestand die Rede und sie weilte nahe dem Herrn.';
      expect(chrfScore(close, ref), greaterThan(chrfScore(distant, ref)));
      expect(wordF1Score(close, ref, 'de'), greaterThan(wordF1Score(distant, ref, 'de')));
    });
  });

  group('compareTranslations', () {
    test(
      'scores candidates, detects doubts, calibrates clean vs doubtful chrF, and renders Markdown',
      () {
        final source = _pack('gnt', 'grc', {
          'JHN.1.1': 'Ἐν ἀρχῇ ἦν ὁ λόγος, καὶ ὁ λόγος ἦν πρὸς τὸν θεόν.',
          'JHN.1.2': 'οὗτος ἦν ἐν ἀρχῇ πρὸς τὸν θεόν, καὶ 12 ἄνδρες ἦσαν ἐκεῖ.',
          'JHN.1.3': 'πάντα δι’ αὐτοῦ ἐγένετο, καὶ χωρὶς αὐτοῦ ἐγένετο οὐδὲ ἕν.',
        });
        final reference = _pack('luther', 'de', {
          'JHN.1.1': 'Im Anfang war das Wort, und das Wort war bei Gott.',
          'JHN.1.2': 'Dasselbe war im Anfang bei Gott, und 12 Männer waren dort.',
          'JHN.1.3':
              'Alle Dinge sind durch dasselbe gemacht, und ohne dasselbe ist nichts gemacht.',
        });
        final good = _pack('model-a', 'de', {
          'JHN.1.1': 'Am Anfang war das Wort, und das Wort war bei Gott.',
          'JHN.1.2': 'Dieses war am Anfang bei Gott, und 12 Männer waren dort.',
          'JHN.1.3': 'Alles wurde durch dasselbe gemacht, und ohne dasselbe entstand nichts.',
        });
        final flawed = _pack('model-b', 'de', {
          'JHN.1.1': 'Ἐν ἀρχῇ ἦν ὁ λόγος, καὶ ὁ λόγος ἦν πρὸς τὸν θεόν.', // wrong script
          'JHN.1.2':
              'Dieses war am Anfang bei Gott, und einige Männer waren dort.', // missing number 12
          'JHN.1.3': 'Alles wurde gemacht gemacht gemacht gemacht gemacht.', // repetition
        });

        final comparison = compareTranslations(
          source: source,
          reference: reference,
          candidates: {'model-a': good, 'model-b': flawed},
          guide: Guide(glossary: Guide.parseGlossary('λόγος = Wort')),
        );

        expect(comparison.sharedPassages, 3);
        expect(comparison.referenceReport.doubtCount, 0);
        expect(comparison.referenceReport.meanChrf, closeTo(1.0, 1e-9));

        // Ranked best chrF first.
        expect(comparison.reports.first.name, 'model-a');
        expect(comparison.reports.last.name, 'model-b');

        final reportA = comparison.reports.first;
        expect(reportA.doubtCount, 0);
        expect(reportA.meanChrf, greaterThan(0.65));
        expect(reportA.meanChrfClean, closeTo(reportA.meanChrf, 1e-9));
        expect(reportA.meanChrfDoubtful, isNull);

        final reportB = comparison.reports.last;
        expect(reportB.doubtCount, 3);
        expect(reportB.doubtBreakdown[Doubt.script], 1);
        expect(reportB.doubtBreakdown[Doubt.numbers], 1);
        expect(reportB.doubtBreakdown[Doubt.repeats], 1);
        expect(reportB.meanChrf, lessThan(reportA.meanChrf));

        final md = comparison.toMarkdown();
        expect(md, contains('| Translation | chrF | Word F1 |'));
        expect(md, contains('luther *(ref)*'));
        expect(md, contains('model-a'));
        expect(md, contains('model-b'));
        expect(md, contains('numbers:1'));

        final json = comparison.toJson(includePassages: true);
        expect(json['sharedPassages'], 3);
        expect((json['candidates'] as List), hasLength(2));
      },
    );

    test('compares the same verses where Bibles count differently', () {
      // Malachi 3:19 of the Hebrew is 4:1 in Luther's Bible.
      final comparison = compareTranslations(
        source: _pack('wlc', 'hbo', {'MAL.3.18': 'ושבתם וראיתם', 'MAL.3.19': 'כי הנה היום בא'}),
        reference: _pack('luther', 'de', {
          'MAL.3.18': 'Ihr sollt wiederum sehen',
          'MAL.4.1': 'Denn siehe, es kommt ein Tag',
        }, numbering: 'eng'),
        candidates: {
          'model': _pack('model', 'de', {
            'MAL.3.18': 'Ihr sollt wiederum sehen',
            'MAL.3.19': 'Denn siehe, es kommt ein Tag',
          }),
        },
      );
      expect(comparison.sharedPassages, 2);
      expect(comparison.reports.single.meanChrf, closeTo(1, 1e-9));
    });
  });
}
