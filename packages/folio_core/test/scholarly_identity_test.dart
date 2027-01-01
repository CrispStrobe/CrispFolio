import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _pack(
  String id,
  String title, {
  String? author,
  String language = 'en',
  String? translator,
  String references = 'plain',
}) => PackInfo(
  id: id,
  title: title,
  author: author,
  language: language,
  translator: translator,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test',
  source: 'test',
  references: references,
);

void main() {
  test('SCH-04 computes stable four-level IDs across languages, scripts, and translators', () {
    final jrbGuide = ScholarlyIdentity.fromPackInfo(
      _pack('guide-jrb-munk', 'דלאלה אלחאירין', author: 'מוסי בן מימון', language: 'jrb'),
    );
    final heGuide = ScholarlyIdentity.fromPackInfo(
      _pack(
        'guide-he-tibbon',
        'מורה נבוכים',
        author: 'רמב״ם',
        language: 'he',
        translator: 'Samuel ibn Tibbon',
      ),
    );
    final enGuide = ScholarlyIdentity.fromPackInfo(
      _pack(
        'guide-en-friedlander',
        'The Guide for the Perplexed',
        author: 'Moses Maimonides',
        language: 'en',
        translator: 'Michael Friedländer',
      ),
    );

    // Author ID and Work ID are identical across Judaeo-Arabic, Hebrew, and English!
    expect(jrbGuide.authorId, 'author:maimonides');
    expect(heGuide.authorId, 'author:maimonides');
    expect(enGuide.authorId, 'author:maimonides');
    expect(jrbGuide.workId, 'work:maimonides/guide-for-the-perplexed');
    expect(heGuide.workId, 'work:maimonides/guide-for-the-perplexed');
    expect(enGuide.workId, 'work:maimonides/guide-for-the-perplexed');

    // Translation IDs distinguish original Judaeo-Arabic from named Hebrew and English translations.
    expect(jrbGuide.translationId, 'translation:maimonides/guide-for-the-perplexed:jrb:original');
    expect(
      heGuide.translationId,
      'translation:maimonides/guide-for-the-perplexed:he:samuel-ibn-tibbon',
    );
    expect(
      enGuide.translationId,
      'translation:maimonides/guide-for-the-perplexed:en:michael-friedlander',
    );

    // Edition IDs stay exact and distinct.
    expect(jrbGuide.editionId, 'guide-jrb-munk');
    expect(heGuide.editionId, 'guide-he-tibbon');
    expect(enGuide.editionId, 'guide-en-friedlander');

    final json = heGuide.toJson();
    expect(json['authorId'], 'author:maimonides');
    expect(json['workId'], 'work:maimonides/guide-for-the-perplexed');
    expect(json['translator'], 'Samuel ibn Tibbon');
  });

  test('the 1520 Dux OCR packs share the Guide authority and retain their copy IDs', () {
    final copies = ['bamberg', 'munich-sample', 'regensburg-sample'];
    final editions = [
      for (final copy in copies)
        ScholarlyIdentity.fromPackInfo(
          _pack(
            'maimonides-dux-1520-$copy',
            'Dux seu Director dubitantium aut perplexorum',
            author: 'Moses Maimonides',
            language: 'la',
          ),
        ),
    ];
    expect(editions.map((e) => e.workId).toSet(), {'work:maimonides/guide-for-the-perplexed'});
    expect(editions.map((e) => e.editionId), copies.map((copy) => 'maimonides-dux-1520-$copy'));
  });

  test(
    'SCH-04 cross-script lookup resolves Arabic, Judaeo-Arabic, Hebrew, Greek, Latin, and Sanskrit',
    () {
      expect(lookupScholarlyAuthor('أرسطو')?.id, 'author:aristotle');
      expect(lookupScholarlyAuthor('Ἀριστοτέλης')?.id, 'author:aristotle');
      expect(lookupScholarlyAuthor('אריסטו')?.id, 'author:aristotle');
      expect(lookupScholarlyAuthor('ابن سينا')?.id, 'author:ibn-sina');
      expect(lookupScholarlyAuthor('Avicenna')?.id, 'author:ibn-sina');
      expect(lookupScholarlyAuthor('אבן רשד')?.id, 'author:ibn-rushd');
      expect(lookupScholarlyAuthor('शङ्कर')?.id, 'author:shankara');
      expect(lookupScholarlyAuthor('अश्वघोष')?.id, 'author:asvaghosa');

      expect(lookupScholarlyWork('دلالة الحائرين')?.id, 'work:maimonides/guide-for-the-perplexed');
      expect(lookupScholarlyWork('דלאלה אלחאירין')?.id, 'work:maimonides/guide-for-the-perplexed');
      expect(lookupScholarlyWork('מורה נבוכים')?.id, 'work:maimonides/guide-for-the-perplexed');
      expect(lookupScholarlyWork('Πολιτεία')?.id, 'work:plato/republic');
      expect(lookupScholarlyWork('كتاب الشفاء')?.id, 'work:ibn-sina/kitab-al-shifa');
      expect(lookupScholarlyWork('योगसूत्र')?.id, 'work:patanjali/yogasutra');
      expect(lookupScholarlyWork('बुद्धचरित')?.id, 'work:asvaghosa/buddhacarita');

      expect(
        allWorkSearchVariants('Maimonides', 'Guide for the Perplexed'),
        containsAll(['guide for the perplexed', 'מורה נבוכים', 'دلالة الحائرين']),
      );
    },
  );

  test('SCH-04 refuses to auto-merge bare shared short author names', () {
    for (final bare in [
      'Gregory',
      'John',
      'Dionysius',
      'Hilary',
      'Fulgentius',
      'Victor',
      'Paulinus',
      'Remigius',
      'Ibn Ezra',
      'Ibn Tibbon',
      'Thomas',
      'William',
    ]) {
      expect(isAmbiguousShortAuthorName(bare), isTrue, reason: bare);
      expect(lookupScholarlyAuthor(bare), isNull, reason: bare);
    }

    final bareThomas = ScholarlyIdentity.fromPackInfo(
      _pack('unknown-thomas', 'Sermones', author: 'Thomas', language: 'la'),
    );
    expect(bareThomas.ambiguousAuthor, isTrue);
    expect(bareThomas.authorRecord, isNull);
    expect(bareThomas.authorId, isNot('author:thomas-aquinas'));

    final aquinas = ScholarlyIdentity.fromPackInfo(
      _pack('st-1', 'Summa theologiae', author: 'Thomas Aquinas', language: 'la'),
    );
    expect(aquinas.ambiguousAuthor, isFalse);
    expect(aquinas.authorId, 'author:thomas-aquinas');
  });

  test('SCH-04 audits authors.dart and canonical registry for shared short-name collisions', () {
    // 1. Curated canonicalScholarlyAuthors itself contains zero ambiguous short aliases.
    final canonicalAliasMap = {
      for (final a in canonicalScholarlyAuthors) a.preferredName: a.aliases,
    };
    expect(auditAuthorAliasesForSharedShortNames(canonicalAliasMap), isEmpty);

    // 2. Real production alias table in authors.dart contains zero bare ambiguous short names.
    final prodViolations = auditAuthorAliasesForSharedShortNames(knownAuthorAliasTable);
    expect(
      prodViolations,
      isEmpty,
      reason: 'Bare ambiguous short author aliases found in authors.dart: $prodViolations',
    );
  });

  test(
    'SCH-04 expanded registry covers 54+ authors and 77+ works across Syriac, Arabic, Persian, Hebrew, Sanskrit, and European traditions',
    () {
      expect(canonicalScholarlyAuthors.length, greaterThanOrEqualTo(115));
      expect(canonicalScholarlyWorks.length, greaterThanOrEqualTo(175));
      // Every work must reference an existing canonical author ID.
      final authorIds = {for (final a in canonicalScholarlyAuthors) a.id};
      for (final w in canonicalScholarlyWorks) {
        expect(authorIds, contains(w.authorId), reason: 'Missing author ${w.authorId} for ${w.id}');
      }

      expect(lookupScholarlyAuthor('ܦܘܪܦܘܪܝܘܣ')?.id, 'author:porphyry');
      expect(lookupScholarlyAuthor('ܒܪ ܥܒܪܝܐ')?.id, 'author:bar-hebraeus');
      expect(lookupScholarlyAuthor('شهاب‌الدین سهروردی')?.id, 'author:suhrawardi');
      expect(lookupScholarlyAuthor('ملاصدرا')?.id, 'author:mulla-sadra');
      expect(lookupScholarlyAuthor('רלב״ג')?.id, 'author:gersonides');
      expect(lookupScholarlyAuthor('חסדאי קרשקש')?.id, 'author:hasdai-crescas');
      expect(lookupScholarlyAuthor('Nikolaus von Kues')?.id, 'author:nicholas-of-cusa');
      expect(lookupScholarlyAuthor('नागार्जुन')?.id, 'author:nagarjuna');
      expect(lookupScholarlyAuthor('धर्मकीर्ति')?.id, 'author:dharmakirti');
      expect(lookupScholarlyAuthor('الإسكندر الأفروديسي')?.id, 'author:alexander-of-aphrodisias');
      expect(lookupScholarlyAuthor('يحيى النحوي')?.id, 'author:john-philoponus');
      expect(lookupScholarlyAuthor('Σέξτος Ἐμπειρικός')?.id, 'author:sextus-empiricus');
      expect(lookupScholarlyAuthor('فخر الدين الرازي')?.id, 'author:fakhr-al-din-al-razi');
      expect(lookupScholarlyAuthor('نصیرالدین طوسی')?.id, 'author:nasir-al-din-al-tusi');
      expect(lookupScholarlyAuthor('दिङ्नाग')?.id, 'author:dignaga');
      expect(lookupScholarlyAuthor('Παρμενίδης')?.id, 'author:parmenides');
      expect(lookupScholarlyAuthor('Ἡράκλειτος')?.id, 'author:heraclitus');
      expect(lookupScholarlyAuthor('Ἐπίκουρος')?.id, 'author:epicurus');
      expect(lookupScholarlyAuthor('Jean Scot Érigène')?.id, 'author:john-scottus-eriugena');
      expect(lookupScholarlyAuthor('भर्तृहरि')?.id, 'author:bhartrhari');
      expect(lookupScholarlyAuthor('रामानुज')?.id, 'author:ramanuja');
      expect(lookupScholarlyAuthor('إدموند هوسرل')?.id, 'author:edmund-husserl');
      expect(lookupScholarlyAuthor('Χρύσιππος')?.id, 'author:chrysippus');
      expect(lookupScholarlyAuthor('Ἀλκίνοος')?.id, 'author:alcinous');
      expect(lookupScholarlyAuthor('Marsile Ficin')?.id, 'author:marsilio-ficino');
      expect(lookupScholarlyAuthor('Jean Pic de la Mirandole')?.id, 'author:pico-della-mirandola');
      expect(lookupScholarlyAuthor('غوتلوب فريغه')?.id, 'author:gottlob-frege');
      expect(lookupScholarlyAuthor('Hans-Georg Gadamer')?.id, 'author:hans-georg-gadamer');
      expect(lookupScholarlyAuthor('Robertus Lincolniensis')?.id, 'author:robert-grosseteste');
      expect(lookupScholarlyAuthor('لودفيغ فيتغنشتاين')?.id, 'author:ludwig-wittgenstein');
      expect(lookupScholarlyAuthor('مارتن هايدغر')?.id, 'author:martin-heidegger');
      expect(lookupScholarlyAuthor('קרל פופר')?.id, 'author:karl-popper');
      expect(lookupScholarlyAuthor('ג׳ון רולס')?.id, 'author:john-rawls');
      expect(lookupScholarlyAuthor('Μάξιμος ὁ Ὁμολογητής')?.id, 'author:maximus-confessor');
      expect(lookupScholarlyAuthor('جان بول سارتر')?.id, 'author:sartre');
      expect(lookupScholarlyAuthor('חנה ארנדט')?.id, 'author:arendt');
      expect(lookupScholarlyAuthor('يورغن هابرماس')?.id, 'author:habermas');
      expect(lookupScholarlyAuthor('جاك دريدا')?.id, 'author:derrida');
      expect(lookupScholarlyAuthor('Γρηγόριος Παλαμᾶς')?.id, 'author:gregory-palamas');
      expect(lookupScholarlyAuthor('Johannes Tauler')?.id, 'author:johannes-tauler');
      expect(lookupScholarlyAuthor('Heinrich Seuse')?.id, 'author:heinrich-seuse');
      expect(lookupScholarlyAuthor('Giordano Bruno')?.id, 'author:giordano-bruno');
      expect(lookupScholarlyAuthor('עמנואל לוינס')?.id, 'author:emmanuel-levinas');
      expect(lookupScholarlyAuthor('Ioannes Buridanus')?.id, 'author:jean-buridan');
      expect(lookupScholarlyAuthor('Hugo Grotius')?.id, 'author:hugo-grotius');
      expect(lookupScholarlyAuthor('جون ستيوارت ميل')?.id, 'author:john-stuart-mill');
      expect(lookupScholarlyAuthor('Charles Sanders Peirce')?.id, 'author:charles-sanders-peirce');
      expect(lookupScholarlyAuthor('שאול קריפקה')?.id, 'author:saul-kripke');

      expect(lookupScholarlyWork('ܐܝܣܐܓܘܓܐ')?.id, 'work:porphyry/isagoge');
      expect(lookupScholarlyWork('إيساغوجي')?.id, 'work:porphyry/isagoge');
      expect(lookupScholarlyWork('ܚܐܘܬ ܚܟܡܬܐ')?.id, 'work:bar-hebraeus/cream-of-wisdom');
      expect(lookupScholarlyWork('אור השם')?.id, 'work:hasdai-crescas/or-hashem');
      expect(lookupScholarlyWork('מקור חיים')?.id, 'work:solomon-ibn-gabirol/fons-vitae');
      expect(lookupScholarlyWork('מלות ההגיון')?.id, 'work:maimonides/millot-ha-higgayon');
      expect(lookupScholarlyWork('שמונה פרקים')?.id, 'work:maimonides/eight-chapters');
      expect(lookupScholarlyWork('كتاب الشعر')?.id, 'work:aristotle/poetics');
      expect(
        lookupScholarlyWork('الكون والفساد')?.id,
        'work:aristotle/de-generatione-et-corruptione',
      );
      expect(lookupScholarlyWork('تهذيب الأخلاق')?.id, 'work:miskawayh/tahdhib-al-akhlaq');
      expect(lookupScholarlyWork('اخلاق ناصری')?.id, 'work:nasir-al-din-al-tusi/akhlaq-i-nasiri');
      expect(lookupScholarlyWork('प्रमाणसमुच्चय')?.id, 'work:dignaga/pramanasamuccaya');
      expect(lookupScholarlyWork('मूलमध्यमककारिका')?.id, 'work:nagarjuna/mulamadhyamakakarika');
      expect(
        lookupScholarlyWork('Critique of Pure Reason')?.id,
        'work:kant/kritik-der-reinen-vernunft',
      );
      expect(lookupScholarlyWork('Science of Logic')?.id, 'work:hegel/wissenschaft-der-logik');
      expect(lookupScholarlyWork('Essais de Théodicée')?.id, 'work:leibniz/theodicee');
      expect(lookupScholarlyWork('Periphyseon')?.id, 'work:john-scottus-eriugena/periphyseon');
      expect(lookupScholarlyWork('वाक्यपदीय')?.id, 'work:bhartrhari/vakyapadiya');
      expect(lookupScholarlyWork('श्रीभाष्य')?.id, 'work:ramanuja/sribhashya');
      expect(lookupScholarlyWork('المستصفى')?.id, 'work:al-ghazali/al-mustasfa');
      expect(lookupScholarlyWork('Διδασκαλικός')?.id, 'work:alcinous/didaskalikos');
      expect(
        lookupScholarlyWork('Theologia Platonica')?.id,
        'work:marsilio-ficino/theologia-platonica',
      );
      expect(
        lookupScholarlyWork('Oratio de hominis dignitate')?.id,
        'work:pico-della-mirandola/oratio-de-hominis-dignitate',
      );
      expect(
        lookupScholarlyWork('Über Sinn und Bedeutung')?.id,
        'work:gottlob-frege/uber-sinn-und-bedeutung',
      );
      expect(
        lookupScholarlyWork('Grundlinien der Philosophie des Rechts')?.id,
        'work:hegel/philosophy-of-right',
      );
      expect(lookupScholarlyWork('De luce')?.id, 'work:robert-grosseteste/de-luce');
      expect(lookupScholarlyWork('Sic et Non')?.id, 'work:peter-abelard/sic-et-non');
      expect(lookupScholarlyWork('تدبير المتوحد')?.id, 'work:ibn-bajja/tadbir-al-mutawahhid');
      expect(
        lookupScholarlyWork('Philosophical Investigations')?.id,
        'work:ludwig-wittgenstein/philosophical-investigations',
      );
      expect(lookupScholarlyWork('Sein und Zeit')?.id, 'work:martin-heidegger/sein-und-zeit');
      expect(
        lookupScholarlyWork('Wahrheit und Methode')?.id,
        'work:hans-georg-gadamer/wahrheit-und-methode',
      );
      expect(lookupScholarlyWork('A Theory of Justice')?.id, 'work:john-rawls/a-theory-of-justice');
      expect(lookupScholarlyWork('Ambigua ad Iohannem')?.id, 'work:maximus-confessor/ambigua');
      expect(lookupScholarlyWork('Novum Organum')?.id, 'work:francis-bacon/novum-organum');
      expect(lookupScholarlyWork('De servo arbitrio')?.id, 'work:martin-luther/de-servo-arbitrio');
      expect(lookupScholarlyWork('L’Être et le Néant')?.id, 'work:sartre/etre-et-neant');
      expect(lookupScholarlyWork('The Human Condition')?.id, 'work:arendt/human-condition');
      expect(lookupScholarlyWork('De la grammatologie')?.id, 'work:derrida/de-la-grammatologie');
      expect(
        lookupScholarlyWork('Buch der göttlichen Tröstung')?.id,
        'work:meister-eckhart/buch-der-goettlichen-troestung',
      );
      expect(lookupScholarlyWork('De coniecturis')?.id, 'work:nicholas-of-cusa/de-coniecturis');
      expect(lookupScholarlyWork('De visione Dei')?.id, 'work:nicholas-of-cusa/de-visione-dei');
      expect(lookupScholarlyWork('Idiota de mente')?.id, 'work:nicholas-of-cusa/idiota-de-mente');
      expect(
        lookupScholarlyWork('Trialogus de possest')?.id,
        'work:nicholas-of-cusa/trialogus-de-possest',
      );
      expect(lookupScholarlyWork('De li non aliud')?.id, 'work:nicholas-of-cusa/de-li-non-aliud');
      expect(
        lookupScholarlyWork('Apologia doctae ignorantiae')?.id,
        'work:nicholas-of-cusa/apologia-doctae-ignorantiae',
      );
      expect(lookupScholarlyWork('Τριάδες')?.id, 'work:gregory-palamas/triads');
      expect(
        lookupScholarlyWork('De la causa, principio et uno')?.id,
        'work:giordano-bruno/de-la-causa',
      );
      expect(
        lookupScholarlyWork('Totalité et Infini')?.id,
        'work:emmanuel-levinas/totalite-et-infini',
      );
      expect(lookupScholarlyWork('Sophistici Elenchi')?.id, 'work:aristotle/sophistici-elenchi');
      expect(lookupScholarlyWork('Εὐθύφρων')?.id, 'work:plato/euthyphro');
      expect(lookupScholarlyWork('Topica', author: 'Cicero')?.id, 'work:cicero/topica');
      expect(
        lookupScholarlyWork('Quaestiones in Physicam')?.id,
        'work:jean-buridan/quaestiones-in-physicam',
      );
      expect(
        lookupScholarlyWork('De iure belli ac pacis')?.id,
        'work:hugo-grotius/de-iure-belli-ac-pacis',
      );
      expect(
        lookupScholarlyWork('Discours de la méthode')?.id,
        'work:descartes/discours-de-la-methode',
      );
      expect(
        lookupScholarlyWork('Two Treatises of Government')?.id,
        'work:john-locke/two-treatises-of-government',
      );
      expect(lookupScholarlyWork('On Liberty')?.id, 'work:john-stuart-mill/on-liberty');
      expect(
        lookupScholarlyWork('Collected Papers')?.id,
        'work:charles-sanders-peirce/collected-papers',
      );
      expect(
        lookupScholarlyWork('Naming and Necessity')?.id,
        'work:saul-kripke/naming-and-necessity',
      );

      final authorsTsv = exportScholarlyAuthorsTsv(canonicalScholarlyAuthors);
      expect(
        authorsTsv,
        startsWith('author_id\tpreferred_name\tfloruit\taliases\tscript_variants\texternal_ids\n'),
      );
      expect(authorsTsv, contains('author:john-scottus-eriugena\tJohn Scottus Eriugena\t'));
      expect(authorsTsv, contains('author:gottlob-frege\tGottlob Frege\t'));
      expect(authorsTsv, contains('author:robert-grosseteste\tRobert Grosseteste\t'));
      final authorsMd = exportScholarlyAuthorsMarkdown(canonicalScholarlyAuthors);
      expect(authorsMd, contains('# Canonical Scholarly Authors ('));
      expect(authorsMd, contains('`author:maximus-confessor`'));

      final worksTsv = exportScholarlyWorksTsv(canonicalScholarlyWorks);
      expect(
        worksTsv,
        startsWith('work_id\tauthor_id\tpreferred_title\toriginal_language\ttitle_variants\n'),
      );
      expect(worksTsv, contains('work:bhartrhari/vakyapadiya\tauthor:bhartrhari\t'));
      expect(worksTsv, contains('work:alcinous/didaskalikos\tauthor:alcinous\t'));
      expect(worksTsv, contains('work:martin-heidegger/sein-und-zeit\tauthor:martin-heidegger\t'));
      final worksMd = exportScholarlyWorksMarkdown(canonicalScholarlyWorks);
      expect(worksMd, contains('# Canonical Scholarly Works ('));
      expect(worksMd, contains('`work:derrida/de-la-grammatologie`'));
    },
  );
}
