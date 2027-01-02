import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String language, Map<String, String> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Held-out fixture',
      source: 'fixture',
      references: 'numbers',
    ),
  );
  for (final MapEntry(:key, :value) in passages.entries) {
    b.passage(key);
    final words = value.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  return Pack.open(b.build());
}

void main() {
  test(
    'SCH-05: runQuotationBenchmark measures multi-tradition precision/recall, folds diacritics, rejects short distractors, and keeps hits unreviewed',
    () {
      final laSrc = _pack('la-src', 'la', const {
        '1': 'In principio creavit Deus caelum et terram.',
        '2': 'Omnes homines natura scire desiderant.',
      });
      final laComm = _pack('la-comm', 'la', const {
        'q1': 'Dicit Scriptura in principio creavit Deus caelum et terram hic.',
        'q2': 'Negativum: in principio dixit magister aliud verbum.',
      });

      final heSrc = _pack('he-src', 'hbo', const {
        '1': 'בְּרֵאשִׁית בָּרָא אֱלֹהִים אֵת הַשָּׁמַיִם וְאֵת הָאָרֶץ',
      });
      final heComm = _pack('he-comm', 'he', const {
        'c1': 'כמו שכתוב בראשית ברא אלהים את השמים ואת הארץ ודרשו.',
        'c2': 'הערה בראשית דברי המחבר על דבר אחר.',
      });

      final arSrc = _pack('ar-src', 'ar', const {
        '1': 'قُلْ هُوَ اللَّهُ أَحَدٌ اللَّهُ الصَّمَدُ',
      });
      final arComm = _pack('ar-comm', 'ar', const {
        't1': 'استدل بقوله قل هو الله أحد الله الصمد في التوحيد.',
      });

      final panels = [
        QuotationBenchmarkPanel(
          name: 'latin',
          language: 'la',
          citing: laComm,
          source: laSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'la-comm',
              citingRef: 'q1',
              sourceEditionId: 'la-src',
              sourceRef: '1',
              citingStart: 2,
              citingEnd: 9,
              sourceStart: 0,
              sourceEnd: 7,
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'hebrew',
          language: 'hbo',
          citing: heComm,
          source: heSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'he-comm',
              citingRef: 'c1',
              sourceEditionId: 'he-src',
              sourceRef: '1',
              citingStart: 2,
              citingEnd: 9,
              sourceStart: 0,
              sourceEnd: 7,
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'arabic',
          language: 'ar',
          citing: arComm,
          source: arSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'ar-comm',
              citingRef: 't1',
              sourceEditionId: 'ar-src',
              sourceRef: '1',
              citingStart: 2,
              citingEnd: 8,
              sourceStart: 0,
              sourceEnd: 6,
            ),
          ],
        ),
      ];

      final report = runQuotationBenchmark(panels, minSharedTokens: 4);
      expect(report.panels, hasLength(3));
      expect(report.aggregate.truePositives, 3);
      expect(report.aggregate.falsePositives, 0);
      expect(report.aggregate.falseNegatives, 0);
      expect(report.aggregate.precision, 1.0);
      expect(report.aggregate.recall, 1.0);
      expect(report.aggregate.f1, 1.0);
      expect(report.aggregate.spanAccuracy, 1.0);
      expect(report.aggregate.unreviewedCount, 3);

      // Every auto-detected hit remains tagged as unreviewed candidate.
      for (final panel in report.panels) {
        for (final hit in panel.candidates) {
          expect(hit.status, QuotationReviewStatus.candidate);
          expect(hit.evidenceKind, ParallelEvidenceKind.candidateParallel);
        }
      }

      // Lowering minSharedTokens to 2 picks up the Latin 2-token distractor ("in principio") as FP.
      final loose = runQuotationBenchmark(panels, minSharedTokens: 2);
      expect(loose.aggregate.falsePositives, greaterThanOrEqualTo(1));
      expect(loose.aggregate.precision, lessThan(1.0));
    },
  );

  test(
    'SCH-05: 6-panel multi-tradition commentary benchmark verifies Greek, Latin, Arabic, Judaeo-Arabic, Hebrew, negative controls, and Semitic proclitics',
    () {
      // 1. Greek commentary quoting Aristotle Metaphysics (with polytonic/monotonic variance + negative control)
      final grcSrc = _pack('arist-met', 'grc', const {
        '1028a': 'τὸ ὂν λέγεται πολλαχῶς πρὸς ἓν καὶ μίαν τινὰ φύσιν.',
      });
      final grcComm = _pack('alex-comm', 'grc', const {
        'p1': 'φησὶν ὁ φιλόσοφος το ον λεγεται πολλαχως προς εν και μιαν τινα φυσιν ἐνταῦθα.',
        'neg1': 'το ον και η ουσια διαφερουσιν ἐν τῇ φύσει.',
      });

      // 2. Latin scholastic commentary quoting Augustine + scholastic formulaic negative control
      final laSrc = _pack('aug-trin', 'la', const {
        '10.11': 'Memoria intelligentia et voluntas non sunt tres vitae sed una vita.',
      });
      final laComm = _pack('aq-st', 'la', const {
        'q93':
            'Augustinus dicit memoria intelligentia et voluntas non sunt tres vitae sed una vita.',
        'neg1': 'Respondeo dicendum quod memoria et voluntas pertinent ad animam rationalem.',
      });

      // 3. Arabic philosophical refutation quoting vocalized Ghazali with proclitic attachment
      final arSrc = _pack('ghaz-tahafut', 'ar', const {
        '17.1': 'الاقتران بين ما يعتقد في العادة سببا وما يعتقد مسببا ليس ضروريا',
      });
      final arComm = _pack('rushd-tahafut', 'ar', const {
        '17.1': 'قال والاقتران بين ما يعتقد في العادة سببا وما يعتقد مسببا ليس ضروريا عندنا',
        'neg1': 'والعادة في الطبيعة لا تنفي السبب الفاعل في الفلسفة.',
      });

      // 4. Judaeo-Arabic commentary quoting Maimonides Guide in Hebrew script
      final jrbSrc = _pack('maim-jrb', 'jrb', const {
        'I.73': 'אעלם אן אלעאלם כלה מרכב מן גואהר פרדה לא תתגזא',
      });
      final jrbComm = _pack('comm-jrb', 'jrb', const {
        'c1': 'קאל אלרב אעלם אן אלעאלם כלה מרכב מן גואהר פרדה לא תתגזא פי אלמקדמה',
        'neg1': 'קאל אלרב אן אלעאלם מחדת מן אלעדם.',
      });

      // 5. Hebrew commentary quoting Ibn Tibbon Moreh Nevukhim
      final heSrc = _pack('maim-he', 'he', const {
        'I.50': 'דע כי האמונה אינה הענין הנאמר בפה אבל הענין המצוייר בנפש',
      });
      final heComm = _pack('narboni-he', 'he', const {
        'c1': 'ופירש כי האמונה אינה הענין הנאמר בפה אבל הענין המצוייר בנפש וזה אמת',
        'neg1': 'והאמונה האמיתית היא השגת האמת בנפש האדם.',
      });

      // 6. Pure negative-control panel: zero gold quotations, shared philosophical vocabulary only
      final negSrc = _pack('neg-src', 'la', const {
        '1': 'Substantia prima est individua et separata ab accidentibus in natura.',
      });
      final negComm = _pack('neg-comm', 'la', const {
        '1': 'De substantia et accidentibus disputant philosophi in metaphysica nova.',
      });

      final panels = [
        QuotationBenchmarkPanel(
          name: 'greek-commentary',
          language: 'grc',
          citing: grcComm,
          source: grcSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'alex-comm',
              citingRef: 'p1',
              sourceEditionId: 'arist-met',
              sourceRef: '1028a',
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'latin-scholastic',
          language: 'la',
          citing: laComm,
          source: laSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'aq-st',
              citingRef: 'q93',
              sourceEditionId: 'aug-trin',
              sourceRef: '10.11',
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'arabic-refutation',
          language: 'ar',
          citing: arComm,
          source: arSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'rushd-tahafut',
              citingRef: '17.1',
              sourceEditionId: 'ghaz-tahafut',
              sourceRef: '17.1',
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'judaeo-arabic-commentary',
          language: 'jrb',
          citing: jrbComm,
          source: jrbSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'comm-jrb',
              citingRef: 'c1',
              sourceEditionId: 'maim-jrb',
              sourceRef: 'I.73',
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'hebrew-commentary',
          language: 'he',
          citing: heComm,
          source: heSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'narboni-he',
              citingRef: 'c1',
              sourceEditionId: 'maim-he',
              sourceRef: 'I.50',
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'syriac-proclitic-commentary',
          language: 'syc',
          citing: _pack('barheb-syc', 'syc', {
            '1.1': 'ܐܡܪ ܕܗܘܢܐ ܥܒܘܕܐ ܡܦܩ ܠܡܬܝܕܥܢܐ ܡܢ ܚܝܠܐ ܠܡܥܒܕܢܘܬܐ',
          }),
          source: _pack('arist-syc', 'syc', {'3.5': 'ܗܘܢܐ ܥܒܘܕܐ ܡܦܩ ܡܬܝܕܥܢܐ ܡܢ ܚܝܠܐ ܡܥܒܕܢܘܬܐ'}),
          gold: const [
            QuotationGold(
              citingEditionId: 'barheb-syc',
              citingRef: '1.1',
              sourceEditionId: 'arist-syc',
              sourceRef: '3.5',
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'persian-commentary',
          language: 'fa',
          citing: _pack('suhr-fa', 'fa', {
            '2.1': 'حکیم گوید واجب الوجود به ذات خود موجود است و علت اولی باشد',
          }),
          source: _pack('sina-fa', 'fa', {'1.2': 'واجب الوجود به ذات خود موجود است'}),
          gold: const [
            QuotationGold(
              citingEditionId: 'suhr-fa',
              citingRef: '2.1',
              sourceEditionId: 'sina-fa',
              sourceRef: '1.2',
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'sanskrit-bhashya',
          language: 'sa',
          citing: _pack('shankara-sa', 'sa', {
            '1.1.2': 'श्रुतिर्हि अथातो ब्रह्मजिज्ञासा जन्माद्यस्य यतः इति दर्शयति',
          }),
          source: _pack('bs-sa', 'sa', {'1.1.1': 'अथातो ब्रह्मजिज्ञासा जन्माद्यस्य यतः'}),
          gold: const [
            QuotationGold(
              citingEditionId: 'shankara-sa',
              citingRef: '1.1.2',
              sourceEditionId: 'bs-sa',
              sourceRef: '1.1.1',
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'negative-control',
          language: 'la',
          citing: negComm,
          source: negSrc,
          gold: const [],
        ),
      ];

      final report = runQuotationBenchmark(
        panels,
        minSharedTokens: 4,
        stripSemiticProclitics: true,
      );
      expect(report.panels, hasLength(9));
      expect(report.aggregate.truePositives, 8);
      expect(report.aggregate.falsePositives, 0);
      expect(report.aggregate.falseNegatives, 0);
      expect(report.aggregate.precision, 1.0);
      expect(report.aggregate.recall, 1.0);
      expect(report.aggregate.f1, 1.0);

      // Verify proclitic-tolerant matching captures the opening prefixed token "والاقتران" cleanly.
      final arHit = report.panels[2].candidates.single;
      expect(arHit.citingStart, 1);
      expect(arHit.sourceStart, 0);
      expect(arHit.sharedTokens, 12);

      // Verify Syriac proclitic stripping matches ܕܗܘܢܐ → ܗܘܢܐ and ܠܡܬܝܕܥܢܐ → ܡܬܝܕܥܢܐ.
      final sycHit = report.panels[5].candidates.single;
      expect(sycHit.sharedTokens, 7);
      final sycSingle = extractPassageQuotationCandidates(
        panels[5].citing,
        0,
        panels[5].source,
        minSharedTokens: 4,
        stripSemiticProclitics: true,
      );
      expect(sycSingle, hasLength(1));
      expect(sycSingle.single.sharedTokens, 7);

      // Verify pure negative control emits 0 false positives.
      expect(report.panels[8].candidates, isEmpty);
      expect(report.panels[8].evaluation.falsePositives, 0);

      // Verify TSV candidate export & Markdown benchmark table formatting.
      final tsv = exportQuotationCandidatesTsv(report.panels[2].candidates);
      expect(tsv, startsWith('citing_edition\tciting_ref\tciting_start\tciting_end\t'));
      expect(tsv, contains('rushd-tahafut\t17.1\t1\t13\tghaz-tahafut\t17.1'));
      final md = exportQuotationBenchmarkMarkdown(report);
      expect(md, contains('| Panel | Lang | TP | FP | FN | Precision | Recall | F1 |'));
      expect(md, contains('| syriac-proclitic-commentary | `syc` | 1 | 0 | 0 | 100.0% |'));
      expect(md, contains('| **Aggregate** (`min=4`) | — | **8** | **0** | **0** | **100.0%** |'));
    },
  );
}
