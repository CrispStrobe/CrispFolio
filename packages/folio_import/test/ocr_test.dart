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

  test('page markers of the clement315 transcription are removed', () {
    final r = importOcr('Θεμελιώσαντες οὖν\n\$0=1 \$8=14 \$9=1\nτὴν Ἐκκλησίαν.', info());
    final p = Pack.open(r.pack.build());
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.passageText(i)],
      ['Θεμελιώσαντες οὖν', 'τὴν Ἐκκλησίαν.'],
    );
  });

  test('stamps on the pages and terms of use in French are removed', () {
    final r = importOcr(
      'Consignes d’utilisation\n\n+ Ne pas utiliser les fichiers à des fins commerciales\n\n'
      'La vie est\nDigitized by LjOOQ le\nbrève.\n\nDigitised by\n\n'
      'Digitized by hand, this sentence belongs to the book.',
      info(),
    );
    final p = Pack.open(r.pack.build());
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.passageText(i)],
      ['La vie est brève.', 'Digitized by hand, this sentence belongs to the book.'],
    );
  });

  test('a line of the Bibliothek der Kirchenväter is a paragraph', () {
    final r = importOcr(
      'Source: Bibliothek der Kirchenväter, https://bkv.unifr.ch\nProlog\nHöre, mein Sohn.\n',
      info(),
    );
    final p = Pack.open(r.pack.build());
    expect(p.passageCount, 3);
    expect(p.passageText(2), 'Höre, mein Sohn.');
  });
}
