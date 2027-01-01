import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String language,
  List<(String ref, List<(String text, Map<String, String> layers)>)> verses,
) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      references: 'bible',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test fixture',
      source: 'https://example.invalid/$id',
    ),
  );
  for (final (ref, tokens) in verses) {
    b.passage(ref);
    for (final (tok, layers) in tokens) {
      b.token(tok, after: ' ', layers: layers);
    }
  }
  return Pack.open(b.build());
}

void main() {
  late Pack vulgata;
  late Pack wlc;
  late Pack lxx;

  setUp(() {
    vulgata = _pack('vulgata', 'la', [
      (
        'GEN.1.1',
        [
          ('In', {'lemma': 'in', 'pos': 'ADP'}),
          ('principio', {'lemma': 'principium', 'pos': 'NOUN'}),
          ('creavit', {'lemma': 'creo', 'pos': 'VERB', 'morph': 'Tense=Perf|VerbForm=Fin'}),
          ('Deus', {'lemma': 'deus', 'pos': 'NOUN'}),
          ('caelum', {'lemma': 'caelum', 'pos': 'NOUN'}),
          ('et', {'lemma': 'et', 'pos': 'CCONJ'}),
          ('terram', {'lemma': 'terra', 'pos': 'NOUN'}),
        ],
      ),
      (
        'GEN.1.7',
        [
          ('Et', {'lemma': 'et', 'pos': 'CCONJ'}),
          ('fecit', {'lemma': 'facio', 'pos': 'VERB'}),
          ('Deus', {'lemma': 'deus', 'pos': 'NOUN'}),
          ('firmamentum', {'lemma': 'firmamentum', 'pos': 'NOUN'}),
        ],
      ),
    ]);

    wlc = _pack('wlc', 'hbo', [
      (
        'GEN.1.1',
        [
          ('בְּרֵאשִׁית', {'lemma': 'רֵאשִׁית', 'pos': 'NOUN'}),
          ('בָּרָא', {'lemma': 'ברא', 'pos': 'VERB', 'strong': 'H1254', 'morph': 'qal'}),
          ('אֱלֹהִים', {'lemma': 'אֱלֹהִים', 'pos': 'NOUN'}),
        ],
      ),
      (
        'GEN.1.7',
        [
          ('וַיַּעַשׂ', {'lemma': 'עשה', 'pos': 'VERB', 'strong': 'H6213', 'morph': 'qal'}),
          ('אֱלֹהִים', {'lemma': 'אֱלֹהִים', 'pos': 'NOUN'}),
        ],
      ),
      (
        'GEN.1.21',
        [
          ('וַיִּבְרָא', {'lemma': 'ברא', 'pos': 'VERB', 'strong': 'H1254', 'morph': 'qal'}),
          ('אֱלֹהִים', {'lemma': 'אֱלֹהִים', 'pos': 'NOUN'}),
        ],
      ),
    ]);

    lxx = _pack('lxx-swete', 'grc', [
      (
        'GEN.1.1',
        [
          ('ἐν', {'lemma': 'ἐν', 'pos': 'ADP'}),
          ('ἀρχῇ', {'lemma': 'ἀρχή', 'pos': 'NOUN'}),
          ('ἐποίησεν', {'lemma': 'ποιέω', 'pos': 'VERB'}),
          ('ὁ', {'lemma': 'ὁ', 'pos': 'DET'}),
          ('θεός', {'lemma': 'θεός', 'pos': 'NOUN'}),
        ],
      ),
      (
        'GEN.1.7',
        [
          ('καὶ', {'lemma': 'καί', 'pos': 'CCONJ'}),
          ('ἐποίησεν', {'lemma': 'ποιέω', 'pos': 'VERB'}),
          ('ὁ', {'lemma': 'ὁ', 'pos': 'DET'}),
          ('θεός', {'lemma': 'θεός', 'pos': 'NOUN'}),
        ],
      ),
      (
        'GEN.1.21',
        [
          ('καὶ', {'lemma': 'καί', 'pos': 'CCONJ'}),
          ('ἐποίησεν', {'lemma': 'ποιέω', 'pos': 'VERB'}),
          ('ὁ', {'lemma': 'ὁ', 'pos': 'DET'}),
          ('θεός', {'lemma': 'θεός', 'pos': 'NOUN'}),
        ],
      ),
    ]);
  });

  test(
    'Genesis 1:1 study path from creavit to creo, ברא, and ἐποίησεν verifies every witness and rejects transitive glosses',
    () {
      // 1. Grounded witnesses from actual open packs, preserving surface forms,
      //    lemmas, printed headwords, chosen editions, and verse excerpts.
      final latinWitness = StudyTokenWitness.fromPack(
        pack: vulgata,
        verseRef: 'GEN.1.1',
        surfaceForm: 'creavit',
        lemma: 'creo',
        printedHeadword: 'crĕo',
        pos: 'VERB',
      );
      final hebrewWitness = StudyTokenWitness.fromPack(
        pack: wlc,
        verseRef: 'GEN.1.1',
        surfaceForm: 'בָּרָא',
        lemma: 'ברא',
        pos: 'VERB',
      );
      final greekWitness = StudyTokenWitness.fromPack(
        pack: lxx,
        verseRef: 'GEN.1.1',
        surfaceForm: 'ἐποίησεν',
        lemma: 'ποιέω',
        printedHeadword: 'ποιεῖν',
        pos: 'VERB',
      );

      expect(latinWitness.surfaceForm, 'creavit');
      expect(latinWitness.lemma, 'creo');
      expect(latinWitness.printedHeadword, 'crĕo');
      expect(latinWitness.passageExcerpt, contains('In principio creavit Deus'));
      expect(hebrewWitness.strongNumber, 'H1254');
      expect(greekWitness.printedHeadword, 'ποιεῖν');
      expect(greekWitness.lemma, 'ποιέω');

      // 2. Direct lexical references (keeping raw OCR and homographs separate).
      const georgesVerb = LexicalEntryRef(
        dictionaryId: 'georges-1843',
        entryId: 'georges-1843.1.989.3',
        language: 'la',
        printedHeadword: 'crĕo',
        normalizedLemma: 'creo',
        pos: 'VERB',
        gloss: 'hervorbringen, erschaffen; zeugen, gebären; erzeugen, bereiten; erwählen',
        sourcePageLink: 'https://www.e-rara.ch/i3f/v20/28179890/canvas/28180404',
        citationAnchor: 'col. 989, OCR line 14007',
        ocrRaw: 'cr£o, avi, atnm, are, 1)',
        reviewed: false,
      );
      const georgesProperNoun = LexicalEntryRef(
        dictionaryId: 'georges-1843',
        entryId: 'georges-1843.1.989.4',
        language: 'la',
        printedHeadword: 'Crĕo od. Crĕon',
        normalizedLemma: 'Creo',
        pos: 'PROPN',
        gloss: 'König von Korinth',
        sourcePageLink: 'https://www.e-rara.ch/i3f/v20/28179890/canvas/28180404',
        citationAnchor: 'col. 989, OCR line 14009',
        ocrRaw: 'Cr£o od. Cr£on',
        reviewed: false,
      );
      const elementaryLewisVerb = LexicalEntryRef(
        dictionaryId: 'lewis-elementary',
        entryId: 'n3726',
        senseId: 'n3726.0',
        language: 'la',
        printedHeadword: 'creō',
        normalizedLemma: 'creo',
        pos: 'VERB',
        gloss: 'to bring forth, produce, make, create, beget, give origin to',
        sourcePageLink:
            'https://github.com/PerseusDL/lexica/blob/1c34cdf756c63cf37db61bd366d733431dbd7aa0/CTS_XML_TEI/perseus/pdllex/lat/viaf2845558/viaf001/viaf2845558.viaf001.xml',
      );
      const elyotVerb = LexicalEntryRef(
        dictionaryId: 'elyot-1538',
        entryId: 'Creo',
        language: 'la',
        printedHeadword: 'Creo, aui, are',
        normalizedLemma: 'creo',
        pos: 'VERB',
        gloss: 'to make of nothynge. Alſo to gette chyldren.',
        sourcePageLink: 'XXVII (tcp:11816:33)',
      );
      const hebrewStrongBara = LexicalEntryRef(
        dictionaryId: 'hebrew-strong',
        entryId: 'H1254',
        language: 'hbo',
        printedHeadword: 'בָּרָא',
        normalizedLemma: 'ברא',
        pos: 'VERB',
        gloss: 'to create, cut down',
      );
      const hatchRedpathPoiein = LexicalEntryRef(
        dictionaryId: 'hatch-redpath',
        entryId: '1154a',
        senseId: '5a',
        language: 'grc',
        printedHeadword: 'ποιεῖν',
        normalizedLemma: 'ποιέω',
        pos: 'VERB',
        gloss: 'Hatch–Redpath key 5a (ברא qal, Gen 1:1 & 1:21; distinct from 33a עשה in Gen 1:7)',
        sourcePageLink: 'https://commons.wikimedia.org/wiki/File:HatchRedpath2-16pi-1154.png',
        reviewed: false,
      );

      final packs = {'vulgata': vulgata, 'wlc': wlc, 'lxx-swete': lxx};
      final path = verifyCrossLanguageStudyPath(
        verseRef: 'GEN.1.1',
        anchorEditionId: 'vulgata',
        packsByEdition: packs,
        witnesses: [latinWitness, hebrewWitness, greekWitness],
        links: const [
          VerseAlignmentLink(
            fromEditionId: 'vulgata',
            toEditionId: 'wlc',
            verseRef: 'GEN.1.1',
            method: AlignmentEvidenceMethod.reviewedEquivalence,
            sourceAuthority: 'Vulgate iuxta Hebraeos Gen 1:1 (creavit ↔ בָּרָא)',
          ),
          VerseAlignmentLink(
            fromEditionId: 'wlc',
            toEditionId: 'lxx-swete',
            verseRef: 'GEN.1.1',
            method: AlignmentEvidenceMethod.concordanceKey,
            sourceAuthority: 'Hatch–Redpath Hebrew index p. 226 → Greek p. 1154a',
            concordanceKey: '5a',
            stem: 'qal',
          ),
        ],
        directEntriesByEdition: const {
          'vulgata': [georgesVerb, elementaryLewisVerb, elyotVerb],
          'wlc': [hebrewStrongBara],
          'lxx-swete': [hatchRedpathPoiein],
        },
        excludedHomographs: const [georgesProperNoun],
      );

      expect(path.isValid, isTrue, reason: '${path.issues.map((i) => i.message).toList()}');
      expect(path.witnesses, hasLength(3));
      expect(path.excludedHomographs.single.entryId, 'georges-1843.1.989.4');
      expect(path.directEntriesFor('vulgata').map((e) => e.dictionaryId), [
        'georges-1843',
        'lewis-elementary',
        'elyot-1538',
      ]);
      // Direct entries for Latin contain ONLY Latin dictionary entries — never Greek/Hebrew glosses.
      expect(path.directEntriesFor('vulgata').every((e) => e.language == 'la'), isTrue);
      expect(path.directEntriesFor('lxx-swete').single.printedHeadword, 'ποιεῖν');
      expect(path.directEntriesFor('lxx-swete').single.normalizedLemma, 'ποιέω');
      expect(path.toJson()['valid'], isTrue);

      // 3. Guard: attaching homograph proper noun Crĕo/Crĕon (PROPN) to verb creavit fails.
      final withHomograph = verifyCrossLanguageStudyPath(
        verseRef: 'GEN.1.1',
        anchorEditionId: 'vulgata',
        packsByEdition: packs,
        witnesses: [latinWitness],
        links: const [],
        directEntriesByEdition: const {
          'vulgata': [georgesVerb, georgesProperNoun],
        },
      );
      expect(withHomograph.isValid, isFalse);
      expect(
        withHomograph.issues.map((i) => i.kind),
        contains(StudyPathIssueKind.homographPosMismatch),
      );

      // 4. Guard: citing GEN.1.7 key 33a (עשה) on a GEN.1.1 path fails verse verification.
      final wrongVerse = verifyCrossLanguageStudyPath(
        verseRef: 'GEN.1.1',
        anchorEditionId: 'vulgata',
        packsByEdition: packs,
        witnesses: [latinWitness, hebrewWitness, greekWitness],
        links: const [
          VerseAlignmentLink(
            fromEditionId: 'wlc',
            toEditionId: 'lxx-swete',
            verseRef: 'GEN.1.7',
            method: AlignmentEvidenceMethod.concordanceKey,
            sourceAuthority: 'Hatch–Redpath p. 1154a key 33a (עשה)',
            concordanceKey: '33a',
          ),
        ],
        directEntriesByEdition: const {},
      );
      expect(wrongVerse.isValid, isFalse);
      expect(wrongVerse.issues.map((i) => i.kind), contains(StudyPathIssueKind.verseMismatch));

      // 5. Guard: automatic transitive glosses (via transitive link OR attaching Hebrew/Greek
      //    entry directly onto the Latin witness) are explicitly rejected.
      final transitive = verifyCrossLanguageStudyPath(
        verseRef: 'GEN.1.1',
        anchorEditionId: 'vulgata',
        packsByEdition: packs,
        witnesses: [latinWitness, hebrewWitness, greekWitness],
        links: const [
          VerseAlignmentLink(
            fromEditionId: 'vulgata',
            toEditionId: 'lxx-swete',
            verseRef: 'GEN.1.1',
            method: AlignmentEvidenceMethod.verseCooccurrence,
            sourceAuthority: 'chained creavit→ברא→ἐποίησεν',
            transitive: true,
          ),
        ],
        directEntriesByEdition: const {
          'vulgata': [hebrewStrongBara],
        },
      );
      expect(transitive.isValid, isFalse);
      expect(
        transitive.issues.where((i) => i.kind == StudyPathIssueKind.transitiveGlossProhibited),
        hasLength(2),
      );
    },
  );

  test('Hatch–Redpath distinction holds across Gen 1:7 (33a עשה) and Gen 1:21 (5a ברא)', () {
    final wlc7 = StudyTokenWitness.fromPack(
      pack: wlc,
      verseRef: 'GEN.1.7',
      surfaceForm: 'וַיַּעַשׂ',
      lemma: 'עשה',
      pos: 'VERB',
    );
    final lxx7 = StudyTokenWitness.fromPack(
      pack: lxx,
      verseRef: 'GEN.1.7',
      surfaceForm: 'ἐποίησεν',
      lemma: 'ποιέω',
      printedHeadword: 'ποιεῖν',
      pos: 'VERB',
    );
    final path7 = verifyCrossLanguageStudyPath(
      verseRef: 'GEN.1.7',
      anchorEditionId: 'wlc',
      packsByEdition: {'wlc': wlc, 'lxx-swete': lxx},
      witnesses: [wlc7, lxx7],
      links: const [
        VerseAlignmentLink(
          fromEditionId: 'wlc',
          toEditionId: 'lxx-swete',
          verseRef: 'GEN.1.7',
          method: AlignmentEvidenceMethod.concordanceKey,
          sourceAuthority: 'Hatch–Redpath p. 1154a',
          concordanceKey: '33a',
          stem: 'qal',
        ),
      ],
      directEntriesByEdition: const {},
    );
    expect(path7.isValid, isTrue);
    expect(path7.witnessFor('wlc')!.lemma, 'עשה');
    expect(path7.links.single.concordanceKey, '33a');
  });
}
