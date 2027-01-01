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
    id: 'author:al-biruni',
    preferredName: 'al-Bīrūnī',
    aliases: ['Al-Biruni', 'Abu Rayhan al-Biruni', 'Abū Rayḥān al-Bīrūnī'],
    scriptVariants: {
      'ar': ['البيروني', 'أبو الريحان البيروني'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:rashi',
    preferredName: 'Rashi',
    aliases: ['Solomon bar Isaac', 'Solomon ben Isaac', 'Shlomo Yitzchaki'],
    scriptVariants: {
      'he': ['רש״י', 'שלמה יצחקי'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:galen',
    preferredName: 'Galen',
    aliases: ['Galen of Pergamum', 'Galēnos', 'Galenus'],
    scriptVariants: {
      'grc': ['Γαληνός'],
      'ar': ['جالينوس'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:bede',
    preferredName: 'Bede',
    aliases: ['Venerable Bede', 'Beda Venerabilis', 'Beda'],
    scriptVariants: {
      'la': ['Beda Venerabilis'],
    },
  ),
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
  ScholarlyAuthorRecord(
    id: 'author:porphyry',
    preferredName: 'Porphyry of Tyre',
    floruit: 'c. 234–305',
    aliases: ['Porphyry', 'Porphyrius'],
    scriptVariants: {
      'grc': ['Πορφύριος', 'Πορφύριος ὁ Τύριος'],
      'la': ['Porphyrius Tyrius', 'Porphyrius'],
      'ar': ['فرفوريوس', 'فرفوريوس الصوري'],
      'syc': ['ܦܘܪܦܘܪܝܘܣ'],
      'he': ['פורפיריוס'],
      'de': ['Porphyrios'],
      'fr': ['Porphyre'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:pseudo-dionysius',
    preferredName: 'Pseudo-Dionysius the Areopagite',
    floruit: 'c. 500',
    aliases: ['Pseudo-Dionysius', 'Dionysius the Areopagite', 'Dionysius Areopagita'],
    scriptVariants: {
      'grc': ['Διονύσιος ὁ Ἀρεοπαγίτης'],
      'la': ['Dionysius Areopagita', 'Pseudo-Dionysius Areopagita'],
      'syc': ['ܕܝܘܢܢܘܣܝܘܣ ܐܪܝܘܦܓܝܛܐ'],
      'de': ['Pseudo-Dionysius Areopagita'],
      'fr': ['Pseudo-Denys l’Aréopagite'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:ibn-tufayl',
    preferredName: 'Ibn Ṭufayl',
    floruit: 'c. 1105–1185',
    aliases: ['Ibn Tufayl', 'Abubacer'],
    scriptVariants: {
      'ar': ['ابن طفيل', 'أبو بكر بن طفيل'],
      'he': ['אבן טופיל'],
      'la': ['Abubacer'],
      'fa': ['ابن طفیل'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:suhrawardi',
    preferredName: 'Shihāb al-Dīn al-Suhrawardī',
    floruit: '1154–1191',
    aliases: ['Suhrawardi', 'al-Suhrawardi', 'Shaykh al-Ishraq'],
    scriptVariants: {
      'ar': ['السهروردي', 'شهاب الدين السهروردي', 'شيخ الإشراق'],
      'fa': ['سهروردی', 'شهاب‌الدین سهروردی', 'شیخ اشراق'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:ibn-arabi',
    preferredName: 'Ibn ʿArabī',
    floruit: '1165–1240',
    aliases: ['Ibn Arabi', 'Muhyi al-Din Ibn Arabi', 'al-Shaykh al-Akbar'],
    scriptVariants: {
      'ar': ['ابن عربي', 'محيي الدين بن عربي', 'الشيخ الأكبر'],
      'fa': ['ابن عربی', 'محیی‌الدین ابن عربی'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:ibn-khaldun',
    preferredName: 'Ibn Khaldūn',
    floruit: '1332–1406',
    aliases: ['Ibn Khaldun', 'Abd al-Rahman Ibn Khaldun'],
    scriptVariants: {
      'ar': ['ابن خلدون', 'عبد الرحمن بن خلدون'],
      'fa': ['ابن خلدون'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:mulla-sadra',
    preferredName: 'Mullā Ṣadrā',
    floruit: 'c. 1571–1640',
    aliases: ['Mulla Sadra', 'Sadr al-Din al-Shirazi', 'Sadra Shirazi'],
    scriptVariants: {
      'ar': ['صدر الدين الشيرازي', 'ملا صدرا'],
      'fa': ['ملاصدرا', 'صدرالدین شیرازی'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:gersonides',
    preferredName: 'Gersonides',
    floruit: '1288–1344',
    aliases: ['Levi ben Gershom', 'Ralbag', 'Leo Hebraeus'],
    scriptVariants: {
      'he': ['רלב״ג', 'רלבג', 'לוי בן גרשום'],
      'la': ['Leo Hebraeus', 'Magister Leo de Balneolis'],
      'fr': ['Gersonide'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:hasdai-crescas',
    preferredName: 'Hasdai Crescas',
    floruit: 'c. 1340–1411',
    aliases: ['Crescas', 'Rabbi Hasdai Crescas'],
    scriptVariants: {
      'he': ['חסדאי קרשקש', 'רבי חסדאי קרשקש'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:meister-eckhart',
    preferredName: 'Meister Eckhart',
    floruit: 'c. 1260–1328',
    aliases: ['Eckhart von Hochheim', 'Magister Eckhardus'],
    scriptVariants: {
      'de': ['Meister Eckhart', 'Eckhart von Hochheim'],
      'la': ['Magister Eckhardus'],
      'fr': ['Maître Eckhart'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:nicholas-of-cusa',
    preferredName: 'Nicholas of Cusa',
    floruit: '1401–1464',
    aliases: ['Cusanus', 'Nicolaus Cusanus', 'Nikolaus von Kues'],
    scriptVariants: {
      'la': ['Nicolaus de Cusa', 'Nicolaus Cusanus'],
      'de': ['Nikolaus von Kues', 'Cusanus'],
      'fr': ['Nicolas de Cues'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:nagarjuna',
    preferredName: 'Nāgārjuna',
    floruit: 'c. 150–250',
    aliases: ['Nagarjuna', 'Acarya Nagarjuna'],
    scriptVariants: {
      'sa': ['नागार्जुन', 'आचार्य नागार्जुन'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:dharmakirti',
    preferredName: 'Dharmakīrti',
    floruit: 'c. 600–660',
    aliases: ['Dharmakirti', 'Acarya Dharmakirti'],
    scriptVariants: {
      'sa': ['धर्मकीर्ति', 'आचार्य धर्मकीर्ति'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:bar-hebraeus',
    preferredName: 'Bar Hebraeus',
    floruit: '1226–1286',
    aliases: ['Gregory Bar Hebraeus', 'Gregorius Barhebraeus', 'Ibn al-Ibri'],
    scriptVariants: {
      'syc': ['ܒܪ ܥܒܪܝܐ', 'ܓܪܝܓܘܪܝܘܣ ܒܪ ܥܒܪܝܐ'],
      'ar': ['ابن العبري', 'غريغوريوس ابن العبري'],
      'la': ['Gregorius Barhebraeus'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:origen',
    preferredName: 'Origen',
    floruit: 'c. 185–253/254 CE',
    aliases: ['Origenes', 'Origen of Alexandria', 'Origenes Adamantius'],
    scriptVariants: {
      'grc': ['Ὠριγένης', 'Ωριγενης'],
      'la': ['Origenes', 'Origenes Alexandrinus'],
      'de': ['Origenes'],
      'fr': ['Origène'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:erasmus',
    preferredName: 'Desiderius Erasmus',
    floruit: '1469–1536',
    aliases: ['Erasmus', 'Erasmus of Rotterdam', 'Desiderius Erasmus Roterodamus'],
    scriptVariants: {
      'la': ['Desiderius Erasmus Roterodamus'],
      'de': ['Erasmus von Rotterdam'],
      'fr': ['Érasme'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:pascal',
    preferredName: 'Blaise Pascal',
    floruit: '1623–1662',
    aliases: ['Pascal'],
    scriptVariants: {
      'fr': ['Blaise Pascal'],
      'la': ['Blasius Pascalis'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:malebranche',
    preferredName: 'Nicolas Malebranche',
    floruit: '1638–1715',
    aliases: ['Malebranche'],
    scriptVariants: {
      'fr': ['Nicolas Malebranche'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:montesquieu',
    preferredName: 'Montesquieu',
    floruit: '1689–1755',
    aliases: ['Charles-Louis de Secondat, Baron de Montesquieu', 'Charles de Secondat'],
    scriptVariants: {
      'fr': ['Montesquieu', 'Charles-Louis de Secondat'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:rousseau',
    preferredName: 'Jean-Jacques Rousseau',
    floruit: '1712–1778',
    aliases: ['Rousseau', 'Jean Jacques Rousseau'],
    scriptVariants: {
      'fr': ['Jean-Jacques Rousseau'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:fichte',
    preferredName: 'Johann Gottlieb Fichte',
    floruit: '1762–1814',
    aliases: ['Fichte'],
    scriptVariants: {
      'de': ['Johann Gottlieb Fichte'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:schelling',
    preferredName: 'Friedrich Wilhelm Joseph Schelling',
    floruit: '1775–1854',
    aliases: ['Schelling', 'Friedrich Wilhelm Joseph von Schelling', 'F. W. J. Schelling'],
    scriptVariants: {
      'de': ['Friedrich Wilhelm Joseph Schelling'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:schopenhauer',
    preferredName: 'Arthur Schopenhauer',
    floruit: '1788–1860',
    aliases: ['Schopenhauer'],
    scriptVariants: {
      'de': ['Arthur Schopenhauer'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:kierkegaard',
    preferredName: 'Søren Kierkegaard',
    floruit: '1813–1855',
    aliases: ['Soren Kierkegaard', 'Kierkegaard', 'Søren Aabye Kierkegaard'],
    scriptVariants: {
      'da': ['Søren Kierkegaard', 'Søren Aabye Kierkegaard'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:nietzsche',
    preferredName: 'Friedrich Nietzsche',
    floruit: '1844–1900',
    aliases: ['Nietzsche', 'Friedrich Wilhelm Nietzsche'],
    scriptVariants: {
      'de': ['Friedrich Nietzsche', 'Friedrich Wilhelm Nietzsche'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:ibn-bajja',
    preferredName: 'Ibn Bājja',
    floruit: 'c. 1085–1139',
    aliases: ['Ibn Bajja', 'Avempace', 'Abū Bakr Muḥammad ibn Yaḥyā ibn al-Ṣāʾigh'],
    scriptVariants: {
      'ar': ['ابن باجة', 'أبو بكر محمد بن يحيى بن الصائغ'],
      'la': ['Avempace'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:francisco-suarez',
    preferredName: 'Francisco Suárez',
    floruit: '1548–1617',
    aliases: ['Francisco Suarez', 'Suárez', 'Suarez', 'Franciscus Suarez'],
    scriptVariants: {
      'la': ['Franciscus Suarez'],
      'es': ['Francisco Suárez'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:martin-luther',
    preferredName: 'Martin Luther',
    floruit: '1483–1546',
    aliases: ['Luther', 'Martinus Lutherus'],
    scriptVariants: {
      'de': ['Martin Luther'],
      'la': ['Martinus Lutherus'],
    },
  ),
  ScholarlyAuthorRecord(
    id: 'author:alexander-of-aphrodisias',
    preferredName: 'Alexander of Aphrodisias',
    floruit: 'fl. c. 200 CE',
    aliases: [
      'Alexander Aphrodisiensis',
      'Alexandros von Aphrodisias',
      'Alexandre d’Aphrodise',
      'al-Iskandar al-Afrudisi',
    ],
    scriptVariants: {
      'grc': ['Ἀλέξανδρος ὁ Ἀφροδισιεύς', 'Ἀλέξανδρος Ἀφροδισιεύς'],
      'ar': ['الإسكندر الأفروديسي', 'الاسكندر الافروديسي'],
      'he': ['אלכסנדר מאפרודיסיאס'],
      'la': ['Alexander Aphrodisiensis'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q313174'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:john-philoponus',
    preferredName: 'John Philoponus',
    floruit: 'c. 490–570',
    aliases: [
      'Philoponus',
      'Ioannes Philoponus',
      'Johannes Philoponos',
      'Jean Philopon',
      'Yahya al-Nahwi',
    ],
    scriptVariants: {
      'grc': ['Ἰωάννης ὁ Φιλόπονος', 'Ἰωάννης Φιλόπονος'],
      'ar': ['يحيى النحوي'],
      'syc': ['ܝܘܚܢܢ ܓܪܡܛܝܩܘܣ'],
      'la': ['Ioannes Philoponus', 'Johannes Grammaticus'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q312491'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:sextus-empiricus',
    preferredName: 'Sextus Empiricus',
    floruit: 'fl. c. 160–210 CE',
    aliases: ['Sextus Empiricus', 'Sextos Empeirikos', 'Sextus Empirikus'],
    scriptVariants: {
      'grc': ['Σέξτος Ἐμπειρικός'],
      'la': ['Sextus Empiricus'],
      'fr': ['Sextus Empiricus'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q215866'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:al-ashari',
    preferredName: 'Abū al-Ḥasan al-Ashʿarī',
    floruit: '874–936',
    aliases: ['al-Ashari', 'al-Ashʿarī', 'Abu al-Hasan al-Ashari', 'Al-Ashari'],
    scriptVariants: {
      'ar': ['أبو الحسن الأشعري', 'الأشعري'],
      'fa': ['ابوالحسن اشعری', 'اشعری'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q294281'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:miskawayh',
    preferredName: 'Abū ʿAlī Miskawayh',
    floruit: '932–1030',
    aliases: ['Miskawayh', 'Ibn Miskawayh', 'Ahmad ibn Muhammad Miskawayh'],
    scriptVariants: {
      'ar': ['أبو علي مسكويه', 'ابن مسكويه', 'مسكويه'],
      'fa': ['ابن مسکویه', 'مسکویه'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q335263'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:fakhr-al-din-al-razi',
    preferredName: 'Fakhr al-Dīn al-Rāzī',
    floruit: '1149–1209',
    aliases: ['Fakhr al-Din al-Razi', 'Fakhr al-Razi', 'Imam Razi'],
    scriptVariants: {
      'ar': ['فخر الدين الرازي', 'الإمام الرازي'],
      'fa': ['فخر رازی', 'فخرالدین رازی'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q315072'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:nasir-al-din-al-tusi',
    preferredName: 'Naṣīr al-Dīn al-Ṭūsī',
    floruit: '1201–1274',
    aliases: ['Nasir al-Din al-Tusi', 'Nasir al-Din Tusi', 'Khwaja Nasir al-Din Tusi'],
    scriptVariants: {
      'ar': ['نصير الدين الطوسي'],
      'fa': ['خواجه نصیرالدین طوسی', 'نصیرالدین طوسی'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q302835'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:dignaga',
    preferredName: 'Dignāga',
    floruit: 'c. 480–540',
    aliases: ['Dignaga', 'Diṅnāga', 'Dinnaga'],
    scriptVariants: {
      'sa': ['दिङ्नाग', 'Dignāga', 'Diṅnāga'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q468674'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:parmenides',
    preferredName: 'Parmenides of Elea',
    floruit: 'fl. early 5th c. BCE',
    aliases: ['Parmenides', 'Parmenides Eleates'],
    scriptVariants: {
      'grc': ['Παρμενίδης', 'Παρμενίδης ὁ Ἐλεάτης'],
      'la': ['Parmenides'],
      'ar': ['بارمنيدس', 'برمنيدس'],
      'he': ['פרמנידס'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q125551'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:heraclitus',
    preferredName: 'Heraclitus of Ephesus',
    floruit: 'c. 535–475 BCE',
    aliases: ['Heraclitus', 'Heraklit', 'Héraclite'],
    scriptVariants: {
      'grc': ['Ἡράκλειτος', 'Ἡράκλειτος ὁ Ἐφέσιος'],
      'la': ['Heraclitus'],
      'ar': ['هرقليطس', 'هيراقليطس'],
      'he': ['הרקליטוס'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q41155'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:epicurus',
    preferredName: 'Epicurus',
    floruit: '341–270 BCE',
    aliases: ['Epikur', 'Épicure', 'Epicurus of Samos'],
    scriptVariants: {
      'grc': ['Ἐπίκουρος'],
      'la': ['Epicurus'],
      'ar': ['أبيقور', 'أبيقورس'],
      'he': ['אפיקורוס'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q43216'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:lucretius',
    preferredName: 'Lucretius',
    floruit: 'c. 99–55 BCE',
    aliases: ['Titus Lucretius Carus', 'Lukrez', 'Lucrèce'],
    scriptVariants: {
      'la': ['Titus Lucretius Carus', 'Lucretius'],
      'ar': ['لوكريتيوس'],
      'he': ['לוקרטיוס'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q47154'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:john-scottus-eriugena',
    preferredName: 'John Scottus Eriugena',
    floruit: 'c. 815–877',
    aliases: [
      'Johannes Scottus Eriugena',
      'Iohannes Scottus Eriugena',
      'Eriugena',
      'Erigena',
      'Johannes Scotus Eriugena',
    ],
    scriptVariants: {
      'la': ['Iohannes Scottus Eriugena', 'Johannes Scotus Erigena'],
      'de': ['Johannes Scottus Eriugena'],
      'fr': ['Jean Scot Érigène'],
      'he': ['יוחנן סקוטוס אריוגנה'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q211820'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:bhartrhari',
    preferredName: 'Bhartṛhari',
    floruit: '5th c. CE',
    aliases: ['Bhartrhari', 'Bhartrihari'],
    scriptVariants: {
      'sa': ['भर्तृहरि', 'Bhartṛhari'],
      'ar': ['بهارتريهاري'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q703684'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:ramanuja',
    preferredName: 'Rāmānuja',
    floruit: '1017–1137',
    aliases: ['Ramanuja', 'Ramanujacharya', 'Śrī Rāmānuja'],
    scriptVariants: {
      'sa': ['रामानुज', 'रामानुजाचार्य', 'Rāmānuja'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q1741798'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:edmund-husserl',
    preferredName: 'Edmund Husserl',
    floruit: '1859–1938',
    aliases: ['Husserl', 'Edmund Gustav Albrecht Husserl'],
    scriptVariants: {
      'de': ['Edmund Husserl'],
      'ar': ['إدموند هوسرل', 'هوسرل'],
      'he': ['אדמונד הוסרל', 'הוסרל'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q58586'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:chrysippus',
    preferredName: 'Chrysippus of Soli',
    floruit: 'c. 279–206 BCE',
    aliases: ['Chrysippus', 'Chrysippos', 'Chrysippe'],
    scriptVariants: {
      'grc': ['Χρύσιππος ὁ Σολεύς', 'Χρύσιππος'],
      'la': ['Chrysippus'],
      'ar': ['خريسيبوس'],
      'he': ['כריסיפוס'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q184775'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:alcinous',
    preferredName: 'Alcinous',
    floruit: '2nd c. CE',
    aliases: ['Alkinoos', 'Alcinoos', 'Alcinous of Smyrna'],
    scriptVariants: {
      'grc': ['Ἀλκίνοος'],
      'la': ['Alcinous'],
      'de': ['Alkinoos'],
      'fr': ['Alcinoos'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q726835'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:marsilio-ficino',
    preferredName: 'Marsilio Ficino',
    floruit: '1433–1499',
    aliases: ['Ficino', 'Marsilius Ficinus'],
    scriptVariants: {
      'la': ['Marsilius Ficinus'],
      'it': ['Marsilio Ficino'],
      'fr': ['Marsile Ficin'],
      'he': ['מרסיליו פיצ׳ינו'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q192374'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:pico-della-mirandola',
    preferredName: 'Giovanni Pico della Mirandola',
    floruit: '1463–1494',
    aliases: ['Pico della Mirandola', 'Ioannes Picus Mirandulanus'],
    scriptVariants: {
      'la': ['Ioannes Picus Mirandulanus'],
      'it': ['Giovanni Pico della Mirandola'],
      'fr': ['Jean Pic de la Mirandole'],
      'he': ['ג׳ובאני פיקו דלה מירנדולה'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q182128'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:friedrich-schleiermacher',
    preferredName: 'Friedrich Schleiermacher',
    floruit: '1768–1834',
    aliases: ['Schleiermacher', 'Friedrich Daniel Ernst Schleiermacher'],
    scriptVariants: {
      'de': ['Friedrich Schleiermacher'],
      'ar': ['شلايرماخر', 'فريدريش شلايرماخر'],
      'he': ['פרידריך שליירמאכר'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q153578'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:gottlob-frege',
    preferredName: 'Gottlob Frege',
    floruit: '1848–1925',
    aliases: ['Frege', 'Friedrich Ludwig Gottlob Frege'],
    scriptVariants: {
      'de': ['Gottlob Frege'],
      'ar': ['غوتلوب فريغه', 'فريغه'],
      'he': ['גוטלוב פרגה'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q57246'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:hans-georg-gadamer',
    preferredName: 'Hans-Georg Gadamer',
    floruit: '1900–2002',
    aliases: ['Gadamer'],
    scriptVariants: {
      'de': ['Hans-Georg Gadamer'],
      'ar': ['هانز-جورج غادامير', 'غادامير'],
      'he': ['הנס-גאורג גדאמר'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q76356'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:robert-grosseteste',
    preferredName: 'Robert Grosseteste',
    floruit: 'c. 1170–1253',
    aliases: ['Grosseteste', 'Robertus Grosseteste', 'Lincolniensis'],
    scriptVariants: {
      'la': ['Robertus Grosseteste', 'Robertus Lincolniensis'],
      'fr': ['Robert Grossetête'],
      'he': ['רוברט גרוסטסט'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q215064'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:ludwig-wittgenstein',
    preferredName: 'Ludwig Wittgenstein',
    floruit: '1889–1951',
    aliases: ['Wittgenstein', 'Ludwig Josef Johann Wittgenstein'],
    scriptVariants: {
      'de': ['Ludwig Wittgenstein'],
      'ar': ['لودفيغ فيتغنشتاين', 'فيتغنشتاين'],
      'he': ['לודוויג ויטגנשטיין'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q9391'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:martin-heidegger',
    preferredName: 'Martin Heidegger',
    floruit: '1889–1976',
    aliases: ['Heidegger'],
    scriptVariants: {
      'de': ['Martin Heidegger'],
      'ar': ['مارتن هايدغر', 'هايدغر'],
      'he': ['מרטין היידגר'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q48301'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:karl-popper',
    preferredName: 'Karl Popper',
    floruit: '1902–1994',
    aliases: ['Popper', 'Karl Raimund Popper'],
    scriptVariants: {
      'de': ['Karl Popper', 'Karl R. Popper'],
      'ar': ['كارل بوبر', 'بوبر'],
      'he': ['קרל פופר'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q81244'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:john-rawls',
    preferredName: 'John Rawls',
    floruit: '1921–2002',
    aliases: ['Rawls', 'John Bordley Rawls'],
    scriptVariants: {
      'en': ['John Rawls'],
      'ar': ['جون رولز', 'رولز'],
      'he': ['ג׳ון רולס'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q160602'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:maximus-confessor',
    preferredName: 'Maximus the Confessor',
    floruit: '580–662',
    aliases: ['Maximus Confessor', 'Maximos the Confessor', 'Maxime le Confesseur'],
    scriptVariants: {
      'grc': ['Μάξιμος ὁ Ὁμολογητής', 'Μάξιμος'],
      'la': ['Maximus Confessor'],
      'ar': ['مكسيموس المعترف'],
      'en': ['Maximus the Confessor'],
      'de': ['Maximus Confessor', 'Maximos der Bekenner'],
      'fr': ['Maxime le Confesseur'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q313556'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:sartre',
    preferredName: 'Jean-Paul Sartre',
    floruit: '1905–1980',
    aliases: ['Sartre', 'Jean-Paul Charles Aymard Sartre'],
    scriptVariants: {
      'fr': ['Jean-Paul Sartre'],
      'ar': ['جان بول سارتر', 'سارتر'],
      'he': ['ז׳אן-פול סארטר'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q9364'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:arendt',
    preferredName: 'Hannah Arendt',
    floruit: '1906–1975',
    aliases: ['Arendt', 'Johanna Arendt'],
    scriptVariants: {
      'de': ['Hannah Arendt'],
      'en': ['Hannah Arendt'],
      'ar': ['حنة أرندت', 'هانا أرندت'],
      'he': ['חנה ארנדט'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q60025'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:habermas',
    preferredName: 'Jürgen Habermas',
    floruit: 'b. 1929',
    aliases: ['Habermas', 'Jurgen Habermas'],
    scriptVariants: {
      'de': ['Jürgen Habermas'],
      'ar': ['يورغن هابرماس', 'هابرماس'],
      'he': ['יורגן הברמאס'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q76357'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:derrida',
    preferredName: 'Jacques Derrida',
    floruit: '1930–2004',
    aliases: ['Derrida', 'Jackie Élie Derrida'],
    scriptVariants: {
      'fr': ['Jacques Derrida'],
      'ar': ['جاك دريدا', 'دريدا'],
      'he': ['ז׳אק דרידה'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q130631'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:gregory-palamas',
    preferredName: 'Gregory Palamas',
    floruit: '1296–1359',
    aliases: ['Gregorius Palamas', 'Palamas', 'Grégoire Palamas'],
    scriptVariants: {
      'grc': ['Γρηγόριος Παλαμᾶς', 'Παλαμᾶς'],
      'la': ['Gregorius Palamas'],
      'ar': ['غريغوريوس بالاماس'],
      'en': ['Gregory Palamas'],
      'de': ['Gregorios Palamas'],
      'fr': ['Grégoire Palamas'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q189167'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:johannes-tauler',
    preferredName: 'Johannes Tauler',
    floruit: 'c. 1300–1361',
    aliases: ['Tauler', 'John Tauler', 'Jean Tauler'],
    scriptVariants: {
      'de': ['Johannes Tauler', 'Johann Tauler'],
      'la': ['Ioannes Taulerus'],
      'fr': ['Jean Tauler'],
      'en': ['Johannes Tauler'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q76450'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:heinrich-seuse',
    preferredName: 'Heinrich Seuse',
    floruit: '1295–1366',
    aliases: ['Henry Suso', 'Heinrich Suso', 'Henricus Suso', 'Henri Suso'],
    scriptVariants: {
      'de': ['Heinrich Seuse', 'Heinrich Suso'],
      'la': ['Henricus Suso', 'Amandus'],
      'en': ['Henry Suso'],
      'fr': ['Henri Suso'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q62254'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:giordano-bruno',
    preferredName: 'Giordano Bruno',
    floruit: '1548–1600',
    aliases: ['Bruno', 'Iordanus Brunus', 'Filippo Bruno'],
    scriptVariants: {
      'it': ['Giordano Bruno'],
      'la': ['Iordanus Brunus Nolanus'],
      'ar': ['جيوردانو برونو'],
      'he': ['ג׳ורדנו ברונו'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q36330'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:emmanuel-levinas',
    preferredName: 'Emmanuel Levinas',
    floruit: '1906–1995',
    aliases: ['Levinas', 'Emmanuel Lévinas'],
    scriptVariants: {
      'fr': ['Emmanuel Levinas', 'Emmanuel Lévinas'],
      'he': ['עמנואל לוינס'],
      'ar': ['إيمانويل ليفيناس', 'ليفيناس'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q160607'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:jean-buridan',
    preferredName: 'Jean Buridan',
    floruit: 'c. 1300–1361',
    aliases: ['Buridan', 'Johannes Buridanus', 'John Buridan'],
    scriptVariants: {
      'fr': ['Jean Buridan'],
      'la': ['Ioannes Buridanus', 'Johannes Buridanus'],
      'de': ['Johannes Buridan'],
      'en': ['John Buridan'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q215365'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:hugo-grotius',
    preferredName: 'Hugo Grotius',
    floruit: '1583–1645',
    aliases: ['Grotius', 'Huig de Groot', 'Hugo de Groot'],
    scriptVariants: {
      'la': ['Hugo Grotius'],
      'nl': ['Huig de Groot', 'Hugo de Groot'],
      'ar': ['هوغو غروتيوس', 'غروتيوس'],
      'he': ['הוגו גרוטיוס'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q154959'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:john-stuart-mill',
    preferredName: 'John Stuart Mill',
    floruit: '1806–1873',
    aliases: ['J. S. Mill', 'Mill'],
    scriptVariants: {
      'en': ['John Stuart Mill'],
      'ar': ['جون ستيوارت ميل'],
      'he': ['ג׳ון סטיוארט מיל'],
      'fa': ['جان استوارت میل'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q50020'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:charles-sanders-peirce',
    preferredName: 'Charles Sanders Peirce',
    floruit: '1839–1914',
    aliases: ['Peirce', 'C. S. Peirce'],
    scriptVariants: {
      'en': ['Charles Sanders Peirce'],
      'ar': ['تشارلز ساندرز بيرس'],
      'he': ['צ׳ארלס סנדרס פירס'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q179436'},
  ),
  ScholarlyAuthorRecord(
    id: 'author:saul-kripke',
    preferredName: 'Saul Kripke',
    floruit: '1940–2022',
    aliases: ['Kripke', 'Saul A. Kripke'],
    scriptVariants: {
      'en': ['Saul Kripke', 'Saul Aaron Kripke'],
      'he': ['שאול קריפקה'],
      'ar': ['سول كريبكي'],
    },
    externalIds: {AuthorityScheme.wikidata: 'Q215808'},
  ),
];

/// Reviewed canonical cross-script work authorities (`SCH-04`).
const List<ScholarlyWorkRecord> canonicalScholarlyWorks = [
  ScholarlyWorkRecord(
    id: 'work:al-biruni/india',
    authorId: 'author:al-biruni',
    preferredTitle: 'Taḥqīq mā li-l-Hind',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['تحقيق ما للهند'],
      'en': ['Alberuni’s India'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:rashi/commentary-on-amos',
    authorId: 'author:rashi',
    preferredTitle: 'Rashi on Amos',
    originalLanguage: 'he',
    titleVariants: {
      'he': ['רש״י על עמוס'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:galen/on-the-natural-faculties',
    authorId: 'author:galen',
    preferredTitle: 'De naturalibus facultatibus',
    originalLanguage: 'grc',
    titleVariants: {
      'en': ['On the Natural Faculties'],
      'grc': ['Περὶ φυσικῶν δυνάμεων'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:bede/ecclesiastical-history',
    authorId: 'author:bede',
    preferredTitle: 'Historia ecclesiastica gentis Anglorum',
    originalLanguage: 'la',
    titleVariants: {
      'en': [
        'Ecclesiastical History of the English Nation',
        'Bede\'s Ecclesiastical History of England',
        'Ecclesiastical History of the English People',
      ],
    },
  ),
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
  ScholarlyWorkRecord(
    id: 'work:aristotle/physics',
    authorId: 'author:aristotle',
    preferredTitle: 'Physics',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Φυσικὴ ἀκρόασις', 'Φυσικά'],
      'la': ['Physica'],
      'ar': ['السماع الطبيعي', 'الطبيعة'],
      'he': ['השמע הטבעי'],
      'de': ['Physik'],
      'fr': ['Physique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/posterior-analytics',
    authorId: 'author:aristotle',
    preferredTitle: 'Posterior Analytics',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Ἀναλυτικὰ ὕστερα'],
      'la': ['Analytica posteriora'],
      'ar': ['البرهان', 'كتاب البرهان'],
      'he': ['ספר המופת'],
      'syc': ['ܐܦܘܕܝܟܛܝܩܐ'],
      'de': ['Zweite Analytiken'],
      'fr': ['Seconds Analytiques'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/prior-analytics',
    authorId: 'author:aristotle',
    preferredTitle: 'Prior Analytics',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Ἀναλυτικὰ πρότερα'],
      'la': ['Analytica priora'],
      'ar': ['القياس', 'كتاب القياس'],
      'he': ['ספר ההיקש'],
      'de': ['Erste Analytiken'],
      'fr': ['Premiers Analytiques'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/de-interpretatione',
    authorId: 'author:aristotle',
    preferredTitle: 'De interpretatione',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Περὶ ἑρμηνείας'],
      'la': ['De interpretatione', 'Peri hermeneias'],
      'ar': ['العبارة', 'كتاب العبارة'],
      'he': ['ספר המליצה'],
      'syc': ['ܦܪܝܪܡܢܝܐܣ'],
      'en': ['On Interpretation'],
      'de': ['Peri hermeneias', 'Lehre vom Satz'],
      'fr': ['De l’interprétation'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/politics',
    authorId: 'author:aristotle',
    preferredTitle: 'Politics',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Πολιτικά'],
      'la': ['Politica'],
      'ar': ['السياسة'],
      'de': ['Politik'],
      'fr': ['Politique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/parmenides',
    authorId: 'author:plato',
    preferredTitle: 'Parmenides',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Παρμενίδης'],
      'la': ['Parmenides'],
      'de': ['Parmenides'],
      'fr': ['Parménide'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/theaetetus',
    authorId: 'author:plato',
    preferredTitle: 'Theaetetus',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Θεαίτητος'],
      'la': ['Theaetetus'],
      'de': ['Theaitetos'],
      'fr': ['Théétète'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/laws',
    authorId: 'author:plato',
    preferredTitle: 'Laws',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Νόμοι'],
      'la': ['Leges'],
      'ar': ['النواميس', 'كتاب النواميس'],
      'de': ['Nomoi', 'Gesetze'],
      'fr': ['Les Lois'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:porphyry/isagoge',
    authorId: 'author:porphyry',
    preferredTitle: 'Isagoge',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Εἰσαγωγή'],
      'la': ['Isagoge', 'Liber quinque praedicabilium'],
      'ar': ['إيساغوجي', 'المدخل'],
      'syc': ['ܐܝܣܐܓܘܓܐ'],
      'he': ['מבוא לפורפיריוס', 'ספר המבוא'],
      'de': ['Isagoge', 'Einleitung in die Kategorien'],
      'fr': ['Isagogè'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plotinus/enneads',
    authorId: 'author:plotinus',
    preferredTitle: 'Enneads',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Ἐννεάδες'],
      'la': ['Enneades'],
      'ar': ['التاسوعات', 'أثولوجيا أرسطو'],
      'de': ['Enneaden'],
      'fr': ['Ennéades'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:proclus/elements-of-theology',
    authorId: 'author:proclus',
    preferredTitle: 'Elements of Theology',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Στοιχείωσις θεολογική'],
      'la': ['Elementatio theologica'],
      'ar': ['كتاب الإيضاح في الخير المحض'],
      'de': ['Elemente der Theologie'],
      'fr': ['Éléments de théologie'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:pseudo-dionysius/de-divinis-nominibus',
    authorId: 'author:pseudo-dionysius',
    preferredTitle: 'De divinis nominibus',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Περὶ θείων ὀνομάτων'],
      'la': ['De divinis nominibus'],
      'syc': ['ܥܠ ܫܡܗܐ ܐܠܗܝܐ'],
      'en': ['On the Divine Names'],
      'de': ['Über die göttlichen Namen'],
      'fr': ['Les Noms divins'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:cicero/de-officiis',
    authorId: 'author:cicero',
    preferredTitle: 'De officiis',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De officiis'],
      'en': ['On Duties'],
      'de': ['Vom pflichtgemäßen Handeln'],
      'fr': ['Des devoirs'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:cicero/tusculanae-disputationes',
    authorId: 'author:cicero',
    preferredTitle: 'Tusculanae disputationes',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Tusculanae disputationes'],
      'en': ['Tusculan Disputations'],
      'de': ['Gespräche in Tusculum'],
      'fr': ['Tusculanes'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:epictetus/enchiridion',
    authorId: 'author:epictetus',
    preferredTitle: 'Enchiridion',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Ἐγχειρίδιον'],
      'la': ['Enchiridion'],
      'en': ['Handbook', 'Manual'],
      'de': ['Handbüchlein der Moral'],
      'fr': ['Manuel'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:marcus-aurelius/meditations',
    authorId: 'author:marcus-aurelius',
    preferredTitle: 'Meditations',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Τὰ εἰς ἑαυτόν'],
      'la': ['Meditationes', 'Ad se ipsum'],
      'de': ['Selbstbetrachtungen'],
      'fr': ['Pensées pour moi-même'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:boethius/consolatio-philosophiae',
    authorId: 'author:boethius',
    preferredTitle: 'Consolatio philosophiae',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De consolatione philosophiae', 'Consolatio philosophiae'],
      'en': ['The Consolation of Philosophy'],
      'de': ['Trost der Philosophie'],
      'fr': ['Consolation de la philosophie'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:al-kindi/on-first-philosophy',
    authorId: 'author:al-kindi',
    preferredTitle: 'On First Philosophy',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['في الفلسفة الأولى', 'كتاب الكندي إلى المعتصم بالله في الفلسفة الأولى'],
      'ar-Latn': ['Fī l-falsafa al-ūlā'],
      'fr': ['De la philosophie première'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:solomon-ibn-gabirol/fons-vitae',
    authorId: 'author:solomon-ibn-gabirol',
    preferredTitle: 'Fons vitae',
    originalLanguage: 'ar',
    titleVariants: {
      'la': ['Fons vitae'],
      'he': ['מקור חיים'],
      'ar': ['ينبوع الحياة'],
      'en': ['The Fountain of Life'],
      'de': ['Lebensquell'],
      'fr': ['Source de vie'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-tufayl/hayy-ibn-yaqzan',
    authorId: 'author:ibn-tufayl',
    preferredTitle: 'Ḥayy ibn Yaqẓān',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['حي بن يقظان', 'رسالة حي بن يقظان'],
      'la': ['Philosophus autodidactus'],
      'he': ['אגרת חי בן יקטן'],
      'en': ['Hayy ibn Yaqzan'],
      'de': ['Der Philosoph als Autodidakt'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-rushd/long-commentary-de-anima',
    authorId: 'author:ibn-rushd',
    preferredTitle: 'Long Commentary on the De Anima',
    originalLanguage: 'ar',
    titleVariants: {
      'la': ['Commentarium magnum in Aristotelis De anima libros'],
      'ar': ['الشرح الكبير لكتاب النفس'],
      'he': ['הביאור הארוך לספר הנפש'],
      'fr': ['Grand Commentaire du De anima'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-rushd/long-commentary-metaphysics',
    authorId: 'author:ibn-rushd',
    preferredTitle: 'Long Commentary on the Metaphysics',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['تفسير ما بعد الطبيعة'],
      'la': ['In Aristotelis Metaphysicorum libros commentaria'],
      'he': ['הביאור הארוך לספר מה שאחר הטבע'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:suhrawardi/hikmat-al-ishraq',
    authorId: 'author:suhrawardi',
    preferredTitle: 'Ḥikmat al-ishrāq',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['حكمة الإشراق'],
      'fa': ['حکمت اشراق'],
      'en': ['The Philosophy of Illumination'],
      'fr': ['Le Livre de la Sagesse orientale'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-arabi/fusus-al-hikam',
    authorId: 'author:ibn-arabi',
    preferredTitle: 'Fuṣūṣ al-ḥikam',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['فصوص الحكم'],
      'fa': ['فصوص الحکم'],
      'en': ['The Bezels of Wisdom'],
      'fr': ['La Sagesse des prophètes'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-khaldun/muqaddima',
    authorId: 'author:ibn-khaldun',
    preferredTitle: 'Al-Muqaddima',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['المقدمة', 'مقدمة ابن خلدون'],
      'en': ['The Muqaddimah', 'Prolegomena'],
      'fr': ['Les Prolégomènes'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:mulla-sadra/al-asfar-al-arbaa',
    authorId: 'author:mulla-sadra',
    preferredTitle: 'Al-Asfār al-arbaʿa',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['الحكمة المتعالية في الأسفار العقلية الأربعة', 'الأسفار الأربعة'],
      'fa': ['اسفار اربعه'],
      'en': ['The Four Intellectual Journeys', 'Transcendent Philosophy'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:bar-hebraeus/cream-of-wisdom',
    authorId: 'author:bar-hebraeus',
    preferredTitle: 'Cream of Wisdom',
    originalLanguage: 'syc',
    titleVariants: {
      'syc': ['ܚܐܘܬ ܚܟܡܬܐ'],
      'la': ['Butyrum sapientiae'],
      'ar': ['زبدة الحكمة'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:gersonides/milhamot-hashem',
    authorId: 'author:gersonides',
    preferredTitle: 'Wars of the Lord',
    originalLanguage: 'he',
    titleVariants: {
      'he': ['מלחמות השם', 'ספר מלחמות השם'],
      'en': ['The Wars of the Lord', 'Milhamot ha-Shem'],
      'de': ['Die Kämpfe Gottes'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:hasdai-crescas/or-hashem',
    authorId: 'author:hasdai-crescas',
    preferredTitle: 'Light of the Lord',
    originalLanguage: 'he',
    titleVariants: {
      'he': ['אור השם', 'ספר אור השם'],
      'en': ['Light of the Lord', 'Or Adonai', 'Or ha-Shem'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:anselm-of-canterbury/proslogion',
    authorId: 'author:anselm-of-canterbury',
    preferredTitle: 'Proslogion',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Proslogion'],
      'de': ['Proslogion'],
      'fr': ['Proslogion'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:anselm-of-canterbury/monologion',
    authorId: 'author:anselm-of-canterbury',
    preferredTitle: 'Monologion',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Monologion'],
      'de': ['Monologion'],
      'fr': ['Monologion'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:john-duns-scotus/ordinatio',
    authorId: 'author:john-duns-scotus',
    preferredTitle: 'Ordinatio',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Ordinatio', 'Opus Oxoniense'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:william-of-ockham/summa-logicae',
    authorId: 'author:william-of-ockham',
    preferredTitle: 'Summa logicae',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Summa logicae'],
      'en': ['Sum of Logic'],
      'de': ['Summe der Logik'],
      'fr': ['Somme de logique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:meister-eckhart/opus-tripartitum',
    authorId: 'author:meister-eckhart',
    preferredTitle: 'Opus tripartitum',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Opus tripartitum', 'Opus propositionum'],
      'de': ['Dreiteiliges Werk'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nicholas-of-cusa/de-docta-ignorantia',
    authorId: 'author:nicholas-of-cusa',
    preferredTitle: 'De docta ignorantia',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De docta ignorantia'],
      'en': ['On Learned Ignorance'],
      'de': ['Über die belehrte Unwissenheit'],
      'fr': ['De la docte ignorance'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nagarjuna/mulamadhyamakakarika',
    authorId: 'author:nagarjuna',
    preferredTitle: 'Mūlamadhyamakakārikā',
    originalLanguage: 'sa',
    titleVariants: {
      'sa': ['मूलमध्यमककारिका'],
      'en': ['Fundamental Verses on the Middle Way'],
      'de': ['Grundverse vom Mittleren Weg'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:dharmakirti/pramanavarttika',
    authorId: 'author:dharmakirti',
    preferredTitle: 'Pramāṇavārttika',
    originalLanguage: 'sa',
    titleVariants: {
      'sa': ['प्रमाणवार्त्तिक', 'प्रमाणवार्त्तिकम्'],
      'en': ['Commentary on Valid Cognition'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:shankara/brahmasutrabhashya',
    authorId: 'author:shankara',
    preferredTitle: 'Brahmasūtrabhāṣya',
    originalLanguage: 'sa',
    titleVariants: {
      'sa': ['ब्रह्मसूत्रभाष्य', 'शारीरकमीमांसाभाष्य'],
      'en': ['Commentary on the Brahma Sutras'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:descartes/meditationes',
    authorId: 'author:descartes',
    preferredTitle: 'Meditationes de prima philosophia',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Meditationes de prima philosophia'],
      'fr': ['Méditations métaphysiques'],
      'en': ['Meditations on First Philosophy'],
      'de': ['Meditationen über die Erste Philosophie'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:spinoza/ethica',
    authorId: 'author:spinoza',
    preferredTitle: 'Ethica',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Ethica ordine geometrico demonstrata', 'Ethica'],
      'en': ['Ethics'],
      'de': ['Ethik'],
      'fr': ['Éthique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:spinoza/tractatus-theologico-politicus',
    authorId: 'author:spinoza',
    preferredTitle: 'Tractatus theologico-politicus',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Tractatus theologico-politicus'],
      'en': ['Theological-Political Treatise'],
      'de': ['Theologisch-politischer Traktat'],
      'fr': ['Traité théologico-politique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:leibniz/monadologie',
    authorId: 'author:leibniz',
    preferredTitle: 'Monadologie',
    originalLanguage: 'fr',
    titleVariants: {
      'fr': ['La Monadologie', 'Monadologie'],
      'de': ['Monadologie'],
      'en': ['Monadology'],
      'la': ['Principia philosophiae'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:kant/kritik-der-reinen-vernunft',
    authorId: 'author:kant',
    preferredTitle: 'Kritik der reinen Vernunft',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Kritik der reinen Vernunft'],
      'en': ['Critique of Pure Reason'],
      'fr': ['Critique de la raison pure'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:kant/grundlegung',
    authorId: 'author:kant',
    preferredTitle: 'Grundlegung zur Metaphysik der Sitten',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Grundlegung zur Metaphysik der Sitten'],
      'en': ['Groundwork of the Metaphysics of Morals'],
      'fr': ['Fondements de la métaphysique des mœurs'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:hegel/phaenomenologie-des-geistes',
    authorId: 'author:hegel',
    preferredTitle: 'Phänomenologie des Geistes',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Phänomenologie des Geistes'],
      'en': ['Phenomenology of Spirit'],
      'fr': ['Phénoménologie de l’esprit'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:origen/on-first-principles',
    authorId: 'author:origen',
    preferredTitle: 'On First Principles',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Περὶ ἀρχῶν'],
      'la': ['De principiis'],
      'de': ['Vier Bücher von den Prinzipien'],
      'fr': ['Traité des principes'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:origen/contra-celsum',
    authorId: 'author:origen',
    preferredTitle: 'Contra Celsum',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Κατὰ Κέλσου'],
      'la': ['Contra Celsum'],
      'en': ['Against Celsus'],
      'de': ['Gegen Celsus'],
      'fr': ['Contre Celse'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:pascal/pensees',
    authorId: 'author:pascal',
    preferredTitle: 'Pensées',
    originalLanguage: 'fr',
    titleVariants: {
      'fr': ['Pensées'],
      'en': ['Pensees', 'Thoughts'],
      'de': ['Gedanken'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:thomas-hobbes/leviathan',
    authorId: 'author:thomas-hobbes',
    preferredTitle: 'Leviathan',
    originalLanguage: 'en',
    titleVariants: {
      'en': ['Leviathan'],
      'la': ['Leviathan'],
      'fr': ['Léviathan'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:john-locke/essay-concerning-human-understanding',
    authorId: 'author:john-locke',
    preferredTitle: 'An Essay Concerning Human Understanding',
    originalLanguage: 'en',
    titleVariants: {
      'en': ['Essay Concerning Human Understanding'],
      'de': ['Versuch über den menschlichen Verstand'],
      'fr': ['Essai sur l’entendement humain'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:david-hume/treatise-of-human-nature',
    authorId: 'author:david-hume',
    preferredTitle: 'A Treatise of Human Nature',
    originalLanguage: 'en',
    titleVariants: {
      'en': ['Treatise of Human Nature'],
      'de': ['Ein Traktat über die menschliche Natur'],
      'fr': ['Traité de la nature humaine'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:rousseau/social-contract',
    authorId: 'author:rousseau',
    preferredTitle: 'Du contrat social',
    originalLanguage: 'fr',
    titleVariants: {
      'fr': ['Du contrat social'],
      'en': ['The Social Contract', 'Of the Social Contract'],
      'de': ['Vom Gesellschaftsvertrag'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:schopenhauer/world-as-will-and-representation',
    authorId: 'author:schopenhauer',
    preferredTitle: 'Die Welt als Wille und Vorstellung',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Die Welt als Wille und Vorstellung'],
      'en': ['The World as Will and Representation', 'The World as Will and Idea'],
      'fr': ['Le Monde comme volonté et comme représentation'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:kierkegaard/fear-and-trembling',
    authorId: 'author:kierkegaard',
    preferredTitle: 'Frygt og Bæven',
    originalLanguage: 'da',
    titleVariants: {
      'da': ['Frygt og Bæven'],
      'en': ['Fear and Trembling'],
      'de': ['Furcht und Zittern'],
      'fr': ['Crainte et Tremblement'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nietzsche/genealogy-of-morality',
    authorId: 'author:nietzsche',
    preferredTitle: 'Zur Genealogie der Moral',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Zur Genealogie der Moral'],
      'en': ['On the Genealogy of Morality', 'On the Genealogy of Morals'],
      'fr': ['La Généalogie de la morale'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/sophist',
    authorId: 'author:plato',
    preferredTitle: 'Sophist',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Σοφιστής'],
      'la': ['Sophista'],
      'en': ['Sophist'],
      'de': ['Sophistes'],
      'fr': ['Le Sophiste'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/phaedrus',
    authorId: 'author:plato',
    preferredTitle: 'Phaedrus',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Φαῖδρος'],
      'la': ['Phaedrus'],
      'en': ['Phaedrus'],
      'de': ['Phaidros'],
      'fr': ['Phèdre'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/meno',
    authorId: 'author:plato',
    preferredTitle: 'Meno',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Μένων'],
      'la': ['Meno'],
      'en': ['Meno'],
      'de': ['Menon'],
      'fr': ['Ménon'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/poetics',
    authorId: 'author:aristotle',
    preferredTitle: 'Poetics',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Περὶ ποιητικῆς'],
      'la': ['Poetica', 'De arte poetica'],
      'ar': ['كتاب الشعر', 'في الشعر'],
      'he': ['ספר השיר'],
      'en': ['Poetics'],
      'de': ['Poetik'],
      'fr': ['Poétique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/rhetoric',
    authorId: 'author:aristotle',
    preferredTitle: 'Rhetoric',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Ῥητορική', 'Τέχνη ῥητορική'],
      'la': ['Rhetorica'],
      'ar': ['الخطابة', 'كتاب الخطابة'],
      'he': ['ספר ההלצה'],
      'en': ['Rhetoric'],
      'de': ['Rhetorik'],
      'fr': ['Rhétorique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/topics',
    authorId: 'author:aristotle',
    preferredTitle: 'Topics',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Τοπικά'],
      'la': ['Topica'],
      'ar': ['الجدل', 'طوبيقا'],
      'syc': ['ܛܘܦܝܩܐ'],
      'he': ['ספר הניצוח'],
      'en': ['Topics'],
      'de': ['Topik'],
      'fr': ['Topiques'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/de-caelo',
    authorId: 'author:aristotle',
    preferredTitle: 'De caelo',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Περὶ οὐρανοῦ'],
      'la': ['De caelo', 'De caelo et mundo'],
      'ar': ['السماء والعالم', 'في السماء'],
      'he': ['ספר השמים והעולם'],
      'en': ['On the Heavens'],
      'de': ['Über den Himmel'],
      'fr': ['Du ciel'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/de-generatione-et-corruptione',
    authorId: 'author:aristotle',
    preferredTitle: 'De generatione et corruptione',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Περὶ γενέσεως καὶ φθορᾶς'],
      'la': ['De generatione et corruptione'],
      'ar': ['الكون والفساد', 'في الكون والفساد'],
      'he': ['ספר ההוויה וההפסד'],
      'en': ['On Generation and Corruption'],
      'de': ['Über Werden und Vergehen'],
      'fr': ['De la génération et de la corruption'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-sina/kitab-al-najat',
    authorId: 'author:ibn-sina',
    preferredTitle: 'Kitāb al-Najāt',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['كتاب النجاة', 'النجاة'],
      'en': ['Book of Salvation', 'The Deliverance'],
      'fr': ['Le Livre du salut'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:maimonides/millot-ha-higgayon',
    authorId: 'author:maimonides',
    preferredTitle: 'Millot ha-Higgayon',
    originalLanguage: 'jrb',
    titleVariants: {
      'ar': ['مقالة في صناعة المنطق'],
      'jrb': ['מקאלה פי צנאעה אלמנטק'],
      'he': ['מלות ההגיון', 'ביאור מלות ההגיון'],
      'la': ['Logica Rabbi Mosis'],
      'en': ['Treatise on the Art of Logic', 'Treatise on Logic'],
      'de': ['Begriffe der Logik'],
      'fr': ['Traité de logique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:leibniz/theodicee',
    authorId: 'author:leibniz',
    preferredTitle: 'Essais de Théodicée',
    originalLanguage: 'fr',
    titleVariants: {
      'fr': ['Essais de Théodicée', 'Théodicée'],
      'de': ['Die Theodizee', 'Versuche in der Theodizee'],
      'en': ['Theodicy', 'Essays of Theodicy'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:kant/kritik-der-praktischen-vernunft',
    authorId: 'author:kant',
    preferredTitle: 'Kritik der praktischen Vernunft',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Kritik der praktischen Vernunft'],
      'en': ['Critique of Practical Reason'],
      'fr': ['Critique de la raison pratique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:kant/kritik-der-urteilskraft',
    authorId: 'author:kant',
    preferredTitle: 'Kritik der Urteilskraft',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Kritik der Urteilskraft'],
      'en': ['Critique of the Power of Judgment', 'Critique of Judgment'],
      'fr': ['Critique de la faculté de juger'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:hegel/wissenschaft-der-logik',
    authorId: 'author:hegel',
    preferredTitle: 'Wissenschaft der Logik',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Wissenschaft der Logik'],
      'en': ['Science of Logic'],
      'fr': ['Science de la logique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:alexander-of-aphrodisias/de-anima',
    authorId: 'author:alexander-of-aphrodisias',
    preferredTitle: 'De anima (Alexander of Aphrodisias)',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Περὶ ψυχῆς (Ἀλέξανδρος)', 'De anima (Alexander)'],
      'la': ['De anima (Alexander Aphrodisiensis)'],
      'ar': ['مقالة في العقل', 'كتاب النفس للإسكندر'],
      'en': ['On the Soul (Alexander of Aphrodisias)'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:john-philoponus/in-physica',
    authorId: 'author:john-philoponus',
    preferredTitle: 'In Aristotelis Physicorum libros commentaria',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Εἰς τὰ Φυσικὰ Ἀριστοτέλους', 'In Physica (Philoponus)'],
      'la': ['In Physica (Philoponus)'],
      'ar': ['شرح السماع الطبيعي ليحيى النحوي'],
      'en': ['Commentary on Aristotle’s Physics (Philoponus)'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:sextus-empiricus/outlines-of-pyrrhonism',
    authorId: 'author:sextus-empiricus',
    preferredTitle: 'Outlines of Pyrrhonism',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Πυρρώνειοι ὑποτυπώσεις', 'Pyrrhoneioi hypotyposeis'],
      'la': ['Pyrrhoniae hypotyposes', 'Outlines of Pyrrhonism'],
      'de': ['Grundriss der pyrrhonischen Skepsis'],
      'fr': ['Esquisses pyrrhoniennes'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:al-ashari/kitab-al-luma',
    authorId: 'author:al-ashari',
    preferredTitle: 'Kitāb al-Lumaʿ',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['كتاب اللمع في الرد على أهل الزيغ والبدع', 'كتاب اللمع', 'Kitab al-Luma'],
      'en': ['Book of the Gleams'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:miskawayh/tahdhib-al-akhlaq',
    authorId: 'author:miskawayh',
    preferredTitle: 'Tahdhīb al-akhlāq',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['تهذيب الأخلاق وتطهير الأعراق', 'تهذيب الأخلاق', 'Tahdhib al-akhlaq'],
      'en': ['The Refinement of Character'],
      'fr': ['Traité d’éthique (Miskawayh)'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:fakhr-al-din-al-razi/al-mabahith-al-mashriqiyya',
    authorId: 'author:fakhr-al-din-al-razi',
    preferredTitle: 'al-Mabāḥith al-mashriqiyya',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': [
        'المباحث المشرقية في علم الإلهيات والطبيعيات',
        'المباحث المشرقية',
        'al-Mabahith al-mashriqiyya',
      ],
      'en': ['Eastern Investigations'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nasir-al-din-al-tusi/akhlaq-i-nasiri',
    authorId: 'author:nasir-al-din-al-tusi',
    preferredTitle: 'Akhlāq-i Nāṣirī',
    originalLanguage: 'fa',
    titleVariants: {
      'fa': ['اخلاق ناصری', 'Akhlaq-i Nasiri'],
      'ar': ['الأخلاق الناصرية'],
      'en': ['The Nasirean Ethics'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:dignaga/pramanasamuccaya',
    authorId: 'author:dignaga',
    preferredTitle: 'Pramāṇasamuccaya',
    originalLanguage: 'sa',
    titleVariants: {
      'sa': ['प्रमाणसमुच्चय', 'Pramāṇasamuccaya', 'Pramanasamuccaya'],
      'en': ['Compendium of Valid Cognition'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:maimonides/eight-chapters',
    authorId: 'author:maimonides',
    preferredTitle: 'Eight Chapters (Shemonah Peraqim)',
    originalLanguage: 'jrb',
    titleVariants: {
      'jrb': ['תמאניה פצול', 'תמאנייה פצול'],
      'ar': ['ثمانية فصول'],
      'he': ['שמונה פרקים', 'שמונה פרקים לרמב"ם', 'Shemonah Peraqim'],
      'en': ['Eight Chapters'],
      'de': ['Acht Kapitel'],
      'fr': ['Les Huit Chapitres'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-rushd/kashf-an-manahij-al-adilla',
    authorId: 'author:ibn-rushd',
    preferredTitle: 'al-Kashf ʿan manāhij al-adilla',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': [
        'الكشف عن مناهج الأدلة في عقائد الملة',
        'الكشف عن مناهج الأدلة',
        'Kashf an manahij al-adilla',
      ],
      'en': ['Uncovering the Methods of Proof'],
      'de': ['Enthüllung der Beweismethoden'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:parmenides/on-nature',
    authorId: 'author:parmenides',
    preferredTitle: 'On Nature (Peri Physeōs)',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Περὶ φύσεως', 'Peri physeos'],
      'la': ['De natura (Parmenides)'],
      'de': ['Über das Sein', 'Lehrgedicht des Parmenides'],
      'fr': ['Sur la nature (Parménide)'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:heraclitus/fragments',
    authorId: 'author:heraclitus',
    preferredTitle: 'Fragments (Heraclitus)',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Ἡρακλείτου ἀποσπάσματα'],
      'de': ['Fragmente (Heraklit)'],
      'fr': ['Fragments (Héraclite)'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:epicurus/letter-to-menoeceus',
    authorId: 'author:epicurus',
    preferredTitle: 'Letter to Menoeceus',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Ἐπιστολὴ πρὸς Μενοικέα'],
      'la': ['Epistula ad Menoeceum'],
      'de': ['Brief an Menoikeus'],
      'fr': ['Lettre à Ménécée'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:lucretius/de-rerum-natura',
    authorId: 'author:lucretius',
    preferredTitle: 'De rerum natura',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De rerum natura'],
      'en': ['On the Nature of Things'],
      'de': ['Über die Natur der Dinge'],
      'fr': ['De la nature des choses'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:john-scottus-eriugena/periphyseon',
    authorId: 'author:john-scottus-eriugena',
    preferredTitle: 'Periphyseon (De divisione naturae)',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Periphyseon', 'De divisione naturae'],
      'de': ['Über die Einteilung der Natur'],
      'fr': ['De la division de la nature'],
      'en': ['On the Division of Nature'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:bhartrhari/vakyapadiya',
    authorId: 'author:bhartrhari',
    preferredTitle: 'Vākyapadīya',
    originalLanguage: 'sa',
    titleVariants: {
      'sa': ['वाक्यपदीय', 'Vākyapadīya', 'Vakyapadiya', 'Trikāṇḍī'],
      'en': ['Treatise on Sentence and Word'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ramanuja/sribhashya',
    authorId: 'author:ramanuja',
    preferredTitle: 'Śrībhāṣya',
    originalLanguage: 'sa',
    titleVariants: {
      'sa': ['श्रीभाष्य', 'Śrībhāṣya', 'Sribhashya'],
      'en': ['Commentary on the Brahma Sutras (Ramanuja)'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:edmund-husserl/ideen',
    authorId: 'author:edmund-husserl',
    preferredTitle: 'Ideen zu einer reinen Phänomenologie',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Ideen zu einer reinen Phänomenologie und phänomenologischen Philosophie', 'Ideen I'],
      'en': ['Ideas Pertaining to a Pure Phenomenology', 'Ideas I'],
      'fr': ['Idées directrices pour une phénoménologie'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:al-ghazali/al-mustasfa',
    authorId: 'author:al-ghazali',
    preferredTitle: 'al-Mustaṣfā min ʿilm al-uṣūl',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['المستصفى من علم الأصول', 'المستصفى', 'al-Mustasfa'],
      'en': ['The Essential of Legal Theory'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:spinoza/tractatus-de-intellectus-emendatione',
    authorId: 'author:spinoza',
    preferredTitle: 'Tractatus de intellectus emendatione',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Tractatus de intellectus emendatione'],
      'en': ['Treatise on the Emendation of the Intellect'],
      'de': ['Abhandlung über die Verbesserung des Verstandes'],
      'fr': ['Traité de la réforme de l’entendement'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:seneca/epistulae-morales',
    authorId: 'author:seneca',
    preferredTitle: 'Epistulae morales ad Lucilium',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Epistulae morales ad Lucilium', 'Epistulae morales'],
      'en': ['Moral Letters to Lucilius', 'Letters from a Stoic'],
      'de': ['Briefe an Lucilius über Ethik'],
      'fr': ['Lettres à Lucilius'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:seneca/de-vita-beata',
    authorId: 'author:seneca',
    preferredTitle: 'De vita beata',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De vita beata'],
      'en': ['On the Happy Life'],
      'de': ['Vom glücklichen Leben'],
      'fr': ['De la vie heureuse'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:alcinous/didaskalikos',
    authorId: 'author:alcinous',
    preferredTitle: 'Didaskalikos',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Διδασκαλικὸς τῶν Πλάτωνος δογμάτων', 'Διδασκαλικός'],
      'la': ['Didaskalikos', 'Didascalicus'],
      'en': ['Handbook of Platonism', 'Didaskalikos'],
      'de': ['Lehrbuch der Grundsätze Platons'],
      'fr': ['Enseignement des doctrines de Platon'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:marsilio-ficino/theologia-platonica',
    authorId: 'author:marsilio-ficino',
    preferredTitle: 'Theologia Platonica',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Theologia Platonica de immortalitate animorum', 'Theologia Platonica'],
      'en': ['Platonic Theology'],
      'fr': ['Théologie platonicienne'],
      'de': ['Platonische Theologie'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:pico-della-mirandola/oratio-de-hominis-dignitate',
    authorId: 'author:pico-della-mirandola',
    preferredTitle: 'Oratio de hominis dignitate',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Oratio de hominis dignitate'],
      'en': ['Oration on the Dignity of Man'],
      'de': ['Über die Würde des Menschen'],
      'fr': ['Discours sur la dignité de l’homme'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:erasmus/de-libero-arbitrio',
    authorId: 'author:erasmus',
    preferredTitle: 'De libero arbitrio',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De libero arbitrio diatribe', 'De libero arbitrio'],
      'en': ['On the Freedom of the Will', 'Diatribe on Free Will'],
      'de': ['Vom freien Willen'],
      'fr': ['Essai sur le libre arbitre'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:cicero/de-re-publica',
    authorId: 'author:cicero',
    preferredTitle: 'De re publica',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De re publica', 'De republica'],
      'en': ['On the Republic', 'On the Commonwealth'],
      'de': ['Vom Gemeinwesen', 'Der Staat'],
      'fr': ['De la République'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:kant/religion-within-boundaries',
    authorId: 'author:kant',
    preferredTitle: 'Die Religion innerhalb der Grenzen der bloßen Vernunft',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Die Religion innerhalb der Grenzen der bloßen Vernunft', 'Religionsschrift'],
      'en': [
        'Religion within the Boundaries of Mere Reason',
        'Religion within the Limits of Reason Alone',
      ],
      'fr': ['La Religion dans les limites de la simple raison'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:hegel/philosophy-of-right',
    authorId: 'author:hegel',
    preferredTitle: 'Grundlinien der Philosophie des Rechts',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Grundlinien der Philosophie des Rechts', 'Rechtsphilosophie'],
      'en': ['Elements of the Philosophy of Right', 'Philosophy of Right'],
      'fr': ['Principes de la philosophie du droit'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:gottlob-frege/uber-sinn-und-bedeutung',
    authorId: 'author:gottlob-frege',
    preferredTitle: 'Über Sinn und Bedeutung',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Über Sinn und Bedeutung', 'Ueber Sinn und Bedeutung'],
      'en': ['On Sense and Reference', 'On Sense and Nominatum'],
      'fr': ['Sens et dénotation'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:robert-grosseteste/de-luce',
    authorId: 'author:robert-grosseteste',
    preferredTitle: 'De luce',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De luce', 'De luce seu de inchoatione formarum'],
      'en': ['On Light'],
      'de': ['Über das Licht'],
      'fr': ['La Lumière'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:peter-abelard/sic-et-non',
    authorId: 'author:peter-abelard',
    preferredTitle: 'Sic et Non',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Sic et Non'],
      'en': ['Yes and No'],
      'de': ['Ja und Nein'],
      'fr': ['Oui et Non'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:meister-eckhart/deutsche-predigten',
    authorId: 'author:meister-eckhart',
    preferredTitle: 'Deutsche Predigten und Traktate',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Deutsche Predigten und Traktate', 'Deutsche Predigten', 'Die deutschen Werke'],
      'en': ['German Sermons and Treatises', 'Sermons'],
      'fr': ['Sermons allemands'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ibn-bajja/tadbir-al-mutawahhid',
    authorId: 'author:ibn-bajja',
    preferredTitle: 'Tadbīr al-mutawaḥḥid',
    originalLanguage: 'ar',
    titleVariants: {
      'ar': ['تدبير المتوحد', 'Tadbir al-mutawahhid'],
      'he': ['הנהגת המתבודד'],
      'en': ['Regime of the Solitary', 'Governance of the Solitary'],
      'fr': ['Le Régime du solitaire'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:malebranche/de-la-recherche-de-la-verite',
    authorId: 'author:malebranche',
    preferredTitle: 'De la recherche de la vérité',
    originalLanguage: 'fr',
    titleVariants: {
      'fr': ['De la recherche de la vérité'],
      'en': ['The Search after Truth'],
      'de': ['Von der Erforschung der Wahrheit'],
      'la': ['De inquirenda veritate'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:ludwig-wittgenstein/philosophical-investigations',
    authorId: 'author:ludwig-wittgenstein',
    preferredTitle: 'Philosophische Untersuchungen',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Philosophische Untersuchungen'],
      'en': ['Philosophical Investigations'],
      'fr': ['Recherches philosophiques'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:martin-heidegger/sein-und-zeit',
    authorId: 'author:martin-heidegger',
    preferredTitle: 'Sein und Zeit',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Sein und Zeit'],
      'en': ['Being and Time'],
      'fr': ['Être et Temps'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:hans-georg-gadamer/wahrheit-und-methode',
    authorId: 'author:hans-georg-gadamer',
    preferredTitle: 'Wahrheit und Methode',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Wahrheit und Methode'],
      'en': ['Truth and Method'],
      'fr': ['Vérité et Méthode'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:karl-popper/logik-der-forschung',
    authorId: 'author:karl-popper',
    preferredTitle: 'Logik der Forschung',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Logik der Forschung'],
      'en': ['The Logic of Scientific Discovery'],
      'fr': ['La Logique de la découverte scientifique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:john-rawls/a-theory-of-justice',
    authorId: 'author:john-rawls',
    preferredTitle: 'A Theory of Justice',
    originalLanguage: 'en',
    titleVariants: {
      'en': ['A Theory of Justice'],
      'de': ['Eine Theorie der Gerechtigkeit'],
      'fr': ['Théorie de la justice'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:maximus-confessor/ambigua',
    authorId: 'author:maximus-confessor',
    preferredTitle: 'Ambigua ad Iohannem',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Ἀπορίαι', 'Περὶ διαφόρων ἀποριῶν'],
      'la': ['Ambigua ad Iohannem', 'Ambigua'],
      'en': ['On Difficulties in the Church Fathers', 'The Ambigua'],
      'fr': ['Ambigua à Jean'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:george-berkeley/principles-of-human-knowledge',
    authorId: 'author:george-berkeley',
    preferredTitle: 'A Treatise Concerning the Principles of Human Knowledge',
    originalLanguage: 'en',
    titleVariants: {
      'en': [
        'Principles of Human Knowledge',
        'Treatise Concerning the Principles of Human Knowledge',
      ],
      'de': ['Abhandlung über die Prinzipien der menschlichen Erkenntnis'],
      'fr': ['Traité sur les principes de la connaissance humaine'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:francis-bacon/novum-organum',
    authorId: 'author:francis-bacon',
    preferredTitle: 'Novum Organum',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Novum Organum', 'Novum Organum Scientiarum'],
      'en': ['The New Organon'],
      'de': ['Neues Organon'],
      'fr': ['Novum Organum'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:montesquieu/esprit-des-lois',
    authorId: 'author:montesquieu',
    preferredTitle: 'De l’esprit des lois',
    originalLanguage: 'fr',
    titleVariants: {
      'fr': ['De l’esprit des lois', 'Esprit des lois'],
      'en': ['The Spirit of the Laws'],
      'de': ['Vom Geist der Gesetze'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:martin-luther/de-servo-arbitrio',
    authorId: 'author:martin-luther',
    preferredTitle: 'De servo arbitrio',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De servo arbitrio'],
      'de': ['Vom unfreien Willen'],
      'en': ['On the Bondage of the Will'],
      'fr': ['Du serf arbitre'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nietzsche/zarathustra',
    authorId: 'author:nietzsche',
    preferredTitle: 'Also sprach Zarathustra',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Also sprach Zarathustra'],
      'en': ['Thus Spoke Zarathustra'],
      'fr': ['Ainsi parlait Zarathoustra'],
      'ar': ['هكذا تكلم زرادشت'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:sartre/etre-et-neant',
    authorId: 'author:sartre',
    preferredTitle: 'L’Être et le Néant',
    originalLanguage: 'fr',
    titleVariants: {
      'fr': ['L’Être et le Néant'],
      'en': ['Being and Nothingness'],
      'de': ['Das Sein und das Nichts'],
      'ar': ['الوجود والعدم'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:arendt/human-condition',
    authorId: 'author:arendt',
    preferredTitle: 'The Human Condition',
    originalLanguage: 'en',
    titleVariants: {
      'en': ['The Human Condition'],
      'de': ['Vita activa oder Vom tätigen Leben', 'Vita activa'],
      'fr': ['Condition de l’homme moderne'],
      'ar': ['الوضع البشري'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:habermas/theorie-des-kommunikativen-handelns',
    authorId: 'author:habermas',
    preferredTitle: 'Theorie des kommunikativen Handelns',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Theorie des kommunikativen Handelns'],
      'en': ['The Theory of Communicative Action'],
      'fr': ['Théorie de l’agir communicationnel'],
      'ar': ['نظرية الفعل التواصلي'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:derrida/de-la-grammatologie',
    authorId: 'author:derrida',
    preferredTitle: 'De la grammatologie',
    originalLanguage: 'fr',
    titleVariants: {
      'fr': ['De la grammatologie'],
      'en': ['Of Grammatology'],
      'de': ['Grammatologie'],
      'ar': ['في علم الكتابة'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:meister-eckhart/buch-der-goettlichen-troestung',
    authorId: 'author:meister-eckhart',
    preferredTitle: 'Buch der göttlichen Tröstung',
    originalLanguage: 'de',
    titleVariants: {
      'de': ['Buch der göttlichen Tröstung', 'Daz buoch der götlîchen trœstunge'],
      'la': ['Liber Benedictus'],
      'en': ['Book of Divine Consolation'],
      'fr': ['Le Livre de la consolation divine'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nicholas-of-cusa/de-coniecturis',
    authorId: 'author:nicholas-of-cusa',
    preferredTitle: 'De coniecturis',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De coniecturis'],
      'de': ['Über die Mutmaßungen'],
      'en': ['On Conjectures', 'On Surmises'],
      'fr': ['Des conjectures'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nicholas-of-cusa/de-visione-dei',
    authorId: 'author:nicholas-of-cusa',
    preferredTitle: 'De visione Dei',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De visione Dei', 'De icona'],
      'de': ['Über das Sehen Gottes', 'Vom Sehen Gottes'],
      'en': ['On the Vision of God'],
      'fr': ['Le Tableau ou la Vision de Dieu'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nicholas-of-cusa/idiota-de-mente',
    authorId: 'author:nicholas-of-cusa',
    preferredTitle: 'Idiota de mente',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Idiota de mente', 'De mente'],
      'de': ['Der Laie über den Geist'],
      'en': ['The Layman on Mind'],
      'fr': ['Le Profane sur l’esprit'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nicholas-of-cusa/trialogus-de-possest',
    authorId: 'author:nicholas-of-cusa',
    preferredTitle: 'Trialogus de possest',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Trialogus de possest', 'De possest'],
      'de': ['Dreiergespräch über das Können-Ist'],
      'en': ['On Actualized-Possibility'],
      'fr': ['Trialogue sur le possest'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nicholas-of-cusa/de-li-non-aliud',
    authorId: 'author:nicholas-of-cusa',
    preferredTitle: 'Directio speculantis seu de li non aliud',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De li non aliud', 'De non aliud', 'Directio speculantis seu de li non aliud'],
      'de': ['Vom Nichtanderen'],
      'en': ['On the Not-Other'],
      'fr': ['Du Non-Autre'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:nicholas-of-cusa/apologia-doctae-ignorantiae',
    authorId: 'author:nicholas-of-cusa',
    preferredTitle: 'Apologia doctae ignorantiae',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Apologia doctae ignorantiae'],
      'de': ['Verteidigung der belehrten Unwissenheit'],
      'en': ['Defense of Learned Ignorance'],
      'fr': ['Apologie de la docte ignorance'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:gregory-palamas/triads',
    authorId: 'author:gregory-palamas',
    preferredTitle: 'Triads in Defense of the Holy Hesychasts',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Ὑπὲρ τῶν ἱερῶς ἡσυχαζόντων', 'Τριάδες'],
      'en': ['The Triads', 'Triads in Defense of the Holy Hesychasts'],
      'fr': ['Défense des saints hésychastes', 'Triades'],
      'de': ['Triaden zur Verteidigung der heiligen Hesychasten'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:giordano-bruno/de-la-causa',
    authorId: 'author:giordano-bruno',
    preferredTitle: 'De la causa, principio et uno',
    originalLanguage: 'it',
    titleVariants: {
      'it': ['De la causa, principio et uno'],
      'de': ['Von der Ursache, dem Prinzip und dem Einen'],
      'en': ['Cause, Principle and Unity'],
      'fr': ['De la cause, du principe et de l’un'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:emmanuel-levinas/totalite-et-infini',
    authorId: 'author:emmanuel-levinas',
    preferredTitle: 'Totalité et Infini',
    originalLanguage: 'fr',
    titleVariants: {
      'fr': ['Totalité et Infini'],
      'en': ['Totality and Infinity'],
      'de': ['Totalität und Unendlichkeit'],
      'he': ['כוליות ואינסוף'],
      'ar': ['الكلية واللانهائي'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:aristotle/sophistici-elenchi',
    authorId: 'author:aristotle',
    preferredTitle: 'Sophistici Elenchi',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Περὶ σοφιστικῶν ἐλέγχων'],
      'la': ['Sophistici Elenchi', 'De sophisticis elenchis'],
      'ar': ['السفسطة', 'الأغاليط السفسطائية'],
      'he': ['ההטעיות הסופיסטיות'],
      'en': ['Sophistical Refutations', 'On Sophistical Refutations'],
      'de': ['Sophistische Widerlegungen'],
      'fr': ['Réfutations sophistiques'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:plato/euthyphro',
    authorId: 'author:plato',
    preferredTitle: 'Euthyphro',
    originalLanguage: 'grc',
    titleVariants: {
      'grc': ['Εὐθύφρων'],
      'la': ['Euthyphro'],
      'en': ['Euthyphro'],
      'de': ['Euthyphron'],
      'fr': ['Euthyphron'],
      'ar': ['أوطيفرون'],
      'he': ['אותיפרון'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:cicero/topica',
    authorId: 'author:cicero',
    preferredTitle: 'Topica',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Topica'],
      'en': ['Topics'],
      'de': ['Topik'],
      'fr': ['Topiques'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:jean-buridan/quaestiones-in-physicam',
    authorId: 'author:jean-buridan',
    preferredTitle: 'Quaestiones super octo libros Physicorum',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['Quaestiones super octo libros Physicorum', 'Quaestiones in Physicam'],
      'en': ['Questions on Aristotle’s Physics'],
      'de': ['Quaestionen zur Physik'],
      'fr': ['Questions sur la Physique'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:hugo-grotius/de-iure-belli-ac-pacis',
    authorId: 'author:hugo-grotius',
    preferredTitle: 'De iure belli ac pacis',
    originalLanguage: 'la',
    titleVariants: {
      'la': ['De iure belli ac pacis', 'De jure belli ac pacis'],
      'en': ['On the Law of War and Peace'],
      'de': ['Vom Recht des Krieges und des Friedens'],
      'fr': ['Le Droit de la guerre et de la paix'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:descartes/discours-de-la-methode',
    authorId: 'author:descartes',
    preferredTitle: 'Discours de la méthode',
    originalLanguage: 'fr',
    titleVariants: {
      'fr': ['Discours de la méthode'],
      'la': ['Dissertatio de methodo'],
      'en': ['Discourse on the Method'],
      'de': ['Abhandlung über die Methode'],
      'ar': ['مقال في المنهج'],
      'he': ['מאמר על המתודה'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:john-locke/two-treatises-of-government',
    authorId: 'author:john-locke',
    preferredTitle: 'Two Treatises of Government',
    originalLanguage: 'en',
    titleVariants: {
      'en': ['Two Treatises of Government', 'Second Treatise of Government'],
      'de': ['Zwei Abhandlungen über die Regierung'],
      'fr': ['Traité du gouvernement civil'],
      'ar': ['رسالتان في الحكم المدني'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:john-stuart-mill/on-liberty',
    authorId: 'author:john-stuart-mill',
    preferredTitle: 'On Liberty',
    originalLanguage: 'en',
    titleVariants: {
      'en': ['On Liberty'],
      'de': ['Über die Freiheit'],
      'fr': ['De la liberté'],
      'ar': ['في الحرية'],
      'he': ['על החירות'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:charles-sanders-peirce/collected-papers',
    authorId: 'author:charles-sanders-peirce',
    preferredTitle: 'Collected Papers',
    originalLanguage: 'en',
    titleVariants: {
      'en': ['Collected Papers', 'Collected Papers of Charles Sanders Peirce'],
      'de': ['Gesammelte Schriften'],
    },
  ),
  ScholarlyWorkRecord(
    id: 'work:saul-kripke/naming-and-necessity',
    authorId: 'author:saul-kripke',
    preferredTitle: 'Naming and Necessity',
    originalLanguage: 'en',
    titleVariants: {
      'en': ['Naming and Necessity'],
      'de': ['Name und Notwendigkeit'],
      'fr': ['La Logique des noms propres'],
      'he': ['שמות והכרחיות'],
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

String _idTsvCell(String raw) =>
    raw.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

/// Serializes canonical [authors] (`SCH-04`) to UTF-8 TSV with aliases,
/// multilingual script variants, floruit dates, and external authority IDs.
String exportScholarlyAuthorsTsv(List<ScholarlyAuthorRecord> authors) {
  final out = StringBuffer(
    'author_id\tpreferred_name\tfloruit\taliases\tscript_variants\texternal_ids\n',
  );
  for (final a in authors) {
    final variants = [
      for (final e in a.scriptVariants.entries) '${e.key}:${e.value.join(",")}',
    ].join('; ');
    final extIds = [for (final e in a.externalIds.entries) '${e.key.name}:${e.value}'].join('; ');
    out.writeln(
      [
        _idTsvCell(a.id),
        _idTsvCell(a.preferredName),
        _idTsvCell(a.floruit),
        _idTsvCell(a.aliases.join('; ')),
        _idTsvCell(variants),
        _idTsvCell(extIds),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Serializes canonical [works] (`SCH-04`) to UTF-8 TSV with author ID,
/// original language, and multilingual title variants.
String exportScholarlyWorksTsv(List<ScholarlyWorkRecord> works) {
  final out = StringBuffer(
    'work_id\tauthor_id\tpreferred_title\toriginal_language\ttitle_variants\n',
  );
  for (final w in works) {
    final variants = [
      for (final e in w.titleVariants.entries) '${e.key}:${e.value.join(",")}',
    ].join('; ');
    out.writeln(
      [
        _idTsvCell(w.id),
        _idTsvCell(w.authorId),
        _idTsvCell(w.preferredTitle),
        _idTsvCell(w.originalLanguage),
        _idTsvCell(variants),
      ].join('\t'),
    );
  }
  return out.toString();
}

String _idMdCell(String raw) =>
    raw.replaceAll('|', r'\|').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

/// Formats canonical [authors] (`SCH-04`) as a publication-ready Markdown table.
String exportScholarlyAuthorsMarkdown(List<ScholarlyAuthorRecord> authors) {
  final out = StringBuffer()
    ..writeln('# Canonical Scholarly Authors (${authors.length})')
    ..writeln()
    ..writeln('| Author | ID | Floruit | Script Variants | External IDs |')
    ..writeln('|---|---|---|---|---|');
  for (final a in authors) {
    final variants = [
      for (final e in a.scriptVariants.entries) '${e.key}: ${e.value.join(", ")}',
    ].join('; ');
    final extIds = [for (final e in a.externalIds.entries) '${e.key.name}:${e.value}'].join(', ');
    out.writeln(
      '| ${_idMdCell(a.preferredName)} | `${_idMdCell(a.id)}` | '
      '${_idMdCell(a.floruit)} | ${_idMdCell(variants)} | ${_idMdCell(extIds)} |',
    );
  }
  return out.toString();
}

/// Formats canonical [works] (`SCH-04`) as a publication-ready Markdown table.
String exportScholarlyWorksMarkdown(List<ScholarlyWorkRecord> works) {
  final out = StringBuffer()
    ..writeln('# Canonical Scholarly Works (${works.length})')
    ..writeln()
    ..writeln('| Work | ID | Author ID | Language | Title Variants |')
    ..writeln('|---|---|---|---|---|');
  for (final w in works) {
    final variants = [
      for (final e in w.titleVariants.entries) '${e.key}: ${e.value.join(", ")}',
    ].join('; ');
    out.writeln(
      '| ${_idMdCell(w.preferredTitle)} | `${_idMdCell(w.id)}` | '
      '`${_idMdCell(w.authorId)}` | ${_idMdCell(w.originalLanguage)} | ${_idMdCell(variants)} |',
    );
  }
  return out.toString();
}
