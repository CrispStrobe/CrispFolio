import 'catalogue_facets.dart';
import 'licence.dart';
import 'pack.dart';
import 'scholarly_identity.dart';
import 'work_identity.dart';

/// A deliberately small set of factual, work-level classifications, keyed to
/// reviewed work authorities. The evidence is the original work (not the
/// wording or metadata of any modern edition). These public-domain facts do
/// not change the licence of an edition or translation. No author affiliation
/// or geographic origin is inferred from language, name or collection.
final cataloguePilotClaims = List<CatalogueFacetClaim>.unmodifiable([
  for (final (work, subject, evidence) in const [
    ('aristotle/nicomachean-ethics', 'philosophy/ethics', 'Nicomachean Ethics I.1–2'),
    ('aristotle/metaphysics', 'philosophy/metaphysics', 'Metaphysics IV.1'),
    ('aristotle/de-anima', 'philosophy/natural-philosophy', 'De anima I.1'),
    ('aristotle/categories', 'philosophy/logic', 'Categories 1–4'),
    ('plato/republic', 'philosophy/political-philosophy', 'Republic II–IV'),
    ('plato/timaeus', 'philosophy/natural-philosophy', 'Timaeus 27d–29d'),
    ('plato/phaedo', 'philosophy/metaphysics', 'Phaedo 64c–67b'),
    ('plato/symposium', 'philosophy/ethics', 'Symposium 201d–212a'),
    ('maimonides/guide-for-the-perplexed', 'philosophy', 'Guide for the Perplexed, introduction'),
    ('maimonides/mishneh-torah', 'law/religious-law', 'Mishneh Torah, introduction'),
    ('al-ghazali/tahafut-al-falasifa', 'philosophy', 'Tahāfut al-falāsifa, introduction'),
    ('ibn-rushd/tahafut-al-tahafut', 'philosophy', 'Tahāfut al-tahāfut, first discussion'),
    ('thomas-aquinas/summa-theologiae', 'religion/theology', 'Summa theologiae I, q. 1'),
    (
      'thomas-aquinas/de-ente-et-essentia',
      'philosophy/metaphysics',
      'De ente et essentia, prologue',
    ),
    ('augustine/de-trinitate', 'religion/theology', 'De Trinitate I.1'),
    ('patanjali/yogasutra', 'philosophy', 'Yogasūtra I.1–4'),
  ])
    _claim(work, CatalogueFacetDimension.subject, subject, evidence),
  for (final (work, form, evidence) in const [
    ('plato/republic', 'dialogue', 'Republic I'),
    ('plato/timaeus', 'dialogue', 'Timaeus 17a–20c'),
    ('plato/phaedo', 'dialogue', 'Phaedo 57a–59c'),
    ('plato/symposium', 'dialogue', 'Symposium 172a–174a'),
    ('judah-halevi/kuzari', 'dialogue', 'Kuzari I'),
    ('augustine/confessiones', 'autobiography', 'Confessiones I–IX'),
    ('asvaghosa/buddhacarita', 'poetry/epic', 'Buddhacarita I'),
    ('patanjali/yogasutra', 'aphorisms', 'Yogasūtra I'),
    ('thomas-aquinas/summa-theologiae', 'scholastic-question', 'Summa theologiae I, q. 1'),
    ('aristotle/categories', 'treatise', 'Categories 1–4'),
    ('aristotle/de-anima', 'treatise', 'De anima I.1'),
  ])
    _claim(work, CatalogueFacetDimension.form, form, evidence),
]);

CatalogueFacetClaim _claim(
  String work,
  CatalogueFacetDimension dimension,
  String path,
  String evidence,
) => CatalogueFacetClaim(
  dimension: dimension,
  scope: CatalogueFacetScope.work,
  targetId: 'work:$work',
  path: path,
  source: evidence,
  sourceRevision: 'pilot-v1',
  licence: Licence.parse('LicenseRef-Public-Domain'),
);

/// Match only an explicitly reviewed canonical work, rather than a coincidental
/// fallback slug. No claims are attached to a merely similar title.
class CataloguePilotIndex {
  CataloguePilotIndex({required bool forStore})
    : _index = CatalogueFacetIndex(cataloguePilotClaims, forStore: forStore);

  final CatalogueFacetIndex _index;
  final _authors = <String, ScholarlyAuthorRecord?>{};
  final _works = <(String, String), List<CatalogueFacetClaim>>{};

  List<CatalogueFacetClaim> claimsFor(PackInfo info) {
    final raw = info.author ?? '';
    if (isAmbiguousShortAuthorName(raw)) return const [];
    final author =
        _authors.putIfAbsent(
          authorGroupOf(info),
          () => lookupScholarlyAuthor(authorGroupOf(info)),
        ) ??
        _authors.putIfAbsent(raw, () => lookupScholarlyAuthor(raw));
    if (author == null) return const [];
    // Only work-scoped claims are cached by work title. A title alone cannot
    // match a reviewed work by a different or unidentified author.
    return _works.putIfAbsent((author.id, info.title), () {
      final identity = ScholarlyIdentity.fromPackInfo(info);
      if (identity.authorRecord?.id != author.id || identity.workRecord?.authorId != author.id) {
        return const [];
      }
      return List.unmodifiable(_index.claimsFor(identity));
    });
  }
}
