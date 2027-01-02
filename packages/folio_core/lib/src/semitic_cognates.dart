/// Layer 2: Comparative Semitic root & cognate alignment across Arabic (`ar`),
/// Hebrew (`hbo`/`he`), Aramaic (`arc`), Syriac (`syr`/`syc`), and Geʿez
/// (`gez`).
///
/// Maps regular Semitic phonological correspondences (e.g., Hebrew `ש` ↔ Arabic
/// `س`/`ش`, Aramaic `ת`/`ܬ` ↔ Arabic `ث`, Hebrew/Syriac merged `ע`/`ܥ` ↔
/// Arabic `ع`/`غ`, merged `ח`/`ܚ` ↔ Arabic `ح`/`خ`) and scores lexical echoes
/// with rarity weighting so ubiquitous monotheistic tropes (*God*, *Lord*,
/// *day*, *heaven*) are transparently flagged for parallelomania risk.
///
/// Pure Dart, no `dart:io`.
library;

/// Supported Semitic script/language codes for comparative cognate alignment.
enum SemiticLanguage {
  arabic('ar', 'Arabic'),
  hebrew('hbo', 'Hebrew'),
  aramaic('arc', 'Aramaic'),
  syriac('syr', 'Syriac'),
  geez('gez', 'Geʿez');

  const SemiticLanguage(this.code, this.label);

  final String code;
  final String label;

  static SemiticLanguage? parse(String raw) {
    final s = raw.trim().toLowerCase();
    return switch (s) {
      'ar' || 'ara' || 'arabic' => arabic,
      'he' || 'heb' || 'hbo' || 'hebrew' => hebrew,
      'arc' || 'aramaic' || 'tmr' || 'jpa' => aramaic,
      'syr' || 'syc' || 'syriac' => syriac,
      'gez' || 'eth' || 'ethiopic' || 'geez' => geez,
      _ => null,
    };
  }
}

/// Curated scholarly entry in the comparative Semitic theological, liturgical,
/// and legal cognate / loanword lexicon.
class SemiticCognateEntry {
  const SemiticCognateEntry({
    required this.id,
    required this.protoRoot,
    required this.gloss,
    required this.domain,
    required this.rarityWeight,
    this.isCommonTrope = false,
    this.arabic = const [],
    this.hebrew = const [],
    this.syriac = const [],
    this.aramaic = const [],
    this.geez = const [],
    this.phonologicalNote = '',
  });

  final String id;
  final String protoRoot;
  final String gloss;

  /// Domain such as `liturgy`, `scripture`, `law`, `eschatology`, `theology`,
  /// `cosmology`, or `common-trope`.
  final String domain;

  /// Distinctiveness weight in `[0.0, 1.0]`. Low values (`< 0.45`) mark
  /// ubiquitous monotheistic vocabulary that should NOT be cited alone as
  /// reception evidence (anti-parallelomania guardrail).
  final double rarityWeight;

  /// True for pan-monotheistic baseline terms (*God*, *Lord*, *day*, *earth*).
  final bool isCommonTrope;

  /// Attested surface or root forms per language (unvocalized or vocalized).
  final List<String> arabic;
  final List<String> hebrew;
  final List<String> syriac;
  final List<String> aramaic;
  final List<String> geez;

  /// Concise historical-phonological or loanword-pathway explanation.
  final String phonologicalNote;

  List<String> formsFor(SemiticLanguage lang) => switch (lang) {
    SemiticLanguage.arabic => arabic,
    SemiticLanguage.hebrew => hebrew,
    SemiticLanguage.aramaic => aramaic.isNotEmpty ? aramaic : hebrew,
    SemiticLanguage.syriac => syriac,
    SemiticLanguage.geez => geez,
  };

  Map<String, Object?> toJson() => {
    'id': id,
    'protoRoot': protoRoot,
    'gloss': gloss,
    'domain': domain,
    'rarityWeight': rarityWeight,
    'isCommonTrope': isCommonTrope,
    if (arabic.isNotEmpty) 'arabic': arabic,
    if (hebrew.isNotEmpty) 'hebrew': hebrew,
    if (syriac.isNotEmpty) 'syriac': syriac,
    if (aramaic.isNotEmpty) 'aramaic': aramaic,
    if (geez.isNotEmpty) 'geez': geez,
    if (phonologicalNote.isNotEmpty) 'phonologicalNote': phonologicalNote,
  };
}

