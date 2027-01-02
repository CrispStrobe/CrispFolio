import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('builds Tier B GPL-3.0 stand-off QAC overlay with treebank edges and extracts lexicon', () {
    final baseBuilder = PackBuilder(
      PackInfo(
        id: 'quran-base',
        title: 'Quran Base',
        language: 'ar',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test://base',
        references: 'plain',
      ),
    );
    baseBuilder
      ..passage('1.1')
      ..token('بسم')
      ..token('الله')
      ..token('الرحمن')
      ..token('الرحيم');
    final basePack = Pack.open(baseBuilder.build());

    const qacSubset = '''
LOCATION\tFORM\tTAG\tFEATURES
(1:1:1:1)\tbi\tP\tPREFIX|bi+
(1:1:1:2)\tsomi\tN\tSTEM|POS:N|LEM:{som|ROOT:smw|M|GEN
(1:1:2:1)\t{ll~ahi\tPN\tSTEM|POS:PN|LEM:{ll~ah|ROOT:Alh|GEN
(1:1:3:1)\t{l\tDET\tPREFIX|Al+
(1:1:3:2)\tr~aHoma`ni\tADJ\tSTEM|POS:ADJ|LEM:r~aHoma`n|ROOT:rHm|MS|GEN
(1:1:4:1)\t{l\tDET\tPREFIX|Al+
(1:1:4:2)\tr~aHiymi\tADJ\tSTEM|POS:ADJ|LEM:r~aHiym|ROOT:rHm|MS|GEN
''';
    const treebank = '''
(1:1:2:1)\t(1:1:1:2)\tmudaf
(1:1:3:2)\t(1:1:2:1)\tsifa
(1:1:4:2)\t(1:1:2:1)\tsifa
''';

    final built = buildQacStandOffOverlay(qacSubset, basePack: basePack, treebankSource: treebank);
    expect(built.matchedWords, 4);
    expect(built.unmatchedWords, 0);
    expect(built.overlay.info.licence.id, 'GPL-3.0-or-later');
    expect(built.overlay.info.licence.corpusTier, CorpusTier.b);
    expect(built.overlay.info.licence.storeSafe, isFalse);

    final merged = CorpusGraph.of(basePack, overlays: [built.overlay]);
    expect(merged.featureValue('root', 0), 'سمو');
    expect(merged.featureValue('root', 1), 'اله');
    expect(merged.featureValue('root', 2), 'رحم');
    expect(merged.featureValue('pos', 2), 'adj');
    expect(merged.edgesOut('dep', 1), isNotEmpty);
    expect(merged.edgesOut('dep', 1).first.to, 0);
    expect(merged.edgesOut('dep', 1).first.value, 'mudaf');

    final lexicon = extractQacLexicon(qacSubset);
    expect(lexicon.first.root, 'رحم');
    expect(lexicon.first.occurrences, 2);
    expect(lexicon.first.lemmas, hasLength(2));

    // QUL word-by-word stand-off overlay
    final qulJson = jsonEncode({
      '1:1:1': {'translation': 'In the name', 'transliteration': 'bismi'},
      '1:1:2': {'translation': 'of Allah', 'transliteration': 'llahi'},
    });
    final qul = buildQulWordOverlay(
      qulJson,
      basePack: basePack,
      overlayInfo: PackInfo(
        id: 'qul-wbw-overlay',
        title: 'QUL WBW',
        language: 'en',
        licence: Licence.parse('CC-BY-4.0'),
        attribution: 'QUL',
        source: 'https://qul.tarteel.ai',
      ),
    );
    expect(qul.matchedWords, 2);
    final qulGraph = CorpusGraph.of(basePack, overlays: [qul.overlay]);
    expect(qulGraph.featureValue('gloss', 0), 'In the name');
  });

  test('disambiguates high-frequency Quranic weak roots with proclitics', () {
    expect(quranWeakRootGuess('قُلْ'), 'قول');
    expect(quranWeakRootGuess('وَقَالُوا'), 'قول');
    expect(quranWeakRootGuess('بِسْمِ'), 'سمو');
    expect(quranWeakRootGuess('لِلَّهِ'), 'أله');
    expect(quranWeakRootGuess('وَالصَّلَاةَ'), 'صلو');
    expect(quranWeakRootGuess('اتَّقُوا'), 'وقي');
  });

  test('exposes Quran local presets and Flügel crosswalk descriptors', () {
    expect(
      quranLocalPresets.map((p) => p.id),
      containsAll(['tanzil-uthmani', 'qul-wbw', 'qac-morphology']),
    );
    for (final entry in quranEditionRegistry) {
      if (entry.readerId case final id?) {
        final reader = quranEditions.singleWhere((e) => e.info().id == id);
        expect(reader.info().language, entry.language);
      }
    }
    final rodwell = quranEditionRegistry.singleWhere((e) => e.id == 'rodwell');
    expect(rodwell.numberingSystem, VerseNumberingSystem.fluegel);
    expect(rodwell.crosswalkRequired, isTrue);
    expect(rodwell.tier, CorpusTier.a);
  });
}
