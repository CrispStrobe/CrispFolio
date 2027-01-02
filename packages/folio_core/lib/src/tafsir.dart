part of 'quran.dart';

/// Both local verse notes and the verse-indexed collection are commentaries.
bool isTafsirInfo(PackInfo info) => info.references == 'tafsir' || info.id.startsWith('tafsir.');

bool isTafsir(Pack pack) => isTafsirInfo(pack.info);

final _verseKey = RegExp(r'^(\d+)[.:,](\d+)(?:[-–](\d+))?$');

/// Expand only the range explicitly printed in a witness. Missing verses stay missing.
List<String> verseKeys(String ref) {
  final m = _verseKey.firstMatch(quranDigits(ref).trim());
  if (m == null) return const [];
  final s = int.tryParse(m[1]!) ?? 0;
  final a = int.tryParse(m[2]!) ?? 0;
  final b = int.tryParse(m[3] ?? m[2]!) ?? 0;
  if (s < 1 || s > suras.length || a < 1 || b < a || b > suras[s - 1].verses) return const [];
  return [for (var n = a; n <= b; n++) '$s.$n'];
}

final _verseIndex = Expando<Map<String, List<int>>>();

Map<String, List<int>> _indexTafsir(Pack pack) {
  final result = <String, List<int>>{};
  for (var i = 0; i < pack.passageCount; i++) {
    for (final key in verseKeys(pack.refs[i])) {
      (result[key] ??= []).add(i);
    }
  }
  return result;
}

/// Preserve overlapping source groups, showing each matching passage once.
List<int>? resolveTafsir(Pack pack, String ref) {
  ref = quranDigits(ref);
  final named = _named.firstMatch(ref.trim());
  if (named != null) {
    final name = named[1]!.trim(), numbers = named[2];
    final sura = suraNamed(name);
    if (sura != null) {
      if (numbers == null) return pack.find('${sura.number}');
      ref = '${sura.number}.$numbers';
    } else if (_sura.hasMatch(name) && numbers != null) {
      ref = numbers;
    }
  }
  if (!_verseKey.hasMatch(ref.trim())) return null;
  final index = _verseIndex[pack] ??= _indexTafsir(pack);
  return {for (final key in verseKeys(ref)) ...?index[key]}.toList()..sort();
}

/// A curated, non-prescriptive comparative reference linking a Quranic passage
/// to a thematic/narrative locus in biblical, rabbinic, or late-antique literature.
///
/// Thematic pointers do not imply direct textual dependence.
class ComparativeLocus {
  const ComparativeLocus({
    required this.quranSpan,
    required this.targetRef,
    required this.tradition,
    required this.theme,
    this.bibleRef,
  });

  /// Quranic verse span (e.g. `19.16-21`).
  final String quranSpan;

  /// Human-readable canonical reference in the target tradition.
  final String targetRef;

  /// `hebrew-bible`, `new-testament`, `rabbinic`, or `syriac-late-antique`.
  final String tradition;

  /// Concise scholarly motif label.
  final String theme;

  /// Optional CrispFolio Bible code (e.g. `LUK.1.26-38`) when directly openable.
  final String? bibleRef;

  Map<String, Object?> toJson() => {
    'quranSpan': quranSpan,
    'targetRef': targetRef,
    'tradition': tradition,
    'theme': theme,
    if (bibleRef != null) 'bibleRef': bibleRef,
    'disclaimer': 'Comparative scholarly locus only; implies no historical or textual dependence.',
  };
}

