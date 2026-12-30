import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _buildPack({
  required String id,
  required String title,
  required String language,
  required String numbering,
  required List<(String ref, List<String> words)> verses,
  Map<String, List<List<String>>> layers = const {},
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: language,
      references: 'bible',
      numbering: numbering,
      licence: Licence.parse('CC0-1.0'),
      attribution: '$title contributors',
      source: 'fixture',
    ),
  );
  for (var v = 0; v < verses.length; v++) {
    final (ref, words) = verses[v];
    b.passage(ref);
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  for (final entry in layers.entries) {
    final flat = <String>[for (final verseValues in entry.value) ...verseValues];
    b.layer(entry.key, flat);
  }
  return Pack.open(b.build());
}

void main() {
  group('BIB-10: structural MT ↔ LXX divergence register', () {
    test('flags major structural divergences by book and MT/LXX reference', () {
      final jerMt = septuagintDivergencesForRef('JER.46.1');
      expect(jerMt.map((d) => d.id), contains('jer-oracles-reordering'));
      expect(jerMt.first.kind, SeptuagintDivergenceKind.reorderedChapters);

      final jerLxx = septuagintDivergencesForRef('JER.26.1', isLxx: true);
      expect(jerLxx.map((d) => d.id), contains('jer-oracles-reordering'));

      final psaMerge = septuagintDivergencesForRef('PSA.10.1');
      expect(psaMerge.map((d) => d.id), contains('psa-9-10-merge'));

      final psa151 = septuagintDivergencesForRef('PSA.151.1', isLxx: true);
      expect(psa151.map((d) => d.id), contains('psa-151-plus'));

      final exoTabernacle = septuagintDivergencesForRef('EXO.36.8');
      expect(exoTabernacle.map((d) => d.id), contains('exo-tabernacle-order'));

      expect(septuagintDivergencesForBook('PRO'), isNotEmpty);
      expect(septuagintDivergencesForBook('GEN'), isEmpty);
    });
  });

  group('BIB-10: Hebrew ↔ Greek Septuagint lexical correspondences', () {
    test('resolves Strong-linked MT ↔ LXX correspondences across LXX Psalm numbering', () {
      final mt = _buildPack(
        id: 'wlc-test',
        title: 'WLC Test',
        language: 'he',
        numbering: 'original',
        verses: const [
          ('PSA.23.6', ['טוֹב', 'וָחֶסֶד', 'יִרְדְּפוּנִי']),
          ('PSA.10.1', ['לָמָה', 'יְהוָה']),
          ('PSA.136.1', ['כִּי', 'לְעוֹלָם', 'חַסְדּוֹ']),
          // Unmatched verse absent in LXX pack
          ('JER.33.14', ['חֶסֶד', 'וֶאֱמֶת']),
        ],
        layers: const {
          'lemma~': [
            ['טוֹב', 'חֶסֶד', 'רדף'],
            ['לָמָה', 'יְהוָה'],
            ['כִּי', 'עוֹלָם', 'חֶסֶד'],
            ['חֶסֶד', 'אֱמֶת'],
          ],
          'strong': [
            ['H2896', 'H2617', 'H7291'],
            ['H4100', 'H3068'],
            ['H3588', 'H5769', 'H2617'],
            ['H2617', 'H571'],
          ],
        },
      );

      final lxx = _buildPack(
        id: 'lxx-test',
        title: 'LXX Test',
        language: 'grc',
        numbering: 'lxx',
        verses: const [
          // MT PSA.23.6 corresponds to LXX PSA.22.6
          ('PSA.22.6', ['τὸ', 'ἔλεός', 'σου']),
          // MT PSA.10.1 corresponds to LXX PSA.9.22
          ('PSA.9.22', ['ἵνα', 'τί', 'κύριε']),
          // MT PSA.136.1 corresponds to LXX PSA.135.1
          ('PSA.135.1', ['ὅτι', 'εἰς', 'τὸν', 'αἰῶνα', 'τὸ', 'ἔλεος', 'αὐτοῦ']),
        ],
        layers: const {
          'lemma~': [
            ['ὁ', 'ἔλεος', 'σύ'],
            ['ἵνα', 'τίς', 'κύριος'],
            ['ὅτι', 'εἰς', 'ὁ', 'αἰών', 'ὁ', 'ἔλεος', 'αὐτός'],
          ],
          'strong': [
            ['', 'H2617', ''],
            ['H4100', '', 'H3068'],
            ['H3588', '', '', 'H5769', '', 'H2617', ''],
          ],
        },
      );

      // Query by Hebrew lemma (diacritic-folded)
      final heToGrc = extractSeptuagintCorrespondences(hebrew: mt, greek: lxx, query: 'חסד');
      expect(heToGrc.totalMatchedPassages, 3);
      expect(heToGrc.alignedPassages, 2);
      expect(heToGrc.unmatchedPassages, 1);
      expect(heToGrc.renderings, hasLength(1));
      final eleos = heToGrc.renderings.single;
      expect(eleos.targetLemma, 'ἔλεος');
      expect(eleos.count, 2);
      expect(eleos.share, closeTo(1.0, 1e-9));
      expect(eleos.editorialCount, 2);
      expect(eleos.automaticCount, 0);
      expect(eleos.cooccurrenceCount, 0);
      expect(eleos.attestations.map((a) => '${a.mtRef}->${a.lxxRef}').toSet(), {
        'PSA.23.6->PSA.22.6',
        'PSA.136.1->PSA.135.1',
      });

      // Query by Strong's number directly
      final byStrong = extractSeptuagintCorrespondences(hebrew: mt, greek: lxx, query: 'H2617');
      expect(byStrong.renderings.single.targetLemma, 'ἔλεος');
      expect(byStrong.renderings.single.count, 2);

      // Reverse direction: Greek LXX -> Hebrew MT
      final grcToHe = extractSeptuagintCorrespondences(
        hebrew: mt,
        greek: lxx,
        query: 'ἔλεος',
        direction: SeptuagintDirection.greekToHebrew,
      );
      expect(grcToHe.renderings.single.targetLemma, 'חֶסֶד');
      expect(grcToHe.renderings.single.count, 2);

      // Divergent Psalm 9–10 merge is flagged automatically on attestations
      final psa10 = extractSeptuagintCorrespondences(hebrew: mt, greek: lxx, query: 'H3068');
      expect(psa10.divergentPassages, 1);
      expect(
        psa10.renderings.single.attestations.single.divergences.map((d) => d.id),
        contains('psa-9-10-merge'),
      );
    });

    test('distinguishes automatic alignment and unaligned verse co-occurrence cleanly', () {
      final mtUnlinked = _buildPack(
        id: 'mt-unlinked',
        title: 'MT Unlinked',
        language: 'he',
        numbering: 'original',
        verses: const [
          ('GEN.1.1', ['בְּרֵאשִׁית', 'בָּרָא', 'אֱלֹהִים']),
        ],
      );
      final lxxUnlinked = _buildPack(
        id: 'lxx-unlinked',
        title: 'LXX Unlinked',
        language: 'grc',
        numbering: 'lxx',
        verses: const [
          ('GEN.1.1', ['ἐν', 'ἀρχῇ', 'ἐποίησεν', 'ὁ', 'θεός']),
        ],
      );

      // Strict mode (no fallback): zero renderings rather than fabricating links
      final strict = extractSeptuagintCorrespondences(
        hebrew: mtUnlinked,
        greek: lxxUnlinked,
        query: 'אלהים',
        allowVerseCooccurrenceFallback: false,
      );
      expect(strict.alignedPassages, 1);
      expect(strict.renderings, isEmpty);

      // With co-occurrence fallback: explicitly labelled verseCooccurrence & sure=false
      final fallback = extractSeptuagintCorrespondences(
        hebrew: mtUnlinked,
        greek: lxxUnlinked,
        query: 'אלהים',
        allowVerseCooccurrenceFallback: true,
      );
      expect(fallback.renderings, isNotEmpty);
      for (final group in fallback.renderings) {
        expect(group.editorialCount, 0);
        expect(group.automaticCount, 0);
        expect(group.cooccurrenceCount, group.count);
        for (final att in group.attestations) {
          expect(att.evidenceKind, SeptuagintEvidenceKind.verseCooccurrence);
          expect(att.sure, isFalse);
        }
      }

      // Direct automatic edition link layer -> automaticAligned
      final lxxAuto = _buildPack(
        id: 'lxx-auto',
        title: 'LXX Auto',
        language: 'grc',
        numbering: 'lxx',
        verses: const [
          ('GEN.1.1', ['ἐν', 'ἀρχῇ', 'ἐποίησεν', 'ὁ', 'θεός']),
        ],
        layers: const {
          'link:mt-unlinked': [
            ['', '1', '2', '', '3'],
          ],
        },
      );
      final auto = extractSeptuagintCorrespondences(
        hebrew: mtUnlinked,
        greek: lxxAuto,
        query: 'אלהים',
      );
      expect(auto.renderings.single.targetForm, 'θεός');
      expect(auto.renderings.single.automaticCount, 1);
      expect(auto.renderings.single.editorialCount, 0);
      expect(auto.toJson()['hebrewEditionId'], 'mt-unlinked');
    });
  });
}