/// Curated Semitic cognate and late-antique loanword lexicon (36 entries),
/// distinguishing distinctive liturgical/theological vocabulary from ubiquitous
/// monotheistic tropes.
const List<SemiticCognateEntry> semiticCognateLexicon = [
  // --- High-distinctiveness liturgical, scriptural & theological cognates ---
  SemiticCognateEntry(
    id: 'qra-lectionary',
    protoRoot: 'q-r-ʾ',
    gloss: 'recitation, scripture reading, lectionary',
    domain: 'liturgy',
    rarityWeight: 0.94,
    arabic: ['قرآن', 'قران', 'قرأ', 'اقرأ', 'يقرأ', 'قرآنا'],
    hebrew: ['מקרא', 'קרא', 'קריאה'],
    syriac: ['ܩܪܝܢܐ', 'ܩܪܐ', 'ܩܪܝܬܐ'],
    aramaic: ['קרינא', 'קרא'],
    geez: ['ቀርአ'],
    phonologicalNote: 'Syriac qeryānā (lectionary reading) ↔ Arabic qurʾān; Hebrew miqrāʾ.',
  ),
  SemiticCognateEntry(
    id: 'mlk-kingdom',
    protoRoot: 'm-l-k',
    gloss: 'sovereignty, heavenly dominion, kingdom',
    domain: 'theology',
    rarityWeight: 0.84,
    arabic: ['ملكوت', 'ملك', 'ملاك', 'ملائكة'],
    hebrew: ['מלכות', 'מלך', 'מלאך'],
    syriac: ['ܡܠܟܘܬܐ', 'ܡܠܟܐ', 'ܡܠܐܟܐ'],
    aramaic: ['מלכותא', 'מלכא'],
    geez: ['መንግሥት', 'መልአክ', 'መላእክት'],
    phonologicalNote: 'Aramaic/Syriac abstract -ūtā suffix (malkūtā) → Arabic malakūt.',
  ),
  SemiticCognateEntry(
    id: 'slw-prayer',
    protoRoot: 'ṣ-l-w',
    gloss: 'ritual prayer, liturgical supplication',
    domain: 'liturgy',
    rarityWeight: 0.92,
    arabic: ['صلاة', 'صلوة', 'صلى', 'يصلي', 'صلوات'],
    hebrew: ['צלותא'],
    syriac: ['ܨܠܘܬܐ', 'ܨܠܝ'],
    aramaic: ['צלותא', 'צלי'],
    geez: ['ጸሎት', 'ጸለየ'],
    phonologicalNote: 'Aramaic/Syriac ṣlōtā (prayer) → Quranic rasm ṣlwẗ (صلوة / صلاة).',
  ),
  SemiticCognateEntry(
    id: 'frq-salvation',
    protoRoot: 'p-r-q',
    gloss: 'deliverance, redemption, criterion/revelation',
    domain: 'scripture',
    rarityWeight: 0.95,
    arabic: ['فرقان', 'الفرقان', 'فرق'],
    hebrew: ['פרק', 'פורקן'],
    syriac: ['ܦܘܪܩܢܐ', 'ܦܪܩ'],
    aramaic: ['פורקנא', 'פרק'],
    phonologicalNote:
        'Syriac purqānā / Jewish Aramaic purqānā (redemption/deliverance) ↔ Arabic furqān (*p → f).',
  ),
  SemiticCognateEntry(
    id: 'skn-presence',
    protoRoot: 'š-k-n',
    gloss: 'divine indwelling presence, tranquility',
    domain: 'theology',
    rarityWeight: 0.96,
    arabic: ['سكينة', 'السكينة', 'سكن'],
    hebrew: ['שכינה', 'שכן', 'משכן'],
    syriac: ['ܫܟܝܢܬܐ', 'ܫܟܢ'],
    aramaic: ['שכינתא', 'שכן'],
    phonologicalNote: 'Regular Hebrew/Aramaic š ↔ Arabic s shift: šəḵīnā / škīntā ↔ sakīna.',
  ),
  SemiticCognateEntry(
    id: 'zkw-alms',
    protoRoot: 'z-k-y',
    gloss: 'purity, almsgiving, charitable righteousness',
    domain: 'law',
    rarityWeight: 0.92,
    arabic: ['زكاة', 'زكوة', 'زكى', 'تزكى', 'أزكى'],
    hebrew: ['זכות', 'זכה'],
    syriac: ['ܙܟܘܬܐ', 'ܙܟܐ'],
    aramaic: ['זכותא', 'זכי'],
    phonologicalNote: 'Aramaic/Syriac zākūtā (purity/merit) → Quranic rasm zkwẗ (زكوة / زكاة).',
  ),
  SemiticCognateEntry(
    id: 'sdq-charity',
    protoRoot: 'ṣ-d-q',
    gloss: 'righteousness, alms, truthful confirmation',
    domain: 'law',
    rarityWeight: 0.80,
    arabic: ['صدقة', 'صدق', 'صديق', 'مصدق', 'صادق'],
    hebrew: ['צדקה', 'צדק', 'צדיק'],
    syriac: ['ܙܕܩܬܐ', 'ܙܕܝܩܐ'],
    aramaic: ['צדקתא', 'צדיקא'],
    geez: ['ጽድቅ', 'ጻድቅ'],
    phonologicalNote:
        'Hebrew ṣəḏāqā / Aramaic ṣidqtā ↔ Arabic ṣadaqa; Syriac voices *ṣ → z before d (zadīqā).',
  ),
  SemiticCognateEntry(
    id: 'hwr-apostle',
    protoRoot: 'ḥ-w-r',
    gloss: 'apostle, white-robed disciple',
    domain: 'scripture',
    rarityWeight: 0.97,
    arabic: ['حواري', 'الحواريون', 'الحواريين'],
    geez: ['ሐዋርያ', 'ሐዋርያት'],
    phonologicalNote: 'Geʿez ḥawāryā (messenger/apostle) → Arabic ḥawāriyyūn.',
  ),
  SemiticCognateEntry(
    id: 'mdd-table',
    protoRoot: 'm-ʾ-d',
    gloss: 'table, Eucharistic / heavenly table',
    domain: 'liturgy',
    rarityWeight: 0.96,
    arabic: ['مائدة', 'المائدة'],
    geez: ['ማእድ', 'ማዕድ'],
    phonologicalNote: 'Geʿez māʾədd (table, often Eucharistic) → Arabic māʾida (Q 5:112–114).',
  ),
  SemiticCognateEntry(
    id: 'injil-gospel',
    protoRoot: 'w-n-g-l',
    gloss: 'Gospel (from Greek euangelion via Ethiopic/Syriac)',
    domain: 'scripture',
    rarityWeight: 0.97,
    arabic: ['إنجيل', 'انجيل', 'الإنجيل'],
    syriac: ['ܐܘܢܓܠܝܘܢ'],
    geez: ['ወንጌል'],
    phonologicalNote: 'Greek εὐαγγέλιον → Geʿez wangēl / Syriac ʾewangelyōn → Arabic inǧīl.',
  ),
  SemiticCognateEntry(
    id: 'twr-torah',
    protoRoot: 'y-r-y',
    gloss: 'Torah, revealed instruction',
    domain: 'scripture',
    rarityWeight: 0.95,
    arabic: ['توراة', 'التوراة', 'تورية'],
    hebrew: ['תורה', 'תורת'],
    syriac: ['ܐܘܪܝܬܐ'],
    aramaic: ['אוריתא'],
    geez: ['ኦሪት'],
    phonologicalNote: 'Hebrew tōrā ↔ Arabic tawrāh; Aramaic/Syriac ʾōrāytā / Geʿez ʾōrīt.',
  ),
  SemiticCognateEntry(
    id: 'zbr-psalms',
    protoRoot: 'z-b-r / z-m-r',
    gloss: 'Psalms, inscribed scripture',
    domain: 'scripture',
    rarityWeight: 0.93,
    arabic: ['زبور', 'الزبور', 'زبر'],
    hebrew: ['מזמור', 'זמר'],
    syriac: ['ܡܙܡܘܪܐ', 'ܙܡܪ'],
    geez: ['መዝሙር'],
    phonologicalNote:
        'Ancient South Arabian/Arabic z-b-r (inscribe) converging with Heb mizmōr / Syr mazmōrā.',
  ),
  SemiticCognateEntry(
    id: 'kfr-atone',
    protoRoot: 'k-p-r',
    gloss: 'to cover, atone/expiate, or deny/conceal',
    domain: 'theology',
    rarityWeight: 0.85,
    arabic: ['كفر', 'كفارة', 'يكفر', 'كافر', 'كفار'],
    hebrew: ['כפר', 'כפרה', 'כיפור', 'כופר'],
    syriac: ['ܟܦܪ', 'ܟܘܦܪܐ'],
    aramaic: ['כפר', 'כפרא'],
    phonologicalNote:
        'Proto-Semitic *p → Arabic f: Heb/Aram kippēr (expiate) ↔ Ar kaffara (expiate) & kafara (deny).',
  ),
  SemiticCognateEntry(
    id: 'sbh-praise',
    protoRoot: 'š-b-ḥ',
    gloss: 'to glorify, chant liturgical praise',
    domain: 'liturgy',
    rarityWeight: 0.78,
    arabic: ['سبح', 'سبحان', 'يسبح', 'تسبيح'],
    hebrew: ['שבח'],
    syriac: ['ܫܒܚ', 'ܬܫܒܘܚܬܐ', 'ܫܘܒܚܐ'],
    aramaic: ['שבח', 'תשבחא'],
    geez: ['ሰብሐ', 'ስብሐት'],
    phonologicalNote:
        'Regular š ↔ s shift: Syriac šabbaḥ / tešboḥtā (hymn) ↔ Arabic sabbaḥa / subḥān.',
  ),
  SemiticCognateEntry(
    id: 'qds-holy',
    protoRoot: 'q-d-š',
    gloss: 'holiness, sanctification, Holy Spirit',
    domain: 'theology',
    rarityWeight: 0.82,
    arabic: ['قدس', 'القدس', 'قدوس', 'مقدس', 'يقدس'],
    hebrew: ['קדש', 'קדוש', 'מקדש', 'קדושה'],
    syriac: ['ܩܕܝܫܐ', 'ܩܘܕܫܐ', 'ܩܕܫ'],
    aramaic: ['קדיש', 'קודשא'],
    geez: ['ቅዱስ', 'ቀደሰ', 'መቅደስ'],
    phonologicalNote:
        'Regular *š → Arabic s vs. Heb/Syr š: qādōš / qaddīšā ↔ quddūs / rūḥ al-qudus.',
  ),
  SemiticCognateEntry(
    id: 'sjd-prostrate',
    protoRoot: 's-g-d',
    gloss: 'ritual prostration, place of worship',
    domain: 'liturgy',
    rarityWeight: 0.88,
    arabic: ['سجد', 'مسجد', 'سجود', 'ساجد'],
    hebrew: ['סגד'],
    syriac: ['ܣܓܕ', 'ܣܓܕܬܐ', 'ܡܣܓܕܐ'],
    aramaic: ['סגד', 'מסגדא'],
    geez: ['ሰገደ', 'ምስጋድ'],
    phonologicalNote:
        'Aramaic/Syriac sged / masgdā (place of prostration) ↔ Arabic saǧada / masǧid.',
  ),
  SemiticCognateEntry(
    id: 'tbt-ark',
    protoRoot: 't-b-t',
    gloss: 'chest, ark of the covenant, basket of Moses',
    domain: 'scripture',
    rarityWeight: 0.96,
    arabic: ['تابوت', 'التابوت'],
    hebrew: ['תבה', 'תיבה'],
    syriac: ['ܬܐܒܘܬܐ', 'ܩܒܘܬܐ'],
    aramaic: ['תיבותא'],
    geez: ['ታቦት'],
    phonologicalNote: 'Hebrew tēbā / Aramaic tēbūtā / Geʿez tābōt → Arabic tābūt (Q 2:248; 20:39).',
  ),
  SemiticCognateEntry(
    id: 'jhn-gehenna',
    protoRoot: 'g-h-n-m',
    gloss: 'Gehenna, valley of Hinnom, eschatological fire',
    domain: 'eschatology',
    rarityWeight: 0.94,
    arabic: ['جهنم'],
    hebrew: ['גיהנום', 'גיהנם'],
    syriac: ['ܓܗܢܐ'],
    aramaic: ['גיהנם'],
    geez: ['ገሃነም'],
    phonologicalNote: 'Hebrew Gê-Hinnōm / Geʿez gahānnam / Syriac gēhannā → Arabic ǧahannam.',
  ),
  SemiticCognateEntry(
    id: 'frds-paradise',
    protoRoot: 'p-r-d-s',
    gloss: 'enclosed garden, paradise',
    domain: 'eschatology',
    rarityWeight: 0.93,
    arabic: ['فردوس', 'الفردوس'],
    hebrew: ['פרדס'],
    syriac: ['ܦܪܕܝܣܐ'],
    aramaic: ['פרדיסא'],
    geez: ['ገነት'],
    phonologicalNote: 'Old Iranian *paridaiza → Heb pardēs / Syr pardaysā → Ar firdaws (*p → f).',
  ),
  SemiticCognateEntry(
    id: 'qym-resurrection',
    protoRoot: 'q-w-m',
    gloss: 'standing, resurrection, enduring/self-subsisting',
    domain: 'eschatology',
    rarityWeight: 0.86,
    arabic: ['قيامة', 'القيامة', 'قيوم', 'القيوم', 'يقوم'],
    hebrew: ['קיום', 'קים', 'קום'],
    syriac: ['ܩܝܡܬܐ', 'ܩܝܡ'],
    aramaic: ['קימתא', 'קים'],
    geez: ['ቀወመ'],
    phonologicalNote:
        'Syriac qyāmtā (resurrection) ↔ Arabic qiyāma; Jewish Aramaic qayyām ↔ Q 2:255 al-qayyūm.',
  ),
  SemiticCognateEntry(
    id: 'rhmn-merciful',
    protoRoot: 'r-ḥ-m',
    gloss: 'the Merciful One (divine epithet)',
    domain: 'theology',
    rarityWeight: 0.87,
    arabic: ['رحمن', 'الرحمن', 'رحيم', 'رحمة'],
    hebrew: ['רחמן', 'רחמים', 'רחום'],
    syriac: ['ܪܚܡܢܐ', 'ܪܚܡܐ'],
    aramaic: ['רחמנא', 'רחמין'],
    geez: ['መሐሪ'],
    phonologicalNote:
        'Epigraphic Sabaic Rḥmnn / Rabbinic Raḥmānā / Syriac raḥmānā ↔ Arabic al-Raḥmān.',
  ),
  SemiticCognateEntry(
    id: 'msh-messiah',
    protoRoot: 'm-š-ḥ',
    gloss: 'anointed one, Messiah',
    domain: 'theology',
    rarityWeight: 0.94,
    arabic: ['مسيح', 'المسيح'],
    hebrew: ['משיח', 'משח'],
    syriac: ['ܡܫܝܚܐ', 'ܡܫܚ'],
    aramaic: ['משיחא'],
    geez: ['መሲሕ'],
    phonologicalNote: 'Regular š ↔ s shift: Heb māšīaḥ / Syr mšīḥā ↔ Arabic al-Masīḥ.',
  ),
  SemiticCognateEntry(
    id: 'shyn-satan',
    protoRoot: 'š-ṭ-n',
    gloss: 'adversary, Satan',
    domain: 'eschatology',
    rarityWeight: 0.91,
    arabic: ['شيطان', 'الشيطان', 'شياطين'],
    hebrew: ['שטן'],
    syriac: ['ܣܛܢܐ'],
    aramaic: ['סטנא'],
    geez: ['ሰይጣን'],
    phonologicalNote: 'Hebrew śāṭān / Syriac sāṭānā / Geʿez sayṭān → Arabic šayṭān.',
  ),
  SemiticCognateEntry(
    id: 'tgh-idol',
    protoRoot: 'ṭ-ʿ-y',
    gloss: 'error, false deity, idol',
    domain: 'theology',
    rarityWeight: 0.95,
    arabic: ['طاغوت', 'الطاغوت'],
    syriac: ['ܛܥܝܘܬܐ'],
    aramaic: ['טעותא'],
    geez: ['ጣዖት'],
    phonologicalNote: 'Aramaic ṭāʿūtā / Geʿez ṭāʿōt (idol/error) → Arabic ṭāġūt.',
  ),
  SemiticCognateEntry(
    id: 'twb-repent',
    protoRoot: 't-w-b / š-w-b',
    gloss: 'to turn back, repent',
    domain: 'theology',
    rarityWeight: 0.88,
    arabic: ['تاب', 'توبة', 'تواب', 'يتوب'],
    hebrew: ['שוב', 'תשובה'],
    syriac: ['ܬܒ', 'ܬܝܒܘܬܐ'],
    aramaic: ['תוב', 'תיובתא'],
    phonologicalNote:
        'Proto-Semitic *ṯ: Hebrew šūb vs. Aramaic/Syriac tūb → Arabic tāba/tawba (Aramaic loan).',
  ),
  SemiticCognateEntry(
    id: 'dyn-judgment',
    protoRoot: 'd-y-n',
    gloss: 'judgment, law, religion',
    domain: 'eschatology',
    rarityWeight: 0.76,
    arabic: ['دين', 'الدين', 'يدين'],
    hebrew: ['דין', 'דון'],
    syriac: ['ܕܝܢܐ', 'ܕܢ'],
    aramaic: ['דינא', 'דין'],
    phonologicalNote:
        'Aramaic/Syriac dīnā (judgment) ↔ Arabic dīn (esp. yawm al-dīn, Day of Judgment).',
  ),
  SemiticCognateEntry(
    id: 'swm-fast',
    protoRoot: 'ṣ-w-m',
    gloss: 'ritual fasting',
    domain: 'liturgy',
    rarityWeight: 0.86,
    arabic: ['صوم', 'صيام', 'صام', 'يصوم'],
    hebrew: ['צום', 'צם'],
    syriac: ['ܨܘܡܐ', 'ܨܡ'],
    aramaic: ['צומא'],
    geez: ['ጾም', 'ጾመ'],
    phonologicalNote:
        'Pan-Semitic liturgical root: Heb ṣōm / Syr ṣawmā / Geʿez ṣōm ↔ Ar ṣawm/ṣiyām.',
  ),
  SemiticCognateEntry(
    id: 'mthq-covenant',
    protoRoot: 'w-ṯ-q',
    gloss: 'solemn covenant, binding pledge',
    domain: 'law',
    rarityWeight: 0.84,
    arabic: ['ميثاق', 'وثق', 'الميثاق'],
    hebrew: ['ברית'],
    syriac: ['ܩܝܡܐ'],
    geez: ['ኪዳን'],
    phonologicalNote: 'Arabic mīṯāq (binding pact) functionally parallels Heb bərīt and Syr qyāmā.',
  ),
  SemiticCognateEntry(
    id: 'nby-prophet',
    protoRoot: 'n-b-ʾ',
    gloss: 'prophet, herald of revelation',
    domain: 'scripture',
    rarityWeight: 0.82,
    arabic: ['نبي', 'النبي', 'أنبياء', 'نبوة'],
    hebrew: ['נביא', 'נביאים', 'נבואה'],
    syriac: ['ܢܒܝܐ', 'ܢܒܝܘܬܐ'],
    aramaic: ['נביא', 'נבואה'],
    geez: ['ነቢይ', 'ነቢያት'],
    phonologicalNote: 'Hebrew nābīʾ / Syriac nbīyā / Geʿez nabīy ↔ Arabic nabī.',
  ),
  SemiticCognateEntry(
    id: 'slm-peace',
    protoRoot: 'š-l-m',
    gloss: 'peace, wholeness, submission',
    domain: 'theology',
    rarityWeight: 0.62,
    arabic: ['سلام', 'إسلام', 'أسلم', 'مسلم', 'سلم'],
    hebrew: ['שלום', 'שלם'],
    syriac: ['ܫܠܡܐ', 'ܐܫܠܡ', 'ܫܠܡ'],
    aramaic: ['שלמא', 'שלם'],
    geez: ['ሰላም'],
    phonologicalNote:
        'Regular *š → Arabic s vs. Heb/Syr š: šālōm / šlāmā ↔ salām; Syr ʾašlem ↔ ʾaslama.',
  ),
  SemiticCognateEntry(
    id: 'rwh-spirit',
    protoRoot: 'r-w-ḥ',
    gloss: 'spirit, wind, breath of God',
    domain: 'theology',
    rarityWeight: 0.70,
    arabic: ['روح', 'الروح', 'ريح'],
    hebrew: ['רוח'],
    syriac: ['ܪܘܚܐ'],
    aramaic: ['רוחא'],
    geez: ['መንፈስ'],
    phonologicalNote: 'Hebrew rūaḥ / Syriac rūḥā ↔ Arabic rūḥ (esp. rūḥ al-qudus, Q 2:87, 16:102).',
  ),
  SemiticCognateEntry(
    id: 'rhb-monk',
    protoRoot: 'r-h-b / q-š-š',
    gloss: 'monk / presbyter (Christian clergy)',
    domain: 'liturgy',
    rarityWeight: 0.95,
    arabic: ['رهبان', 'رهبانية', 'قسيسين', 'قسيس'],
    syriac: ['ܩܫܝܫܐ', 'ܩܫܝܫ', 'ܕܝܪܝܐ'],
    geez: ['ቀሲስ'],
    phonologicalNote: 'Syriac qaššīšā (presbyter/elder) → Arabic qissīs (Q 5:82); Geʿez qasīs.',
  ),

  // --- Low-rarity ubiquitous monotheistic tropes (anti-parallelomania markers) ---
  SemiticCognateEntry(
    id: 'trope-god',
    protoRoot: 'ʾ-l-h',
    gloss: 'God, deity (ubiquitous monotheistic baseline)',
    domain: 'common-trope',
    rarityWeight: 0.15,
    isCommonTrope: true,
    arabic: ['الله', 'إله', 'اله', 'اللهم'],
    hebrew: ['אלהים', 'אלוה', 'אל'],
    syriac: ['ܐܠܗܐ'],
    aramaic: ['אלהא'],
    geez: ['እግዚአብሔር', 'አምላክ'],
    phonologicalNote:
        'Pan-Semitic divine name (*ʾilāh); ubiquitous across all monotheistic texts — NOT distinctive reception evidence.',
  ),
  SemiticCognateEntry(
    id: 'trope-lord',
    protoRoot: 'r-b-b',
    gloss: 'Lord, master (ubiquitous monotheistic baseline)',
    domain: 'common-trope',
    rarityWeight: 0.18,
    isCommonTrope: true,
    arabic: ['رب', 'ربنا', 'ربك', 'ربكم', 'الرب'],
    hebrew: ['רב', 'רבי', 'אדון'],
    syriac: ['ܪܒܐ', 'ܡܪܝܐ'],
    aramaic: ['רב', 'מריא'],
    phonologicalNote:
        'Common honorific/divine title; too frequent across traditions to support dependence.',
  ),
  SemiticCognateEntry(
    id: 'trope-day',
    protoRoot: 'y-w-m',
    gloss: 'day (ubiquitous baseline)',
    domain: 'common-trope',
    rarityWeight: 0.15,
    isCommonTrope: true,
    arabic: ['يوم', 'اليوم', 'أيام'],
    hebrew: ['יום', 'ימים'],
    syriac: ['ܝܘܡܐ', 'ܝܘܡܬܐ'],
    aramaic: ['יומא'],
    geez: ['ዮም'],
    phonologicalNote: 'Basic pan-Semitic noun; zero diagnostic value in isolation.',
  ),
  SemiticCognateEntry(
    id: 'trope-earth-heaven',
    protoRoot: 'ʾ-r-ṣ / š-m-y',
    gloss: 'earth / heaven (ubiquitous cosmological baseline)',
    domain: 'common-trope',
    rarityWeight: 0.20,
    isCommonTrope: true,
    arabic: ['أرض', 'الأرض', 'سماء', 'السماء', 'السماوات'],
    hebrew: ['ארץ', 'שמים'],
    syriac: ['ܐܪܥܐ', 'ܫܡܝܐ'],
    aramaic: ['ארעא', 'שמיא'],
    geez: ['ምድር', 'ሰማይ'],
    phonologicalNote:
        'Regular phonological shifts (*ṣ́ → Ar ḍ / Heb ṣ / Aram ʿ; *š → Ar s / Heb-Syr š), but ubiquitous across all religious literature.',
  ),
];

