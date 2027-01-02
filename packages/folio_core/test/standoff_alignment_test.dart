import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String lang, Map<String, List<String>> passages, {String? revision}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: lang,
      edition: 'test',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
      revision: revision,
    ),
  );
  for (final MapEntry(key: ref, value: words) in passages.entries) {
    b.passage(ref);
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  return Pack.open(b.build());
}

void main() {
  group('StandoffAlignment (PAIR-05)', () {
    late Pack arabic;
    late Pack english;
    late AlignmentExchangeDocument doc;

    setUp(() {
      // Deliberately distinct native passage references (no shared numbering, no -as- copy).
      arabic = _pack('arabic-wikisource.ghazali-munqidh', 'ar', {
        '1.1': ['الحمد', 'لله', 'رب', 'العالمين.', 'أما', 'بعد'],
        '1.2': ['فقد', 'سألتني', 'أيها', 'الأخ'],
        '1.3': ['فصل', 'محذوف'],
      }, revision: 'rev-ar-1');
      english = _pack('wikisource.al-ghazali-confessions', 'en', {
        'ch1.p1': ['Praise', 'be', 'to', 'God', 'Lord', 'of', 'the', 'worlds.'],
        'ch1.p2': ['Now', 'then,', 'you', 'have', 'asked', 'me,', 'O', 'brother.'],
      }, revision: 'rev-en-1');

      doc = AlignmentExchangeDocument(
        provenance: const AlignmentExchangeProvenance(
          sourceEditionId: 'arabic-wikisource.ghazali-munqidh',
          targetEditionId: 'wikisource.al-ghazali-confessions',
          sourceLanguage: 'ar',
          targetLanguage: 'en',
          sourceRevision: 'rev-ar-1',
          targetRevision: 'rev-en-1',
          modelId: 'pair04-hierarchical',
          modelRevision: 'v1',
        ),
        units: const [
          // Paragraph units: 1.1 + 1.2 map to ch1.p1 + ch1.p2; 1.3 is a 1:0 omission.
          AlignmentUnit(
            id: 'p1',
            granularity: AlignmentGranularity.paragraph,
            sourceSpans: [AlignmentSpan(ref: '1.1')],
            targetSpans: [
              AlignmentSpan(ref: 'ch1.p1'),
              AlignmentSpan(ref: 'ch1.p2', startToken: 0, endToken: 2),
            ],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.91,
          ),
          AlignmentUnit(
            id: 'p2',
            granularity: AlignmentGranularity.paragraph,
            sourceSpans: [AlignmentSpan(ref: '1.2')],
            targetSpans: [AlignmentSpan(ref: 'ch1.p2', startToken: 2, endToken: 8)],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.89,
          ),
          AlignmentUnit(
            id: 'p3',
            granularity: AlignmentGranularity.paragraph,
            sourceSpans: [AlignmentSpan(ref: '1.3')],
            targetSpans: [],
            origin: AlignmentLinkOrigin.automatic,
          ),
          // Sentence units
          AlignmentUnit(
            id: 's1',
            granularity: AlignmentGranularity.sentence,
            sourceSpans: [AlignmentSpan(ref: '1.1', startToken: 0, endToken: 4)],
            targetSpans: [AlignmentSpan(ref: 'ch1.p1', startToken: 0, endToken: 8)],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.95,
          ),
          AlignmentUnit(
            id: 's2',
            granularity: AlignmentGranularity.sentence,
            sourceSpans: [AlignmentSpan(ref: '1.1', startToken: 4, endToken: 6)],
            targetSpans: [AlignmentSpan(ref: 'ch1.p2', startToken: 0, endToken: 2)],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.88,
          ),
          AlignmentUnit(
            id: 's3',
            granularity: AlignmentGranularity.sentence,
            sourceSpans: [AlignmentSpan(ref: '1.2', startToken: 0, endToken: 4)],
            targetSpans: [AlignmentSpan(ref: 'ch1.p2', startToken: 2, endToken: 8)],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.92,
          ),
          AlignmentUnit(
            id: 's4',
            granularity: AlignmentGranularity.sentence,
            sourceSpans: [AlignmentSpan(ref: '1.3', startToken: 0, endToken: 2)],
            targetSpans: [],
            origin: AlignmentLinkOrigin.automatic,
          ),
          // Word units (including multiword 1:2 and doubtful < 0.65)
          AlignmentUnit(
            id: 'w1',
            granularity: AlignmentGranularity.word,
            sourceSpans: [AlignmentSpan(ref: '1.1', startToken: 0, endToken: 1)],
            targetSpans: [AlignmentSpan(ref: 'ch1.p1', startToken: 0, endToken: 1)],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.94,
          ),
          AlignmentUnit(
            id: 'w2',
            granularity: AlignmentGranularity.word,
            sourceSpans: [AlignmentSpan(ref: '1.1', startToken: 1, endToken: 2)],
            targetSpans: [AlignmentSpan(ref: 'ch1.p1', startToken: 2, endToken: 4)],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.91,
          ),
          AlignmentUnit(
            id: 'w3',
            granularity: AlignmentGranularity.word,
            sourceSpans: [AlignmentSpan(ref: '1.1', startToken: 2, endToken: 3)],
            targetSpans: [AlignmentSpan(ref: 'ch1.p1', startToken: 4, endToken: 5)],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.52, // doubtful -> sure == false
          ),
          AlignmentUnit(
            id: 'w4',
            granularity: AlignmentGranularity.word,
            sourceSpans: [AlignmentSpan(ref: '1.2', startToken: 3, endToken: 4)],
            targetSpans: [AlignmentSpan(ref: 'ch1.p2', startToken: 7, endToken: 8)],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.96,
          ),
        ],
      );
    });

    tearDown(() {
      StandoffAlignment.unregister(arabic, english);
    });

    test('hydrates all four reader views bidirectionally without re-slicing', () {
      expect(linked(arabic, english), isFalse);
      expect(StandoffAlignment.register(arabic, english, doc), isTrue);

      // Provenance stays honest (automatic, never claimed editorial)
      expect(linked(arabic, english), isTrue);
      expect(linked(english, arabic), isTrue);
      expect(linkedByPeople(arabic, english), isFalse);
      expect(StandoffAlignment.of(arabic, english)!.methodLabel, 'standoff-automatic');

      // 1 & 2. Side-by-side & per-passage preserving native refs + 1:0 omission
      final beside0 = partBeside(arabic, 0, english);
      expect(beside0, hasLength(2));
      expect(english.text(beside0[0].from, beside0[0].to), 'Praise be to God Lord of the worlds.');
      expect(english.text(beside0[1].from, beside0[1].to), 'Now then,');
      expect(beginningBeside(arabic, 0, english), [0, 1]);
      // Omitted passage 1.3 maps to empty target stretches, never fabricated
      expect(partBeside(arabic, 2, english), isEmpty);

      // 3. Per-sentence alignedLines (2 sentences in passage 0, 1 in passage 1, 1:0 in passage 2)
      final lines0 = alignedLines(arabic, 0, english);
      expect(lines0, hasLength(2));
      expect(arabic.text(lines0[0].source!.from, lines0[0].source!.to), 'الحمد لله رب العالمين.');
      expect(
        english.text(lines0[0].other.single.from, lines0[0].other.single.to),
        'Praise be to God Lord of the worlds.',
      );
      expect(arabic.text(lines0[1].source!.from, lines0[1].source!.to), 'أما بعد');
      expect(english.text(lines0[1].other.single.from, lines0[1].other.single.to), 'Now then,');

      final lines2 = alignedLines(arabic, 2, english);
      expect(lines2, hasLength(1));
      expect(lines2.single.other, isEmpty);

      // 4. Per-word links & interlinear (including multiword 1:2 and doubtful '?' flag)
      final wLinks = linksOf(arabic, 0, english);
      expect(wLinks.length, 4); // الحمد->Praise, لله->to+God, رب->Lord(?)
      expect(wLinks.where((l) => l.source == 0).single.sure, isTrue);
      expect(wLinks.where((l) => l.source == 2).single.sure, isFalse);

      final cols = interlinear(arabic, 0, english);
      expect(cols[0].text(arabic), 'الحمد');
      expect(cols[0].translationText(english), 'Praise');
      expect(cols[0].sure, isTrue);
      expect(cols[1].text(arabic), 'لله');
      expect(cols[1].translationText(english), 'to God');
      expect(cols[2].text(arabic), 'رب');
      expect(cols[2].translationText(english), 'Lord');
      expect(cols[2].sure, isFalse);

      // Reverse direction (English -> Arabic) works seamlessly
      final revLines = alignedLines(english, 0, arabic);
      expect(revLines, hasLength(1));
      expect(
        arabic.text(revLines.single.other.single.from, revLines.single.other.single.to),
        'الحمد لله رب العالمين.',
      );
      final revCols = interlinear(english, 1, arabic);
      expect(revCols.last.text(english), 'brother.');
      expect(revCols.last.translationText(arabic), 'الأخ');
    });

    test('accepts a cleanup revision only when declared alignment spans retain their text', () {
      final revised = _pack(arabic.info.id, 'ar', {
        '1.1': ['الحمد', 'لله'],
      }, revision: 'rev-ar-clean');
      final changed = _pack(arabic.info.id, 'ar', {
        '1.1': ['الحمد', 'رب'],
      }, revision: 'rev-ar-clean');
      final exchange = AlignmentExchangeDocument(
        provenance: AlignmentExchangeProvenance(
          sourceEditionId: arabic.info.id,
          targetEditionId: english.info.id,
          sourceRevision: 'rev-ar-1',
          targetRevision: 'rev-en-1',
          settings: const {'revalidateSourceSpans': true},
        ),
        units: const [
          AlignmentUnit(
            id: 'para',
            granularity: AlignmentGranularity.paragraph,
            sourceSpans: [AlignmentSpan(ref: '1.1', text: 'الحمد لله')],
            targetSpans: [AlignmentSpan(ref: 'ch1.p1')],
          ),
        ],
      );
      expect(StandoffAlignment.register(english, revised, exchange), isTrue);
      expect(StandoffAlignment.register(english, changed, exchange), isFalse);
    });

    test('accepts the declared revision of an alternate pack build', () {
      final installed = _pack(arabic.info.id, 'ar', {
        '1.1': ['الحمد', 'لله'],
      }, revision: 'download-revision');
      final unrelated = _pack(arabic.info.id, 'ar', {
        '1.1': ['الحمد', 'لله'],
      }, revision: 'unlisted-revision');
      final exchange = AlignmentExchangeDocument(
        provenance: AlignmentExchangeProvenance(
          sourceEditionId: arabic.info.id,
          targetEditionId: english.info.id,
          sourceRevision: 'repository-revision',
          targetRevision: 'rev-en-1',
          settings: const {
            'sourceCompatibleRevisions': ['download-revision'],
          },
        ),
        units: const [
          AlignmentUnit(
            id: 'para',
            granularity: AlignmentGranularity.paragraph,
            sourceSpans: [AlignmentSpan(ref: '1.1')],
            targetSpans: [AlignmentSpan(ref: 'ch1.p1')],
          ),
        ],
      );
      expect(StandoffAlignment.register(english, installed, exchange), isTrue);
      expect(StandoffAlignment.register(english, unrelated, exchange), isFalse);
    });

    test('rejects stale revision or mismatched edition IDs safely', () {
      final staleArabic = _pack('arabic-wikisource.ghazali-munqidh', 'ar', {
        '1.1': ['الحمد'],
      }, revision: 'rev-ar-999');
      expect(StandoffAlignment.register(staleArabic, english, doc), isFalse);
      expect(StandoffAlignment.of(staleArabic, english), isNull);

      final wrongTarget = _pack('other.pack', 'en', {
        '1': ['hello'],
      });
      expect(StandoffAlignment.register(arabic, wrongTarget, doc), isFalse);
    });

    test('round-trips JSON cleanly and hydrates after decodeJson', () {
      final decoded = AlignmentExchangeDocument.decodeJson(doc.encodeJson());
      expect(standTogether(arabic, english), isFalse);
      expect(
        StandoffAlignment.register(english, arabic, decoded),
        isTrue,
      ); // registered in reverse arg order
      expect(standTogether(arabic, english), isTrue);
      expect(standTogether(english, arabic), isTrue);
      expect(linked(arabic, english), isTrue);
      expect(linksOf(arabic, 1, english).single.word, english.start(1) + 7);
    });

    test('computes canonical pair keys, validates IDs, and summarizes provenance', () {
      expect(
        standoffPairKey('arabic-wikisource.ghazali-munqidh', 'ghazali-munqidh-en-field'),
        'arabic-wikisource.ghazali-munqidh__ghazali-munqidh-en-field',
      );
      expect(
        standoffPairKey('ghazali-munqidh-en-field', 'arabic-wikisource.ghazali-munqidh'),
        'arabic-wikisource.ghazali-munqidh__ghazali-munqidh-en-field',
      );
      expect(isValidStandoffEditionId('../evil'), isFalse);
      expect(isValidStandoffEditionId('a/b'), isFalse);
      expect(isValidStandoffEditionId('a__b'), isFalse);
      expect(isValidStandoffEditionId('ghazali-munqidh-en-field'), isTrue);

      final summary = summarizeStandoffAlignment(doc);
      expect(summary.isEditorial, isFalse);
      expect(summary.methodLabel, 'standoff-automatic');
      expect(summary.paragraphUnits, 3);
      expect(summary.sentenceUnits, 4);
      expect(summary.wordUnits, 4);
      expect(summary.unalignedUnits, 2);
      expect(summary.manyToManyUnits, 1);
      expect(summary.automaticUnits, doc.units.length);
      expect(summary.editorialUnits, 0);
    });
  });
}
