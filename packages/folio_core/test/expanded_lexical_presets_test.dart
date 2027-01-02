import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('existing v1 presets are exactly unchanged', () {
    for (final language in [
      'en',
      'eng',
      'la',
      'lat',
      'grc',
      'el',
      'de',
      'deu',
      'fr',
      'fra',
      'fre',
      'ar',
      'ara',
      'he',
      'heb',
      'hbo',
    ]) {
      expect(commonFunctionWordsV2(language), commonFunctionWordsV1(language));
    }
  });

  test('new opt-in language lists match literal anchors and retain negation', () {
    const examples = {
      'it': ('il', 'non'),
      'es': ('el', 'no'),
      'pt': ('de', 'não'),
      'nl': ('de', 'niet'),
      'fa': ('از', 'نه'),
      'sa': ('च', 'न'),
      'pi': ('ca', 'na'),
      'pl': ('oraz', 'nie'),
      'ru': ('или', 'не'),
      'tr': ('ve', 'değil'),
    };
    for (final entry in examples.entries) {
      final lang = entry.key;
      final terms = commonFunctionWordsV2(lang);
      expect(commonFunctionWordsV1(lang), isEmpty);
      expect(terms, isNotEmpty);
      expect(terms.toSet().length, terms.length);
      expect(terms.every((term) => !RegExp(r'\s').hasMatch(term)), isTrue);
      final exclusions = LexicalExclusions(terms, lang);
      expect(exclusions.matches(entry.value.$1), isTrue);
      expect(exclusions.matches(entry.value.$2), isFalse);
      expect(exclusions.matches('unrelated-fixture'), isFalse);
      expect(commonFunctionWordsV2('$lang-x-test'), terms);
    }
    expect(commonFunctionWordsV2('und'), isEmpty);
    expect(commonFunctionWordsV2('san'), commonFunctionWordsV2('sa'));
    expect(commonFunctionWordsV2('rus'), commonFunctionWordsV2('ru'));
    expect(commonFunctionWordsV2('fas'), commonFunctionWordsV2('fa'));
  });

  test('candidate exclusions remain exact words and do not rewrite tokens', () {
    final terms = commonFunctionWordsV2('es');
    final profile = LexicalCandidateProfile(
      language: 'es',
      operation: 'features',
      layer: 'surface',
      documentUnit: 'pack',
      excludeTerms: terms,
    );
    expect(LexicalCandidateProfile.fromJson(profile.toJson()).excludeTerms, profile.excludeTerms);
    final b = PackBuilder(
      PackInfo(
        id: 'example',
        title: 'Example',
        language: 'es',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Constructed fixture',
        source: 'test',
      ),
    )..passage('1');
    for (final token in ['el', 'no', 'camino', 'de', 'luz']) {
      b.token(token);
    }
    final pack = Pack.open(b.build());
    final exclusions = LexicalExclusions(profile.excludeTerms, pack.info.language);
    final kept = [
      for (var i = 0; i < pack.tokenCount; i++)
        if (!exclusions.matches(pack.layer('text')!.value(i))) i,
    ];
    expect(kept, [1, 2, 4]);
    expect(pack.tokenCount, 5);
  });
}
