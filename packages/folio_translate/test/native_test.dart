@TestOn('vm')
library;

import 'package:folio_translate/native.dart';
import 'package:test/test.dart';

void main() {
  test('nativeLibraryPath resolves bundled locations for all five platforms', () {
    expect(
      nativeLibraryPath('crispembed', operatingSystem: 'android', executableDir: '/app'),
      'libfolio_crispembed.so',
    );
    expect(
      nativeLibraryPath('crispembed', operatingSystem: 'ios', executableDir: '/Bundle/Runner.app'),
      '/Bundle/Runner.app/Frameworks/folio_crispembed.framework/folio_crispembed',
    );
    expect(
      nativeLibraryPath('crispembed', operatingSystem: 'linux', executableDir: '/opt/folio'),
      '/opt/folio/lib/libfolio_crispembed.so',
    );
    expect(
      nativeLibraryPath(
        'crispasr',
        operatingSystem: 'macos',
        executableDir: '/App.app/Contents/MacOS',
      ),
      '/App.app/Contents/MacOS/../Frameworks/libfolio_crispasr.dylib',
    );
    expect(
      nativeLibraryPath('crispasr', operatingSystem: 'windows', executableDir: r'C:\Folio'),
      r'C:\Folio\folio_crispasr.dll',
    );
    expect(
      nativeLibraryPath('crispembed', operatingSystem: 'fuchsia', executableDir: '/bin'),
      isNull,
    );
  });

  test('NativeTranslator handles empty input, missing libraries, and close cleanly', () async {
    final translator = NativeTranslator('/nonexistent/libfolio_crispasr.so', '/nonexistent/m.gguf');
    expect(await translator.translate(const []).toList(), isEmpty);
    await expectLater(
      translator.translate(['hello'], source: 'en', target: 'de').toList(),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('Cannot load'))),
    );
    await translator.close();
    await translator.close();

    final m2m = NativeTranslator(
      '/nonexistent/libfolio_crispasr.so',
      '/nonexistent/m2m.gguf',
      kind: 'm2m100',
    );
    expect(await m2m.translate(const [], source: 'de', target: 'en').toList(), isEmpty);
    await m2m.close();
  });

  test('nativeTranslateRequest formats Marian, MADLAD, and M2M-100/WMT21 payloads', () {
    expect(nativeTranslateRequest('marian', 'Salve', source: 'la-x-medieval', target: 'deu'), (
      '>>deu<< Salve',
      '',
      '',
    ));
    expect(nativeTranslateRequest('marian', 'مرحبا', source: 'ar'), ('مرحبا', '', ''));
    expect(nativeTranslateRequest('madlad', 'Ἐν ἀρχῇ', source: 'grc', target: 'de'), (
      'Ἐν ἀρχῇ',
      '',
      'de',
    ));
    expect(nativeTranslateRequest('madlad', 'Hello'), ('Hello', '', 'en'));
    expect(nativeTranslateRequest('m2m100', 'Sapere aude.', source: 'de-DE', target: 'en-US'), (
      'Sapere aude.',
      'de',
      'en',
    ));
    expect(nativeTranslateRequest('m2m100', 'Hello world.', source: 'en', target: 'de'), (
      'Hello world.',
      'en',
      'de',
    ));
    expect(nativeTranslateRequest('m2m100', 'Fallback'), ('Fallback', 'en', 'en'));
  });

  test('NativeMatcher handles empty input, missing libraries, and close cleanly', () async {
    final matcher = NativeMatcher('/nonexistent/libfolio_crispembed.so', '/nonexistent/m.gguf');
    expect(await matcher.judge(const []).toList(), isEmpty);
    const word = (words: ['hello'], gaps: ['']);
    await expectLater(
      matcher.judge([(source: word, target: word)]).toList(),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('Cannot load'))),
    );
    await matcher.close();
    await matcher.close();
  });

  test('NativeEncoder handles empty input, missing libraries, and close cleanly', () async {
    final encoder = NativeEncoder('/nonexistent/libfolio_crispembed.so', '/nonexistent/m.gguf');
    expect(await encoder.encode(const []).toList(), isEmpty);
    await expectLater(
      encoder.encode(['hello']).toList(),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('Cannot load'))),
    );
    await encoder.close();
    await encoder.close();
  });
}