/// Curated Comparative Loci Registry covering major narrative, legal, and
/// liturgical intersections across Hebrew Bible, New Testament, Rabbinic, and
/// Syriac/Late-Antique traditions.
const List<ComparativeLocus> comparativeLoci = [
  ComparativeLocus(
    quranSpan: '2.30-39',
    targetRef: 'Gen 1:26–3:24',
    tradition: 'hebrew-bible',
    theme: 'Creation of Adam, naming, and expulsion from the garden',
    bibleRef: 'GEN.1.26-31',
  ),
  ComparativeLocus(
    quranSpan: '2.63',
    targetRef: 'b. Shabbat 88a',
    tradition: 'rabbinic',
    theme: 'Mount Sinai raised over Israel at the covenant',
  ),
  ComparativeLocus(
    quranSpan: '2.246-251',
    targetRef: '1 Sam 17:1–51',
    tradition: 'hebrew-bible',
    theme: 'Saul (Ṭālūt), David, and Goliath (Ǧālūt)',
    bibleRef: '1SA.17.1-51',
  ),
  ComparativeLocus(
    quranSpan: '3.38-41',
    targetRef: 'Luke 1:5–25',
    tradition: 'new-testament',
    theme: 'Zechariah and the annunciation of John',
    bibleRef: 'LUK.1.5-25',
  ),
  ComparativeLocus(
    quranSpan: '3.45-47',
    targetRef: 'Luke 1:26–38',
    tradition: 'new-testament',
    theme: 'Annunciation to Mary',
    bibleRef: 'LUK.1.26-38',
  ),
  ComparativeLocus(
    quranSpan: '5.27-31',
    targetRef: 'Gen 4:1–16',
    tradition: 'hebrew-bible',
    theme: 'Two sons of Adam (Cain and Abel)',
    bibleRef: 'GEN.4.1-16',
  ),
  ComparativeLocus(
    quranSpan: '5.32',
    targetRef: 'm. Sanhedrin 4:5 / b. Sanhedrin 37a',
    tradition: 'rabbinic',
    theme: 'Saving a single life as saving all humankind',
  ),
  ComparativeLocus(
    quranSpan: '5.45',
    targetRef: 'Exod 21:23–25',
    tradition: 'hebrew-bible',
    theme: 'Lex talionis (life for life, eye for eye)',
    bibleRef: 'EXO.21.23-25',
  ),
  ComparativeLocus(
    quranSpan: '7.40',
    targetRef: 'Matt 19:24',
    tradition: 'new-testament',
    theme: 'Camel passing through the eye of a needle',
    bibleRef: 'MAT.19.24',
  ),
  ComparativeLocus(
    quranSpan: '7.171',
    targetRef: 'b. Shabbat 88a',
    tradition: 'rabbinic',
    theme: 'Mountain lifted like a canopy over Israel',
  ),
  ComparativeLocus(
    quranSpan: '11.36-44',
    targetRef: 'Gen 7:1–24',
    tradition: 'hebrew-bible',
    theme: 'Noah, the ark, and the flood',
    bibleRef: 'GEN.7.1-24',
  ),
  ComparativeLocus(
    quranSpan: '11.69-73',
    targetRef: 'Gen 18:1–15',
    tradition: 'hebrew-bible',
    theme: 'Abraham and the angelic guests',
    bibleRef: 'GEN.18.1-15',
  ),
  ComparativeLocus(
    quranSpan: '12.4-6',
    targetRef: 'Gen 37:5–11',
    tradition: 'hebrew-bible',
    theme: 'Joseph’s dream of sun, moon, and stars',
    bibleRef: 'GEN.37.5-11',
  ),
  ComparativeLocus(
    quranSpan: '12.19-20',
    targetRef: 'Gen 37:25–28',
    tradition: 'hebrew-bible',
    theme: 'Joseph drawn from the well and sold to travelers',
    bibleRef: 'GEN.37.25-28',
  ),
  ComparativeLocus(
    quranSpan: '12.23-35',
    targetRef: 'Gen 39:7–20',
    tradition: 'hebrew-bible',
    theme: 'Joseph in the Egyptian household and imprisonment',
    bibleRef: 'GEN.39.7-20',
  ),
  ComparativeLocus(
    quranSpan: '18.9-26',
    targetRef: 'Jacob of Serugh, Homily on the Youths of Ephesus',
    tradition: 'syriac-late-antique',
    theme: 'Companions of the Cave (Seven Sleepers of Ephesus)',
  ),
  ComparativeLocus(
    quranSpan: '18.83-98',
    targetRef: 'Syriac Alexander Legend (Neṣḥānā d-Aleksandros)',
    tradition: 'syriac-late-antique',
    theme: 'Ḏū l-Qarnayn and the barrier against Gog and Magog',
  ),
  ComparativeLocus(
    quranSpan: '19.2-15',
    targetRef: 'Luke 1:5–25',
    tradition: 'new-testament',
    theme: 'Zechariah’s prayer and birth of John (Yaḥyā)',
    bibleRef: 'LUK.1.5-25',
  ),
  ComparativeLocus(
    quranSpan: '19.16-21',
    targetRef: 'Luke 1:26–38',
    tradition: 'new-testament',
    theme: 'Annunciation to Mary (Maryam)',
    bibleRef: 'LUK.1.26-38',
  ),
  ComparativeLocus(
    quranSpan: '20.9-14',
    targetRef: 'Exod 3:1–6',
    tradition: 'hebrew-bible',
    theme: 'Moses at the burning bush / sacred valley of Ṭuwā',
    bibleRef: 'EXO.3.1-6',
  ),
  ComparativeLocus(
    quranSpan: '20.85-97',
    targetRef: 'Exod 32:1–20',
    tradition: 'hebrew-bible',
    theme: 'Aaron and the golden calf',
    bibleRef: 'EXO.32.1-20',
  ),
  ComparativeLocus(
    quranSpan: '21.51-70',
    targetRef: 'Genesis Rabbah 38:13',
    tradition: 'rabbinic',
    theme: 'Abraham smashing the idols and deliverance from the fire',
  ),
  ComparativeLocus(
    quranSpan: '21.83-84',
    targetRef: 'Job 1–42',
    tradition: 'hebrew-bible',
    theme: 'Patience and restoration of Job (Ayyūb)',
    bibleRef: 'JOB.42.10-17',
  ),
  ComparativeLocus(
    quranSpan: '21.105',
    targetRef: 'Ps 37:29',
    tradition: 'hebrew-bible',
    theme: 'The righteous shall inherit the earth (explicit Zabūr citation)',
    bibleRef: 'PSA.37.29',
  ),
  ComparativeLocus(
    quranSpan: '27.20-44',
    targetRef: '1 Kgs 10:1–13 / Targum Sheni to Esther',
    tradition: 'hebrew-bible',
    theme: 'Solomon and the Queen of Sheba (Sabaʾ)',
    bibleRef: '1KI.10.1-13',
  ),
  ComparativeLocus(
    quranSpan: '28.7-13',
    targetRef: 'Exod 2:1–10',
    tradition: 'hebrew-bible',
    theme: 'Infancy of Moses in the basket on the river',
    bibleRef: 'EXO.2.1-10',
  ),
  ComparativeLocus(
    quranSpan: '28.76-82',
    targetRef: 'Num 16:1–35',
    tradition: 'hebrew-bible',
    theme: 'Korah (Qārūn) swallowed by the earth',
    bibleRef: 'NUM.16.1-35',
  ),
  ComparativeLocus(
    quranSpan: '37.100-111',
    targetRef: 'Gen 22:1–19',
    tradition: 'hebrew-bible',
    theme: 'Abraham’s trial and redemption of the son',
    bibleRef: 'GEN.22.1-19',
  ),
  ComparativeLocus(
    quranSpan: '37.139-148',
    targetRef: 'Jonah 1–4',
    tradition: 'hebrew-bible',
    theme: 'Jonah (Yūnus), the great fish, and the gourd plant',
    bibleRef: 'JON.1.1-17',
  ),
  ComparativeLocus(
    quranSpan: '38.21-25',
    targetRef: '2 Sam 12:1–13',
    tradition: 'hebrew-bible',
    theme: 'David and the parable of the ewes',
    bibleRef: '2SA.12.1-13',
  ),
];

