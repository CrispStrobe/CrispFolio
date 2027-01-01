import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, List<String> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Constructed fixture',
      source: 'test',
    ),
  );
  for (var p = 0; p < passages.length; p++) {
    b.passage('${p + 1}');
    for (final w in passages[p].split(' ')) {
      b.token(w);
    }
  }
  return Pack.open(b.build());
}

void main() {
  final source = _pack('source', [
    'et et et lux lux veritas',
    'et sapientia veritas',
    'et fides lumen',
  ]);
  final target = _pack('target', ['et lux veritas']);
  const baseConfig = TesseraeConfig(stopwordCount: 0, soundWeight: 0, useConceptBridge: false);
  test('explicit and source-DF filters preserve passage offsets and rarity denominators', () {
    final baseline = scanTesseraeAllusions(source, target, config: baseConfig);
    expect(baseline.map((r) => r.match.sourceRef), containsAll(['1', '2']));
    Map<String, Object?>? receipt;
    final filtered = scanTesseraeAllusions(
      source,
      target,
      config: const TesseraeConfig(
        stopwordCount: 0,
        excludeTerms: ['ET'],
        maxSourceDfRatio: 2 / 3,
        soundWeight: 0,
        useConceptBridge: false,
      ),
      onAnchorSelection: (r) => receipt = r,
    );
    expect(receipt!['source_df_excluded'], ['et']);
    expect(receipt!['explicit_excluded'], ['et']);
    expect(receipt!['source_tokens_for_rarity'], 12);
    expect(receipt!['target_tokens_for_rarity'], 3);
    expect(filtered.single.sharedTerms, ['lux', 'ueritas']);
    final original = baseline.singleWhere((r) => r.match.sourceRef == '1');
    expect(filtered.single.match.sourceStart, original.match.sourceStart);
    expect(filtered.single.match.sourceEnd, original.match.sourceEnd);
    expect(filtered.single.match.targetStart, original.match.targetStart);
    expect(filtered.single.match.targetEnd, original.match.targetEnd);
    expect(filtered.single.sourceSpanDistance, original.sourceSpanDistance);
    expect(filtered.single.targetSpanDistance, original.targetSpanDistance);
  });
  test(
    'source DF policy ignores target frequency and does not count repeated tokens as documents',
    () {
      List<Object?> excluded(Pack q) {
        Map<String, Object?>? receipt;
        scanTesseraeAllusions(
          source,
          q,
          config: const TesseraeConfig(
            stopwordCount: 0,
            maxSourceDfRatio: 2 / 3,
            useConceptBridge: false,
          ),
          onAnchorSelection: (r) => receipt = r,
        );
        return (receipt!['source_df_excluded'] as List).cast<Object?>();
      }

      expect(excluded(target), ['et']);
      expect(excluded(_pack('other', ['lux lux lux lux veritas'])), ['et']);
      expect(
        () => scanTesseraeAllusions(
          source,
          target,
          config: const TesseraeConfig(maxSourceDfRatio: 0),
        ),
        throwsFormatException,
      );
      expect(
        () =>
            scanTesseraeAllusions(source, target, config: const TesseraeConfig(minSharedTerms: 1)),
        throwsFormatException,
      );
    },
  );
  test('serialized Tesserae anchor recipe reaches production index', () {
    const recipe = ReuseRecipe(
      mode: ReuseMode.tesserae,
      tesseraeStopwordCount: 0,
      tesseraeExcludeTerms: ['et'],
      tesseraeMaxSourceDfRatio: 2 / 3,
    );
    final copy = ReuseRecipe.fromJson(recipe.toJson());
    expect(copy.toJson(), recipe.toJson());
    expect(
      ReuseIndex.build([source], recipe: copy).scan(target).map((m) => m.sourceRef),
      contains('1'),
    );
    expect(
      () => ReuseIndex.build([source], recipe: const ReuseRecipe(tesseraeExcludeTerms: ['et'])),
      throwsFormatException,
    );
  });
}