/// Ubiquitous Proto-Semitic skeletons that represent basic pronouns, function
/// words, or pan-monotheistic baseline nouns (down-weighted for anti-parallelomania).
const Set<String> _commonStopSkeletons = {
  'ALh',
  'Lh',
  'RB',
  'YM',
  'SM',
  'ARD',
  'ARE',
  'ARZ',
  'KL',
  'MN',
  'AL',
  'AN',
  'LA',
  'MA',
  'HD',
  'QL',
  'AMR',
  'KTB',
  'BN',
  'AB',
  'AX',
  'NS',
  'QD',
  'KN',
};

/// Strips script-specific diacritics, cantillation marks, tatweel, and
/// punctuation while preserving base Semitic consonants.
String stripSemiticMarks(String input) {
  final out = StringBuffer();
  for (final cp in input.runes) {
    // Arabic harakat / Quranic annotation marks / tatweel
    if ((cp >= 0x0610 && cp <= 0x061A) ||
        (cp >= 0x064B && cp <= 0x065F) ||
        cp == 0x0640 ||
        cp == 0x0670 ||
        (cp >= 0x06D6 && cp <= 0x06ED)) {
      continue;
    }
    // Hebrew cantillation & niqqud
    if (cp >= 0x0591 && cp <= 0x05C7) continue;
    // Syriac vowel marks & punctuation
    if ((cp >= 0x0730 && cp <= 0x074A) || (cp >= 0x0700 && cp <= 0x070F)) continue;
    // General combining diacritical marks
    if (cp >= 0x0300 && cp <= 0x036F) continue;
    out.writeCharCode(cp);
  }
  return out.toString();
}

