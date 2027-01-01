import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String language,
  List<(String ref, List<(String text, Map<String, String> layers)>)> verses, {
  String? numbering,
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      references: 'bible',
      numbering: numbering,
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

  test(
    'LexicalSenseId, LexicalMorphology, and LexicalSourceAnchor preserve edition boundaries',
    () {
      const georgesSense = LexicalSenseId(
        editionId: 'georges-1843',
        entryId: 'georges-1843.1.989.3',
        senseId: '1',
      );
      const lewisSense = LexicalSenseId(
        editionId: 'elementary-lewis',
        entryId: 'n3726',
        senseId: '0',
      );
      expect(georgesSense.isValid, isTrue);
      expect(georgesSense.toUriString(), 'lex:georges-1843/georges-1843.1.989.3#1');
      expect(LexicalSenseId.parse(georgesSense.toUriString()), georgesSense);
      expect(georgesSense.entryOnly.toUriString(), 'lex:georges-1843/georges-1843.1.989.3');
      expect(georgesSense.sameEditionAs(lewisSense), isFalse);

      expect(LexicalSenseId.tryParse('not-a-lex-id'), isNull);
      expect(LexicalSenseId.tryParse('lex:/entry'), isNull);
      expect(LexicalSenseId.tryParse('lex:Bad_Caps/entry'), isNull);
      expect(LexicalSenseId.tryParse('lex:georges-1843/entry#'), isNull);
      expect(() => LexicalSenseId.parse('lex:georges-1843/'), throwsFormatException);

      const verbMorph = LexicalMorphology(
        pos: 'VERB',
        inflectionClass: '1st conj.',
        principalParts: ['crĕo', 'crĕāvi', 'crĕātum', 'crĕāre'],
        tense: 'Perf',
        voice: 'Act',
        mood: 'Ind',
        features: {'VerbForm': 'Fin', 'Person': '3', 'Number': 'Sing'},
      );
      const propnMorph = LexicalMorphology(pos: 'PROPN', gender: 'm');
      const qalMorph = LexicalMorphology(pos: 'VERB', stem: 'qal');
      const pielMorph = LexicalMorphology(pos: 'VERB', stem: 'piel');

      expect(verbMorph.conflictsWith(propnMorph), isTrue);
      expect(qalMorph.conflictsWith(pielMorph), isTrue);
      expect(verbMorph.conflictsWith(const LexicalMorphology(pos: 'VERB')), isFalse);
      expect(
        LexicalMorphology.fromJson(verbMorph.toJson()).principalParts,
        verbMorph.principalParts,
      );

      const anchor = LexicalSourceAnchor(
        editionId: 'georges-1843',
        pageUrl: 'https://www.e-rara.ch/i3f/v20/28179890/canvas/28180404',
        citationAnchor: 'vol. I, col. 989, OCR lines 14007–14009',
        volume: 'I',
        column: '989',
        lineRange: '14007-14009',
        iiifRegion: '0,0,1000,1900',
        sourceSha256: 'b849cf9ad2ba24e8369d2562b06ea2adeec868a82379ef8e4d5d8df0300c6819',
        ocrRaw: 'cr£o, avi, atnm, are, 1)',
      );
      final roundTripAnchor = LexicalSourceAnchor.fromJson(anchor.toJson());
      expect(roundTripAnchor.iiifRegion, '0,0,1000,1900');
      expect(roundTripAnchor.ocrRaw, 'cr£o, avi, atnm, are, 1)');

      const entry = LexicalEntryRef(
        dictionaryId: 'georges-1843',
        entryId: 'georges-1843.1.989.3',
        senseId: '1',
        language: 'la',
        printedHeadword: 'crĕo',
        normalizedLemma: 'creo',
        morphology: verbMorph,
        gloss: 'hervorbringen, erschaffen',
        sourceAnchor: anchor,
        reviewed: false,
      );
      expect(entry.stableId, georgesSense);
      expect(entry.effectivePos, 'VERB');
      expect(entry.effectiveSourcePageLink, anchor.pageUrl);
      expect(entry.effectiveCitationAnchor, anchor.citationAnchor);
      expect(entry.effectiveOcrRaw, anchor.ocrRaw);
      expect(entry.toJson()['stableId'], 'lex:georges-1843/georges-1843.1.989.3#1');
    },
  );

  test(
    'evaluateSenseRankingSeparately scores CrispNLP and CrispEmbed independently from reviewed equivalences',
    () {
      const georgesCreate = LexicalSenseId(
        editionId: 'georges-1843',
        entryId: 'georges-1843.1.989.3',
        senseId: '1',
      );
      const georgesElect = LexicalSenseId(
        editionId: 'georges-1843',
        entryId: 'georges-1843.1.989.3',
        senseId: '4',
      );
      const georgesCreon = LexicalSenseId(
        editionId: 'georges-1843',
        entryId: 'georges-1843.1.989.4',
      );
      const lewisCreate = LexicalSenseId(editionId: 'lewis-short', entryId: 'n11495', senseId: 'I');
      const hrBara = LexicalSenseId(editionId: 'hatch-redpath', entryId: '1154a', senseId: '5a');
      const hrAsah = LexicalSenseId(editionId: 'hatch-redpath', entryId: '1154a', senseId: '33a');

      final report = evaluateSenseRankingSeparately([
        SenseRankingEvaluationCase(
          caseId: 'GEN.1.1:vulgata:creavit',
          verseRef: 'GEN.1.1',
          editionId: 'vulgata',
          surfaceForm: 'creavit',
          lemma: 'creo',
          expectedMorphology: const LexicalMorphology(pos: 'VERB'),
          reviewedSenseIds: const [georgesCreate],
          excludedHomographIds: const [georgesCreon],
          rankingsByBackend: const {
            SenseRankerKind.crispNlp: [
              SenseRankingCandidate(
                senseId: georgesCreate,
                score: 0.91,
                rank: 1,
                morphology: LexicalMorphology(pos: 'VERB'),
                rationale: 'UD morph VERB + biblical creation context',
              ),
              SenseRankingCandidate(
                senseId: georgesElect,
                score: 0.42,
                rank: 2,
                morphology: LexicalMorphology(pos: 'VERB'),
              ),
            ],
            SenseRankerKind.crispEmbed: [
              SenseRankingCandidate(
                senseId: georgesElect,
                score: 0.82,
                rank: 1,
                morphology: LexicalMorphology(pos: 'VERB'),
                rationale: 'dense cosine 0.82',
              ),
              SenseRankingCandidate(
                senseId: georgesCreate,
                score: 0.79,
                rank: 2,
                morphology: LexicalMorphology(pos: 'VERB'),
                rationale: 'dense cosine 0.79',
              ),
            ],
          },
        ),
        SenseRankingEvaluationCase(
          caseId: 'GEN.1.7:lxx-swete:epoiesen',
          verseRef: 'GEN.1.7',
          editionId: 'lxx-swete',
          surfaceForm: 'ἐποίησεν',
          lemma: 'ποιέω',
          expectedMorphology: const LexicalMorphology(pos: 'VERB'),
          reviewedSenseIds: const [hrAsah],
          rankingsByBackend: const {
            SenseRankerKind.crispNlp: [
              SenseRankingCandidate(senseId: hrAsah, score: 0.88, rank: 1),
              SenseRankingCandidate(senseId: hrBara, score: 0.61, rank: 2),
            ],
            SenseRankerKind.crispEmbed: [
              SenseRankingCandidate(senseId: hrAsah, score: 0.90, rank: 1),
              SenseRankingCandidate(senseId: hrBara, score: 0.73, rank: 2),
            ],
          },
        ),
      ]);

      expect(report.caseCount, 2);
      expect(report.reviewedEquivalencesUntouched, isTrue);

      final nlp = report.backendReports[SenseRankerKind.crispNlp]!;
      expect(nlp.top1Hits, 2);
      expect(nlp.top1Accuracy, 1.0);
      expect(nlp.mrr, 1.0);
      expect(nlp.homographCollisions, 0);
      expect(nlp.crossEditionLeaks, 0);
      expect(nlp.disagreements, isEmpty);

      final embed = report.backendReports[SenseRankerKind.crispEmbed]!;
      expect(embed.top1Hits, 1);
      expect(embed.top3Hits, 2);
      expect(embed.top1Accuracy, 0.5);
      expect(embed.mrr, closeTo(0.75, 1e-9));
      expect(embed.disagreements, hasLength(1));
      expect(embed.disagreements.single.reason, contains('ranked_at_2'));

      expect(report.pairwiseAgreements, hasLength(1));
      expect(report.pairwiseAgreements.single.agreementRate, 0.5);
      expect(report.pairwiseAgreements.single.disagreementCaseIds, ['GEN.1.1:vulgata:creavit']);

      // Verify homograph collision, cross-edition leak, and provenance-promotion guards.
      final violationReport = evaluateSenseRankingSeparately([
        SenseRankingEvaluationCase(
          caseId: 'guard-check',
          verseRef: 'GEN.1.1',
          editionId: 'vulgata',
          surfaceForm: 'creavit',
          lemma: 'creo',
          expectedMorphology: const LexicalMorphology(pos: 'VERB'),
          reviewedSenseIds: const [georgesCreate],
          excludedHomographIds: const [georgesCreon],
          rankingsByBackend: const {
            SenseRankerKind.crispEmbed: [
              SenseRankingCandidate(
                senseId: georgesCreon,
                score: 0.95,
                rank: 1,
                morphology: LexicalMorphology(pos: 'PROPN'),
                promotedToReviewed: true,
              ),
              SenseRankingCandidate(senseId: lewisCreate, score: 0.80, rank: 2),
            ],
          },
        ),
      ]);
      expect(violationReport.reviewedEquivalencesUntouched, isFalse);
      final bad = violationReport.backendReports[SenseRankerKind.crispEmbed]!;
      expect(bad.homographCollisions, 1);
      expect(bad.crossEditionLeaks, 1);
      expect(bad.provenanceViolations, 1);
      expect(bad.disagreements.single.reason, contains('promoted_to_reviewed_violation'));
      expect(bad.disagreements.single.reason, contains('homograph_or_morphology_collision'));
    },
  );

  test(
    'Hatch-Redpath concordance verification checks Greek columns, verb stems, and MT-to-LXX verse numbering across books before surfacing links',
    () {
      final mtMulti = _pack('wlc-multi', 'hbo', [
        (
          'GEN.1.1',
          [
            ('בָּרָא', {'lemma': 'ברא', 'pos': 'VERB', 'morph': 'qal'}),
          ],
        ),
        (
          'GEN.2.4',
          [
            (
              'בְּהִבָּרְאָם',
              {'lemma': 'ברא', 'pos': 'VERB', 'morph': 'Binyan=Niphal|VerbForm=Inf'},
            ),
          ],
        ),
        (
          'EXO.20.13',
          [
            ('תִּרְצָח', {'lemma': 'רצח', 'pos': 'VERB', 'morph': 'qal'}),
          ],
        ),
        (
          'PSA.51.12',
          [
            ('בְּרָא', {'lemma': 'ברא', 'pos': 'VERB', 'morph': 'qal'}),
          ],
        ),
        (
          'PSA.106.8',
          [
            (
              'וַיּוֹשִׁיעֵם',
              {'lemma': 'ישע', 'pos': 'VERB', 'morph': 'Binyan=Hiphil|Tense=Wayyiqtol'},
            ),
          ],
        ),
        (
          'ISA.40.1',
          [
            ('נַחֲמוּ', {'lemma': 'נחם', 'pos': 'VERB', 'morph': 'Binyan=Piel|Mood=Imp'}),
          ],
        ),
      ]);

      final lxxMulti = _pack('lxx-swete-multi', 'grc', [
        (
          'GEN.1.1',
          [
            ('ἐποίησεν', {'lemma': 'ποιέω', 'pos': 'VERB'}),
          ],
        ),
        (
          'GEN.2.4',
          [
            ('ἐγένετο', {'lemma': 'γίγνομαι', 'pos': 'VERB'}),
          ],
        ),
        (
          'EXO.20.15',
          [
            ('φονεύσεις', {'lemma': 'φονεύω', 'pos': 'VERB'}),
          ],
        ),
        (
          'PSA.50.12',
          [
            ('κτίσον', {'lemma': 'κτίζω', 'pos': 'VERB'}),
          ],
        ),
        (
          'PSA.51.12',
          [
            ('κτίσον', {'lemma': 'κτίζω', 'pos': 'VERB'}),
          ],
        ),
        (
          'PSA.105.8',
          [
            ('ἔσωσεν', {'lemma': 'σῴζω', 'pos': 'VERB'}),
          ],
        ),
        (
          'ISA.40.1',
          [
            ('παρακαλεῖτε', {'lemma': 'παρακαλέω', 'pos': 'VERB'}),
          ],
        ),
      ], numbering: 'lxx');

      const keys = <HatchRedpathIndexKey>[
        HatchRedpathIndexKey(
          greekPageColumn: '1154a',
          concordanceKey: '5a',
          greekPrintedHeadword: 'ποιεῖν',
          greekNormalizedLemma: 'ποιέω',
          hebrewLemma: 'ברא',
          hebrewStem: 'qal',
          hebrewIndexPage: 'p. 226',
        ),
        HatchRedpathIndexKey(
          greekPageColumn: '259b',
          concordanceKey: '7b',
          greekPrintedHeadword: 'γίνεσθαι',
          greekNormalizedLemma: 'γίγνομαι',
          hebrewLemma: 'ברא',
          hebrewStem: 'niphal',
          hebrewIndexPage: 'p. 226',
        ),
        HatchRedpathIndexKey(
          greekPageColumn: '1433c',
          concordanceKey: '1a',
          greekPrintedHeadword: 'φονεύειν',
          greekNormalizedLemma: 'φονεύω',
          hebrewLemma: 'רצח',
          hebrewStem: 'qal',
        ),
        HatchRedpathIndexKey(
          greekPageColumn: '794b',
          concordanceKey: '1a',
          greekPrintedHeadword: 'κτίζειν',
          greekNormalizedLemma: 'κτίζω',
          hebrewLemma: 'ברא',
          hebrewStem: 'qal',
          hebrewIndexPage: 'p. 226',
        ),
        HatchRedpathIndexKey(
          greekPageColumn: '1326b',
          concordanceKey: '1c',
          greekPrintedHeadword: 'σώζειν',
          greekNormalizedLemma: 'σῴζω',
          hebrewLemma: 'ישע',
          hebrewStem: 'hiphil',
        ),
        HatchRedpathIndexKey(
          greekPageColumn: '1061c',
          concordanceKey: '1b',
          greekPrintedHeadword: 'παρακαλεῖν',
          greekNormalizedLemma: 'παρακαλέω',
          hebrewLemma: 'נחם',
          hebrewStem: 'piel',
        ),
      ];
      final keyMap = {for (final k in keys) k.qualifiedKey: k};

      // All 6 multi-book, multi-stem occurrences (including shifted LXX EXO.20.15,
      // PSA.50.12, PSA.105.8) verify cleanly.
      final goodReport = verifyHatchRedpathConcordanceLinks(
        mtPack: mtMulti,
        lxxPack: lxxMulti,
        greekColumnKeys: keyMap,
        occurrences: const [
          HatchRedpathOccurrence(
            mtVerseRef: 'GEN.1.1',
            lxxVerseRef: 'GEN.1.1',
            greekPageColumn: '1154a',
            concordanceKey: '5a',
            hebrewLemma: 'ברא',
            hebrewStem: 'qal',
          ),
          HatchRedpathOccurrence(
            mtVerseRef: 'GEN.2.4',
            lxxVerseRef: 'GEN.2.4',
            greekPageColumn: '259b',
            concordanceKey: '7b',
            hebrewLemma: 'ברא',
            hebrewStem: 'niphal',
          ),
          HatchRedpathOccurrence(
            mtVerseRef: 'EXO.20.13',
            lxxVerseRef: 'EXO.20.15',
            greekPageColumn: '1433c',
            concordanceKey: '1a',
            hebrewLemma: 'רצח',
            hebrewStem: 'qal',
          ),
          HatchRedpathOccurrence(
            mtVerseRef: 'PSA.51.12',
            lxxVerseRef: 'PSA.50.12',
            greekPageColumn: '794b',
            concordanceKey: '1a',
            hebrewLemma: 'ברא',
            hebrewStem: 'qal',
          ),
          HatchRedpathOccurrence(
            mtVerseRef: 'PSA.106.8',
            lxxVerseRef: 'PSA.105.8',
            greekPageColumn: '1326b',
            concordanceKey: '1c',
            hebrewLemma: 'ישע',
            hebrewStem: 'hiphil',
          ),
          HatchRedpathOccurrence(
            mtVerseRef: 'ISA.40.1',
            lxxVerseRef: 'ISA.40.1',
            greekPageColumn: '1061c',
            concordanceKey: '1b',
            hebrewLemma: 'נחם',
            hebrewStem: 'piel',
          ),
        ],
      );

      expect(
        goodReport.allVerified,
        isTrue,
        reason: '${goodReport.issues.map((i) => i.message).toList()}',
      );
      expect(goodReport.verifiedLinks, hasLength(6));
      expect(goodReport.booksCovered, {'GEN', 'EXO', 'PSA', 'ISA'});
      expect(goodReport.stemsCovered, {'qal', 'niphal', 'piel', 'hiphil'});
      expect(
        goodReport.verifiedLinks[3].link.sourceAuthority,
        contains('PSA.51.12 MT ↔ PSA.50.12 LXX'),
      );
      expect(
        goodReport.verifiedLinks[2].link.sourceAuthority,
        contains('EXO.20.13 MT ↔ EXO.20.15 LXX'),
      );
      expect(goodReport.toJson()['allVerified'], isTrue);

      // Guard: mismatched verse numbering, wrong stem, unknown key, and unattested Greek
      // lemma are withheld from verifiedLinks.
      final guarded = verifyHatchRedpathConcordanceLinks(
        mtPack: mtMulti,
        lxxPack: lxxMulti,
        greekColumnKeys: keyMap,
        occurrences: const [
          // Unshifted Psalm 51:12 wrongly cited as LXX PSA.51.12 instead of PSA.50.12
          HatchRedpathOccurrence(
            mtVerseRef: 'PSA.51.12',
            lxxVerseRef: 'PSA.51.12',
            greekPageColumn: '794b',
            concordanceKey: '1a',
            hebrewLemma: 'ברא',
            hebrewStem: 'qal',
          ),
          // Wrong verb stem (qal claimed for niphal GEN.2.4)
          HatchRedpathOccurrence(
            mtVerseRef: 'GEN.2.4',
            lxxVerseRef: 'GEN.2.4',
            greekPageColumn: '259b',
            concordanceKey: '7b',
            hebrewLemma: 'ברא',
            hebrewStem: 'qal',
          ),
          // Unknown Greek column key
          HatchRedpathOccurrence(
            mtVerseRef: 'GEN.1.1',
            lxxVerseRef: 'GEN.1.1',
            greekPageColumn: '1154a',
            concordanceKey: '99z',
            hebrewLemma: 'ברא',
            hebrewStem: 'qal',
          ),
          // Valid key & verse numbering, but wrong Greek lemma for GEN.1.1 (κτίζω not in GEN.1.1)
          HatchRedpathOccurrence(
            mtVerseRef: 'GEN.1.1',
            lxxVerseRef: 'GEN.1.1',
            greekPageColumn: '794b',
            concordanceKey: '1a',
            hebrewLemma: 'ברא',
            hebrewStem: 'qal',
          ),
        ],
      );

      expect(guarded.allVerified, isFalse);
      expect(guarded.verifiedLinks, isEmpty);
      expect(guarded.rejectedOccurrences, hasLength(4));
      final kinds = guarded.issues.map((i) => i.kind).toSet();
      expect(
        kinds,
        containsAll([
          HatchRedpathIssueKind.verseNumberingMismatch,
          HatchRedpathIssueKind.hebrewStemMismatch,
          HatchRedpathIssueKind.hebrewLemmaOrStemNotAttested,
          HatchRedpathIssueKind.unknownIndexKey,
          HatchRedpathIssueKind.greekLemmaNotAttested,
        ]),
      );
    },
  );
}
