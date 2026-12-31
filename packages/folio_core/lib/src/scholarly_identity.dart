/// Stable four-level scholarly identity (`Author → Work → Translation → Edition`)
/// with multilingual script/title variants and shared short-name guards (`SCH-04`).
///
/// Builds on [authorGroupOf], [workKeyOf], [knownAuthor], and [knownTitle]
/// without auto-merging ambiguous bare short names (e.g. `Gregory`, `John`,
/// `Dionysius`, `Hilary`, `Fulgentius`, `Ibn Ezra`, `Ibn Tibbon`).
///
/// Pure Dart, no `dart:io`.
library;

import 'authorities.dart';
import 'catalogue_chronology.dart';
import 'authors.dart';
import 'fold.dart';
import 'judaeo_arabic.dart';
import 'pack.dart';
import 'work_identity.dart';

/// Bare short author names shared by multiple distinct historical authors.
///
/// Matching one of these bare names alone MUST NEVER merge two authors or
/// silently resolve to a single authority record (`SCH-04`).
const Set<String> ambiguousShortAuthorNames = {
  'abbo',
  'aimoin',
  'albert',
  'alexander',
  'ammonius',
  'arnobius',
  'dionysius',
  'eutropius',
  'fulgentius',
  'gorgias',
  'gregory',
  'henry',
  'hilary',
  'ibn ezra',
  'ibn tibbon',
  'ioannes',
  'johannes',
  'john',
  'nicholas',
  'paulinus',
  'peter',
  'remigius',
  'simplicius',
  'stephen',
  'theodore',
  'thomas',
  'victor',
  'william',
};

final Set<String> _normalizedAmbiguousShortAuthorNames = {
  for (final name in ambiguousShortAuthorNames) plainName(name),
};

/// Whether [name] is a bare shared short name that requires a qualifying
/// epithet, toponym, or patronymic before linking to a canonical author.
bool isAmbiguousShortAuthorName(String name) =>
    _normalizedAmbiguousShortAuthorNames.contains(plainName(name));

/// Canonical author authority entry with stable [id] (`author:<slug>`) and
/// multilingual / multi-script name variants.
class ScholarlyAuthorRecord {
  const ScholarlyAuthorRecord({
    required this.id,
    required this.preferredName,
    this.floruit = '',
    this.dateClaims = const [],
    this.aliases = const [],
    this.scriptVariants = const {},
    this.externalIds = const {},
  });

  /// Stable ASCII identifier (`author:<slug>`).
  final String id;

  /// Canonical display name aligned with [knownAuthor].
  final String preferredName;

  /// Approximate dates or century (e.g. `'1138–1204'`).
  final String floruit;

  /// Explicitly sourced birth, death or activity-year claims. Empty means
  /// unclassified; legacy display dates are not interpreted as events.
  final List<AuthorDateClaim> dateClaims;

  /// Reviewed alternate names in Latin script (never bare ambiguous short names).
  final List<String> aliases;

  /// Script/language variants keyed by ISO 639 code (`ar`, `he`, `jrb`, `grc`,
  /// `la`, `sa`, `fa`, `de`, `fr`, `en`).
  final Map<String, List<String>> scriptVariants;

  /// Optional external authority identifiers (Wikidata, GND, VIAF, SCTA, etc.).
  final Map<AuthorityScheme, String> externalIds;

  /// Every reviewed name and script variant for this author.
  Iterable<String> get allNames sync* {
    yield preferredName;
    yield* aliases;
    for (final list in scriptVariants.values) {
      yield* list;
    }
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'preferredName': preferredName,
    if (floruit.isNotEmpty) 'floruit': floruit,
    if (dateClaims.isNotEmpty) 'dateClaims': [for (final claim in dateClaims) claim.toJson()],
    if (aliases.isNotEmpty) 'aliases': aliases,
    if (scriptVariants.isNotEmpty) 'scriptVariants': scriptVariants,
    if (externalIds.isNotEmpty)
      'externalIds': {for (final e in externalIds.entries) e.key.name: e.value},
  };
}

/// Build the date index from reviewed author authorities, excluding a claim
/// accidentally attached to a different authority. Never parse display dates.
CatalogueChronologyIndex catalogueChronologyForAuthors(
  Iterable<ScholarlyAuthorRecord> authors, {
  required bool forStore,
}) => CatalogueChronologyIndex([
  for (final author in authors)
    for (final claim in author.dateClaims)
      if (claim.authorId == author.id) claim,
], forStore: forStore);

/// Canonical work authority entry with stable [id] (`work:<author>/<work>`)
/// and multilingual / multi-script title variants.
class ScholarlyWorkRecord {
  const ScholarlyWorkRecord({
    required this.id,
    required this.authorId,
    required this.preferredTitle,
    required this.originalLanguage,
    this.titleVariants = const {},
  });

  /// Stable ASCII identifier (`work:<author-slug>/<work-slug>`).
  final String id;

  /// Stable [ScholarlyAuthorRecord.id] of this work's canonical author.
  final String authorId;

  /// Canonical display title.
  final String preferredTitle;

  /// ISO 639 code of the language of composition (`ar`, `jrb`, `he`, `grc`, `la`, `sa`).
  final String originalLanguage;

  /// Reviewed title variants keyed by ISO 639 language/script code.
  final Map<String, List<String>> titleVariants;

