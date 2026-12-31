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
    ('al-ghazali/ihya-ulum-al-din', 'religion/theology', 'Iḥyāʾ ʿulūm al-dīn, introduction'),
    ('al-ghazali/tahafut-al-falasifa', 'philosophy', 'Tahāfut al-falāsifa, introduction'),
    (
      'al-ghazali/al-munqidh-min-al-dalal',
      'philosophy/epistemology',
      'al-Munqidh min al-ḍalāl, opening inquiry into certain knowledge',
    ),
    (
      'ibn-sina/kitab-al-shifa',
      'philosophy/metaphysics',
      'Kitāb al-Shifāʾ, prologue and Ilāhiyyāt',
    ),
    (
      'ibn-sina/al-isharat-wa-l-tanbihat',
      'philosophy/logic',
      'al-Ishārāt wa-l-tanbīhāt, logic and metaphysics paths',
    ),
    (
      'al-farabi/virtuous-city',
      'philosophy/political-philosophy',
      'Ārāʾ ahl al-madīna al-fāḍila, chapters 1–15',
    ),
    (
      'al-farabi/enumeration-of-sciences',
      'philosophy/epistemology',
      'Iḥṣāʾ al-ʿulūm, fivefold division of the sciences',
    ),
    (
      'al-farabi/on-the-intellect',
      'philosophy/epistemology',
      'Risāla fī l-ʿaql, six senses of intellect',
    ),
    ('ibn-rushd/tahafut-al-tahafut', 'philosophy', 'Tahāfut al-tahāfut, first discussion'),
    (
      'ibn-rushd/fasl-al-maqal',
      'law/religious-law',
      'Faṣl al-maqāl, opening legal inquiry into philosophy',
    ),
    ('thomas-aquinas/summa-theologiae', 'religion/theology', 'Summa theologiae I, q. 1'),
    (
      'thomas-aquinas/summa-contra-gentiles',
      'religion/apologetics',
      'Summa contra Gentiles I, cc. 1–9',
    ),
    (
      'thomas-aquinas/de-ente-et-essentia',
      'philosophy/metaphysics',
      'De ente et essentia, prologue',
    ),
    ('augustine/confessiones', 'religion/theology', 'Confessiones I.1'),
    ('augustine/de-civitate-dei', 'religion/apologetics', 'De civitate Dei I, preface'),
    ('augustine/de-trinitate', 'religion/theology', 'De Trinitate I.1'),
    (
      'bonaventure/itinerarium-mentis-in-deum',
      'religion/mysticism',
      'Itinerarium mentis in Deum, prologue and ch. 1',
    ),
    (
      'saadia-gaon/kitab-al-amanat-wa-l-itiqadat',
      'religion/theology',
      'Kitāb al-Amānāt wa-l-iʿtiqādāt, introduction',
    ),
    ('judah-halevi/kuzari', 'religion/apologetics', 'Kuzari I.1–11'),
    (
      'bahya-ibn-paquda/duties-of-the-heart',
      'philosophy/ethics',
      'Duties of the Heart, introduction',
    ),
    ('patanjali/yogasutra', 'philosophy', 'Yogasūtra I.1–4'),
    ('asvaghosa/buddhacarita', 'religion', 'Buddhacarita I'),
    ('origen/on-first-principles', 'religion/theology', 'De principiis I, preface'),
    ('origen/contra-celsum', 'religion/apologetics', 'Contra Celsum I, preface'),
    ('suhrawardi/hikmat-al-ishraq', 'philosophy/metaphysics', 'Ḥikmat al-ishrāq, prologue'),
    ('mulla-sadra/al-asfar-al-arbaa', 'philosophy/metaphysics', 'al-Asfār al-arbaʿa, prologue'),
    ('ibn-arabi/fusus-al-hikam', 'religion/mysticism', 'Fuṣūṣ al-ḥikam, introduction'),
    ('boethius/consolatio-philosophiae', 'philosophy/ethics', 'De consolatione philosophiae I–V'),
    ('anselm-of-canterbury/proslogion', 'religion/theology', 'Proslogion, prooemium and cc. 1–4'),
    ('cicero/de-officiis', 'philosophy/ethics', 'De officiis I.1–4'),
    ('epictetus/enchiridion', 'philosophy/ethics', 'Enchiridion 1–5'),
    ('marcus-aurelius/meditations', 'philosophy/ethics', 'Meditations II–XII'),
    (
      'descartes/meditationes',
      'philosophy/metaphysics',
      'Meditationes de prima philosophia, synopsis',
    ),
    ('spinoza/ethica', 'philosophy/metaphysics', 'Ethica I–V'),
    ('pascal/pensees', 'religion/apologetics', 'Pensées, apology fragments'),
    ('thomas-hobbes/leviathan', 'philosophy/political-philosophy', 'Leviathan, introduction'),
    (
      'john-locke/essay-concerning-human-understanding',
      'philosophy/epistemology',
      'Essay Concerning Human Understanding I.1',
    ),
    (
      'david-hume/treatise-of-human-nature',
      'philosophy/epistemology',
      'Treatise of Human Nature, introduction and Book I',
    ),
    ('rousseau/social-contract', 'philosophy/political-philosophy', 'Du contrat social I.1'),
    (
      'kant/kritik-der-reinen-vernunft',
      'philosophy/epistemology',
      'Kritik der reinen Vernunft, Vorrede A/B',
    ),
    (
      'hegel/phaenomenologie-des-geistes',
      'philosophy/epistemology',
      'Phänomenologie des Geistes, Vorrede',
    ),
    (
      'schopenhauer/world-as-will-and-representation',
      'philosophy/metaphysics',
      'Die Welt als Wille und Vorstellung I, §§ 1–7',
    ),
    (
      'kierkegaard/fear-and-trembling',
      'religion/theology',
      'Frygt og Bæven, preface and problemata',
    ),
    ('nietzsche/genealogy-of-morality', 'philosophy/ethics', 'Zur Genealogie der Moral, Vorrede'),
  ])
    _claim(work, CatalogueFacetDimension.subject, subject, evidence, primary: true),
  for (final (work, subject, evidence) in const [
    ('spinoza/ethica', 'philosophy/ethics', 'Ethica IV–V, human bondage and freedom'),
    (
      'descartes/meditationes',
      'philosophy/epistemology',
      'Meditationes I–II, methodic doubt and cogito',
    ),
    ('ibn-rushd/fasl-al-maqal', 'philosophy', 'Faṣl al-maqāl, harmony of wisdom and law'),
    (
      'david-hume/treatise-of-human-nature',
      'philosophy/ethics',
      'Treatise of Human Nature, Book III',
    ),
  ])
    _claim(work, CatalogueFacetDimension.subject, subject, evidence),
  for (final (work, form, evidence) in const [
    ('plato/republic', 'dialogue', 'Republic I'),
    ('plato/timaeus', 'dialogue', 'Timaeus 17a–20c'),
    ('plato/phaedo', 'dialogue', 'Phaedo 57a–59c'),
    ('plato/symposium', 'dialogue', 'Symposium 172a–174a'),
    ('judah-halevi/kuzari', 'dialogue', 'Kuzari I'),
    ('boethius/consolatio-philosophiae', 'dialogue', 'De consolatione philosophiae I, prose 1'),
    ('augustine/confessiones', 'autobiography', 'Confessiones I–IX'),
    ('al-ghazali/al-munqidh-min-al-dalal', 'autobiography', 'al-Munqidh min al-ḍalāl'),
    ('asvaghosa/buddhacarita', 'poetry/epic', 'Buddhacarita I'),
    ('patanjali/yogasutra', 'aphorisms', 'Yogasūtra I'),
    ('epictetus/enchiridion', 'aphorisms', 'Enchiridion 1–53'),
    ('marcus-aurelius/meditations', 'aphorisms', 'Meditations I–XII'),
    ('pascal/pensees', 'aphorisms', 'Pensées'),
    ('thomas-aquinas/summa-theologiae', 'scholastic-question', 'Summa theologiae I, q. 1'),
    ('aristotle/categories', 'treatise', 'Categories 1–4'),
    ('aristotle/de-anima', 'treatise', 'De anima I.1'),
    ('aristotle/metaphysics', 'treatise', 'Metaphysics I–XIV'),
    ('aristotle/nicomachean-ethics', 'treatise', 'Nicomachean Ethics I–X'),
    ('al-farabi/virtuous-city', 'treatise', 'Ārāʾ ahl al-madīna al-fāḍila'),
    ('al-farabi/enumeration-of-sciences', 'treatise', 'Iḥṣāʾ al-ʿulūm'),
    ('al-farabi/on-the-intellect', 'treatise', 'Risāla fī l-ʿaql'),
    ('ibn-sina/kitab-al-shifa', 'treatise', 'Kitāb al-Shifāʾ'),
    ('ibn-rushd/fasl-al-maqal', 'treatise', 'Faṣl al-maqāl'),
    ('al-ghazali/tahafut-al-falasifa', 'refutation', 'Tahāfut al-falāsifa'),
    ('ibn-rushd/tahafut-al-tahafut', 'refutation', 'Tahāfut al-tahāfut'),
    ('origen/contra-celsum', 'apology', 'Contra Celsum I–VIII'),
    ('origen/on-first-principles', 'treatise', 'De principiis I–IV'),
    ('suhrawardi/hikmat-al-ishraq', 'treatise', 'Ḥikmat al-ishrāq'),
    ('mulla-sadra/al-asfar-al-arbaa', 'treatise', 'al-Asfār al-arbaʿa'),
    ('ibn-arabi/fusus-al-hikam', 'treatise', 'Fuṣūṣ al-ḥikam'),
    ('anselm-of-canterbury/proslogion', 'treatise', 'Proslogion'),
    ('cicero/de-officiis', 'treatise', 'De officiis I–III'),
    ('descartes/meditationes', 'treatise', 'Meditationes de prima philosophia'),
    ('spinoza/ethica', 'treatise', 'Ethica ordine geometrico demonstrata'),
    ('thomas-hobbes/leviathan', 'treatise', 'Leviathan'),
    (
      'john-locke/essay-concerning-human-understanding',
      'treatise',
      'Essay Concerning Human Understanding',
    ),
    ('david-hume/treatise-of-human-nature', 'treatise', 'Treatise of Human Nature'),
    ('rousseau/social-contract', 'treatise', 'Du contrat social'),
    ('kant/kritik-der-reinen-vernunft', 'treatise', 'Kritik der reinen Vernunft'),
    ('hegel/phaenomenologie-des-geistes', 'treatise', 'Phänomenologie des Geistes'),
    (
      'schopenhauer/world-as-will-and-representation',
      'treatise',
      'Die Welt als Wille und Vorstellung',
    ),
    ('kierkegaard/fear-and-trembling', 'treatise', 'Frygt og Bæven'),
    ('nietzsche/genealogy-of-morality', 'treatise', 'Zur Genealogie der Moral'),
  ])
    _claim(work, CatalogueFacetDimension.form, form, evidence),
]);

CatalogueFacetClaim _claim(
  String work,
  CatalogueFacetDimension dimension,
  String path,
  String evidence, {
  bool primary = false,
}) => CatalogueFacetClaim(
  dimension: dimension,
  scope: CatalogueFacetScope.work,
  targetId: 'work:$work',
  path: path,
  source: evidence,
  sourceRevision: 'pilot-v2',
  licence: Licence.parse('LicenseRef-Public-Domain'),
  primary: primary,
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