String _stripProclitics(String clean, SemiticLanguage lang) {
  var w = clean;
  switch (lang) {
    case SemiticLanguage.arabic:
      // Normalize alif/ta-marbuta/alif-maqsura variants first.
      w = w
          .replaceAll('أ', 'ا')
          .replaceAll('إ', 'ا')
          .replaceAll('آ', 'ا')
          .replaceAll('ٱ', 'ا')
          .replaceAll('ى', 'ي')
          .replaceAll('ة', 'ت');
      if (w.length > 4 &&
          (w.startsWith('وال') ||
              w.startsWith('فال') ||
              w.startsWith('بال') ||
              w.startsWith('كال') ||
              w.startsWith('لل'))) {
        w = w.substring(w.startsWith('لل') ? 2 : 3);
      } else if (w.length > 3 && w.startsWith('ال')) {
        w = w.substring(2);
      } else if (w.length > 4 && w.startsWith('و')) {
        w = w.substring(1);
      }
    case SemiticLanguage.hebrew:
    case SemiticLanguage.aramaic:
      // Normalize final forms to standard forms.
      w = w
          .replaceAll('ך', 'כ')
          .replaceAll('ם', 'מ')
          .replaceAll('ן', 'נ')
          .replaceAll('ף', 'פ')
          .replaceAll('ץ', 'צ');
      // Only strip conjunction ו or definite article ה (preserve root/participle מ/ב/ל/כ).
      if (w.length > 4 && (w.startsWith('ו') || w.startsWith('ה'))) {
        w = w.substring(1);
      }
    case SemiticLanguage.syriac:
      if (w.length > 4 && (w.startsWith('ܕ') || w.startsWith('ܘ'))) {
        w = w.substring(1);
      }
      // Trim emphatic state suffix -ā (ܐ) when word has > 3 consonants.
      if (w.length > 3 && w.endsWith('ܐ')) {
        w = w.substring(0, w.length - 1);
      }
    case SemiticLanguage.geez:
      break;
  }
  return w;
}