  /// Every reviewed title variant across all scripts and languages.
  Iterable<String> get allTitles sync* {
    yield preferredTitle;
    for (final list in titleVariants.values) {
      yield* list;
    }
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'authorId': authorId,
    'preferredTitle': preferredTitle,
    'originalLanguage': originalLanguage,
    if (titleVariants.isNotEmpty) 'titleVariants': titleVariants,
  };
}

/// Four-level stable scholarly identity for an edition (`SCH-04`):
/// `authorId → workId → translationId → editionId`.
class ScholarlyIdentity {
  const ScholarlyIdentity({
    required this.authorId,
    required this.workId,
    required this.translationId,
    required this.editionId,
    required this.canonicalAuthor,
    required this.canonicalWork,
    required this.language,
    this.translator,
    this.ambiguousAuthor = false,
    this.authorRecord,
    this.workRecord,
  });

  /// Stable canonical author ID (`author:<slug>` or `author:unattributed`).
  final String authorId;

  /// Stable canonical work ID (`work:<author-slug>/<work-slug>`).
  final String workId;

  /// Stable translation/expression ID
  /// (`translation:<author-slug>/<work-slug>:<language>:<translator-or-original>`).
  final String translationId;

  /// Exact immutable edition/pack ID (`PackInfo.id`).
  final String editionId;

  /// Normalized author heading (or empty string if unattributed).
  final String canonicalAuthor;

  /// Normalized work title/key.
  final String canonicalWork;

  /// Language code of this edition/translation.
  final String language;

  /// Translator name if explicitly stated on the edition; `null` for originals
  /// or unnamed translations.
  final String? translator;

  /// True when the raw author metadata was a bare ambiguous short name and was
  /// kept unmerged pending disambiguation.
  final bool ambiguousAuthor;

  /// Matched reviewed author record, if present in [canonicalScholarlyAuthors].
  final ScholarlyAuthorRecord? authorRecord;

  /// Matched reviewed work record, if present in [canonicalScholarlyWorks].
  final ScholarlyWorkRecord? workRecord;

  /// Computes deterministic four-level stable IDs from [info].
  factory ScholarlyIdentity.fromPackInfo(PackInfo info) {
    final rawAuthor = (info.author ?? '').trim();
    final ambiguous = rawAuthor.isNotEmpty && isAmbiguousShortAuthorName(rawAuthor);
    final groupedAuthor = ambiguous ? rawAuthor : authorGroupOf(info);
    final authorRec = ambiguous
        ? null
        : (lookupScholarlyAuthor(groupedAuthor) ?? lookupScholarlyAuthor(rawAuthor));
    final canonicalAuthorName = authorRec?.preferredName ?? groupedAuthor;
    final authorSlug = authorRec != null
        ? authorRec.id.substring('author:'.length)
        : (canonicalAuthorName.isEmpty ? 'unattributed' : _slug(canonicalAuthorName));
    final authorId = 'author:$authorSlug';

    final workRec = ambiguous ? null : lookupScholarlyWork(info.title, author: canonicalAuthorName);
    final canonicalWorkTitle =
        workRec?.preferredTitle ?? knownTitle(canonicalAuthorName, info.title);
    final workSlug = workRec != null
        ? workRec.id.substring('work:'.length)
        : '$authorSlug/${_slug(_workPartSlug(info, canonicalWorkTitle))}';
    final workId = 'work:$workSlug';

    final lang = info.language.trim().toLowerCase();
    final rawTranslator = info.translator?.trim();
    final translator = (rawTranslator == null || rawTranslator.isEmpty) ? null : rawTranslator;
    final isOriginal =
        translator == null &&
        (workRec == null || _sameLanguageFamily(lang, workRec.originalLanguage));
    final exprQual = translator != null
        ? _slug(translator)
        : (isOriginal ? 'original' : 'unattributed');
    final translationId = 'translation:$workSlug:$lang:$exprQual';

    return ScholarlyIdentity(
      authorId: authorId,
      workId: workId,
      translationId: translationId,
      editionId: info.id,
      canonicalAuthor: canonicalAuthorName,
      canonicalWork: canonicalWorkTitle,
      language: lang,
      translator: translator,
      ambiguousAuthor: ambiguous,
      authorRecord: authorRec,
      workRecord: workRec,
    );
  }

  Map<String, Object?> toJson() => {
    'authorId': authorId,
    'workId': workId,
    'translationId': translationId,
    'editionId': editionId,
    'canonicalAuthor': canonicalAuthor,
    'canonicalWork': canonicalWork,
    'language': language,
    if (translator != null) 'translator': translator,
    if (ambiguousAuthor) 'ambiguousAuthor': true,
    if (authorRecord != null) 'authorScriptVariants': authorRecord!.scriptVariants,
    if (workRecord != null) 'workTitleVariants': workRecord!.titleVariants,
  };
}

