import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

void main() {
  test('Lector page routes require matching native identity and default prompt', () {
    for (final kind in HtrRecognizerKind.values) {
      expect(acceptsLectorProfile(kind, 2, ''), kind == HtrRecognizerKind.lector2b);
      expect(acceptsLectorProfile(kind, 4, ''), kind == HtrRecognizerKind.lighton4b);
      expect(acceptsLectorProfile(kind, 0, 'custom'), kind != HtrRecognizerKind.lector2b);
      expect(acceptsLectorProfile(kind, 3, ''), isFalse);
      for (final size in [2, 4]) {
        expect(acceptsLectorProfile(kind, size, 'custom'), isFalse);
      }
    }
  });
}
