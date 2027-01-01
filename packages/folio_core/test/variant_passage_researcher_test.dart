import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _buildPack({
  required String id,
  required String title,
  required String author,
  required String language,
  required List<(String ref, List<String> words, List<String>? lemmas, List<String>? roots)>
  passages,
  String revision = 'rev-1',
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      author: author,
      language: language,
      references: 'plain',
      licence: Licence.parse('CC0-1.0'),
      attribution: '$author Fixture',
      source: 'https://example.org/$id',
      revision: revision,
    ),
  );
  final allLemmas = <String>[];
  final allRoots = <String>[];
  var hasLemmas = false;
  var hasRoots = false;
  for (final (ref, words, lemmas, roots) in passages) {
    b.passage(ref);
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
    if (lemmas != null) {
      hasLemmas = true;
      allLemmas.addAll(lemmas);
    } else {
      allLemmas.addAll(List.filled(words.length, ''));
    }
    if (roots != null) {
      hasRoots = true;
      allRoots.addAll(roots);
    } else {
      allRoots.addAll(List.filled(words.length, ''));
    }
  }
  if (hasLemmas) b.layer('lemma', allLemmas);
  if (hasRoots) b.layer('root', allRoots);
  return Pack.open(b.build());
}

void main() {
  group('CAT-10: Independent Arabic quotation & paraphrase benchmark', () {
    final shifa = _buildPack(
      id: 'sina-shifa',
      title: 'al-Shifa: Ilahiyyat',
      author: 'Ibn Sina',
      language: 'ar',
      passages: [
        (
          '1.6',
          ['واجب', 'الوجود', 'بذاته', 'واحد', 'لا', 'شريك', 'له', 'في', 'الحقيقة'],
          ['واجب', 'وجود', 'ذات', 'واحد', 'لا', 'شريك', 'له', 'في', 'حقيقة'],
          ['وجب', 'وجد', 'ذوت', 'وحد', '', 'شرك', '', '', 'حقق'],
        ),
        (
          '1.7',
          ['الممكن', 'يحتاج', 'إلى', 'علة', 'خارجية', 'في', 'الوجود'],
          ['ممكن', 'احتاج', 'إلى', 'علة', 'خارجي', 'في', 'وجود'],
          ['مكن', 'حوج', '', 'علل', 'خرج', '', 'وجد'],
        ),
      ],
    );

    final tahafut = _buildPack(
      id: 'ghazali-tahafut',
      title: 'Tahafut al-Falasifa',
      author: 'Al-Ghazali',
      language: 'ar',
      passages: [
        // Variant quotation with synonym "الضروري" + proclitic "والوجود" + reordered terms.
        (
          '4.2',
          ['زعموا', 'أن', 'الضروري', 'بالوجود', 'واحد', 'بذاته', 'ولا', 'شريك', 'له'],
          ['زعم', 'أن', 'ضروري', 'وجود', 'واحد', 'ذات', 'لا', 'شريك', 'له'],
          ['زعم', '', 'ضرر', 'وجد', 'وحد', 'ذوت', '', 'شرك', ''],
        ),
        // Distractor: shares only "الوجود" without required terms -> must NOT match.
        (
          '9.1',
          ['الوجود', 'في', 'الأذهان', 'غير', 'الأعيان', 'المادية'],
          ['وجود', 'في', 'ذهن', 'غير', 'عين', 'مادي'],
          ['وجد', '', 'ذهن', 'غير', 'عين', 'مدد'],
        ),
      ],
    );

    final rushd = _buildPack(
      id: 'rushd-tahafut',
      title: 'Tahafut al-Tahafut',
      author: 'Ibn Rushd',
      language: 'ar',
      passages: [
        // Root-level paraphrase matching root:وجب + root:وجد + root:وحد.
        (
          '4.5',
          ['إن', 'الموجود', 'الواجب', 'متوحد', 'بذاته', 'ولا', 'كثرة', 'فيه'],
          ['إن', 'موجود', 'واجب', 'متوحد', 'ذات', 'لا', 'كثرة', 'فيه'],
          ['', 'وجد', 'وجب', 'وحد', 'ذوت', '', 'كثر', ''],
        ),
      ],
    );

    test(
      'achieves 1.0 precision and 1.0 recall on Arabic quotation/paraphrase fixture and labels candidates honestly',
      () {
        final corpus = [shifa, tahafut, rushd];
        final cases = [
          VariantBenchmarkCase(
            id: 'ar-surface-synonym-clitic',
            description: 'Arabic synonym + clitic-aware variant quotation retrieval',
            query: VariantPassageQuery(
              terms: [
                VariantQueryTerm(
                  alternatives: ['واجب', 'ضروري'],
                  requirement: VariantTermRequirement.required,
                  cliticAware: true,
                ),
                VariantQueryTerm(
                  alternatives: ['وجود'],
                  requirement: VariantTermRequirement.required,
                  cliticAware: true,
                ),
                VariantQueryTerm(
                  alternatives: ['واحد', 'شريك'],
                  requirement: VariantTermRequirement.optional,
                  cliticAware: true,
                ),
              ],
              minCoverage: 0.67,
              windowTokens: 12,
            ),
            expectedTargets: {'sina-shifa:1.6', 'ghazali-tahafut:4.2'},
          ),
          VariantBenchmarkCase(
            id: 'ar-root-paraphrase',
            description: 'Arabic morphological root paraphrase retrieval',
            query: VariantPassageQuery(
              terms: [
                VariantQueryTerm(
                  alternatives: ['وجب'],
                  layer: VariantTermLayer.root,
                  requirement: VariantTermRequirement.required,
                ),
                VariantQueryTerm(
                  alternatives: ['وجد'],
                  layer: VariantTermLayer.root,
                  requirement: VariantTermRequirement.required,
                ),
                VariantQueryTerm(
                  alternatives: ['وحد'],
                  layer: VariantTermLayer.root,
                  requirement: VariantTermRequirement.required,
                ),
              ],
              minCoverage: 1.0,
              windowTokens: 10,
            ),
            expectedTargets: {'sina-shifa:1.6', 'rushd-tahafut:4.5'},
          ),
        ];

        final metrics = evaluateVariantResearcher(corpus, cases);
        expect(metrics.precision, 1.0);
        expect(metrics.recall, 1.0);
        expect(metrics.f1, 1.0);

        // Verify candidate labelling, exact token spans, and explainable breakdown.
        final report = searchVariantPassages(corpus, cases.first.query);
        for (final hit in report.candidates) {
          expect(hit.status, QuotationReviewStatus.candidate);
          expect(hit.toJson()['candidateNotice'], contains('not a proven textual variant'));
          expect(hit.endToken, greaterThan(hit.startToken));
          expect(hit.explanation, contains('coverage'));
        }
      },
    );
  });

  group('CAT-10: Historical-translation fixture & boundary tests', () {
    final moerbeke = _buildPack(
      id: 'moerbeke-da',
      title: 'De anima (trans. Moerbeke)',
      author: 'Aristotle',
      language: 'la',
      passages: [
        (
          'III.5',
          ['hic', 'intellectus', 'separabilis', 'et', 'impassibilis', 'et', 'immixtus', 'est'],
          ['hic', 'intellectus', 'separabilis', 'et', 'impassibilis', 'et', 'immixtus', 'sum'],
          null,
        ),
      ],
    );

    final argyropoulos = _buildPack(
      id: 'argyropoulos-da',
      title: 'De anima (trans. Argyropoulos)',
      author: 'Aristotle',
      language: 'la',
      passages: [
        // Renaissance synonym substitution: "mens" for "intellectus", "abiuncta" for "separabilis", reordered.
        (
          'III.5',
          ['haec', 'autem', 'immixta', 'mens', 'abiuncta', 'atque', 'impassibilis', 'videtur'],
          ['hic', 'autem', 'immixtus', 'mens', 'abiunctus', 'atque', 'impassibilis', 'video'],
          null,
        ),
        // Negative control distractor: only 1 optional word.
        (
          'I.1',
          ['anima', 'est', 'principium', 'animalium', 'immixta'],
          ['anima', 'sum', 'principium', 'animal', 'immixtus'],
          null,
        ),
      ],
    );

    test(
      'retrieves historical-translation synonym variants and respects ordered vs unordered constraint',
      () {
        final corpus = [moerbeke, argyropoulos];
        final unorderedQuery = VariantPassageQuery(
          terms: [
            VariantQueryTerm(
              alternatives: ['intellectus', 'mens'],
              layer: VariantTermLayer.lemma,
              requirement: VariantTermRequirement.required,
            ),
            VariantQueryTerm(
              alternatives: ['separabilis', 'abiunctus'],
              layer: VariantTermLayer.lemma,
              requirement: VariantTermRequirement.required,
            ),
            VariantQueryTerm(
              alternatives: ['immixtus'],
              layer: VariantTermLayer.lemma,
              requirement: VariantTermRequirement.optional,
            ),
          ],
          minCoverage: 0.67,
          windowTokens: 10,
          order: VariantOrderConstraint.unordered,
        );

        final unordered = searchVariantPassages(corpus, unorderedQuery);
        expect(
          unordered.candidates.map((c) => c.targetKey),
          containsAll(['moerbeke-da:III.5', 'argyropoulos-da:III.5']),
        );
        expect(
          unordered.candidates.map((c) => c.targetKey),
          isNot(contains('argyropoulos-da:I.1')),
        );
        // Moerbeke matches in exact query order (orderScore=1.0) so ranks ahead of reordered Argyropoulos.
        expect(unordered.candidates.first.editionId, 'moerbeke-da');
        expect(unordered.candidates.first.orderScore, 1.0);
        expect(unordered.candidates.last.orderScore, lessThan(1.0));

        // Enforcing ordered constraint excludes the reordered Renaissance translation cleanly.
        final ordered = searchVariantPassages(
          corpus,
          VariantPassageQuery(
            terms: unorderedQuery.terms,
            minCoverage: 1.0,
            windowTokens: 10,
            order: VariantOrderConstraint.ordered,
          ),
        );
        expect(ordered.candidates.map((c) => c.targetKey), ['moerbeke-da:III.5']);
      },
    );

    test(
      'enforces exact window boundary, cross-passage boundary, selection seeding, and missing-layer warnings',
      () {
        final boundaryPack = _buildPack(
          id: 'boundary-la',
          title: 'Boundary Fixture',
          author: 'Anonymous',
          language: 'la',
          passages: [
            ('1', ['alpha', 'x1', 'x2', 'x3', 'beta'], null, null),
            ('2', ['gamma', 'y1', 'delta'], null, null),
          ],
        );

        // Span [0, 5) has width 5: windowTokens=4 must NOT match, windowTokens=5 MUST match.
        final q = VariantPassageQuery(
          terms: [
            VariantQueryTerm(alternatives: ['alpha']),
            VariantQueryTerm(alternatives: ['beta']),
          ],
          minCoverage: 1.0,
          windowTokens: 4,
        );
        expect(searchVariantPassages([boundaryPack], q).candidates, isEmpty);

        final qExact = VariantPassageQuery(terms: q.terms, minCoverage: 1.0, windowTokens: 5);
        final exactHits = searchVariantPassages([boundaryPack], qExact).candidates;
        expect(exactHits, hasLength(1));
        expect(exactHits.single.startToken, 0);
        expect(exactHits.single.endToken, 5);

        // Cross-passage boundary: "beta" (end of passage 1) + "gamma" (start of passage 2).
        final crossBlocked = searchVariantPassages(
          [boundaryPack],
          VariantPassageQuery(
            terms: [
              VariantQueryTerm(alternatives: ['beta']),
              VariantQueryTerm(alternatives: ['gamma']),
            ],
            minCoverage: 1.0,
            windowTokens: 4,
            allowCrossPassage: false,
          ),
        );
        expect(crossBlocked.candidates, isEmpty);

        final crossAllowed = searchVariantPassages(
          [boundaryPack],
          VariantPassageQuery(
            terms: [
              VariantQueryTerm(alternatives: ['beta']),
              VariantQueryTerm(alternatives: ['gamma']),
            ],
            minCoverage: 1.0,
            windowTokens: 4,
            allowCrossPassage: true,
          ),
        );
        expect(crossAllowed.candidates, hasLength(1));
        expect(crossAllowed.candidates.single.crossesPassages, isTrue);
        expect(crossAllowed.candidates.single.ref, '1');
        expect(crossAllowed.candidates.single.endRef, '2');

        // Missing layer warning when root layer is absent and fallbackToSurface=false.
        final missingLayer = searchVariantPassages(
          [boundaryPack],
          VariantPassageQuery(
            terms: [
              VariantQueryTerm(alternatives: ['alpha'], layer: VariantTermLayer.root),
            ],
            fallbackToSurface: false,
          ),
        );
        expect(missingLayer.candidates, isEmpty);
        expect(missingLayer.warnings.single, contains('missing layer(s) root'));

        // Selection seeding extracts distinctive content terms cleanly.
        final seeded = VariantPassageQuery.fromSelection(moerbeke, 0, moerbeke.end(0));
        expect(seeded.terms, isNotEmpty);
        expect(seeded.terms.first.requirement, VariantTermRequirement.required);
      },
    );
  });
}
