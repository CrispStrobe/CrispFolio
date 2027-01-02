import 'dart:io';

import 'package:crispfolio/data/model_catalogue.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/pages/council_dialog.dart';
import 'package:crispfolio/words/french.dart';
import 'package:crispfolio/words/french_messages.dart';
import 'package:crispfolio/words/french_titles.dart';
import 'package:crispfolio/words/german.dart';
import 'package:crispfolio/words/german_messages.dart';
import 'package:crispfolio/words/german_titles.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';

import 'support.dart';

final _place = RegExp(r'\{\d\}');
final _literal = RegExp(
  r"'((?:[^'\\\n]|\\.)*)'"
  '|'
  r'"((?:[^"\\\n]|\\.)*)"',
);

/// The code in [folder], with the pieces of a long text joined.
Iterable<String> _code(String folder) =>
    Directory(folder)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
        .where((f) => !f.path.contains('/words/'))
        .map((f) => f.readAsStringSync().replaceAll(RegExp(r"'\n\s*'"), ''));

String _plain(String inCode) =>
    inCode.replaceAll(r'\n', '\n').replaceAllMapped(RegExp(r'''\\(['"$\\])'''), (m) => m[1]!);

/// The texts that [code] gives to `tr` or `plural`/`trPlural`, also both of `tr(one ? 'a' : 'b')`.
Iterable<String> _told(String code) sync* {
  for (final call in RegExp(r'\btr\(').allMatches(code)) {
    var depth = 0;
    for (var i = call.end; i < code.length; i++) {
      if (_literal.matchAsPrefix(code, i) case final m?) {
        yield _plain(m[1] ?? m[2]!);
        i = m.end - 1;
      } else if ('([{'.contains(code[i])) {
        depth++;
      } else if (')]}'.contains(code[i]) && --depth < 0 || code[i] == ',' && depth == 0) {
        break;
      }
    }
  }
  for (final call in RegExp(r'\b(?:trPlural|plural)\(').allMatches(code)) {
    var depth = 0;
    var arg = 0;
    for (var i = call.end; i < code.length; i++) {
      if (arg >= 1 && arg <= 2) {
        if (_literal.matchAsPrefix(code, i) case final m?) {
          yield _plain(m[1] ?? m[2]!);
          i = m.end - 1;
          continue;
        }
      }
      if ('([{'.contains(code[i])) {
        depth++;
      } else if (')]}'.contains(code[i]) && --depth < 0) {
        break;
      } else if (code[i] == ',' && depth == 0) {
        arg++;
        if (arg > 2) break;
      }
    }
  }
}

const _translations = [
  (
    code: 'de',
    name: 'German',
    words: german,
    messages: germanMessages,
    titles: germanTitles,
    grammar: germanGrammar,
  ),
  (
    code: 'fr',
    name: 'French',
    words: french,
    messages: frenchMessages,
    titles: frenchTitles,
    grammar: frenchGrammar,
  ),
];