/// Returns all comparative loci covering [key] (e.g. `19.18` or `5:32`).
List<ComparativeLocus> comparativeLociFor(String key, {String? tradition}) {
  final norm = key.trim().replaceAll(':', '.');
  return [
    for (final locus in comparativeLoci)
      if ((tradition == null || tradition.isEmpty || locus.tradition == tradition) &&
          verseKeys(locus.quranSpan).contains(norm))
        locus,
  ];
}

/// Thematic pointers only. These do not imply dependence on a particular text.
String? bibleParallels(String key) {
  for (final locus in comparativeLociFor(key)) {
    if (locus.bibleRef != null) return locus.bibleRef;
  }
  return null;
}

/// Parsed scholarly facets of a tafsīr edition (century, school/tradition,
/// source corpus, and tier).
class TafsirFacet {
  const TafsirFacet({
    required this.id,
    required this.title,
    required this.author,
    required this.century,
    required this.tradition,
    required this.sourceCorpus,
    required this.tier,
  });

  final String id;
  final String title;
  final String author;
  final int? century;
  final String tradition;
  final String sourceCorpus;
  final CorpusTier tier;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'author': author,
    if (century != null) 'century': century,
    'tradition': tradition,
    'sourceCorpus': sourceCorpus,
    'tier': tier.name,
  };
}

/// Extracts scholarly facets (century, exegetical tradition, source family,
/// and licence tier) from a tafsīr [PackInfo].
TafsirFacet parseTafsirFacet(PackInfo info) {
  final edition = info.edition ?? '';
  final parts = edition.split('·').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
  int? century;
  var tradition = 'General';
  var sourceCorpus = info.id.contains('tafsir-center')
      ? 'tafsir-center'
      : info.id.contains('openiti')
      ? 'openiti'
      : 'local';

  for (final p in parts) {
    final cm = RegExp(r'^(\d{1,2})(?:st|nd|rd|th)\s+c\.$').firstMatch(p);
    if (cm != null) {
      century = int.tryParse(cm[1]!);
    } else if (p == 'Tafsir Center') {
      sourceCorpus = 'tafsir-center';
    } else if (p == 'OpenITI') {
      sourceCorpus = 'openiti';
    } else if (!p.startsWith('Tier ')) {
      tradition = p;
    }
  }
  return TafsirFacet(
    id: info.id,
    title: info.title,
    author: info.author ?? '',
    century: century,
    tradition: tradition,
    sourceCorpus: sourceCorpus,
    tier: info.licence.corpusTier,
  );
}

