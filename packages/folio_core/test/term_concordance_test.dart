import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String title,
  String lang,
  String ref,
  String text, {
  String attribution = 'Ed.',
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: lang,
      licence: Licence.parse('CC-BY-4.0'),
      attribution: attribution,
      source: 'test',
      references: 'numbers',
    ),
  );
  b.passage(ref);
  final words = text.split(' ');
  for (var i = 0; i < words.length; i++) {
    b.token(words[i], after: i + 1 < words.length ? ' ' : '');
  }
  return Pack.open(b.build());
}

void main() {
  test(
    'pilot concordance links Arabic, Judaeo-Arabic, Hebrew, Greek and Latin Active Intellect',
    () {
      final concordance = TerminologyConcordance();
      for (final q in const [
        'العقل الفعّال',
        'العقل الفعال',
        'אלעקל אלפעאל',
        'השכל הפועל',
        'νοῦς ποιητικός',
        'intellectus agens',
      ]) {
        final hits = concordance.lookup(q);
        expect(hits.map((c) => c.id), contains('active-intellect'), reason: 'query=$q');
      }
    },
  );

  test(
    'extractAttestations collects real passage citations with attribution and review status',
    () {
      final concordance = TerminologyConcordance();
      final concept = concordance.lookup('intellectus agens').single;
      final packs = [
        _pack(
          'farabi-ar',
          'Al-Fārābī',
          'ar',
          '1.4',
          'وهو العقل الفعال الذي يخرج المعقولات',
          attribution: 'Al-Fārābī ed.',
        ),
        _pack(
          'guide-ja',
          'Guide (Judaeo-Arabic)',
          'ar',
          '2.4',
          'פי אלעקל אלפעאל ואלנבוה',
          attribution: 'Munk',
        ),
        _pack(
          'guide-he',
          'Moreh Nevukhim',
          'he',
          '2.4',
          'והנה השכל הפועל משפיע עליו',
          attribution: 'Ibn Tibbon',
        ),
        _pack(
          'alex-grc',
          'Alexander De anima',
          'grc',
          '89.1',
          'ὁ νοῦς ποιητικός ἐστιν αἴτιος',
          attribution: 'Bruns',
        ),
        _pack(
          'aquinas-la',
          'De unitate intellectus',
          'la',
          '1.2',
          'Et hic est intellectus agens separatus',
          attribution: 'Leonine',
        ),
      ];

      final found = concordance.extractAttestations(packs, concept);
      expect(found, hasLength(5));
      expect(
        found.map((a) => a.editionId),
        containsAll(['farabi-ar', 'guide-ja', 'guide-he', 'alex-grc', 'aquinas-la']),
      );
      expect(found.every((a) => a.status == TermReviewStatus.candidate), isTrue);
      expect(found.every((a) => a.attribution.isNotEmpty && a.licence == 'CC-BY-4.0'), isTrue);

      for (final a in found) {
        concordance.addAttestation(a);
      }
      final roundTrip = TerminologyConcordance.fromJson(concordance.toJson());
      expect(roundTrip.attestationsFor('active-intellect'), hasLength(5));
      expect(roundTrip.attestationsFor('active-intellect', language: 'la').single.ref, '1.2');
    },
  );
}