void main() {
  tearDown(() => appLanguage = 'en');

  test('saved Vetera library editions disclose AI and preserve partial coverage', () {
    String? shown(String edition) => PackInfo(
      id: 'vetera-library-a.example',
      title: 'Example',
      language: 'en',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Vetera Novis',
      source: 'https://example.org',
      edition: edition,
    ).shownEdition;

    expect(shown('Provisional working translation'), 'Provisional AI working translation');
    for (final label in [
      'Provisional working translation (partial)',
      'Provisional AI working translation (partial)',
    ]) {
      appLanguage = 'de';
      expect(shown(label), 'Vorläufige KI-Arbeitsübersetzung (Auszug)');
      appLanguage = 'fr';
      expect(shown(label), 'Traduction de travail provisoire par IA (extrait)');
    }
  });

  test('a quoted title cannot inject a second translation placeholder', () {
    expect(const FolioWords('en').tr('{0} / {1}', ['Book {1}', 'Part']), 'Book {1} / Part');
  });

  test('all words of the app are there in German and French, and no others', () {
    final told = {
      for (final code in _code('lib')) ..._told(code),
      ...councilTranslationKeys,
      // The catalogue is also exported by the command-line inventory tool,
      // so it supplies keys for tr() at runtime, without importing Flutter.
      for (final entry in modelCatalogue) ...[
        if (entry.delivery == ModelDelivery.builtIn) entry.title,
        ?entry.notes,
        ?entry.evidence,
      ],
    };
    expect(told.length, greaterThan(300));
    for (final lang in _translations) {
      expect(told.difference({...lang.words.keys}), isEmpty, reason: 'without ${lang.name}');
      expect({...lang.words.keys}.difference(told), isEmpty, reason: 'unused in ${lang.name}');
    }
  });

  test('what is put into a text has its place in German and French too', () {
    Set<String> places(String s) => {for (final m in _place.allMatches(s)) m[0]!};
    for (final lang in _translations) {
      for (final e in {...lang.words, ...lang.messages}.entries) {
        expect(places(e.value), places(e.key), reason: '${lang.name}: ${e.key}');
      }
    }
  });

  test('the names and remarks of the packages are there in German and French', () {
    // Names that are the same in German and French.
    const names = {
      'GLAUx', 'Diorisis', 'I.Sicily', 'LacusCurtius', 'Coptic Scriptorium', //
      'Corpus scriptorum ecclesiasticorum Latinorum', 'Patrologia Latina', 'The Latin Library',
      'First Thousand Years of Greek', 'Digital Syriac Corpus',
    };
    for (final lang in _translations) {
      expect(
        [
          for (final text in [
            for (final k in AidKind.values) k.title,
            ...importFormats.values,
            for (final preset in quranLocalPresets) preset.title,
            for (final (title, _) in exportFormats.values) title,
            for (final d in Doubt.values) d.reason,
            for (final m in allModels) m.title,
            for (final c in collections) ...[c.title, c.about, ?c.licenceSummary],
            for (final l in languageNames.values)
              if (!lang.words.containsKey(l)) l,
            for (final s in ServiceKind.values)
              if (s != ServiceKind.chat) s.about,
          ])
            if (!lang.messages.containsKey(text) && !names.contains(text)) text,
        ],
        isEmpty,
        reason: lang.name,
      );
    }
  });

  test('what goes wrong with files, downloads and services is said in German and French', () {
    final thrown = RegExp(r'(?:Exception|StateError)\(\s*');
    final inserted = RegExp(r'\$\{(?:[^{}]|\{[^{}]*\})*\}|\$\w+');
    final said = {
      for (final folder in ['../packages/folio_import/lib', '../packages/folio_tools/lib', 'lib'])
        for (final code in _code(folder).map((c) => c.replaceAll(inserted, 'XY')))
          for (final t in thrown.allMatches(code))
            if (_literal.matchAsPrefix(code, t.end) case final m?) _plain(m[1] ?? m[2]!),
    }..remove('XY');
    expect(said.length, greaterThan(40));
    for (final lang in _translations) {
      appLanguage = lang.code;
      expect(
        [
          for (final s in said)
            if (trMessage(s) == s) s,
        ],
        isEmpty,
        reason: lang.name,
      );
    }
  });

  test('Qāmūs article credits distinguish the two editions in each language', () {
    final original = appLanguage;
    addTearDown(() => appLanguage = original);
    final full = qamusInfo();
    final pilot = catalogue.firstWhere((e) => e.info().id == 'qamus-ilc-pilot').info();
    for (final language in ['en', 'de', 'fr']) {
      appLanguage = language;
      expect(pilot.shownTitle, full.shownTitle);
      expect(full.dictionaryCredit, contains(full.shownEdition!));
      expect(pilot.dictionaryCredit, contains(pilot.shownEdition!));
      expect(pilot.dictionaryCredit, isNot(full.dictionaryCredit));
    }
  });

  test('the works in the catalogue have their titles in German and French, and no others', () {
    // Names of works and editions, and what is written in other languages.
    final same = {
      // Preserve the reviewed Arabic titles and bibliographic edition labels
      // verbatim. These records have their own source-specific audit notes.
      for (final entry in catalogue)
        if (entry.ticket.startsWith('openiti-eiw-') && entry.info().notes.isNotEmpty) ...[
          entry.info().title,
          ?entry.info().edition,
        ],
      for (final entry in catalogue)
        if (entry.ticket.startsWith('openiti-') &&
            entry.info().notes.isNotEmpty &&
            entry.info().edition?.startsWith('OpenITI · ') == true)
          entry.info().edition!,
      // Retain the corpus name and Syriaca identifier as printed in the edition.
      for (final entry in catalogue)
        if (entry.ticket.startsWith('syriac-') &&
            entry.info().edition?.startsWith(
                  'Oxford–BYU Digital Syriac Corpus · http://syriaca.org/work/',
                ) ==
                true)
          entry.info().edition!,
      'Muir 1894', 'Lane-Poole 1882', 'Redhouse 1881',
      'Novum Testamentum Graece', 'Novum Testamentum Graece 1904', 'Biblia Hebraica', //
      'Septuaginta', 'Open Scriptures Hebrew Lexicon', 'OdeNet, Offenes Deutsches Wordnet',
      'Open English WordNet', 'Hebrew Old Testament Text Project', 'Ganjoor',
      'al-Munqidh min al-ḍalāl', 'OpenITI 0505Ghazali.Munqidh.Shamela0009246',
      'Berean Standard Bible', 'Lutherbibel', 'Revision von 1912, mit den Nummern von Strong',
      'Elberfelder Bibel', 'Unrevidierte Fassung', 'Textbibel', 'King James Version',
      'E. Kautzsch (Altes Testament), C. Weizsäcker (Neues Testament)', 'Clementina',
      'Young’s Literal Translation', 'Douay-Rheims Bible', 'Biblia Sacra Vulgata',
      'L. C. L. Brenton', 'La Sainte Bible', 'Louis Segond, 1910', 'La Santa Biblia',
      'Reina-Valera 1909, con los números de Strong', 'الكتاب المقدس', 'کتاب مقدس',
      'Old Persian Version', 'القرآن الكريم', 'The Meaning of the Glorious Koran', 'The Koran',
      'Der edle Qur’an', 'Der Koran', 'The Holy Qur’an', 'Коран', 'کنز الایمان', 'قرآن مجید',
      'De Koran', 'Le Coran', 'El Corán', 'قرآن کریم', 'Kur’an-ı Kerim', 'क़ुरआन', 'O Alcorão',
      '古兰经', 'Al-Qur’an', 'Kur’an', 'Kuran', 'クルアーン', 'Kurani', 'Koranen', 'Qur’an',
      'GEN–DEU', 'JOS–EST', 'JOB–SNG', 'ISA–JER', 'LAM–MAL', 'MAT–ACT', 'ROM–REV',
      'Easton’s Bible Dictionary',
      'Smith’s Bible Dictionary',
      'Hitchcock’s Bible Names Dictionary',
      'Hastings’ Dictionary of the Bible',
      'Schaff’s Dictionary of the Bible',
      'Nave’s Topical Bible',
      'STEPBible · TAGNT apparatus',
      // Source titles and bibliographical identifiers.
      "American Standard Version (1901)",
      "World English Bible Classic",
      "Bible in Basic English",
      "Darby Translation",
      "Geneva Bible (1599)",
      "Majority Standard Bible",
      "Revised Version with Apocrypha (1895)",
      "Webster Bible (1833)",
      "World Messianic Bible",
      "Jewish Publication Society Tanakh (1917)",
      "Isaac Leeser Tanakh",
      "Targum Onkelos · Etheridge",
      "Tyndale New Testament (1534)",
      "Wycliffe Bible · Pentateuch and Gospels",
      "Textus Receptus · Stephanus, Elzevir, Scrivener",
      "Byzantine Textform · Robinson–Pierpont (2018)",
      "Patriarchal Greek New Testament (1904, corrected)",
      "Tischendorf VIII",
      "Text-Critical Greek New Testament",
      "Text-Critical English New Testament",
      if (!storeBuild) "Free Bible Version",
      if (!storeBuild) "Unlocked Literal Bible",
      "新标点和合本",
      "新標點和合本",
      "Bíblia Portuguesa Mundial",
      "Riveduta (1927)",
      "Синодальный перевод",
      "De Heilige Schrift (1917)",
      "한국어 성경 (1910)",
      "フリーダム・バイブル",
      "Kinh Thánh (1923)",
      "พระคัมภีร์แห่งเสรีภาพ",
      "Біблія · Куліш і Пулюй",
      "Cornilescu (1924, Cyrillic)",
      "Bible Kralická (1613)",
      "Свето писмо (1868)",
      "Londona Biblio",
      "Baibala Hemolele (1868)",
      "Bib La",
      "Matthew Henry · Complete Commentary",
      "Matthew Henry · Concise Commentary",
      "Jamieson–Fausset–Brown (1871)",
      "Scofield Reference Notes (1917)",
      "John Lightfoot · Talmud and Hebraica",
      "John Calvin · Commentaries",
      "Geneva Bible Notes (1599)",
      "John Gill · Exposition of the Entire Bible",
      "Translators Amalgamated Greek New Testament",
      // Bibliographical titles and source edition labels from Sefaria.
      'Tafsir Rasag',
      'Tafsir al-Torah bi-al-Arabiya, Paris, 1893',
      'Tov haLevanon',
      'Chovat Halevavot, Warsaw 1875',
      'Kuzari',
      'Kitab al Khazari [jrb]',
      'Kuzari in Arabic, trans. Nabih Bashir, Al-Kamel Verlag, 2012 [ar]',
      'Minchat Kenaot',
      'Minhat Kenaot, Pressburg, 1838.',
      'Treatise on Logic',
      'Milot Higayon, Warsaw, 1928',
      'Yesod Mora VeSod HaTorah',
      'Yesod Mora; Hokhmat Yisra\'el, Jerusalem 1931',
      // Arabic titles, transliterations and stable edition identifiers.
      if (!storeBuild) ...{
        'كتاب الأصل · Kitāb al-Aṣl',
        'OpenITI · 0189MuhammadShaybani.Asl.Sham19Y0014285-ara1.mARkdown',
        'الأم · al-Umm',
        'OpenITI · 0204Shafici.Umm.JK000147-ara1',
        'غريب الحديث · Ġarīb al-ḥadīṯ',
        'OpenITI · 0224QasimIbnSallam.GharibHadith.JK000718-ara1',
        'الرد على النصارى · al-Radd ʿalā l-Naṣārā',
        'OpenITI · 0246QasimRassi.RaddCalaNasara.Zaydiyya0000075BK5-ara1',
      },
      'السياسة · al-Siyāsa',
      'OpenITI · 0428IbnSina.Siyasa.JK001313-ara1',
      'التعليقات · al-Taʿlīqāt',
      'OpenITI · 0428IbnSina.Tacliqat.Rafed0001723-ara1',
      'الشفاء، الإلهيات · al-Šifāʾ, al-Ilāhiyyāt',
      'OpenITI · 0428IbnSina.ShifaIlahiyyat.MP001-ara1',
      'الشفاء، المنطق · al-Šifāʾ, al-Manṭiq (نقص وتكرار)',
      'OpenITI · 0428IbnSina.ShifaMantiq.JK010704-ara1.completed',
      'معيار العلم · Miʿyār al-ʿilm',
      'OpenITI · 0505Ghazali.MicyarCilm.JK010716-ara1',
      'النجاة · al-Naǧāt',
      'OpenITI · 0428IbnSina.Najat.MP002-ara1',
      'الرسالة · al-Risāla',
      'OpenITI · 0386IbnAbiZaydQayrawani.Risala.Shamela0011373-ara1',
      'الإشارات والتنبيهات · al-Išārāt wa-l-tanbīhāt (BK1)',
      'OpenITI · 0428IbnSina.IsharatWaTanbihat.JK001037BK1-ara1',
      'تهافت الفلاسفة · Tahāfut al-falāsifa',
      'OpenITI · 0505Ghazali.Tahafut.Shamela0011055-ara1',
      'أصول السرخسي · Uṣūl al-Saraḫsī',
      'OpenITI · 0483IbnAhmadSarakhsi.Usul.Shamela0006301-ara1',
      'الهداية في شرح بداية المبتدي · al-Hidāya',
      'OpenITI · 0593BurhanDinFarghaniMarghinani.HidayaFiSharhBidaya.Shamela0011820-ara1',
      'النهاية · al-Nihāya',
      'OpenITI · 0460ShaykhTusi.Nihaya.Shia000041-ara1',
      'المستصفى · al-Mustaṣfā',
      'OpenITI · 0505Ghazali.Mustasfa.Shamela0005459-ara1',
      'شرائع الإسلام · Šarāʾiʿ al-Islām',
      'OpenITI · 0676IbnHasanMuhaqqiqHilli.SharaicIslam.Shia000057Vols-ara1',
      'كتاب الفهرست · Kitāb al-Fihrist',
      'OpenITI · 0385IbnNadim.Fihrist.GRAR000030-ara1',
      'مختصر القدوري · Muḫtaṣar al-Qudūrī',
      'OpenITI · 0428AbuHusaynQuduri.Mukhtasar.Sham19Y0124336-ara1',
      'بداية المجتهد ونهاية المقتصد · Bidāyat al-muǧtahid wa-nihāyat al-muqtaṣid',
      'OpenITI · 0595IbnRushdHafid.BidayatMujtahid.Shamela0021739-ara1',
      'عمدة الفقه · ʿUmdat al-fiqh',
      'OpenITI · 0620IbnQudamaMaqdisi.CumdatFiqh.Shamela0011315-ara1',
      'منهاج الطالبين · Minhāǧ al-ṭālibīn',
      'OpenITI · 0676Nawawi.MinhajTalibin.Shamela0012096-ara1',
      'الحكمة المتعالية في الأسفار العقلية الأربعة · al-Ḥikma al-mutaʿāliya fī l-asfār al-ʿaqliyya al-arbaʿa',
      'OpenITI · 1050SadrDinShirazi.HikmaMutacaliya.Shia004695Vols-ara1',
      'المبدأ والمعاد · al-Mabdaʾ wa-l-maʿād',
      'OpenITI · 1050SadrDinShirazi.MabdaWaMacad.Shia004704-ara1',
      'كتاب المشاعر · Kitāb al-Mašāʿir',
      'OpenITI · 1050SadrDinShirazi.Mashacir.Shia004705-ara1',
      'الجوهر الكلي شرح عمدة المصلي · al-Ǧawhar al-kullī šarḥ ʿUmdat al-muṣallī',
      'OpenITI · 1143CabdGhaniNabulusi.JawharKulli.ShamAY0036552-ara1',
      'كشف النور · Kašf al-nūr',
      'OpenITI · 1143CabdGhaniNabulusi.KashfNur.Shia004516-ara1',
      'تعطير الأنام في تعبير المنام · Taʿṭīr al-anām fī taʿbīr al-manām',
      'OpenITI · 1143CabdGhaniNabulusi.TactirAnam.Shamela0001217-ara1',
    };
    final told = {
      for (final e in catalogue)
        if (e.info() case final i) ...[i.title, ?i.edition],
    };
    for (final lang in _translations) {
      expect(
        told.difference({...lang.titles.keys, ...same}),
        isEmpty,
        reason: 'without ${lang.name}',
      );
      expect(
        {...lang.titles.keys, ...same}.difference(told),
        isEmpty,
        reason: 'unused in ${lang.name}',
      );
    }
    appLanguage = 'de';
    expect(trTitle('Latin dictionary'), 'Lateinisches Wörterbuch');
    // Somebody's own text.
    expect(trTitle('My notes, in French'), 'My notes, in French');
    appLanguage = 'fr';
    expect(trTitle('Latin dictionary'), 'Dictionnaire latin');
    expect(trTitle('My notes, in French'), 'My notes, in French');
  });

  test('the packages still say what is translated', () async {
    // ShownInfo.shownEdition translates these labels from generated rows.
    // _code intentionally excludes generated sources and translation tables.
    final editions = <String>{
      for (final collection in collections)
        if (collection.id.startsWith('vetera-commentaries-') ||
            collection.id.startsWith('vetera-library-'))
          for (final work in await worksOf(collection)) ?work.edition,
    };
    expect(editions, isNotEmpty);
    for (final lang in _translations) {
      expect(editions.difference(lang.messages.keys.toSet()), isEmpty, reason: lang.name);
    }
    final said = [
      ...editions,
      for (final p in ['core', 'import', 'tools', 'translate', 'analysis'])
        ..._code('../packages/folio_$p/lib'),
      // Native model configuration errors are shared with CrispOffice.
      File('../packages/crisp_language/lib/src/crispnlp_native.dart').readAsStringSync(),
      ..._code('lib'),
    ].join('\n').replaceAll(r'\', '');
    for (final lang in _translations) {
      expect(
        [
          for (final key in lang.messages.keys)
            for (final part in key.replaceFirst('Bad state: ', '').split(_place))
              if (part.length > 3 &&
                  !said.contains(part.replaceFirst(RegExp('^: '), '')) &&
                  // Put together by the package.
                  !part.endsWith(' in query') &&
                  !part.endsWith(' set as an ordinary character') &&
                  part != 'Public Domain')
                part,
        ],
        isEmpty,
        reason: lang.name,
      );
    }
  });

  test('all terms of grammar are there in German and French', () {
    // The stems of Hebrew and Aramaic have the same names.
    final stem = RegExp(r'^[A-Z][a-z]+$|^(paal|nifal|piel|pual|hifil|hufal|hitpael)$');
    const codes = {
      'adj', 'adv', 'aux', 'conj', 'det', 'intj', 'name', 'num', 'prep', 'pron', 'ptcl', 'verb', //
    };
    for (final lang in _translations) {
      final missing = <String>{};
      for (final file in ['morphology', 'universal']) {
        final code = File('../packages/folio_core/lib/src/$file.dart').readAsStringSync();
        for (final m in RegExp(r"': (?:\()?'([^'$]+)'").allMatches(code)) {
          final term = m[1]!;
          if (!stem.hasMatch(term) && !codes.contains(term) && !lang.grammar.containsKey(term)) {
            missing.add(term);
          }
        }
      }
      expect(missing, isEmpty, reason: lang.name);
    }
    appLanguage = 'de';
    expect(
      trGrammar(explainMorphology('V-PEI-3S', 'grc')!),
      'Verb, Präsens Medium oder Passiv Indikativ, 3. Person Singular',
    );
    expect(
      trGrammar(explainMorphology('Vqw3ms', 'hbo')!),
      'Verb, Qal Imperfectum consecutivum, 3. Person Maskulinum Singular',
    );
    appLanguage = 'fr';
    expect(
      trGrammar(explainMorphology('V-PEI-3S', 'grc')!),
      'verbe, présent moyen ou passif indicatif, 3e personne singulier',
    );
    expect(
      trGrammar(explainMorphology('Vqw3ms', 'hbo')!),
      'verbe, Qal inaccompli consécutif, 3e personne masculin singulier',
    );
  });

  test('messages of the packages are found with what stands in them', () {
    expect(trMessage('host.org: error 401'), 'host.org: error 401');
    appLanguage = 'de';
    expect(trMessage('host.org: error 401'), 'host.org: Fehler 401');
    expect(
      trMessage('host.org did not answer. It asks to wait for 5 minutes'),
      'host.org hat nicht geantwortet. Bitte 5 Minuten warten',
    );
    expect(trMessage('nobody has translated this'), 'nobody has translated this');
    appLanguage = 'fr';
    expect(trMessage('host.org: error 401'), 'host.org : erreur 401');
    expect(
      trMessage('host.org did not answer. It asks to wait for 5 minutes'),
      'host.org n’a pas répondu. Veuillez patienter 5 minutes',
    );
    expect(trMessage('nobody has translated this'), 'nobody has translated this');
  });

  test('places and numbers are written as in German and French', () {
    appLanguage = 'de';
    expect(shownRef('JHN.1.1-JHN.1.18', 'bible'), 'Johannes 1,1–18');
    expect(grouped(1234567), '1.234.567');
    expect(decimal('1.5 MB'), '1,5 MB');
    appLanguage = 'fr';
    expect(shownRef('JHN.1.1-JHN.1.18', 'bible'), 'Jean 1,1–18');
    expect(grouped(1234567), '1\u202F234\u202F567');
    expect(decimal('1.5 MB'), '1,5 MB');
    expect(languageFor(const [Locale('es'), Locale('de', 'AT'), Locale('en')]), 'de');
    expect(languageFor(const [Locale('es'), Locale('fr', 'CA'), Locale('en')]), 'fr');
    expect(languageFor(const [Locale('es')]), 'en');
  });

  testWidgets('the app changes its language at once and keeps it', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = MemoryStorage();
    final shelf = await shelfWith([greek()], storage: storage);
    await tester.pumpWidget(FolioApp(shelf: shelf));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    shelf.readers = ['de'];
    await choose(tester, 'Add a language', 'Italian');
    expect(shelf.readers, ['de', 'it']);
    expect(find.text('German, first'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove').first);
    await tester.pumpAndSettle();
    expect(find.text('Italian'), findsOneWidget);
    expect(find.byTooltip('Remove'), findsNothing);
    await choose(tester, 'Language of the app', 'Deutsch');
    expect(find.text('Sprache der App'), findsOneWidget);
    expect(find.text('Texte'), findsOneWidget);
    expect(find.text('Text size'), findsNothing);
    final again = await shelfWith([], storage: storage);
    expect(again.language, 'de');
    expect(appLanguage, 'de');

    await choose(tester, 'Sprache der App', 'Français');
    expect(find.text('Langue de l’application'), findsOneWidget);
    expect(find.text('Textes'), findsOneWidget);
    expect(find.text('Sprache der App'), findsNothing);
    final againFr = await shelfWith([], storage: storage);
    expect(againFr.language, 'fr');
    expect(appLanguage, 'fr');
  });

  test('FolioWords scopes translations, pluralisation, and LocalizationsDelegate', () async {
    appLanguage = 'en';
    const en = FolioWords('en');
    const de = FolioWords('de');
    const fr = FolioWords('fr');

    expect(en.tr('Settings'), 'Settings');
    expect(de.tr('Settings'), 'Einstellungen');
    expect(fr.tr('Settings'), 'Paramètres');
    expect(en.plural(1, '1 place', '{0} places'), '1 place');
    expect(en.plural(1200, '1 place', '{0} places'), '1,200 places');
    expect(de.plural(1, '1 place', '{0} places'), '1 Stelle');
    expect(de.plural(1200, '1 place', '{0} places'), '1.200 Stellen');
    expect(fr.plural(1, '1 place', '{0} places'), '1 passage');
    expect(fr.plural(1200, '1 place', '{0} places'), '1\u202F200 passages');
    expect(de.decimal('1.5 MB'), '1,5 MB');
    expect(fr.decimal('1.5 MB'), '1,5 MB');

    expect(FolioWords.delegate.isSupported(const Locale('en')), isTrue);
    expect(FolioWords.delegate.isSupported(const Locale('de')), isTrue);
    expect(FolioWords.delegate.isSupported(const Locale('fr')), isTrue);
    expect(FolioWords.delegate.isSupported(const Locale('es')), isFalse);
    final loaded = await FolioWords.delegate.load(const Locale('fr'));
    expect(loaded.language, 'fr');
  });
}