/// Maps a single Geʿez Ethiopic syllabary code point (`U+1200–U+135A`) to its
/// comparative Proto-Semitic consonant class.
String _geezConsonant(int cp) {
  if (cp < 0x1200 || cp > 0x135A) return '';
  final base = cp - (cp % 8);
  return switch (base) {
    0x1200 => 'h', // ha
    0x1208 => 'L', // la
    0x1210 => 'H', // ḥa
    0x1218 => 'M', // ma
    0x1220 => 'S', // śa
    0x1228 => 'R', // ra
    0x1230 => 'S', // sa
    0x1238 => 'S', // ša
    0x1240 || 0x1248 => 'Q', // qa
    0x1260 => 'B', // ba
    0x1270 => 'T', // ta
    0x1278 => 'T', // ča
    0x1280 || 0x1288 => 'H', // ḫa
    0x1290 => 'N', // na
    0x12A0 => 'A', // ʾa
    0x12A8 || 0x12B0 => 'K', // ka
    0x12C8 => 'W', // wa
    0x12D0 => 'E', // ʿa
    0x12D8 => 'Z', // za
    0x12E8 => 'Y', // ya
    0x12F0 => 'D', // da
    0x1300 => 'G', // ǧa
    0x1308 || 0x1310 => 'G', // ga
    0x1320 => 'T', // ṭa
    0x1330 => 'P', // p̣a
    0x1338 || 0x1340 => 'Z', // ṣa / ṣ́a
    0x1348 => 'P', // fa
    0x1350 => 'P', // pa
    _ => '',
  };
}

