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
  setUpAll(ensureTerminologyLoaded);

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

  test('real jrb tags preserve source script and rank direct spelling over conversion', () {
    final terms = TerminologyConcordance();
    final concept = terms.lookup('intellectus agens').single;
    final result = terms.extractAttestations([
      _pack('guide', 'Guide', 'jrb-Hebr', '2.4', 'פי אלעקל אלפעאל ואלנבוה'),
    ], concept).single;
    expect(result.language, 'jrb-Hebr');
    expect(result.matchedForm, 'אלעקל אלפעאל');
    expect(result.note, isEmpty);
    terms.addAttestation(result);
    expect(terms.attestationsFor(concept.id, language: 'jrb'), [result]);
    expect(terms.attestationsFor(concept.id, language: 'ar'), isEmpty);
  });

  test('unlisted script variants are candidates and retain their actual source spelling', () {
    final terms = TerminologyConcordance();
    final concept = terms.lookup('causa prima').single;
    final result = terms.extractAttestations([
      _pack('cause', 'Cause', 'jrb', '7', 'אלסבב אלאול'),
    ], concept).single;
    expect(result.matchedForm, 'אלסבב אלאול');
    expect(result.status, TermReviewStatus.candidate);
    expect(result.note, contains('script key'));
  });

  test('match whole words and keep late pointed forms in their source excerpt', () {
    final terms = TerminologyConcordance();
    final concept = terms.lookup('intellectus agens').single;
    const source = 'Intelléctus  AGĒNS';
    final passage = "${'📚 scholium ' * 60}($source), ${'de anima ' * 60}";
    final matches = terms.extractAttestations([
      _pack('prefix', 'A', 'lat', '1', 'praeintellectus agens'),
      _pack('suffix', 'B', 'la', '2', 'intellectus agensque'),
      _pack('stop', 'C', 'la', '3', 'Intellectus. Agens'),
      _pack('actual', 'D', 'la', '4', passage),
    ], concept);
    final hit = matches.single;
    expect(hit.editionId, 'actual');
    expect(hit.matchedForm, source);
    expect(hit.passageExcerpt, contains(source));
    expect(hit.passageExcerpt, startsWith('…'));
    expect(hit.passageExcerpt, endsWith('…'));
    expect(hit.passageExcerpt.runes, isNot(contains(0xfffd)));
    expect(hit.passageExcerpt.length, lessThanOrEqualTo(242));
  });

  test('expanded SCH-03 lexicon covers 24 concepts across Arabic, Hebrew, Greek and Latin', () {
    final concordance = TerminologyConcordance();
    expect(concordance.concepts.length, greaterThanOrEqualTo(24));
    expect(concordance.concepts.map((c) => c.id).toSet().length, concordance.concepts.length);
    for (final c in concordance.concepts) {
      expect(c.expressions.length, greaterThanOrEqualTo(4), reason: 'Concept ${c.id}');
    }

    final checks = <String, String>{
      'واجب الوجود': 'necessary-existent',
      'מחויב המציאות': 'necessary-existent',
      'necesse esse': 'necessary-existent',
      'possibile esse': 'possible-existent',
      'esse': 'being-existence',
      'המציאות': 'being-existence',
      'quidditas': 'essence-quiddity',
      'الماهية': 'essence-quiddity',
      'οὐσία': 'substance',
      'الجوهر': 'substance',
      'accidens': 'accident',
      'πρώτη ὕλη': 'prime-matter',
      'unitas': 'unity-oneness',
      'האחדות': 'unity-oneness',
      'philosophia prima': 'first-philosophy',
      'الفلسفة الأولى': 'first-philosophy',
      'εἶδος': 'form-hylomorphism',
      'forma substantialis': 'form-hylomorphism',
      'ἐνέργεια': 'actuality-entelechy',
      'بالفعل': 'actuality-entelechy',
      'δύναμις': 'potentiality',
      'בכח': 'potentiality',
      'causa finalis': 'final-cause',
      'العلة الغائية': 'final-cause',
      'causa efficiens': 'efficient-cause',
      'ἀπόδειξις': 'demonstration-proof',
      'برهان': 'demonstration-proof',
      'מופת': 'demonstration-proof',
      'συλλογισμός': 'syllogism',
      'قياس': 'syllogism',
      'ψυχή': 'soul-psyche',
      'النفس الناطقة': 'rational-soul',
      'הנפש המדברת': 'rational-soul',
      'فيض': 'emanation-overflow',
      'שפע': 'emanation-overflow',
      'aeternitas mundi': 'eternity-of-world',
      'قدم العالم': 'eternity-of-world',
      'קדמות העולם': 'eternity-of-world',
      'attributa divina': 'divine-attributes',
      'صفات الله': 'divine-attributes',
    };
    for (final MapEntry(key: query, value: id) in checks.entries) {
      expect(
        concordance.lookup(query).map((c) => c.id),
        contains(id),
        reason: 'Expected $id for $query',
      );
    }
  });
  test('all-language SCH-03 registry covers 30 concepts across 11 languages and scripts', () {
    final concordance = TerminologyConcordance();
    expect(concordance.concepts.length, greaterThanOrEqualTo(30));
    expect(
      concordance.languages,
      containsAll(['ar', 'he', 'grc', 'la', 'fa', 'syc', 'sa', 'en', 'de', 'fr']),
    );
    expect(
      concordance.domains,
      containsAll(['Epistemology', 'Ethics', 'Logic', 'Metaphysics', 'Psychology']),
    );
    var sanskritCount = 0;
    for (final c in concordance.concepts) {
      final langs = {for (final e in c.expressions) e.language};
      expect(
        langs,
        containsAll(['ar', 'he', 'grc', 'la', 'fa', 'syc', 'en', 'de', 'fr']),
        reason: 'Concept ${c.id} missing one of the 9 core language families',
      );
      expect(
        c.expressions.any((e) => e.language == 'ar' && e.script == 'Hebr'),
        isTrue,
        reason: 'Concept ${c.id} missing Judaeo-Arabic (ar/Hebr)',
      );
      if (langs.contains('sa')) sanskritCount++;
    }
    expect(sanskritCount, greaterThanOrEqualTo(26));

    // Lookup works across Persian, Syriac, Sanskrit, English, German, French,
    // scholarly transliteration (with or without diacritics), and canonical concept IDs.
    final multiChecks = <String, String>{
      // Persian
      'عقل فعال': 'active-intellect',
      'واجب‌الوجود': 'necessary-existent',
      'حقیقت': 'truth-aletheia',
      'فضیلت': 'virtue-arete',
      'سعادت': 'happiness-eudaimonia',
      // Classical Syriac
      'ܗܘܢܐ ܥܒܘܕܐ': 'active-intellect',
      'ܐܘܣܝܐ': 'substance',
      'ܫܪܪܐ': 'truth-aletheia',
      'ܡܝܬܪܘܬܐ': 'virtue-arete',
      'ܟܐܢܘܬܐ': 'justice-dikaiosyne',
      // Sanskrit (Devanagari & IAST / folded transliteration)
      'आत्मन्': 'soul-psyche',
      'atman': 'soul-psyche',
      'सत्य': 'truth-aletheia',
      'satya': 'truth-aletheia',
      'धर्म': 'justice-dikaiosyne',
      'dharma': 'justice-dikaiosyne',
      'द्रव्य': 'substance',
      'प्रमाण': 'demonstration-proof',
      // English, German, French
      'necessary being': 'necessary-existent',
      'Notwendig Seiendes': 'necessary-existent',
      'être nécessaire': 'necessary-existent',
      'Tätiger Intellekt': 'active-intellect',
      'intellect agent': 'active-intellect',
      'Glückseligkeit': 'happiness-eudaimonia',
      'libre arbitre': 'free-will-choice',
      'Willensfreiheit': 'free-will-choice',
      // Transliterations & concept IDs
      'wajib al-wujud': 'necessary-existent',
      'active-intellect': 'active-intellect',
      'eudaimonia': 'happiness-eudaimonia',
      'aletheia': 'truth-aletheia',
    };
    for (final MapEntry(key: query, value: id) in multiChecks.entries) {
      expect(
        concordance.lookup(query).map((c) => c.id),
        contains(id),
        reason: 'Expected $id for $query',
      );
    }
  });

  test('conceptsInPassage and conceptsForWord detect concepts in reader passages and tokens', () {
    final concordance = TerminologyConcordance();

    final dePack = _pack(
      'kant-de',
      'Kritik',
      'de',
      '1',
      'Die Tugend und die Glückseligkeit stehen unter der Willensfreiheit.',
    );
    final deHits = concordance.conceptsInPassage(dePack, 0);
    expect(
      deHits.map((h) => h.concept.id),
      containsAll(['virtue-arete', 'happiness-eudaimonia', 'free-will-choice']),
    );
    expect(deHits.first.start, lessThan(deHits.last.start));

    final saPack = _pack('upanishad-sa', 'Upaniṣad', 'sa', '1', 'सत्य धर्म तथा आत्मन्');
    final saHits = concordance.conceptsInPassage(saPack, 0);
    expect(
      saHits.map((h) => h.concept.id),
      containsAll(['truth-aletheia', 'justice-dikaiosyne', 'soul-psyche']),
    );

    final grcWordHits = concordance.conceptsForWord('ἀληθείας', 'grc', lemma: 'ἀλήθεια');
    expect(grcWordHits.map((c) => c.id), contains('truth-aletheia'));

    final faWordHits = concordance.conceptsForWord('سعادت', 'fa');
    expect(faWordHits.map((c) => c.id), contains('happiness-eudaimonia'));

    final sycWordHits = concordance.conceptsForWord('ܫܪܪܐ', 'syc');
    expect(sycWordHits.map((c) => c.id), contains('truth-aletheia'));
  });

  test(
    'registry scales to 50 concepts with loci, lemma-aware detection, and compareTerminology',
    () {
      final concordance = TerminologyConcordance();
      expect(concordance.concepts.length, greaterThanOrEqualTo(50));
      expect(
        concordance.domains,
        containsAll([
          'Epistemology',
          'Ethics',
          'Logic',
          'Metaphysics',
          'Natural Philosophy',
          'Philosophical Theology',
          'Psychology',
        ]),
      );
      expect(concordance.lookup('prakriti').map((c) => c.id), contains('nature-physis'));
      expect(concordance.lookup('השגחה').map((c) => c.id), contains('providence-pronoia'));
      expect(
        concordance.lookup('Einbildungskraft').map((c) => c.id),
        contains('imagination-phantasia'),
      );
      final nature = concordance.lookup('nature-physis').single;
      expect(nature.loci, contains('Aristotle, Phys. II.1'));

      // Lemma-aware passage detection picks up inflected forms absent from surface variants.
      final grcB =
          PackBuilder(
              PackInfo(
                id: 'phys-grc',
                title: 'Physica',
                language: 'grc',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Bekker',
                source: 'test',
                references: 'numbers',
              ),
            )
            ..passage('1')
            ..token('ἀληθείας', after: ' ')
            ..token('καὶ', after: ' ')
            ..token('κινήσεσι')
            ..layer('lemma', ['ἀλήθεια', 'καί', 'κίνησις']);
      final grcPack = Pack.open(grcB.build());

      final hits = concordance.conceptsInPassage(grcPack, 0);
      expect(hits.map((h) => h.concept.id), containsAll(['truth-aletheia', 'motion-kinesis']));
      final motionHit = hits.firstWhere((h) => h.concept.id == 'motion-kinesis');
      expect(motionHit.matchedForm, 'κινήσεσι');
      expect(motionHit.viaLemma, isTrue);

      // Cross-edition terminology comparison: matches Bewegung for κινήσεσι, flags missing Wahrheit.
      final dePack = _pack('phys-de', 'Physik', 'de', '1', 'Von der Bewegung in der Welt');
      final comp = concordance.compareTerminology(grcPack, dePack);
      expect(comp, hasLength(2));
      final motionComp = comp.firstWhere((c) => c.conceptId == 'motion-kinesis');
      expect(motionComp.matched, isTrue);
      expect(motionComp.sourceForm, 'κινήσεσι');
      expect(motionComp.targetForm, 'Bewegung');
      expect(motionComp.sourceViaLemma, isTrue);

      final truthComp = comp.firstWhere((c) => c.conceptId == 'truth-aletheia');
      expect(truthComp.matched, isFalse);
      expect(truthComp.targetForm, isEmpty);

      // TSV comparison export includes matched and unmatched rows cleanly.
      final compTsv = exportComparisonTsv(comp);
      expect(compTsv, contains('ref\tconcept_id\tconcept\tdomain\tstatus'));
      expect(compTsv, contains('motion-kinesis'));
      expect(compTsv, contains('\tmatched\t'));
      expect(compTsv, contains('\tunmatched\t'));
    },
  );

  test('registry scales to 100 concepts across 11 languages with lossless TSV/JSON glossary I/O', () {
    final concordance = TerminologyConcordance();
    expect(concordance.concepts.length, greaterThanOrEqualTo(100));
    expect(concordance.concepts.map((c) => c.id).toSet().length, concordance.concepts.length);
    var withSanskrit = 0;
    for (final c in concordance.concepts) {
      final langs = {for (final e in c.expressions) e.language};
      expect(
        langs,
        containsAll(['ar', 'he', 'grc', 'la', 'fa', 'syc', 'en', 'de', 'fr']),
        reason: 'Concept ${c.id} missing core language',
      );
      expect(
        c.expressions.any((e) => e.language == 'ar' && e.script == 'Hebr'),
        isTrue,
        reason: 'Concept ${c.id} missing Judaeo-Arabic (ar/Hebr)',
      );
      if (langs.contains('sa')) withSanskrit++;
    }
    expect(withSanskrit, greaterThanOrEqualTo(96));

    // Spot-check newly added concepts across Stoic, Kalām, Mystical/Kabbalistic, Porphyrian, Semantics, Scholastic, Indian, Avicennan, Cosmological, Neoplatonic, Political, and Idealist traditions.
    expect(concordance.concepts.length, greaterThanOrEqualTo(200));
    expect(concordance.lookup('haecceitas').map((c) => c.id), contains('individuation-haecceitas'));
    expect(concordance.lookup('التشكيك').map((c) => c.id), contains('analogy-analogia'));
    expect(concordance.lookup('שיתוף').map((c) => c.id), contains('participation-methexis'));
    expect(concordance.lookup('Besonnenheit').map((c) => c.id), contains('temperance-sophrosyne'));
    expect(concordance.lookup('shunyata').map((c) => c.id), contains('void-kenon'));
    expect(concordance.lookup('amritatva').map((c) => c.id), contains('immortality-athanasia'));
    expect(concordance.lookup('εἱμαρμένη').map((c) => c.id), contains('fate-heimarmene'));
    expect(concordance.lookup('الجوهر الفرد').map((c) => c.id), contains('atom-jawhar-fard'));
    expect(concordance.lookup('אלכסב').map((c) => c.id), contains('acquisition-kasb'));
    expect(concordance.lookup('דבקות').map((c) => c.id), contains('conjunction-ittisal'));
    expect(concordance.lookup('الإشراق').map((c) => c.id), contains('illumination-ishraq'));
    expect(concordance.lookup('anumana').map((c) => c.id), contains('inference-anumana'));
    expect(concordance.lookup('मोक्ष').map((c) => c.id), contains('liberation-moksha'));
    expect(concordance.lookup('caitanya').map((c) => c.id), contains('consciousness-cit'));
    expect(concordance.lookup('Gewissen').map((c) => c.id), contains('conscience-syneidesis'));
    expect(concordance.lookup('sensus litteralis').map((c) => c.id), contains('exoteric-zahir'));
    expect(concordance.lookup('ܓܢܣܐ').map((c) => c.id), contains('genus-genos'));
    expect(concordance.lookup('intentio').map((c) => c.id), contains('intentionality-intentio'));
    expect(concordance.lookup('التأويل').map((c) => c.id), contains('interpretation-hermeneia'));
    expect(concordance.lookup('היקש').map((c) => c.id), contains('analogy-qiyas'));
    expect(concordance.lookup('शून्यता').map((c) => c.id), contains('emptiness-sunyata'));
    expect(
      concordance.lookup('प्रतीत्यसमुत्पाद').map((c) => c.id),
      contains('dependent-origination-pratityasamutpada'),
    );
    expect(concordance.lookup('Ding an sich').map((c) => c.id), contains('noumenon-nooumenon'));
    expect(concordance.lookup('Sittengesetz').map((c) => c.id), contains('moral-law-lex-moralis'));
    expect(concordance.lookup('المحاكاة').map((c) => c.id), contains('mimesis-imitation'));
    expect(concordance.lookup('ἐπιείκεια').map((c) => c.id), contains('equity-epieikeia'));
    expect(concordance.lookup('अविद्या').map((c) => c.id), contains('ignorance-agnoia'));
    expect(concordance.lookup('माया').map((c) => c.id), contains('illusion-maya'));
    expect(concordance.lookup('ब्रह्मन्').map((c) => c.id), contains('absolute-brahman'));
    expect(concordance.lookup('दुःख').map((c) => c.id), contains('suffering-duhkha'));
    expect(concordance.lookup('שיתוף השם').map((c) => c.id), contains('equivocation-homonymia'));
    expect(concordance.lookup('univocatio').map((c) => c.id), contains('univocity-synonymia'));
    expect(concordance.lookup('الكون').map((c) => c.id), contains('generation-genesis'));
    expect(concordance.lookup('الفساد').map((c) => c.id), contains('corruption-phthora'));
    expect(concordance.lookup('المزاج').map((c) => c.id), contains('mixture-mixis'));
    expect(concordance.lookup('التكليف').map((c) => c.id), contains('commandment-entole'));
    expect(concordance.lookup('श्रुति').map((c) => c.id), contains('revelation-apokalypsis'));
    expect(concordance.lookup('Menschenwürde').map((c) => c.id), contains('dignity-dignitas'));
    expect(
      concordance.lookup('الحس المشترك').map((c) => c.id),
      contains('common-sense-koine-aisthesis'),
    );
    expect(concordance.lookup('القوة الوهمية').map((c) => c.id), contains('estimation-wahm'));
    expect(concordance.lookup('التصور').map((c) => c.id), contains('conceiving-tasawwur'));
    expect(concordance.lookup('التصديق').map((c) => c.id), contains('assent-tasdiq'));
    expect(concordance.lookup('الفلك').map((c) => c.id), contains('celestial-sphere-sphaira'));
    expect(concordance.lookup('ἀκρασία').map((c) => c.id), contains('incontinence-akrasia'));
    expect(concordance.lookup('θεωρία').map((c) => c.id), contains('contemplation-theoria'));
    expect(
      concordance.lookup('Vorstellung').map((c) => c.id),
      contains('representation-vorstellung'),
    );
    expect(concordance.lookup('Aufhebung').map((c) => c.id), contains('sublation-aufhebung'));
    expect(concordance.lookup('Zweckmäßigkeit').map((c) => c.id), contains('teleology-telos'));
    expect(concordance.lookup('στέρησις').map((c) => c.id), contains('privation-steresis'));
    expect(concordance.lookup('πρόοδος').map((c) => c.id), contains('procession-proodos'));
    expect(concordance.lookup('ἐπιστροφή').map((c) => c.id), contains('reversion-epistrophe'));
    expect(concordance.lookup('الهوية').map((c) => c.id), contains('identity-tautotes'));
    expect(concordance.lookup('الغيرية').map((c) => c.id), contains('difference-heterotes'));
    expect(concordance.lookup('الحد الأوسط').map((c) => c.id), contains('middle-term-meson'));
    expect(concordance.lookup('برهان الخلف').map((c) => c.id), contains('reductio-ad-absurdum'));
    expect(concordance.lookup('المعقول').map((c) => c.id), contains('intelligible-noeton'));
    expect(concordance.lookup('μεσότης').map((c) => c.id), contains('golden-mean-mesotes'));
    expect(concordance.lookup('τυραννίς').map((c) => c.id), contains('tyranny-tyrannis'));
    expect(concordance.lookup('πολιτεία').map((c) => c.id), contains('constitution-politeia'));
    expect(concordance.lookup('Theodizee').map((c) => c.id), contains('evil-theodicy-malum'));
    expect(
      concordance.lookup('प्रत्यभिज्ञा').map((c) => c.id),
      contains('recognition-anerkennung'),
    );
    expect(concordance.lookup('Anerkennung').map((c) => c.id), contains('recognition-anerkennung'));
    expect(concordance.concepts.length, greaterThanOrEqualTo(300));
    expect(concordance.lookup('ratio sufficiens').map((c) => c.id), contains('sufficient-reason'));
    expect(concordance.lookup('γνῶθι σεαυτόν').map((c) => c.id), contains('self-knowledge'));
    expect(concordance.lookup('Lebenswelt').map((c) => c.id), contains('lifeworld-lebenswelt'));
    expect(concordance.lookup('μονάς').map((c) => c.id), contains('monad-monas'));
    expect(concordance.lookup('التنزيه').map((c) => c.id), contains('transcendence'));
    expect(
      concordance.lookup('kategorischer Imperativ').map((c) => c.id),
      contains('categorical-imperative'),
    );
    expect(concordance.lookup('Entfremdung').map((c) => c.id), contains('alienation-entfremdung'));
    expect(concordance.lookup('रस').map((c) => c.id), contains('aesthetic-taste-rasa'));
    expect(concordance.lookup('ध्वनि').map((c) => c.id), contains('poetic-suggestion-dhvani'));
    expect(concordance.lookup('निर्वाण').map((c) => c.id), contains('extinction-nirvana-fana'));
    expect(concordance.lookup('θαυμάζειν').map((c) => c.id), contains('philosophical-wonder'));
    expect(concordance.lookup('suppositio').map((c) => c.id), contains('supposition-suppositio'));
    expect(
      concordance.lookup('distinctio formalis').map((c) => c.id),
      contains('formal-distinction'),
    );
    expect(concordance.lookup('تشكيك الوجود').map((c) => c.id), contains('analogia-entis'));
    expect(
      concordance.lookup('coincidentia oppositorum').map((c) => c.id),
      contains('coincidence-of-opposites'),
    );
    expect(concordance.lookup('العلم الحضوري').map((c) => c.id), contains('knowledge-by-presence'));
    expect(concordance.lookup('الحركة الجوهرية').map((c) => c.id), contains('substantial-motion'));
    expect(concordance.lookup('عصبية').map((c) => c.id), contains('social-cohesion-asabiyya'));
    expect(concordance.lookup('व्याप्ति').map((c) => c.id), contains('logical-ground-hetu'));
    expect(concordance.lookup('mundus possibilis').map((c) => c.id), contains('possible-world'));
    expect(concordance.lookup('تسلسل').map((c) => c.id), contains('infinite-regress'));
    expect(concordance.lookup('अनवस्था').map((c) => c.id), contains('infinite-regress'));
    expect(concordance.lookup('أقنوم').map((c) => c.id), contains('hypostasis'));
    expect(concordance.lookup('ܩܢܘܡܐ').map((c) => c.id), contains('hypostasis'));
    expect(concordance.lookup('بديهي').map((c) => c.id), contains('self-evidence-badihi'));
    expect(concordance.lookup('ἀνάμνησις').map((c) => c.id), contains('recollection-anamnesis'));
    expect(concordance.lookup('अहिंसा').map((c) => c.id), contains('non-violence-ahimsa'));
    expect(concordance.lookup('causa formalis').map((c) => c.id), contains('formal-cause'));
    expect(concordance.lookup('impetus').map((c) => c.id), contains('impetus-mayl'));
    expect(concordance.lookup('أصالة الوجود').map((c) => c.id), contains('primacy-of-existence'));
    expect(concordance.lookup('وحدة الوجود').map((c) => c.id), contains('unity-of-being'));
    expect(concordance.lookup('अद्वैत').map((c) => c.id), contains('unity-of-being'));
    expect(concordance.lookup('syncategorema').map((c) => c.id), contains('syncategorematic-term'));
    expect(
      concordance.lookup('amor Dei intellectualis').map((c) => c.id),
      contains('intellectual-love-of-god'),
    );
    expect(concordance.lookup('δεῖξις').map((c) => c.id), contains('ostensive-definition'));
    expect(concordance.lookup('intentio secunda').map((c) => c.id), contains('second-intention'));
    expect(concordance.lookup('ens qua ens').map((c) => c.id), contains('being-qua-being'));
    expect(concordance.lookup('برهان الصديقين').map((c) => c.id), contains('ontological-argument'));
    expect(concordance.lookup('العقل المستفاد').map((c) => c.id), contains('acquired-intellect'));
    expect(concordance.lookup('العقل الهيولاني').map((c) => c.id), contains('material-intellect'));
    expect(concordance.lookup('المصداق').map((c) => c.id), contains('semantic-reference'));
    expect(
      concordance.lookup('प्रत्यक्ष').map((c) => c.id),
      contains('direct-perception-pratyaksha'),
    );
    expect(concordance.lookup('स्वसंवेदन').map((c) => c.id), contains('self-reflexive-awareness'));
    expect(concordance.concepts.length, greaterThanOrEqualTo(320));
    expect(
      concordance.lookup('φαντασία καταληπτική').map((c) => c.id),
      contains('kataleptic-impression'),
    );
    expect(concordance.lookup('οἰκείωσις').map((c) => c.id), contains('oikeiosis-appropriation'));
    expect(
      concordance.lookup('ἡγεμονικόν').map((c) => c.id),
      contains('ruling-faculty-hegemonikon'),
    );
    expect(concordance.lookup('ἑνάς').map((c) => c.id), contains('henad-divine-unity'));
    expect(
      concordance.lookup('consequentia').map((c) => c.id),
      contains('logical-consequence-consequentia'),
    );
    expect(
      concordance.lookup('compossibilitas').map((c) => c.id),
      contains('modal-compossibility'),
    );
    expect(concordance.lookup('צמצום').map((c) => c.id), contains('divine-contraction-tzimtzum'));
    expect(concordance.lookup('प्रकृति').map((c) => c.id), contains('primordial-nature-prakriti'));
    expect(concordance.lookup('पुरुष').map((c) => c.id), contains('pure-witness-purusha'));
    expect(concordance.lookup('स्फोट').map((c) => c.id), contains('meaning-burst-sphota'));
    expect(
      concordance.lookup('अनेकान्तवाद').map((c) => c.id),
      contains('non-onesidedness-anekantavada'),
    );
    expect(
      concordance.lookup('Intersubjektivität').map((c) => c.id),
      contains('intersubjectivity'),
    );
    expect(concordance.lookup('الإنشاء').map((c) => c.id), contains('speech-act-performative'));
    expect(concordance.concepts.length, greaterThanOrEqualTo(340));
    expect(concordance.lookup('actus purus').map((c) => c.id), contains('pure-act-actus-purus'));
    expect(concordance.lookup('causa sui').map((c) => c.id), contains('self-caused-causa-sui'));
    expect(concordance.lookup('conatus').map((c) => c.id), contains('conatus-striving'));
    expect(
      concordance.lookup('harmonia praestabilita').map((c) => c.id),
      contains('pre-established-harmony'),
    );
    expect(concordance.lookup('πάντα ῥεῖ').map((c) => c.id), contains('flux-becoming-panta-rhei'));
    expect(concordance.lookup('ἀταραξία').map((c) => c.id), contains('ataraxia-tranquility'));
    expect(concordance.lookup('clinamen').map((c) => c.id), contains('atomic-swerve-clinamen'));
    expect(concordance.lookup('अपोह').map((c) => c.id), contains('exclusion-meaning-apoha'));
    expect(
      concordance.lookup('विशिष्टाद्वैत').map((c) => c.id),
      contains('qualified-nondualism-vishishtadvaita'),
    );
    expect(concordance.lookup('संस्कार').map((c) => c.id), contains('mental-disposition-samskara'));
    expect(concordance.lookup('Sprachspiel').map((c) => c.id), contains('language-game'));
    expect(concordance.concepts.length, greaterThanOrEqualTo(360));
    expect(
      concordance.lookup('burhan al-limma').map((c) => c.id),
      contains('demonstration-propter-quid'),
    );
    expect(
      concordance.lookup('demonstratio quia').map((c) => c.id),
      contains('demonstration-quia'),
    );
    expect(
      concordance.lookup('species intelligibilis').map((c) => c.id),
      contains('intelligible-species'),
    );
    expect(concordance.lookup('synderesis').map((c) => c.id), contains('synderesis-moral-spark'));
    expect(
      concordance.lookup('ens rationis').map((c) => c.id),
      contains('being-of-reason-ens-rationis'),
    );
    expect(concordance.lookup('השגחה פרטית').map((c) => c.id), contains('particular-providence'));
    expect(concordance.lookup('παρώνυμον').map((c) => c.id), contains('paronymy-denominative'));
    expect(concordance.lookup('उपाधि').map((c) => c.id), contains('limiting-adjunct-upadhi'));
    expect(concordance.lookup('तुरीय').map((c) => c.id), contains('fourth-state-turiya'));
    expect(concordance.lookup('धर्म').map((c) => c.id), contains('cosmic-order-dharma'));
    expect(concordance.lookup('Supervenienz').map((c) => c.id), contains('supervenience'));
    expect(concordance.lookup('Qualia').map((c) => c.id), contains('qualia-phenomenal-character'));
    expect(
      concordance.lookup('ontological commitment').map((c) => c.id),
      contains('ontological-commitment'),
    );
    expect(concordance.concepts.length, greaterThanOrEqualTo(380));
    expect(
      concordance.lookup('ἀποκατάστασις').map((c) => c.id),
      contains('apokatastasis-universal-restoration'),
    );
    expect(
      concordance.lookup('unitas intellectus').map((c) => c.id),
      contains('unity-of-intellect-monopsychism'),
    );
    expect(
      concordance.lookup('pluralitas formarum').map((c) => c.id),
      contains('plurality-of-substantial-forms'),
    );
    expect(
      concordance.lookup('illuminatio divina').map((c) => c.id),
      contains('divine-illumination-illuminatio'),
    );
    expect(concordance.lookup('צלם אלהים').map((c) => c.id), contains('image-of-god-imago-dei'));
    expect(
      concordance.lookup('القضاء والقدر').map((c) => c.id),
      contains('divine-decree-predestination-qadar'),
    );
    expect(concordance.lookup('التوكل').map((c) => c.id), contains('trust-in-god-tawakkul'));
    expect(concordance.lookup('लीला').map((c) => c.id), contains('divine-play-lila'));
    expect(
      concordance.lookup('स्याद्वाद').map((c) => c.id),
      contains('conditional-predication-syadvada'),
    );
    expect(
      concordance.lookup('das radikale Böse').map((c) => c.id),
      contains('radical-evil-malum-radicale'),
    );
    expect(
      concordance.lookup('praeter intentionem').map((c) => c.id),
      contains('double-effect-praeter-intentionem'),
    );
    expect(
      concordance.lookup('διανοητικὴ ἀρετή').map((c) => c.id),
      contains('intellectual-virtue-dianoetic'),
    );
    expect(concordance.lookup('starrer Designator').map((c) => c.id), contains('rigid-designator'));
    expect(
      concordance.lookup('injustice épistémique').map((c) => c.id),
      contains('epistemic-injustice'),
    );
    expect(concordance.concepts.length, greaterThanOrEqualTo(400));
    expect(
      concordance.lookup('Seelenfünklein').map((c) => c.id),
      contains('spark-of-the-soul-seelenfunklein'),
    );
    expect(
      concordance.lookup('Gelassenheit').map((c) => c.id),
      contains('detachment-gelassenheit'),
    );
    expect(
      concordance.lookup('oratio mentalis').map((c) => c.id),
      contains('mental-language-oratio-mentalis'),
    );
    expect(
      concordance.lookup('lex parsimoniae').map((c) => c.id),
      contains('parsimony-ockhams-razor'),
    );
    expect(
      concordance.lookup('المعقولات الثانية').map((c) => c.id),
      contains('second-intentions-maqulat-thaniya'),
    );
    expect(
      concordance.lookup('العلم الحضوري').map((c) => c.id),
      contains('presential-knowledge-ilm-huduri'),
    );
    expect(concordance.lookup('सत्यद्वय').map((c) => c.id), contains('two-truths-satyadvaya'));
    expect(
      concordance.lookup('petitio principii').map((c) => c.id),
      contains('begging-the-question-petitio-principii'),
    );
    expect(
      concordance.lookup('ὁ ψευδόμενος').map((c) => c.id),
      contains('liar-paradox-pseudomenos'),
    );
    expect(concordance.lookup('σωρείτης').map((c) => c.id), contains('sorites-paradox-heap'));
    expect(concordance.lookup('الخلاء').map((c) => c.id), contains('void-vacuum-khala'));
    expect(
      concordance.lookup('Familienähnlichkeit').map((c) => c.id),
      contains('family-resemblance-familienahnlichkeit'),
    );
    expect(
      concordance.lookup('מסך הבערות').map((c) => c.id),
      contains('veil-of-ignorance-original-position'),
    );
    expect(
      concordance.lookup('Falsifizierbarkeit').map((c) => c.id),
      contains('falsifiability-refutability'),
    );
    expect(concordance.concepts.length, greaterThanOrEqualTo(420));
    expect(
      concordance.lookup('ἔλεγχος').map((c) => c.id),
      contains('socratic-elenchus-refutation'),
    );
    expect(concordance.lookup('μαιευτική').map((c) => c.id), contains('maieutics-midwifery'));
    expect(
      concordance.lookup('καλοκἀγαθία').map((c) => c.id),
      contains('kalokagathia-nobility-goodness'),
    );
    expect(
      concordance.lookup('التناسخ').map((c) => c.id),
      contains('metempsychosis-transmigration'),
    );
    expect(concordance.lookup('pantheism').map((c) => c.id), contains('pantheism-all-in-god'));
    expect(
      concordance.lookup('panentheism').map((c) => c.id),
      contains('panentheism-world-in-god'),
    );
    expect(concordance.lookup('solipsism').map((c) => c.id), contains('solipsism'));
    expect(
      concordance.lookup('foundationalism').map((c) => c.id),
      contains('foundationalism-epistemic'),
    );
    expect(concordance.lookup('coherentism').map((c) => c.id), contains('coherentism-epistemic'));
    expect(concordance.lookup('reliabilism').map((c) => c.id), contains('reliabilism-epistemic'));
    expect(
      concordance.lookup('pragmatism').map((c) => c.id),
      contains('pragmatism-practical-consequence'),
    );
    expect(concordance.lookup('deontology').map((c) => c.id), contains('deontology-duty-ethics'));
    expect(
      concordance.lookup('supererogation').map((c) => c.id),
      contains('supererogation-beyond-duty'),
    );
    expect(
      concordance.lookup('compatibilism').map((c) => c.id),
      contains('compatibilism-soft-determinism'),
    );
    expect(
      concordance.lookup('déconstruction').map((c) => c.id),
      contains('deconstruction-differance'),
    );
    expect(concordance.concepts.length, greaterThanOrEqualTo(440));
    expect(concordance.lookup('θέωσις').map((c) => c.id), contains('divinization-theosis'));
    expect(concordance.lookup('κένωσις').map((c) => c.id), contains('self-emptying-kenosis'));
    expect(concordance.lookup('χώρα').map((c) => c.id), contains('receptacle-chora'));
    expect(concordance.lookup('καιρός').map((c) => c.id), contains('opportune-time-kairos'));
    expect(
      concordance.lookup('interesseloses Wohlgefallen').map((c) => c.id),
      contains('disinterested-pleasure'),
    );
    expect(
      concordance.lookup('Geschichtlichkeit').map((c) => c.id),
      contains('historicity-geschichtlichkeit'),
    );
    expect(
      concordance.lookup('Horizontverschmelzung').map((c) => c.id),
      contains('fusion-of-horizons'),
    );
    expect(concordance.lookup('Dasein').map((c) => c.id), contains('dasein-being-there'));
    expect(concordance.lookup('mauvaise foi').map((c) => c.id), contains('bad-faith-mauvaise-foi'));
    expect(concordance.lookup('Wille zur Macht').map((c) => c.id), contains('will-to-power'));
    expect(concordance.lookup('Ressentiment').map((c) => c.id), contains('ressentiment'));
    expect(
      concordance.lookup('Verdinglichung').map((c) => c.id),
      contains('reification-verdinglichung'),
    );
    expect(concordance.lookup('Fallibilismus').map((c) => c.id), contains('fallibilism-epistemic'));
    expect(concordance.lookup('μερεολογία').map((c) => c.id), contains('mereology-part-whole'));
    expect(concordance.lookup('Funktionalismus').map((c) => c.id), contains('functionalism-mind'));
    expect(concordance.concepts.length, greaterThanOrEqualTo(460));
    expect(concordance.lookup('الواقعية').map((c) => c.id), contains('philosophical-realism'));
    expect(concordance.lookup('nominalism').map((c) => c.id), contains('nominalism'));
    expect(concordance.lookup('conceptualism').map((c) => c.id), contains('conceptualism'));
    expect(
      concordance.lookup('transzendentaler Idealismus').map((c) => c.id),
      contains('transcendental-idealism'),
    );
    expect(concordance.lookup('Empirismus').map((c) => c.id), contains('empiricism'));
    expect(concordance.lookup('Rationalismus').map((c) => c.id), contains('rationalism'));
    expect(
      concordance.lookup('الجزء الذي لا يتجزأ').map((c) => c.id),
      contains('logical-atomism-atomism'),
    );
    expect(concordance.lookup('Nihilismus').map((c) => c.id), contains('nihilism'));
    expect(
      concordance.lookup('Eigentlichkeit').map((c) => c.id),
      contains('authenticity-eigentlichkeit'),
    );
    expect(
      concordance.lookup('Geworfenheit').map((c) => c.id),
      contains('thrownness-geworfenheit'),
    );
    expect(concordance.lookup('Biopolitik').map((c) => c.id), contains('biopolitics-biopower'));
    expect(concordance.lookup('public reason').map((c) => c.id), contains('public-reason'));
    expect(concordance.lookup('التواضع').map((c) => c.id), contains('humility-tawadu'));
    expect(concordance.concepts.length, greaterThanOrEqualTo(480));
    expect(
      concordance.lookup('Seelengrund').map((c) => c.id),
      contains('ground-of-the-soul-grunt'),
    );
    expect(
      concordance.lookup('Gottesgeburt').map((c) => c.id),
      contains('birth-of-god-gottesgeburt'),
    );
    expect(concordance.lookup('Durchbruch').map((c) => c.id), contains('breakthrough-durchbruch'));
    expect(concordance.lookup('Istigkeit').map((c) => c.id), contains('isness-isticheit'));
    expect(concordance.lookup('Gotheit').map((c) => c.id), contains('godhead-gottheit'));
    expect(
      concordance.lookup('complicatio').map((c) => c.id),
      contains('enfolding-unfolding-complicatio-explicatio'),
    );
    expect(concordance.lookup('coniectura').map((c) => c.id), contains('conjecture-coniectura'));
    expect(
      concordance.lookup('possest').map((c) => c.id),
      contains('possest-actualized-possibility'),
    );
    expect(concordance.lookup('non aliud').map((c) => c.id), contains('not-other-non-aliud'));
    expect(concordance.lookup('γνόφος').map((c) => c.id), contains('divine-darkness-gnophos'));
    expect(
      concordance.lookup('ἄκτιστοι ἐνέργειαι').map((c) => c.id),
      contains('uncreated-energies'),
    );
    expect(
      concordance.lookup('תיקון עולם').map((c) => c.id),
      contains('repair-of-the-world-tikkun'),
    );
    expect(concordance.lookup('דבקות').map((c) => c.id), contains('cleaving-to-god-devekut'));
    expect(concordance.lookup('البرزخ').map((c) => c.id), contains('isthmus-barzakh'));
    expect(
      concordance.lookup('الإنسان الكامل').map((c) => c.id),
      contains('perfect-human-insan-kamil'),
    );
    expect(concordance.lookup('الكشف').map((c) => c.id), contains('unveiling-kashf'));
    expect(concordance.concepts.length, greaterThanOrEqualTo(500));
    expect(concordance.lookup('ἀμφιβολία').map((c) => c.id), contains('amphiboly-ambiguity'));
    expect(
      concordance.lookup('ἐνθύμημα').map((c) => c.id),
      contains('enthymeme-rhetorical-syllogism'),
    );
    expect(concordance.lookup('locus communis').map((c) => c.id), contains('topos-commonplace'));
    expect(
      concordance.lookup('القوة الوهمية').map((c) => c.id),
      contains('estimative-faculty-wahm'),
    );
    expect(
      concordance.lookup('Abduktion').map((c) => c.id),
      contains('abduction-inference-best-explanation'),
    );
    expect(
      concordance.lookup('cogito ergo sum').map((c) => c.id),
      contains('cogito-thinking-self'),
    );
    expect(
      concordance.lookup('القول بالعادة').map((c) => c.id),
      contains('occasionalism-causality'),
    );
    expect(
      concordance.lookup('Sittlichkeit').map((c) => c.id),
      contains('ethical-life-sittlichkeit'),
    );
    expect(
      concordance.lookup('transzendentale Apperzeption').map((c) => c.id),
      contains('transcendental-apperception'),
    );
    expect(concordance.lookup('ewige Wiederkehr').map((c) => c.id), contains('eternal-recurrence'));
    expect(
      concordance.lookup('العقد الاجتماعي').map((c) => c.id),
      contains('social-contract-pactum'),
    );
    expect(
      concordance.lookup('Gewaltenteilung').map((c) => c.id),
      contains('separation-of-powers'),
    );
    expect(concordance.lookup('שלטון החוק').map((c) => c.id), contains('rule-of-law-nomocracy'));
    expect(concordance.lookup('harm principle').map((c) => c.id), contains('harm-principle'));
    expect(
      concordance.lookup('διανεμητικὴ δικαιοσύνη').map((c) => c.id),
      contains('distributive-justice'),
    );
    expect(concordance.lookup('mögliche Welten').map((c) => c.id), contains('possible-worlds'));
    expect(
      concordance.lookup('implicature').map((c) => c.id),
      contains('conversational-implicature'),
    );
    expect(concordance.lookup('deflationism').map((c) => c.id), contains('deflationism-truth'));
    expect(concordance.lookup('moral realism').map((c) => c.id), contains('moral-realism'));
    expect(
      concordance.lookup('virtue epistemology').map((c) => c.id),
      contains('virtue-epistemology'),
    );
    expect(concordance.concepts.length, greaterThanOrEqualTo(520));
    expect(concordance.lookup('ἁμαρτία').map((c) => c.id), contains('hamartia-tragic-error'));
    expect(concordance.lookup('περιπέτεια').map((c) => c.id), contains('peripeteia-reversal'));
    expect(concordance.lookup('ἀναγνώρισις').map((c) => c.id), contains('anagnorisis-recognition'));
    expect(concordance.lookup('παιδεία').map((c) => c.id), contains('paideia-cultivation'));
    expect(concordance.lookup('παρρησία').map((c) => c.id), contains('parrhesia-frank-speech'));
    expect(concordance.lookup('εἰρωνεία').map((c) => c.id), contains('irony-eironeia'));
    expect(concordance.lookup('τὸ πρέπον').map((c) => c.id), contains('decorum-prepon'));
    expect(concordance.lookup('πρόληψις').map((c) => c.id), contains('prolepsis-preconception'));
    expect(
      concordance.lookup('κατάληψις').map((c) => c.id),
      contains('katalepsis-cognitive-grasp'),
    );
    expect(concordance.lookup('ἰσοσθένεια').map((c) => c.id), contains('isostheneia-equipollence'));
    expect(concordance.lookup('ἀδιάφορα').map((c) => c.id), contains('adiaphora-indifferents'));
    expect(concordance.lookup('καθῆκον').map((c) => c.id), contains('kathekon-appropriate-action'));
    expect(
      concordance.lookup('Erbsünde').map((c) => c.id),
      contains('original-sin-peccatum-originale'),
    );
    expect(
      concordance.lookup('Theodizee').map((c) => c.id),
      contains('theodicy-justification-of-god'),
    );
    expect(concordance.lookup('Fideismus').map((c) => c.id), contains('fideism-faith-over-reason'));
    expect(concordance.lookup('ἡδονισμός').map((c) => c.id), contains('hedonism-pleasure-ethics'));
    expect(
      concordance.lookup('الاقتران الدائم').map((c) => c.id),
      contains('constant-conjunction-hume'),
    );
    expect(concordance.lookup('bundle theory').map((c) => c.id), contains('bundle-theory-self'));
    expect(
      concordance.lookup('scientific realism').map((c) => c.id),
      contains('scientific-realism'),
    );
    expect(
      concordance.lookup('Instrumentalismus').map((c) => c.id),
      contains('instrumentalism-science'),
    );

    // TSV round-trip preserves concept IDs, scripts, variants, and loci.
    final sample = concordance.concepts.take(5).toList();
    final tsv = exportTermsTsv(sample);
    final fromTsv = parseTermsAuto(tsv);
    expect(fromTsv, hasLength(sample.length));
    expect(fromTsv.first.id, sample.first.id);
    expect(fromTsv.first.expressions.any((e) => e.language == 'ar' && e.script == 'Hebr'), isTrue);

    // Markdown export preserves label, ID, domain, loci, and multilingual table.
    final singleMd = exportTermsMarkdown([sample.first]);
    expect(singleMd, contains('# ${sample.first.label} (`${sample.first.id}`)'));
    expect(singleMd, contains('| Language | Form | Transliteration | Variants |'));
    final multiMd = exportTermsMarkdown(sample);
    expect(multiMd, contains('# Philosophical Terminology Registry (5)'));

    // Comparison, progression, and similarity Markdown exporters produce clean tables.
    final compHits = concordance.compareTerminology(
      _pack('cmp-grc', 'Ethica', 'grc', '1', 'ἀρετὴ καὶ εὐδαιμονία'),
      _pack('cmp-de', 'Ethik', 'de', '1', 'Die Tugend allein'),
    );
    final compMd = exportComparisonMarkdown(compHits, sourceLabel: 'Ethica', targetLabel: 'Ethik');
    expect(compMd, contains('# Terminology Translation Audit: Ethica → Ethik'));
    expect(compMd, contains('| matched |'));
    expect(compMd, contains('| unmatched |'));

    final progSample = concordance.conceptProgression(
      _pack('prog-de', 'Kritik', 'de', '1', 'Die Tugend und die Wahrheit'),
      bins: 2,
    );
    final progMd = exportConceptProgressionMarkdown(progSample);
    expect(progMd, contains('# Conceptual Progression: Kritik (`prog-de`)'));
    expect(progMd, contains('| Concept | Domain | Total |'));

    final mat = concordance.conceptMatrix([
      _pack('sim-grc', 'Ethica', 'grc', '1', 'ἀρετὴ καὶ ἀλήθεια'),
      _pack('sim-de', 'Ethik', 'de', '1', 'Tugend und Wahrheit'),
    ]);
    final simMd = exportConceptSimilarityMarkdown(
      compareConceptMatrixRows(mat),
      title: 'Ethics Pair',
    );
    expect(simMd, contains('# Cross-Edition Conceptual Similarity: Ethics Pair'));
    expect(simMd, contains('| `sim-grc` (`grc`) | `sim-de` (`de`) |'));

    // JSON round-trip preserves full fidelity including transliterations & loci.
    final jsonText = exportTermsJson(concordance.concepts.skip(80).toList());
    final fromJson = parseTermsAuto(jsonText);
    expect(fromJson, hasLength(concordance.concepts.length - 80));
    expect(
      fromJson.firstWhere((c) => c.id == 'consciousness-cit').loci,
      contains('Plotinus, Enn. V.3'),
    );
    expect(fromJson.last.id, 'instrumentalism-science');

    // Cross-language flashcards & Anki TSV export (e.g. Greek → Arabic, Judaeo-Arabic → Sanskrit).
    final grcAr = concordance.buildFlashcards(
      sourceLanguage: 'grc',
      targetLanguage: 'ar',
      domain: 'Metaphysics',
    );
    expect(grcAr.length, greaterThanOrEqualTo(12));
    expect(grcAr.first.sourceLanguage, 'grc');
    expect(grcAr.first.targetLanguage, 'ar');
    final anki = exportTerminologyAnkiTsv(grcAr);
    expect(anki, startsWith('#separator:tab\n#html:false\n#tags column:6\n'));
    expect(anki, contains('grc-ar'));

    final jrbSa = concordance.buildFlashcards(
      sourceLanguage: 'ar-Hebr',
      targetLanguage: 'sa',
      domain: 'Ethics',
    );
    expect(jrbSa, isNotEmpty);
    expect(jrbSa.every((c) => c.sourceScript == 'Hebr' && c.targetLanguage == 'sa'), isTrue);

    // Whole-work concept profile ranks concepts by passage frequency and tracks co-occurrences.
    final workBuilder =
        PackBuilder(
            PackInfo(
              id: 'eth-work',
              title: 'Ethica',
              language: 'de',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'Fixture',
              source: 'test',
              references: 'numbers',
            ),
          )
          ..passage('1')
          ..token('Tugend', after: ' ')
          ..token('und', after: ' ')
          ..token('Gerechtigkeit')
          ..passage('2')
          ..token('Tugend', after: ' ')
          ..token('und', after: ' ')
          ..token('Freundschaft')
          ..passage('3')
          ..token('Alltag');
    final deWork = Pack.open(workBuilder.build());
    final profile = concordance.profileWork(deWork);
    expect(profile.totalPassages, 3);
    expect(profile.passagesWithTerms, 2);
    expect(profile.entries.first.conceptId, 'virtue-arete');
    expect(profile.entries.first.passageCount, 2);
    expect(profile.entries.first.sampleRefs, ['1', '2']);
    expect(profile.domainCounts['Ethics'], greaterThanOrEqualTo(4));
    expect(profile.coOccurrences, isNotEmpty);
    expect(
      profile.coOccurrences.any(
        (c) =>
            (c.firstConceptId == 'justice-dikaiosyne' && c.secondConceptId == 'virtue-arete') ||
            (c.firstConceptId == 'virtue-arete' && c.secondConceptId == 'justice-dikaiosyne'),
      ),
      isTrue,
    );
    final profileTsv = exportWorkProfileTsv(profile);
    expect(profileTsv, startsWith('concept_id\tlabel\tdomain\tpassage_count\t'));
    expect(profileTsv, contains('virtue-arete\t'));
    final profileMd = exportWorkProfileMarkdown(profile);
    expect(profileMd, contains('# Philosophical Concept Profile: Ethica'));
    expect(profileMd, contains('| Concept | Domain | Passages | Matched Forms | Sample Refs |'));
    expect(profileMd, contains('`virtue-arete`'));
    expect(profileMd, contains('## Top Concept Co-Occurrences'));

    // Cross-work philosophical profile comparison across German vs Greek.
    final grcWorkBuilder =
        PackBuilder(
            PackInfo(
              id: 'eth-grc',
              title: 'Ethica Nicomachea',
              language: 'grc',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'Fixture',
              source: 'test',
              references: 'numbers',
            ),
          )
          ..passage('1')
          ..token('ἀρετή', after: ' ')
          ..token('καὶ', after: ' ')
          ..token('εὐδαιμονία');
    final grcWork = Pack.open(grcWorkBuilder.build());
    final grcProfile = concordance.profileWork(grcWork);
    final cmp = compareWorkProfiles(profile, grcProfile);
    expect(cmp.shared.map((s) => s.conceptId), contains('virtue-arete'));
    expect(cmp.onlyInFirst.map((e) => e.conceptId), contains('justice-dikaiosyne'));
    expect(cmp.onlyInSecond.map((e) => e.conceptId), contains('happiness-eudaimonia'));
    expect(cmp.jaccardSimilarity, greaterThan(0));
    final cmpTsv = exportWorkComparisonTsv(cmp);
    expect(cmpTsv, startsWith('status\tconcept_id\tlabel\tdomain\t'));
    expect(cmpTsv, contains('shared\tvirtue-arete\t'));
    expect(cmpTsv, contains('only_second\thappiness-eudaimonia\t'));
    final cmpMd = exportWorkComparisonMarkdown(cmp);
    expect(cmpMd, contains('# Cross-Work Concept Comparison: Ethica ↔ Ethica Nicomachea'));
    expect(cmpMd, contains('## Shared Concepts'));
    expect(cmpMd, contains('`virtue-arete`'));
    expect(cmpMd, contains('Happiness / Beatitude (1)'));

    // Cross-corpus subcorpus concept profile across German + Greek works (`SCH-03 × CAT-07`).
    final corpus = concordance.profileCorpus([deWork, grcWork]);
    expect(corpus.editionIds, ['eth-work', 'eth-grc']);
    expect(corpus.languages, containsAll(['de', 'grc']));
    expect(corpus.totalPassages, 4);
    expect(corpus.passagesWithTerms, 3);
    expect(corpus.entries.first.conceptId, 'virtue-arete');
    expect(corpus.entries.first.workCount, 2);
    expect(corpus.entries.first.totalPassageCount, 3);
    expect(corpus.entries.first.languages, containsAll(['de', 'grc']));
    expect(corpus.coOccurrences, isNotEmpty);
    final corpusTsv = exportCorpusProfileTsv(corpus);
    expect(
      corpusTsv,
      startsWith('concept_id\tlabel\tdomain\twork_count\ttotal_passages\tlanguages\t'),
    );
    expect(corpusTsv, contains('virtue-arete\tVirtue / Excellence\tEthics\t2\t3\t'));
    final corpusMd = exportCorpusProfileMarkdown(corpus, title: 'Ethics');
    expect(corpusMd, contains('# Subcorpus Concept Profile: Ethics'));
    expect(corpusMd, contains('`virtue-arete`'));
    expect(corpusMd, contains('## Top Co-Occurring Concepts'));

    // Concept progression across passage bins + GraphML/DOT co-occurrence network export (`SCH-03 × DH`).
    final prog = concordance.conceptProgression(deWork, bins: 3);
    expect(prog.binLabels, ['1', '2', '3']);
    final virtueSeries = prog.series.firstWhere((s) => s.conceptId == 'virtue-arete');
    expect(virtueSeries.binCounts, [1, 1, 0]);
    final progTsv = exportConceptProgressionTsv(prog);
    expect(progTsv, startsWith('concept_id\tlabel\tdomain\ttotal_passages\t1\t2\t3'));
    expect(progTsv, contains('virtue-arete\tVirtue / Excellence\tEthics\t2\t1\t1\t0'));

    final gml = exportConceptNetworkGraphMl(corpus.coOccurrences, title: 'Ethics Corpus');
    expect(gml, contains('<graphml '));
    expect(gml, contains('<node id="virtue-arete">'));
    expect(gml, contains('<edge id="e0"'));
    final dot = exportConceptNetworkDot(corpus.coOccurrences, title: 'Ethics Corpus');
    expect(dot, startsWith('graph "Ethics Corpus" {'));
    expect(dot, contains('--'));

    // Edition × concept frequency matrix with raw counts and per-1,000 normalization (`SCH-03 × DH`).
    final matrix = concordance.conceptMatrix([deWork, grcWork]);
    expect(matrix.conceptIds.first, 'virtue-arete');
    expect(matrix.rows, hasLength(2));
    expect(matrix.columnTotals.first, 3);
    expect(matrix.rows.first.counts.first, 2);
    expect(matrix.rows.last.counts.first, 1);
    expect(matrix.rows.last.ratePerThousand(0), closeTo(1000.0, 0.01));
    final matTsv = exportConceptMatrixTsv(matrix);
    expect(matTsv, startsWith('edition_id\ttitle\tlanguage\ttotal_passages\tvirtue-arete'));
    expect(matTsv, contains('eth-work\tEthica\tde\t3\t2'));
    final matCsv = exportConceptMatrixCsv(matrix, perThousand: true);
    expect(matCsv, startsWith('edition_id,title,language,total_passages,virtue-arete'));
    expect(matCsv, contains('eth-grc,Ethica Nicomachea,grc,1,1000.00'));

    // Cross-language conceptual similarity ranking over concept vectors (`SCH-03 × DH`).
    final sims = compareConceptMatrixRows(matrix);
    expect(sims, hasLength(1));
    expect(sims.single.firstEditionId, 'eth-work');
    expect(sims.single.secondEditionId, 'eth-grc');
    expect(sims.single.cosineSimilarity, greaterThan(0.5));
    expect(sims.single.sharedConceptCount, 1);
    expect(sims.single.topSharedLabels, contains('Virtue / Excellence'));
    final simTsv = exportConceptSimilarityTsv(sims);
    expect(simTsv, startsWith('first_edition\tfirst_language\tsecond_edition\tsecond_language\t'));
    expect(simTsv, contains('eth-work\tde\teth-grc\tgrc\t'));
  });

  test(
    'multi-tradition realistic passage fixtures maintain recall and precision across scripts',
    () {
      final concordance = TerminologyConcordance();
      final cases = <({String lang, String text, List<String> expected})>[
        (
          lang: 'grc',
          text: 'τὸ ἕν καὶ ἡ ἀπάθεια καὶ ἡ εἱμαρμένη',
          expected: ['the-one-hen', 'apatheia-equanimity', 'fate-heimarmene'],
        ),
        (
          lang: 'ar',
          text: 'قال المتكلمون بالجوهر الفرد والكسب وإجراء العادة والتوحيد',
          expected: [
            'atom-jawhar-fard',
            'acquisition-kasb',
            'custom-ada-occasionalism',
            'divine-unity-tawhid',
          ],
        ),
        (
          lang: 'jrb',
          text: 'אלגוהר אלפרד ואלעאדה ואלתוחיד ואלבאטן ואלטאהר',
          expected: [
            'atom-jawhar-fard',
            'custom-ada-occasionalism',
            'divine-unity-tawhid',
            'esoteric-batin',
            'exoteric-zahir',
          ],
        ),
        (
          lang: 'he',
          text: 'הדבקות והאור והסוד והפשט והגאולה',
          expected: [
            'conjunction-ittisal',
            'light-nur-or',
            'esoteric-batin',
            'exoteric-zahir',
            'liberation-moksha',
          ],
        ),
        (
          lang: 'la',
          text: 'sensus litteralis et sensus mysticus atque ius naturale et conscientia',
          expected: [
            'exoteric-zahir',
            'esoteric-batin',
            'natural-right-ius',
            'conscience-syneidesis',
          ],
        ),
        (
          lang: 'sa',
          text: 'अनुमान शब्द मोक्ष कर्मन् चित् प्रकाश',
          expected: [
            'inference-anumana',
            'testimony-sabda',
            'liberation-moksha',
            'action-karma',
            'consciousness-cit',
            'light-nur-or',
          ],
        ),
        (
          lang: 'fa',
          text: 'حکمت اشراق و نور الانوار و آگاهی',
          expected: ['illumination-ishraq', 'consciousness-cit'],
        ),
        (
          lang: 'syc',
          text: 'ܬܐܪܬܐ ܘܢܘܗܪܐ ܘܦܘܪܩܢܐ',
          expected: ['conscience-syneidesis', 'illumination-ishraq', 'liberation-moksha'],
        ),
        (
          lang: 'de',
          text: 'Pflicht und Gewissen und Naturrecht und Bewusstsein',
          expected: [
            'duty-kathekon',
            'conscience-syneidesis',
            'natural-right-ius',
            'consciousness-cit',
          ],
        ),
        (
          lang: 'fr',
          text: 'devoir et droit naturel et sens littéral et conscience de soi',
          expected: ['duty-kathekon', 'natural-right-ius', 'exoteric-zahir', 'consciousness-cit'],
        ),
      ];

      for (final c in cases) {
        final pack = _pack('fx-${c.lang}', 'Fixture ${c.lang}', c.lang, '1', c.text);
        final detected = concordance.conceptsInPassage(pack, 0).map((h) => h.concept.id).toSet();
        expect(
          detected,
          containsAll(c.expected),
          reason: 'Missing expected concepts in ${c.lang}: "${c.text}" (got $detected)',
        );
      }

      // Precision check: neutral non-philosophical prose yields zero hits.
      final neutral = _pack('fx-neutral', 'Chronicle', 'en', '1', 'The river crossed the valley.');
      expect(concordance.conceptsInPassage(neutral, 0), isEmpty);
    },
  );
}