/// Structured analysis of a tafsīr passage: quoted Quranic lemmata, *isnād*
/// report markers, cited classical authorities, poetic *šawāhid* cues, and notes.
class TafsirPassageAnalysis {
  const TafsirPassageAnalysis({
    required this.quranQuotes,
    required this.authorities,
    required this.reportVerbs,
    required this.hasPoetryWitness,
    required this.editorialNotes,
  });

  final List<String> quranQuotes;
  final List<String> authorities;
  final List<String> reportVerbs;
  final bool hasPoetryWitness;
  final List<String> editorialNotes;

  Map<String, Object?> toJson() => {
    'quranQuotes': quranQuotes,
    'authorities': authorities,
    'reportVerbs': reportVerbs,
    'hasPoetryWitness': hasPoetryWitness,
    'editorialNotes': editorialNotes,
  };
}

const _classicalAuthorities = <String, String>{
  'ابن عباس': 'Ibn ʿAbbās',
  'مجاهد': 'Muǧāhid b. Ǧabr',
  'قتادة': 'Qatāda b. Diʿāma',
  'الحسن البصري': 'al-Ḥasan al-Baṣrī',
  'الضحاك': 'al-Ḍaḥḥāk',
  'السدي': 'al-Suddī',
  'عكرمة': 'ʿIkrima',
  'سعيد بن جبير': 'Saʿīd b. Ǧubayr',
  'ابن مسعود': 'Ibn Masʿūd',
  'أبي بن كعب': 'Ubayy b. Kaʿb',
  'أبو هريرة': 'Abū Hurayra',
  'عائشة': 'ʿĀʾiša',
  'الطبري': 'al-Ṭabarī',
  'الفراء': 'al-Farrāʾ',
  'الزجاج': 'al-Zaǧǧāǧ',
  'سيبويه': 'Sībawayh',
  'الأخفش': 'al-Aḫfaš',
  'الزمخشري': 'al-Zamaḫšarī',
  'الرازي': 'Faḫr al-Dīn al-Rāzī',
  'القرطبي': 'al-Qurṭubī',
  'ابن كثير': 'Ibn Kaṯīr',
};

/// Extracts Qurʾānic lemmata, transmission report verbs, cited classical
/// authorities, poetic *šawāhid* cues, and delimited notes from a tafsīr passage.
TafsirPassageAnalysis analyzeTafsirPassage(String text) {
  final quotes = <String>[];
  final notes = <String>[];
  final verbs = <String>[];
  for (final (kind, span) in tafsirSegments(text)) {
    if (kind == 'quote') {
      final inner = span.substring(1, span.length - 1).trim();
      if (inner.isNotEmpty) quotes.add(inner);
    } else if (kind == 'note') {
      final inner = span.substring(1, span.length - 1).trim();
      if (inner.isNotEmpty) notes.add(inner);
    } else if (kind == 'report') {
      verbs.add(span);
    }
  }
  final clean = stripQuranicMarks(text);
  final authorities = <String>[
    for (final e in _classicalAuthorities.entries)
      if (clean.contains(e.key)) e.value,
  ];
  final hasPoetry = RegExp(r'قال الشاعر|أنشد|قول الشاعر|الشاعر|%~%').hasMatch(clean);
  return TafsirPassageAnalysis(
    quranQuotes: List.unmodifiable(quotes),
    authorities: List.unmodifiable(authorities),
    reportVerbs: List.unmodifiable(verbs),
    hasPoetryWitness: hasPoetry,
    editorialNotes: List.unmodifiable(notes),
  );
}

/// Keep every character. Report verbs are cues, never inferred chain boundaries.
Iterable<(String, String)> tafsirSegments(String text) sync* {
  final marks = RegExp(
    r'¬[^¥]*¥|﴿[^﴾]*﴾|\{[^{}]*\}|(?:حدثنا|أخبرنا|حدثني|أخبرني|روي عن|وروي عن)(?=\s)',
  );
  var start = 0;
  for (final m in marks.allMatches(text)) {
    if (start < m.start) yield ('text', text.substring(start, m.start));
    final value = m[0]!;
    yield (
      switch (value[0]) {
        '¬' => 'note',
        '﴿' || '{' => 'quote',
        _ => 'report',
      },
      value,
    );
    start = m.end;
  }
  if (start < text.length) yield ('text', text.substring(start));
}