/// Computes the comparative Proto-Semitic consonantal skeleton for [word] in
/// [language], normalizing regular cross-Semitic sound shifts:
/// - `*š` / `*s` / `*ś` → `S` (Hebrew `ש`/`ס` ↔ Arabic `س`/`ش` ↔ Syriac `ܫ`/`ܣ`)
/// - `*ḥ` / `*ḫ` → `H` (Hebrew `ח` / Syriac `ܚ` ↔ Arabic `ح`/`خ`)
/// - `*ʿ` / `*ġ` → `E` (Hebrew `ע` / Syriac `ܥ` ↔ Arabic `ع`/`غ`)
/// - `*p` → `P` (Hebrew `פ` / Syriac `ܦ` ↔ Arabic `ف` ↔ Geʿez `ፈ`)
/// - `*t` / `*ṭ` / `*ṯ` → `T` (Aramaic `ת`/`ܬ` ↔ Arabic `ت`/`ط`/`ث`)
/// - `*ṣ` / `*ḍ` / `*ẓ` / `*z` → `Z` (emphatic/sibilant correspondence)
String semiticSkeleton(String word, SemiticLanguage language, {bool dropMatres = true}) {
  final clean = _stripProclitics(stripSemiticMarks(word.trim()), language);
  if (clean.isEmpty) return '';
  final buf = StringBuffer();
  for (final cp in clean.runes) {
    final ch = String.fromCharCode(cp);
    String mapped = '';
    if (language == SemiticLanguage.geez) {
      mapped = _geezConsonant(cp);
    } else if (language == SemiticLanguage.arabic) {
      mapped = switch (ch) {
        'ا' || 'ء' || 'ؤ' || 'ئ' => 'A',
        'ب' => 'B',
        'ت' || 'ط' || 'ث' => 'T',
        'ج' => 'G',
        'ح' || 'خ' => 'H',
        'د' || 'ذ' => 'D',
        'ر' => 'R',
        'ز' || 'ص' || 'ض' || 'ظ' => 'Z',
        'س' || 'ش' => 'S',
        'ع' || 'غ' => 'E',
        'ف' => 'P',
        'ق' => 'Q',
        'ك' => 'K',
        'ل' => 'L',
        'م' => 'M',
        'ن' => 'N',
        'ه' => 'h',
        'و' => 'W',
        'ي' => 'Y',
        _ => '',
      };
    } else if (language == SemiticLanguage.hebrew || language == SemiticLanguage.aramaic) {
      mapped = switch (ch) {
        'א' => 'A',
        'ב' => 'B',
        'ג' => 'G',
        'ד' => 'D',
        'ה' => 'h',
        'ו' => 'W',
        'ז' || 'צ' => 'Z',
        'ח' => 'H',
        'ט' || 'ת' => 'T',
        'י' => 'Y',
        'כ' => 'K',
        'ל' => 'L',
        'מ' => 'M',
        'נ' => 'N',
        'ס' || 'ש' => 'S',
        'ע' => 'E',
        'פ' => 'P',
        'ק' => 'Q',
        'ר' => 'R',
        _ => '',
      };
    } else if (language == SemiticLanguage.syriac) {
      mapped = switch (ch) {
        'ܐ' => 'A',
        'ܒ' => 'B',
        'ܓ' => 'G',
        'ܕ' => 'D',
        'ܗ' => 'h',
        'ܘ' => 'W',
        'ܙ' || 'ܨ' => 'Z',
        'ܚ' => 'H',
        'ܛ' || 'ܬ' => 'T',
        'ܝ' => 'Y',
        'ܟ' => 'K',
        'ܠ' => 'L',
        'ܡ' => 'M',
        'ܢ' => 'N',
        'ܣ' || 'ܫ' => 'S',
        'ܥ' => 'E',
        'ܦ' => 'P',
        'ܩ' => 'Q',
        'ܪ' => 'R',
        _ => '',
      };
    }
    if (mapped.isNotEmpty) buf.write(mapped);
  }
  var skel = buf.toString();
  if (dropMatres && skel.length > 3) {
    // Drop internal/trailing matres lectionis (A, W, Y, h) while preserving at least 3 consonants.
    final stripped = StringBuffer();
    for (var i = 0; i < skel.length; i++) {
      final c = skel[i];
      final isMater = (c == 'A' || c == 'W' || c == 'Y' || (c == 'h' && i == skel.length - 1));
      if (!isMater || i == 0) {
        stripped.write(c);
      }
    }
    if (stripped.length >= 3) {
      skel = stripped.toString();
    }
  }
  return skel;
}

