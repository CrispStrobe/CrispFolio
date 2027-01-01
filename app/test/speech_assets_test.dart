import 'dart:io';

import 'package:crispfolio/data/speech_assets.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final catalog = SpeechAssets.decode(File('assets/crispasr.json').readAsStringSync());
  test('files have immutable URLs and unique digests', () {
    expect(catalog.all.length, greaterThan(600));
    expect(
      catalog.all.where((f) => !f.verified && f.kind != 'documentation').map((f) => f.url),
      isEmpty,
    );
    expect(catalog.all.map((f) => f.digest).toSet().length, catalog.all.length);
    expect(catalog.all.map((f) => f.url).toSet().length, catalog.all.length);
  });
  test('language, task, query, format and installed state intersect', () {
    final german = catalog.select(language: 'de-DE', task: 'voice', gguf: true, playable: true);
    expect(german, hasLength(4));
    final arabic = catalog.select(language: 'ar-EG', playable: true, gguf: true);
    expect(arabic, hasLength(9));
    expect(arabic.where((item) => item.backend == 'pokka-tts'), hasLength(6));
    expect(arabic.first.file, 'tiny-voca-f16.gguf');
    final ready = catalog.select(language: 'ar', playable: true, downloaded: {arabic.last.url});
    expect(ready.first, arabic.last);
    for (final item in arabic) {
      final voice = catalog.voices[item.url]!;
      expect(voice.supports('ar_EG'), isTrue);
      expect(voice.files, [item]);
      final keys = voice.options({item.url}).map((v) => v.$1);
      if (item.backend == 'tiny-voca') {
        expect(keys, [
          'folio:tiny-voca:${item.file}:arcs_male',
          'folio:tiny-voca:${item.file}:arcs_female',
        ]);
        expect(voice.missing({item.url}), 0);
      } else {
        expect(keys, ['folio:pokka-tts:${item.file}']);
      }
      expect(voice.missing({}), item.bytes);
    }
    expect(catalog.select(language: 'ar', task: 'tts').length, greaterThan(arabic.length));
    expect(catalog.select(language: 'ar', playable: true, installed: {arabic.first.url}), [
      arabic.first,
    ]);
    expect(catalog.select(language: 'en', task: 'asr', gguf: true), isNotEmpty);
    expect(catalog.select(language: 'fr', task: 'tts', gguf: true, query: 'kokoro'), isNotEmpty);
    expect(catalog.select(language: 'de', installed: {german.first.url}), [german.first]);
    expect(catalog.select(language: 'de', installed: {}), isEmpty);
    appLanguage = 'de';
    addTearDown(() => appLanguage = 'en');
    expect(
      catalog.select(query: 'Deutsch eva', playable: true).single.file,
      'kokoro-voice-df_eva.gguf',
    );
  });
  test('a second German voice reuses previously downloaded shared weights and dictionaries', () {
    final voices = catalog.voices.values.where((v) => v.voice.backend == 'kokoro');
    expect(voices, hasLength(7));
    final eva = voices.singleWhere((v) => v.name == 'Eva');
    final bernd = voices.singleWhere((v) => v.name == 'Bernd');
    final installed = eva.files.map((f) => f.url).toSet();
    expect(eva.missing(installed), 0);
    expect(bernd.missing(installed), bernd.voice.bytes);
    expect(eva.files.first.file, 'kokoro-82m-q8_0.gguf');
    installed.remove(eva.files.first.url);
    expect(eva.missing(installed), eva.files.first.bytes);
    expect(voices.expand((v) => v.languages).toSet(), {'en', 'de', 'es', 'fr'});
  });
}
