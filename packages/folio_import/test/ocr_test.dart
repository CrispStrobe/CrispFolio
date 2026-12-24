import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info() => PackInfo(
  id: 'ocr.test',
  title: 'Test',
  language: 'la',
  licence: Licence.parse('LicenseRef-Public-Domain'),
  attribution: 'none',
  source: 'none',
);

void main() {
  test('OCR boilerplate is removed but the printed text stays', () {
    final source = '''
This is a reproduction of a library book that was digitized
by Google as part of an ongoing effort to preserve the
information in books and make it universally accessible.

Google books

https://books.google.com

DOCTOR SERAPHICUS

Verbum istud est.

Digitized by Google

Secundus paragraphus.
''';
    final r = importOcr(source, info());
    final p = Pack.open(r.pack.build());
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.passageText(i)],
      ['DOCTOR SERAPHICUS', 'Verbum istud est.', 'Secundus paragraphus.'],
    );
  });
}