/// One aligned Semitic cognate pair found between two passages.
class CognateAlignmentMatch {
  const CognateAlignmentMatch({
    required this.wordA,
    required this.wordB,
    required this.skeleton,
    required this.matchKind,
    required this.rarityWeight,
    required this.isCommonTrope,
    this.lexiconEntry,
  });

  final String wordA;
  final String wordB;
  final String skeleton;

  /// `'curated-lexicon'` or `'phonological-skeleton'`.
  final String matchKind;

  final double rarityWeight;
  final bool isCommonTrope;
  final SemiticCognateEntry? lexiconEntry;

  Map<String, Object?> toJson() => {
    'wordA': wordA,
    'wordB': wordB,
    'skeleton': skeleton,
    'matchKind': matchKind,
    'rarityWeight': rarityWeight,
    'isCommonTrope': isCommonTrope,
    if (lexiconEntry != null) 'entryId': lexiconEntry!.id,
    if (lexiconEntry != null) 'protoRoot': lexiconEntry!.protoRoot,
    if (lexiconEntry != null) 'gloss': lexiconEntry!.gloss,
    if (lexiconEntry != null) 'phonologicalNote': lexiconEntry!.phonologicalNote,
  };
}

/// Complete Layer 2 Semitic cognate alignment report with anti-parallelomania
/// assessment.
class SemiticCognateAnalysis {
  const SemiticCognateAnalysis({
    required this.languageA,
    required this.languageB,
    required this.matches,
    required this.distinctiveCount,
    required this.commonTropeCount,
    required this.distinctiveScore,
    required this.parallelomaniaRisk,
    required this.caution,
  });

  final SemiticLanguage languageA;
  final SemiticLanguage languageB;
  final List<CognateAlignmentMatch> matches;
  final int distinctiveCount;
  final int commonTropeCount;

  /// Weighted score (`0.0–1.0`) emphasizing distinctive liturgical/theological
  /// roots rather than ubiquitous monotheistic vocabulary.
  final double distinctiveScore;

  /// `'low'`, `'moderate'`, or `'high'`.
  final String parallelomaniaRisk;
  final String caution;

  Map<String, Object?> toJson() => {
    'languageA': languageA.code,
    'languageB': languageB.code,
    'matchCount': matches.length,
    'distinctiveCount': distinctiveCount,
    'commonTropeCount': commonTropeCount,
    'distinctiveScore': (distinctiveScore * 1000).round() / 1000,
    'parallelomaniaRisk': parallelomaniaRisk,
    'caution': caution,
    'matches': [for (final m in matches) m.toJson()],
  };
}