/// Reviewed canonical cross-tradition author authorities (`SCH-04`).
const List<ScholarlyAuthorRecord> canonicalScholarlyAuthors = [
  ScholarlyAuthorRecord(
    id: 'author:maimonides',
    preferredName: 'Maimonides',
    floruit: '1138–1204',
    aliases: ['Moses Maimonides', 'Rambam', 'Moshe ben Maimon', 'Rabbi Moses ben Maimon'],
    scriptVariants: {
      'he': ['רמב״ם', 'משה בן מימון', 'הרמב״ם'],
      'ar': ['موسى بن ميمون', 'ابن ميمون'],
      'jrb': ['מוסי בן מימון'],
      'la': ['Rabbi Moyses', 'Moyses Aegyptius'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q127398', AuthorityScheme.gnd: '118576488'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:aristotle',
    preferredName: 'Aristotle',
    floruit: '384–322 BCE',
    aliases: ['Aristoteles', 'Aristotle of Stagira'],
    scriptVariants: {
      'grc': ['Ἀριστοτέλης', 'Αριστοτελης'],
      'ar': ['أرسطو', 'أرسطوطاليس'],
      'he': ['אריסטו', 'אריסטוטליס'],
      'la': ['Aristoteles'],
      'de': ['Aristoteles'],
      'fr': ['Aristote'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q868', AuthorityScheme.gnd: '118650130'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:plato',
    preferredName: 'Plato',
    floruit: 'c. 428–348 BCE',
    aliases: ['Platon'],
    scriptVariants: {
      'grc': ['Πλάτων', 'Πλατων'],
      'ar': ['أفلاطون'],
      'he': ['אפלטון'],
      'la': ['Plato'],
      'de': ['Platon'],
      'fr': ['Platon'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q859', AuthorityScheme.gnd: '118594893'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:al-ghazali',
    preferredName: 'Al-Ghazali',
    floruit: 'c. 1058–1111',
    aliases: ['Abū Ḥāmid al-Ghazālī', 'al-Ġazālī', 'Abu Hamid al-Ghazali', 'Algazel'],
    scriptVariants: {
      'ar': ['الغزالي', 'أبو حامد الغزالي'],
      'he': ['אלגזאלי', 'אבו חאמד אלגזאלי'],
      'la': ['Algazel'],
      'fa': ['امام محمد غزالی', 'غزالی'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q9546', AuthorityScheme.gnd: '118537938'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:ibn-sina',
    preferredName: 'Ibn Sina',
    floruit: 'c. 980–1037',
    aliases: ['Avicenna', 'Ibn Sīnā', 'Abū ʿAlī al-Ḥusayn ibn Sīnā'],
    scriptVariants: {
      'ar': ['ابن سينا', 'أبو علي الحسين بن سينا'],
      'he': ['אבן סינא'],
      'la': ['Avicenna'],
      'fa': ['ابوعلی سینا', 'ابن سینا'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q8011', AuthorityScheme.gnd: '118505254'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:ibn-rushd',
    preferredName: 'Ibn Rushd',
    floruit: '1126–1198',
    aliases: ['Averroes', 'Ibn Rušd', 'Ibn Rusd', 'Ibn Ruschd', 'Abū al-Walīd Muḥammad ibn Rushd'],
    scriptVariants: {
      'ar': ['ابن رشد', 'أبو الوليد بن رشد'],
      'he': ['אבן רשד', 'אבן רושד'],
      'la': ['Averroes', 'Averroys'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q39837', AuthorityScheme.gnd: '118505238'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:al-farabi',
    preferredName: 'Al-Farabi',
    floruit: 'c. 870–950',
    aliases: ['al-Fārābī', 'Alfarabi', 'Abū Naṣr al-Fārābī', 'Alpharabius'],
    scriptVariants: {
      'ar': ['الفارابي', 'أبو نصر الفارابي'],
      'he': ['אלפאראבי', 'אבו נצר אלפאראבי'],
      'la': ['Alpharabius', 'Alfarabius'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q160460', AuthorityScheme.gnd: '118686097'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:thomas-aquinas',
    preferredName: 'Thomas Aquinas',
    floruit: '1225–1274',
    aliases: ['Thomas de Aquino', 'Thomas von Aquin', 'Aquinas'],
    scriptVariants: {
      'la': ['Thomas de Aquino', 'Sanctus Thomas Aquinas'],
      'de': ['Thomas von Aquin'],
      'fr': ['Thomas d’Aquin', 'Saint Thomas d’Aquin'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q9438', AuthorityScheme.gnd: '118622110'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:augustine',
    preferredName: 'Augustine',
    floruit: '354–430',
    aliases: ['Augustine of Hippo', 'Aurelius Augustinus', 'Augustinus Hipponensis'],
    scriptVariants: {
      'la': ['Aurelius Augustinus', 'Augustinus'],
      'de': ['Augustinus von Hippo'],
      'fr': ['Augustin d’Hippone', 'Saint Augustin'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q8018', AuthorityScheme.gnd: '118505114'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:bonaventure',
    preferredName: 'Bonaventure',
    floruit: '1221–1274',
    aliases: ['Bonaventura', 'Bonaventura de Balneoregio', 'John of Fidanza'],
    scriptVariants: {
      'la': ['Bonaventura', 'Sanctus Bonaventura'],
      'de': ['Bonaventura'],
      'fr': ['Bonaventure de Bagnoregio'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q43746', AuthorityScheme.gnd: '118513176'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:john-duns-scotus',
    preferredName: 'John Duns Scotus',
    floruit: 'c. 1265–1308',
    aliases: ['Duns Scotus', 'Ioannes Duns Scotus', 'Johannes Duns Scotus'],
    scriptVariants: {
      'la': ['Ioannes Duns Scotus'],
      'de': ['Johannes Duns Scotus'],
      'fr': ['Jean Duns Scot'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q190089', AuthorityScheme.gnd: '118528114'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:william-of-ockham',
    preferredName: 'William of Ockham',
    floruit: 'c. 1287–1347',
    aliases: ['Guillelmus de Ockham', 'Wilhelm von Ockham', 'Guillaume d’Ockham'],
    scriptVariants: {
      'la': ['Guillelmus de Ockham', 'Guillelmus de Occam'],
      'de': ['Wilhelm von Ockham'],
      'fr': ['Guillaume d’Ockham'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q43939', AuthorityScheme.gnd: '118633015'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:saadia-gaon',
    preferredName: 'Saadia Gaon',
    floruit: '882–942',
    aliases: ['Saadiah ben Joseph', 'Saadia ben Joseph al-Fayyumi'],
    scriptVariants: {
      'he': ['סעדיה גאון', 'רס״ג', 'רב סעדיה גאון'],
      'ar': ['سعيد بن يوسف الفيومي'],
      'jrb': ['סעיד בן יוסף אלפיומי'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q319718', AuthorityScheme.gnd: '118604414'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:judah-halevi',
    preferredName: 'Judah Halevi',
    floruit: 'c. 1075–1141',
    aliases: ['Yehudah Halevi', 'Judah ha-Levi'],
    scriptVariants: {
      'he': ['יהודה הלוי', 'ריה״ל'],
      'ar': ['يهوذا اللاوي'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q299200', AuthorityScheme.gnd: '118824767'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:bahya-ibn-paquda',
    preferredName: 'Bahya ibn Paquda',
    floruit: 'c. 1050–1120',
    aliases: ['Baḥya ibn Paqūda', 'Bachya ben Yosef ibn Paquda'],
    scriptVariants: {
      'he': ['בחיי אבן פקודה', 'רבינו בחיי אבן פקודה'],
      'ar': ['بحيا بن يوسف بن باقودا'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q467042', AuthorityScheme.gnd: '118646214'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:shankara',
    preferredName: 'Śaṅkara',
    floruit: 'c. 8th c.',
    aliases: ['Adi Shankara', 'Shankara', 'Śaṅkarācārya'],
    scriptVariants: {
      'sa': ['शङ्कर', 'आदि शङ्कर', 'शङ्कराचार्य'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q180967', AuthorityScheme.gnd: '118642278'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:patanjali',
    preferredName: 'Patañjali',
    floruit: 'c. 2nd c. BCE–4th c. CE',
    aliases: ['Patanjali'],
    scriptVariants: {
      'sa': ['पतञ्जलि'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q231680', AuthorityScheme.gnd: '119352028'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:asvaghosa',
    preferredName: 'Aśvaghoṣa',
    floruit: 'c. 80–150 CE',
    aliases: ['Ashvaghosha', 'Asvaghosa'],
    scriptVariants: {
      'sa': ['अश्वघोष'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q310907', AuthorityScheme.gnd: '118504819'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:al-kindi',
    preferredName: 'al-Kindī',
    floruit: 'c. 800–870',
    aliases: ['Al-Kindi', 'Alkindi', 'Alkindus', 'Yaʿqūb ibn Isḥāq al-Kindī'],
    scriptVariants: {
      'ar': ['الكندي', 'يعقوب بن إسحاق الكندي', 'أبو يوسف يعقوب بن إسحاق الكندي'],
      'la': ['Alkindus', 'Jacobus Alchindus'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:boethius',
    preferredName: 'Boethius',
    floruit: 'c. 475–526',
    aliases: ['Anicius Manlius Severinus Boethius', 'Boethius. Severinus', 'Severinus Boethius'],
    scriptVariants: {
      'la': ['Anicius Manlius Severinus Boethius', 'Boetius'],
      'de': ['Boethius'],
      'fr': ['Boèce'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:anselm-of-canterbury',
    preferredName: 'Anselm of Canterbury',
    floruit: '1033–1109',
    aliases: [
      'Saint Anselm of Canterbury',
      'Anselmus Cantuariensis',
      'Anselmus Cantuarensis ecclesiae archiepiscopus',
    ],
    scriptVariants: {
      'la': ['Anselmus Cantuariensis'],
      'de': ['Anselm von Canterbury'],
      'fr': ['Anselme de Cantorbéry'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:peter-abelard',
    preferredName: 'Peter Abelard',
    floruit: '1079–1142',
    aliases: ['Petrus Abaelardus', 'Abelard', 'Abaelard', 'Pierre Abélard'],
    scriptVariants: {
      'la': ['Petrus Abaelardus'],
      'de': ['Petrus Abaelardus', 'Peter Abaelard'],
      'fr': ['Pierre Abélard'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:albert-the-great',
    preferredName: 'Albert the Great',
    floruit: 'c. 1200–1280',
    aliases: ['Albertus Magnus', 'Albert der Große', 'Albert der Grosse'],
    scriptVariants: {
      'la': ['Albertus Magnus'],
      'de': ['Albertus Magnus', 'Albert der Große'],
      'fr': ['Albert le Grand'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:descartes',
    preferredName: 'René Descartes',
    floruit: '1596–1650',
    aliases: ['Descartes', 'Renatus Cartesius'],
    scriptVariants: {
      'la': ['Renatus Cartesius'],
      'fr': ['René Descartes'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:spinoza',
    preferredName: 'Benedictus de Spinoza',
    floruit: '1632–1677',
    aliases: ['Spinoza', 'Baruch Spinoza', 'Bento Spinoza'],
    scriptVariants: {
      'la': ['Benedictus de Spinoza'],
      'he': ['ברוך שפינוזה'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:kant',
    preferredName: 'Immanuel Kant',
    floruit: '1724–1804',
    aliases: ['Kant'],
    scriptVariants: {
      'de': ['Immanuel Kant'],
      'la': ['Immanuel Kantius'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:cicero',
    preferredName: 'Cicero',
    floruit: '106–43 BCE',
    aliases: ['Marcus Tullius Cicero', 'Cicero, Marcus Tullius', 'M. Tullius Cicero'],
    scriptVariants: {
      'la': ['Marcus Tullius Cicero'],
      'grc': ['Κικέρων'],
      'de': ['Marcus Tullius Cicero'],
      'fr': ['Cicéron'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:seneca',
    preferredName: 'Seneca',
    floruit: 'c. 1 BCE–65 CE',
    aliases: [
      'Lucius Annaeus Seneca',
      'Seneca, Lucius Annaeus',
      'Seneca Minor',
      'Seneca the Younger',
    ],
    scriptVariants: {
      'la': ['Lucius Annaeus Seneca'],
      'de': ['Seneca der Jüngere'],
      'fr': ['Sénèque'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:epictetus',
    preferredName: 'Epictetus',
    floruit: 'c. 50s–135 CE',
    aliases: ['Epiktet', 'Épictète'],
    scriptVariants: {
      'grc': ['Ἐπίκτητος'],
      'la': ['Epictetus'],
      'de': ['Epiktet'],
      'fr': ['Épictète'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:marcus-aurelius',
    preferredName: 'Marcus Aurelius',
    floruit: '121–180 CE',
    aliases: ['Marcus Aurelius Antoninus', 'Marcus Aurelius Antoninus Imperator'],
    scriptVariants: {
      'grc': ['Μᾶρκος Αὐρήλιος'],
      'la': ['Marcus Aurelius Antoninus'],
      'de': ['Mark Aurel'],
      'fr': ['Marc Aurèle'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:plotinus',
    preferredName: 'Plotinus',
    floruit: 'c. 204–270 CE',
    aliases: ['Plotin', 'Plotinos'],
    scriptVariants: {
      'grc': ['Πλωτῖνος'],
      'la': ['Plotinus'],
      'ar': ['أفلوطين'],
      'de': ['Plotin'],
      'fr': ['Plotin'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:proclus',
    preferredName: 'Proclus',
    floruit: '412–485 CE',
    aliases: ['Proclus of Athens', 'Proclus Lycaeus', 'Proklos'],
    scriptVariants: {
      'grc': ['Πρόκλος'],
      'la': ['Proclus Diadochus', 'Proclus'],
      'ar': ['برقلس'],
      'de': ['Proklos'],
      'fr': ['Proclus'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:solomon-ibn-gabirol',
    preferredName: 'Solomon ibn Gabirol',
    floruit: 'c. 1021–1058',
    aliases: [
      'Solomon Ibn Gabirol',
      'Solomon ben Judah Ibn Gabirol',
      'Avicebron',
      'Avencebrol',
      'Ibn Gabirol',
    ],
    scriptVariants: {
      'he': ['שלמה אבן גבירול', 'רשב״ג'],
      'ar': ['أبو أيوب سليمان بن يحيى بن جبيرول', 'ابن جبيرول'],
      'la': ['Avicebron', 'Avencebrol'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:francis-bacon',
    preferredName: 'Francis Bacon',
    floruit: '1561–1626',
    aliases: ['Franciscus Bacon', 'Lord Verulam'],
    scriptVariants: {
      'la': ['Franciscus Bacon', 'Franciscus de Verulamio'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:thomas-hobbes',
    preferredName: 'Thomas Hobbes',
    floruit: '1588–1679',
    aliases: ['Hobbes', 'Thomas Hobbes of Malmesbury'],
    scriptVariants: {
      'la': ['Thomas Hobbes Malmesburiensis'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:john-locke',
    preferredName: 'John Locke',
    floruit: '1632–1704',
    aliases: ['Locke'],
    scriptVariants: {
      'la': ['Ioannes Lockius'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:leibniz',
    preferredName: 'Gottfried Wilhelm Leibniz',
    floruit: '1646–1716',
    aliases: ['Leibniz', 'Gottfried Wilhelm von Leibniz'],
    scriptVariants: {
      'la': ['Godefridus Guilielmus Leibnitius'],
      'de': ['Gottfried Wilhelm Leibniz'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:george-berkeley',
    preferredName: 'George Berkeley',
    floruit: '1685–1753',
    aliases: ['Berkeley', 'Bishop Berkeley'],
    scriptVariants: {
      'en': ['George Berkeley, Bishop of Cloyne'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:david-hume',
    preferredName: 'David Hume',
    floruit: '1711–1776',
    aliases: ['Hume'],
    scriptVariants: {
      'en': ['David Hume'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:hegel',
    preferredName: 'Georg Wilhelm Friedrich Hegel',
    floruit: '1770–1831',
    aliases: ['Hegel', 'G. W. F. Hegel'],
    scriptVariants: {
      'de': ['Georg Wilhelm Friedrich Hegel'],
    },
  ),
];

/// Reviewed canonical cross-script work authorities (`SCH-04`).
const List<ScholarlyWorkRecord> canonicalScholarlyWorks = [
  ScholarlyWorkRecord(
    id: 'work:maimonides/guide-for-the-perplexed',
    authorId: 'author:maimonides',
    preferredTitle: 'Guide for the Perplexed',
    originalLanguage: 'jrb',
    titleVariants: {
      'ar': ['دلالة الحائرين'],
      'jrb': ['דלאלה אלחאירין', 'דלאלת אלחאירין'],
      'he': ['מורה נבוכים', 'מורה הנבוכים'],
      'la': ['Dux neutrorum', 'Dux seu Director dubitantium aut perplexorum', 'Doctor perplexorum'],
      'en': ['The Guide for the Perplexed', 'Guide of the Perplexed'],
      'de': ['Führer der Unschlüssigen'],
      'fr': ['Le Guide des égarés'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:maimonides/mishneh-torah',
    authorId: 'author:maimonides',
    preferredTitle: 'Mishneh Torah',
    originalLanguage: 'he',
    titleVariants: {
      'he': ['משנה תורה', 'היד החזקה'],
      'en': ['Mishneh Torah', 'Yad ha-Chazakah'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/nicomachean-ethics',
    authorId: 'author:aristotle',
    preferredTitle: 'Nicomachean Ethics',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Ἠθικὰ Νικομάχεια', 'Ηθικα Νικομαχεια'],
      'la': ['Ethica Nicomachea'],
      'ar': ['الأخلاق إلى نيقوماخوس'],
      'de': ['Nikomachische Ethik'],
      'fr': ['Éthique à Nicomaque'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/metaphysics',
    authorId: 'author:aristotle',
    preferredTitle: 'Metaphysics',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Τὰ μετὰ τὰ φυσικά', 'Μετὰ τὰ φυσικά'],
      'la': ['Metaphysica'],
      'ar': ['ما بعد الطبيعة'],
      'de': ['Metaphysik'],
      'fr': ['Métaphysique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/de-anima',
    authorId: 'author:aristotle',
    preferredTitle: 'De anima',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Περὶ ψυχῆς', 'Περι ψυχης'],
      'la': ['De anima'],
      'ar': ['كتاب النفس', 'في النفس'],
      'en': ['On the Soul'],
      'de': ['Über die Seele'],
      'fr': ['De l’âme'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/categories',
    authorId: 'author:aristotle',
    preferredTitle: 'Categories',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Κατηγορίαι'],
      'la': ['Categoriae'],
      'ar': ['المقولات'],
      'de': ['Kategorien'],
      'fr': ['Catégories'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/republic',
    authorId: 'author:plato',
    preferredTitle: 'Republic',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Πολιτεία', 'Πολιτεια'],
      'la': ['Respublica', 'De re publica'],
      'ar': ['الجمهورية', 'السياسة'],
      'de': ['Der Staat', 'Politeia'],
      'fr': ['La République'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/timaeus',
    authorId: 'author:plato',
    preferredTitle: 'Timaeus',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Τίμαιος'],
      'la': ['Timaeus'],
      'ar': ['طيماوس'],
      'de': ['Timaios'],
      'fr': ['Timée'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/phaedo',
    authorId: 'author:plato',
    preferredTitle: 'Phaedo',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Φαίδων'],
      'la': ['Phaedo'],
      'de': ['Phaidon'],
      'fr': ['Phédon'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/symposium',
    authorId: 'author:plato',
    preferredTitle: 'Symposium',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Συμπόσιον'],
      'la': ['Symposium', 'Convivium'],
      'de': ['Symposion', 'Das Gastmahl'],
      'fr': ['Le Banquet'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:al-ghazali/ihya-ulum-al-din',
    authorId: 'author:al-ghazali',
    preferredTitle: 'Iḥyāʾ ʿulūm al-dīn',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['إحياء علوم الدين'],
      'en': ['The Revival of the Religious Sciences'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:al-ghazali/tahafut-al-falasifa',
    authorId: 'author:al-ghazali',
    preferredTitle: 'Tahāfut al-falāsifa',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['تهافت الفلاسفة'],
      'he': ['הפלת הפילוסופים'],
      'en': ['The Incoherence of the Philosophers'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:al-ghazali/al-munqidh-min-al-dalal',
    authorId: 'author:al-ghazali',
    preferredTitle: 'Al-Munqidh min al-ḍalāl',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['المنقذ من الضلال'],
      'en': ['Deliverance from Error'],
      'de': ['Der Erretter aus dem Irrtum'],
      'fr': ['Erreur et délivrance'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-sina/kitab-al-shifa',
    authorId: 'author:ibn-sina',
    preferredTitle: 'Kitāb al-Shifāʾ',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['كتاب الشفاء', 'الشفاء'],
      'la': ['Liber Sufficientiae', 'Sufficientia'],
      'en': ['The Book of Healing'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-sina/al-isharat-wa-l-tanbihat',
    authorId: 'author:ibn-sina',
    preferredTitle: 'Al-Ishārāt wa-l-tanbīhāt',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['الإشارات والتنبيهات'],
      'en': ['Remarks and Admonitions'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:al-farabi/virtuous-city',
    authorId: 'author:al-farabi',
    preferredTitle: 'The Virtuous City',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['آراء أهل المدينة الفاضلة ومضاداتها', 'آراء أهل المدينة الفاضلة', 'المدينة الفاضلة'],
      'ar-Latn': ['Ārāʾ ahl al-madīna al-fāḍila', 'Al-Madina al-Fadila'],
      'en': ['Virtuous City'],
      'de': ['Der Musterstaat'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:al-farabi/enumeration-of-sciences',
    authorId: 'author:al-farabi',
    preferredTitle: 'Enumeration of the Sciences',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['إحصاء العلوم'],
      'ar-Latn': ['Iḥṣāʾ al-ʿulūm', 'Ihsa al-Ulum'],
      'la': ['De scientiis'],
      'en': ['Enumeration of the Sciences (transl. GC)'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:al-farabi/on-the-intellect',
    authorId: 'author:al-farabi',
    preferredTitle: 'On the Intellect',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['رسالة في العقل'],
      'ar-Latn': ['Risāla fī l-ʿaql', 'Risala fi al-Aql'],
      'la': ['De intellectu', 'De intellectu et intellecto'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-rushd/tahafut-al-tahafut',
    authorId: 'author:ibn-rushd',
    preferredTitle: 'Tahāfut al-tahāfut',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['تهافت التهافت'],
      'he': ['הפלת ההפלה'],
      'la': ['Destructio destructionum'],
      'en': ['The Incoherence of the Incoherence'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-rushd/fasl-al-maqal',
    authorId: 'author:ibn-rushd',
    preferredTitle: 'Faṣl al-maqāl',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['فصل المقال'],
      'en': ['The Decisive Treatise'],
      'fr': ['Discours décisif'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:thomas-aquinas/summa-theologiae',
    authorId: 'author:thomas-aquinas',
    preferredTitle: 'Summa theologiae',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Summa theologiae', 'Summa theologica'],
      'de': ['Summe der Theologie'],
      'fr': ['Somme théologique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:thomas-aquinas/summa-contra-gentiles',
    authorId: 'author:thomas-aquinas',
    preferredTitle: 'Summa contra Gentiles',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Summa contra Gentiles', 'Liber de veritate catholicae fidei'],
      'fr': ['Somme contre les Gentils'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:thomas-aquinas/de-ente-et-essentia',
    authorId: 'author:thomas-aquinas',
    preferredTitle: 'De ente et essentia',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De ente et essentia'],
      'en': ['On Being and Essence'],
      'de': ['Über das Seiende und das Wesen'],
      'fr': ['De l’étant et de l’essence'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:augustine/confessiones',
    authorId: 'author:augustine',
    preferredTitle: 'Confessiones',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Confessiones', 'Confessionum libri XIII'],
      'en': ['Confessions'],
      'de': ['Bekenntnisse'],
      'fr': ['Les Confessions'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:augustine/de-civitate-dei',
    authorId: 'author:augustine',
    preferredTitle: 'De civitate Dei',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De civitate Dei'],
      'en': ['The City of God'],
      'de': ['Vom Gottesstaat'],
      'fr': ['La Cité de Dieu'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:augustine/de-trinitate',
    authorId: 'author:augustine',
    preferredTitle: 'De Trinitate',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De Trinitate'],
      'en': ['On the Trinity'],
      'de': ['Über die Dreifaltigkeit'],
      'fr': ['La Trinité'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:bonaventure/itinerarium-mentis-in-deum',
    authorId: 'author:bonaventure',
    preferredTitle: 'Itinerarium mentis in Deum',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Itinerarium mentis in Deum'],
      'en': ['The Journey of the Mind to God'],
      'de': ['Pilgerbuch der Seele zu Gott'],
      'fr': ['Itinéraire de l’esprit vers Dieu'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:saadia-gaon/kitab-al-amanat-wa-l-itiqadat',
    authorId: 'author:saadia-gaon',
    preferredTitle: 'Book of Beliefs and Opinions',
    originalLanguage: 'jrb',
    titleVariants: {
      'ar': ['كتاب الأمانات والاعتقادات'],
      'jrb': ['כתאב אלאמאנאת ואלאעתקאדאת'],
      'he': ['ספר האמונות והדעות', 'האמונות והדעות'],
      'en': ['Book of Beliefs and Opinions', 'Emunot ve-Deot'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:judah-halevi/kuzari',
    authorId: 'author:judah-halevi',
    preferredTitle: 'Kuzari',
    originalLanguage: 'jrb',
    titleVariants: {
      'ar': ['كتاب الحجة والدليل في نصرة الدين الذليل'],
      'he': ['ספר הכוזרי', 'הכוזרי'],
      'en': ['The Kuzari', 'Sefer ha-Kuzari'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:bahya-ibn-paquda/duties-of-the-heart',
    authorId: 'author:bahya-ibn-paquda',
    preferredTitle: 'Duties of the Heart',
    originalLanguage: 'jrb',
    titleVariants: {
      'ar': ['الهداية إلى فرائض القلوب'],
      'he': ['חובות הלבבות', 'תורת חובות הלבבות'],
      'en': ['Duties of the Heart', 'Chovot ha-Levavot'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:patanjali/yogasutra',
    authorId: 'author:patanjali',
    preferredTitle: 'Yogasūtra',
    originalLanguage: 'sa',
    titleVariants: {
      'sa': ['योगसूत्र', 'योगसूत्राणि'],
      'en': ['Yoga Sutras', 'Yoga-Sutra'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:asvaghosa/buddhacarita',
    authorId: 'author:asvaghosa',
    preferredTitle: 'Buddhacarita',
    originalLanguage: 'sa',
    titleVariants: {
      'sa': ['बुद्धचरित', 'बुद्धचरितम्'],
      'en': ['Acts of the Buddha', 'The Buddha-Karita'],
    },
  ),
];

/// Looks up a reviewed [ScholarlyAuthorRecord] by canonical ID, name, alias, or
/// multilingual script variant (including Judaeo-Arabic ↔ Arabic keys).
///
/// Always returns `null` for bare ambiguous short names (`isAmbiguousShortAuthorName`).
ScholarlyAuthorRecord? lookupScholarlyAuthor(String query) {
  final trimmed = query.trim();
  if (trimmed.isEmpty || isAmbiguousShortAuthorName(trimmed)) return null;
  if (trimmed.startsWith('author:')) {
    for (final a in canonicalScholarlyAuthors) {
      if (a.id == trimmed) return a;
    }
    return null;
  }
  final canonical = knownAuthor(trimmed);
  final qPlain = plainName(trimmed);
  final cPlain = plainName(canonical);
  final jaKeys = judaeoArabicSearchKeys(trimmed);
  for (final author in canonicalScholarlyAuthors) {
    if (plainName(author.preferredName) == cPlain || plainName(author.preferredName) == qPlain) {
      return author;
    }
    for (final alias in author.aliases) {
      if (plainName(alias) == qPlain || plainName(alias) == cPlain) return author;
    }
    for (final entry in author.scriptVariants.entries) {
      final lang = entry.key;
      final qFold = fold(trimmed, lang);
      for (final variant in entry.value) {
        if (plainName(variant) == qPlain) return author;
        if (qFold.isNotEmpty && fold(variant, lang) == qFold) return author;
        if ((lang == 'ar' || lang == 'jrb' || lang == 'he') &&
            judaeoArabicSearchKeys(variant).any(jaKeys.contains)) {
          return author;
        }
      }
    }
  }
  return null;
}

/// Looks up a reviewed [ScholarlyWorkRecord] by canonical ID or title variant
/// in any script/language, optionally scoped to [author].
ScholarlyWorkRecord? lookupScholarlyWork(String query, {String? author}) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.startsWith('work:')) {
    for (final w in canonicalScholarlyWorks) {
      if (w.id == trimmed) return w;
    }
    return null;
  }
  final authorRec = author == null || author.trim().isEmpty ? null : lookupScholarlyAuthor(author);
  final qPlain = plainName(trimmed);
  final jaKeys = judaeoArabicSearchKeys(trimmed);
  for (final work in canonicalScholarlyWorks) {
    if (authorRec != null && work.authorId != authorRec.id) continue;
    if (plainName(work.preferredTitle) == qPlain) return work;
    for (final entry in work.titleVariants.entries) {
      final lang = entry.key;
      final qFold = fold(trimmed, lang);
      for (final variant in entry.value) {
        if (plainName(variant) == qPlain) return work;
        if (qFold.isNotEmpty && fold(variant, lang) == qFold) return work;
        if ((lang == 'ar' || lang == 'jrb' || lang == 'he') &&
            judaeoArabicSearchKeys(variant).any(jaKeys.contains)) {
          return work;
        }
      }
    }
  }
  return null;
}

/// Returns folded search keys for all reviewed script/title variants of a work
/// (`author`, `title`), used by library/author browsers for multilingual search.
List<String> allWorkSearchVariants(String author, String title) {
  final work = lookupScholarlyWork(title, author: author);
  if (work == null) return const [];
  final out = <String>{};
  void addKey(String raw, [String? lang]) {
    final p = plainName(raw);
    if (p.isNotEmpty) out.add(p);
    if (lang != null) {
      final f = fold(raw, lang);
      if (f.isNotEmpty) out.add(f);
    }
    for (final key in judaeoArabicSearchKeys(raw)) {
      if (key.isNotEmpty) out.add(key);
    }
  }

  addKey(work.preferredTitle);
  for (final entry in work.titleVariants.entries) {
    for (final variant in entry.value) {
      addKey(variant, entry.key);
    }
  }
  return out.toList(growable: false);
}

/// Audits an author alias table for bare ambiguous short names that risk
/// merging distinct historical authors (`SCH-04`).
///
/// Returns `(canonicalAuthor, bareShortAlias)` pairs that violate the guard.
List<({String canonical, String alias})> auditAuthorAliasesForSharedShortNames(
  Map<String, List<String>> aliasTable,
) {
  final violations = <({String canonical, String alias})>[];
  for (final MapEntry(key: canonical, value: aliases) in aliasTable.entries) {
    for (final alias in aliases) {
      if (isAmbiguousShortAuthorName(alias)) {
        violations.add((canonical: canonical, alias: alias));
      }
    }
  }
  return violations;
}

String _workPartSlug(PackInfo info, String canonicalWorkTitle) {
  final cleaned = canonicalWorkTitle.replaceFirst(RegExp(r'\s*\([^)]*\)\s*$'), '').trim();
  if (cleaned.isNotEmpty) return cleaned;
  return workKeyOf(info);
}

bool _sameLanguageFamily(String a, String b) {
  String norm(String lang) => switch (lang.split(RegExp(r'[-_]')).first) {
    'arb' || 'ara' => 'ar',
    'hbo' || 'heb' => 'he',
    'lat' => 'la',
    'ell' || 'gre' => 'grc',
    'san' => 'sa',
    final x => x,
  };
  return norm(a) == norm(b);
}

String _slug(String raw) {
  final folded = plainName(
    raw,
  ).replaceAll(RegExp(r'[^a-z0-9\s]+'), ' ').trim().replaceAll(RegExp(r'\s+'), '-');
  if (folded.isNotEmpty) return folded;
  // Deterministic fallback for non-Latin strings without a Latin alias.
  final units = [
    for (final r in raw.trim().runes)
      if (!RegExp(r'\s').hasMatch(String.fromCharCode(r))) r.toRadixString(16),
  ];
  return units.isEmpty ? 'unknown' : 'u-${units.take(12).join()}';
}
