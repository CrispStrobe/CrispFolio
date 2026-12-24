@TestOn('vm')
library;

import 'package:folio_translate/native.dart';
import 'package:test/test.dart';

void main() {
  test('NativeTranslator handles empty input, missing libraries, and close cleanly', () async {
    final translator = NativeTranslator('/nonexistent/libfolio_crispasr.so', '/nonexistent/m.gguf');
    expect(await translator.translate(const []).toList(), isEmpty);
    await expectLater(
      translator.translate(['hello']).toList(),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('Cannot load'))),
    );
    await translator.close();
    await translator.close();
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