final _semiticTokenSplit = RegExp(r'[\s\p{P}\p{S}\d]+', unicode: true);

List<String> _tokenizeSemitic(String text) => text
    .split(_semiticTokenSplit)
    .map((t) => t.trim())
    .where((t) => t.isNotEmpty)
    .toList(growable: false);

String _normForLexicon(String word, SemiticLanguage lang) {
  final stripped = stripSemiticMarks(word.trim());
  return _stripProclitics(stripped, lang);
}

/// Aligns two passages in [langA] and [langB] via both the curated comparative
/// Semitic lexicon and open-vocabulary Proto-Semitic sound-shift skeletons,
/// returning rarity-weighted matches and an anti-parallelomania risk flag.
SemiticCognateAnalysis alignSemiticCognates(
  String textA,
  SemiticLanguage langA,
  String textB,
  SemiticLanguage langB,
) {
  final tokensA = _tokenizeSemitic(textA);
  final tokensB = _tokenizeSemitic(textB);
  final matches = <CognateAlignmentMatch>[];
  final seenKeys = <String>{};

  // Precompute normalized forms and skeletons for tokens.
  final normA = [for (final t in tokensA) _normForLexicon(t, langA)];
  final normB = [for (final t in tokensB) _normForLexicon(t, langB)];
  final skelA = [for (final t in tokensA) semiticSkeleton(t, langA)];
  final skelB = [for (final t in tokensB) semiticSkeleton(t, langB)];

  // 1. Curated comparative lexicon matches (highest precision).
  for (final entry in semiticCognateLexicon) {
    final formsA = entry.formsFor(langA).map((f) => _normForLexicon(f, langA)).toSet();
    final formsB = entry.formsFor(langB).map((f) => _normForLexicon(f, langB)).toSet();
    if (formsA.isEmpty || formsB.isEmpty) continue;

    String? hitA;
    for (var i = 0; i < tokensA.length; i++) {
      final rawStrip = stripSemiticMarks(tokensA[i]);
      if (formsA.contains(normA[i]) || formsA.contains(rawStrip)) {
        hitA = tokensA[i];
        break;
      }
    }
    if (hitA == null) continue;

    String? hitB;
    for (var j = 0; j < tokensB.length; j++) {
      final rawStrip = stripSemiticMarks(tokensB[j]);
      if (formsB.contains(normB[j]) || formsB.contains(rawStrip)) {
        hitB = tokensB[j];
        break;
      }
    }
    if (hitB == null) continue;

    final skel = semiticSkeleton(hitA, langA);
    seenKeys.add('lex:${entry.id}');
    if (skel.isNotEmpty) seenKeys.add('skel:$skel');
    matches.add(
      CognateAlignmentMatch(
        wordA: hitA,
        wordB: hitB,
        skeleton: skel.isEmpty ? entry.protoRoot : skel,
        matchKind: 'curated-lexicon',
        rarityWeight: entry.rarityWeight,
        isCommonTrope: entry.isCommonTrope,
        lexiconEntry: entry,
      ),
    );
  }

  // 2. Algorithmic Proto-Semitic sound-shift skeleton matches (open vocabulary).
  final indexB = <String, String>{};
  for (var j = 0; j < tokensB.length; j++) {
    final s = skelB[j];
    if (s.length >= 3) {
      indexB.putIfAbsent(s, () => tokensB[j]);
    }
  }
  for (var i = 0; i < tokensA.length; i++) {
    final s = skelA[i];
    if (s.length < 3 || seenKeys.contains('skel:$s')) continue;
    final hitB = indexB[s];
    if (hitB == null) continue;
    seenKeys.add('skel:$s');
    final isCommon = _commonStopSkeletons.contains(s);
    matches.add(
      CognateAlignmentMatch(
        wordA: tokensA[i],
        wordB: hitB,
        skeleton: s,
        matchKind: 'phonological-skeleton',
        rarityWeight: isCommon ? 0.25 : 0.68,
        isCommonTrope: isCommon,
      ),
    );
  }

  matches.sort((a, b) => b.rarityWeight.compareTo(a.rarityWeight));

  final distinctive = matches.where((m) => !m.isCommonTrope && m.rarityWeight >= 0.50).toList();
  final common = matches.where((m) => m.isCommonTrope || m.rarityWeight < 0.50).toList();

  final rawSum = distinctive.fold<double>(0.0, (acc, m) => acc + m.rarityWeight);
  final distinctiveScore = rawSum == 0.0
      ? 0.0
      : (1.0 - (1.0 / (1.0 + rawSum * 0.55))).clamp(0.0, 1.0);

  final String risk;
  final String caution;
  if (matches.isEmpty) {
    risk = 'low';
    caution = 'No Semitic cognate cluster detected between the supplied segments.';
  } else if (distinctive.isEmpty) {
    risk = 'high';
    caution =
        'High parallelomania risk: only ubiquitous monotheistic/basic Semitic roots matched. '
        'Do not treat shared baseline vocabulary as evidence of textual dependence.';
  } else if (distinctive.length == 1 && common.isNotEmpty) {
    risk = 'moderate';
    caution =
        'Moderate parallelomania risk: only one distinctive cognate matched alongside common '
        'vocabulary. Corroborate with narrative motifs, syntax, and historical dating strata.';
  } else {
    risk = 'low';
    caution =
        'Distinctive Semitic cognate cluster detected; lexical echoes still reflect shared '
        'late-antique linguistic/liturgical circulation rather than direct written copying.';
  }

  return SemiticCognateAnalysis(
    languageA: langA,
    languageB: langB,
    matches: List.unmodifiable(matches),
    distinctiveCount: distinctive.length,
    commonTropeCount: common.length,
    distinctiveScore: distinctiveScore,
    parallelomaniaRisk: risk,
    caution: caution,
  );
}
