import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _latinPack({
  required String id,
  required String title,
  required String author,
  required List<(String ref, List<String> words, List<String> lemmas)> passages,
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      author: author,
      language: 'la',
      references: 'numbers',
      licence: Licence.parse('CC0-1.0'),
      attribution: '$title fixture',
      source: 'fixture',
    ),
  );
  final allLemmas = <String>[];
  for (final (ref, words, lemmas) in passages) {
    b.passage(ref);
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
      allLemmas.add(lemmas[i]);
    }
  }
  b.layer('lemma~', allLemmas);
  return Pack.open(b.build());
}

void main() {
  group('MED-33: combined lemma concordance, quotation, and paraphrase search', () {
    late Pack aristotleLatin;
    late Pack aquinas;

    setUp(() {
      aristotleLatin = _latinPack(
        id: 'aristotle-da-la',
        title: 'De anima (translatio vetus)',
        author: 'Aristotle',
        passages: const [
          (
            '3.5',
            [
              'intellectus',
              'agens',
              'separabilis',
              'et',
              'impassibilis',
              'et',
              'immixtus',
              'substantia',
              'actu',
              'existens',
            ],
            [
              'intellectus',
              'agens',
              'separabilis',
              'et',
              'impassibilis',
              'et',
              'immixtus',
              'substantia',
              'actus',
              'existo',
            ],
          ),
          (
            '1.1',
            ['anima', 'est', 'principium', 'animalium', 'quod', 'autem', 'non', 'enim'],
            ['anima', 'esse', 'principium', 'animal', 'quod', 'autem', 'non', 'enim'],
          ),
        ],
      );

      aquinas = _latinPack(
        id: 'aquinas-st-1',
        title: 'Summa theologiae I',
        author: 'Thomas Aquinas',
        passages: const [
          // Passage 1: Verbatim quotation of De anima 3.5
          (
            'q79.a3',
            [
              'ut',
              'Philosophus',
              'dicit',
              'intellectus',
              'agens',
              'separabilis',
              'et',
              'impassibilis',
              'et',
              'immixtus',
            ],
            [
              'ut',
              'philosophus',
              'dico',
              'intellectus',
              'agens',
              'separabilis',
              'et',
              'impassibilis',
              'et',
              'immixtus',
            ],
          ),
          // Passage 2: Non-contiguous inflected scholastic paraphrase of De anima 3.5
          (
            'q79.a4',
            [
              'ergo',
              'substantiam',
              'intellectus',
              'agentis',
              'oportet',
              'ponere',
              'separabilem',
              'atque',
              'actu',
              'immixtam',
            ],
            [
              'ergo',
              'substantia',
              'intellectus',
              'agens',
              'oportet',
              'pono',
              'separabilis',
              'atque',
              'actus',
              'immixtus',
            ],
          ),
          // Passage 3: Stop-word heavy unrelated passage (negative control)
          (
            'q1.a1',
            ['quod', 'autem', 'non', 'enim', 'est', 'ergo', 'igitur', 'sicut'],
            ['quod', 'autem', 'non', 'enim', 'esse', 'ergo', 'igitur', 'sicut'],
          ),
        ],
      );
    });

    test('matches inflected lemmas across editions with matchAll toggle', () {
      final anyHits = searchLemmaConcordance(
        [aristotleLatin, aquinas],
        ['intellectus', 'principium'],
        matchAll: false,
      );
      expect(anyHits.map((h) => '${h.editionId}:${h.ref}').toSet(), {
        'aristotle-da-la:3.5',
        'aristotle-da-la:1.1',
        'aquinas-st-1:q79.a3',
        'aquinas-st-1:q79.a4',
      });

      final allHits = searchLemmaConcordance(
        [aristotleLatin, aquinas],
        ['intellectus', 'agens'],
        matchAll: true,
      );
      expect(allHits.map((h) => '${h.editionId}:${h.ref}').toSet(), {
        'aristotle-da-la:3.5',
        'aquinas-st-1:q79.a3',
        'aquinas-st-1:q79.a4',
      });
      // Confirm inflected form 'agentis' matched query lemma 'agens'
      final q79a4 = allHits.singleWhere((h) => h.ref == 'q79.a4');
      expect(q79a4.matchedForms, contains('agentis'));
      expect(q79a4.matchedLemmas, contains('agens'));
    });

    test('combines lemma concordances with verbatim quotations and non-contiguous paraphrases', () {
      final report = searchLemmaQuotationsAndParaphrases(
        citingEditions: [aquinas],
        sourceEditions: [aristotleLatin],
        queries: ['intellectus', 'agens'],
        matchAllQueries: true,
        minQuotationTokens: 4,
        minParaphraseLemmas: 4,
      );

      expect(report.editionsSearched, 2);
      expect(report.concordanceHits, hasLength(3));

      // q79.a3 -> 3.5 is a verbatim contiguous quotation
      expect(report.quotations, hasLength(1));
      expect(report.quotations.single.citingRef, 'q79.a3');
      expect(report.quotations.single.sourceRef, '3.5');
      expect(report.quotations.single.sharedTokens, greaterThanOrEqualTo(4));

      // q79.a4 -> 3.5 is a reordered/inflected paraphrase (not verbatim) and is NOT duplicated with q79.a3
      expect(report.paraphrases, hasLength(1));
      final para = report.paraphrases.single;
      expect(para.citingRef, 'q79.a4');
      expect(para.sourceRef, '3.5');
      expect(para.evidenceKind, DependenceEvidenceKind.paraphraseCandidate);
      expect(para.status, QuotationReviewStatus.candidate);
      expect(
        para.sharedLemmas,
        containsAll(['actus', 'agens', 'immixtus', 'intellectus', 'separabilis', 'substantia']),
      );
      expect(para.containmentScore, greaterThan(0.5));
      expect(para.weightedScore, greaterThan(0.5));

      // Serialization round-trip sanity check
      final json = report.toJson();
      expect((json['quotations'] as List), hasLength(1));
      expect((json['paraphrases'] as List), hasLength(1));
    });

    test('rejects stop-word-only passages as negative controls', () {
      final paraphrases = extractParaphraseCandidates(
        aquinas,
        aristotleLatin,
        minSharedLemmas: 2,
        minContainment: 0.2,
      );
      expect(paraphrases.where((p) => p.citingRef == 'q1.a1'), isEmpty);
    });
  });
}
