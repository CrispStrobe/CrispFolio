import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(String id, String? author, String title, {String language = 'grc'}) => PackInfo(
  id: id,
  title: title,
  author: author,
  language: language,
  licence: Licence.parse('CC-BY-4.0'),
  attribution: '',
  source: 'fixture',
);

void main() {
  test('every pilot claim names a real canonical work and original evidence', () {
    final ids = canonicalScholarlyWorks.map((w) => w.id).toSet();
    final primaryByWork = <String, int>{};
    final traditionsByWork = <String>{};
    final regionsByWork = <String>{};
    for (final claim in cataloguePilotClaims) {
      expect(ids, contains(claim.targetId));
      expect(claim.scope, CatalogueFacetScope.work);
      expect(claim.source, isNotEmpty);
      expect(claim.licence.storeSafe, isTrue);
      expect(
        claim.dimension,
        anyOf(
          CatalogueFacetDimension.subject,
          CatalogueFacetDimension.form,
          CatalogueFacetDimension.tradition,
          CatalogueFacetDimension.region,
        ),
      );
      if (claim.primary) {
        expect(claim.dimension, CatalogueFacetDimension.subject);
        primaryByWork.update(claim.targetId, (n) => n + 1, ifAbsent: () => 1);
      }
      if (claim.dimension == CatalogueFacetDimension.tradition) {
        traditionsByWork.add(claim.targetId);
      }
      if (claim.dimension == CatalogueFacetDimension.region) {
        regionsByWork.add(claim.targetId);
      }
    }
    expect(primaryByWork.length, greaterThanOrEqualTo(54));
    expect(traditionsByWork.length, greaterThanOrEqualTo(54));
    expect(regionsByWork.length, greaterThanOrEqualTo(54));
    for (final count in primaryByWork.values) {
      expect(count, 1);
    }

    final authorIds = canonicalScholarlyAuthors.map((a) => a.id).toSet();
    for (final claim in catalogueAuthorRegionClaims) {
      expect(authorIds, contains(claim.targetId));
      expect(claim.scope, CatalogueFacetScope.author);
      expect(claim.dimension, CatalogueFacetDimension.region);
      expect(claim.source, isNotEmpty);
      expect(claim.licence.storeSafe, isTrue);
    }
  });

  test('new work subjects apply to exact titles and not neighbouring works', () {
    final index = CataloguePilotIndex(forStore: true);
    for (final (author, title, path) in [
      ('al-Bīrūnī', 'Taḥqīq mā li-l-Hind', 'religion'),
      ('Rashi', 'Rashi on Amos', 'religion'),
      ('Galen', 'On the Natural Faculties', 'science/medicine'),
      ('Bede', 'Historia ecclesiastica gentis Anglorum', 'history'),
      ('Plato', 'Theaetetus', 'philosophy/epistemology'),
    ]) {
      final claims = index.claimsFor(_info(title, author, title));
      expect(claims.where((c) => c.primary).single.path, path);
    }
    expect(index.claimsFor(_info('different', 'Rashi', 'Rashi on Job')), isEmpty);
    expect(index.claimsFor(_info('other', 'Plato', 'On the Natural Faculties')), isEmpty);
  });

  for (final store in [false, true]) {
    test('reviewed work tags apply across translations, not homonymous works ($store)', () {
      final index = CataloguePilotIndex(forStore: store);
      final greek = index.claimsFor(_info('a', 'Plato', 'Πολιτεία'));
      final german = index.claimsFor(_info('b', 'Plato', 'Der Staat', language: 'de'));
      expect(
        greek.map((c) => c.path),
        containsAll([
          'philosophy/political-philosophy',
          'dialogue',
          'platonic',
          'mediterranean/greece',
        ]),
      );
      expect(greek.where((c) => c.primary).single.path, 'philosophy/political-philosophy');
      expect(german.map((c) => c.path), unorderedEquals(greek.map((c) => c.path)));

      final kantDe = index.claimsFor(
        _info('k1', 'Immanuel Kant', 'Kritik der reinen Vernunft', language: 'de'),
      );
      final kantEn = index.claimsFor(
        _info('k2', 'Kant', 'Critique of Pure Reason', language: 'en'),
      );
      expect(
        kantDe.map((c) => c.path),
        containsAll(['philosophy/epistemology', 'treatise', 'german-idealism', 'europe/germany']),
      );
      expect(kantEn.map((c) => c.path), unorderedEquals(kantDe.map((c) => c.path)));

      final sadraAr = index.claimsFor(
        _info('s1', 'صدر الدين الشيرازي', 'الأسفار الأربعة', language: 'ar'),
      );
      expect(
        sadraAr.map((c) => c.path),
        containsAll([
          'philosophy/metaphysics',
          'treatise',
          'transcendent-theosophy',
          'west-asia/iran',
        ]),
      );

      // Maimonides' Guide written in Judaeo-Arabic has Egypt (Fustat) region, never inferred from script.
      final guide = index.claimsFor(
        _info('m1', 'Maimonides', 'Guide for the Perplexed', language: 'jrb'),
      );
      expect(
        guide.map((c) => c.path),
        containsAll(['philosophy', 'jewish-philosophy', 'mediterranean/egypt']),
      );

      expect(index.claimsFor(_info('c', 'Unidentified writer', 'Republic')), isEmpty);
      expect(index.claimsFor(_info('d', null, 'Republic')), isEmpty);
      expect(index.claimsFor(_info('e', 'Aristotle', 'Republic')), isEmpty);
      expect(index.claimsFor(_info('f', 'Plato', 'Unreviewed work')), isEmpty);
    });
  }
}
