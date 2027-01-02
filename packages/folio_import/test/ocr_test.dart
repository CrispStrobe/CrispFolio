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

  test('Project Gutenberg headers and licence footer are kept out of the reading text', () {
    final r = importOcr(
      'The Project Gutenberg eBook of Test\r\n\r\n'
      '*** START OF THE PROJECT GUTENBERG EBOOK TEST ***\r\n\r\n'
      'First paragraph.\r\n\r\nSecond paragraph.\r\n\r\n'
      '*** END OF THE PROJECT GUTENBERG EBOOK TEST ***\r\n\r\n'
      'Project Gutenberg License text.',
      info(),
    );
    final p = Pack.open(r.pack.build());
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.passageText(i)],
      ['First paragraph.', 'Second paragraph.'],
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

  test('words that a line breaks off are joined', () {
    expect(joinLines('conside-\nratio di¬\r\n vina'), 'consideratio divina');
    expect(joinLines('διδασκα-\nλία'), 'διδασκαλία');
    // Real hyphens stay.
    expect(joinLines('lui-même, lui-\nmême'), 'lui-même, lui-même');
    expect(joinLines('non-ens, op-\npositum', language: 'la'), 'non-ens, oppositum');
    expect(joinLines('vinrent, vinrent-\nils', language: 'fr'), 'vinrent, vinrent-ils');
    expect(joinLines('Haupt-\nund Nebensache', language: 'de'), 'Haupt- und Nebensache');
    // So do names and new paragraphs.
    expect(joinLines('Saint-\nPierre'), 'Saint-\nPierre');
    expect(joinLines('Pars-\n\naltera'), 'Pars-\n\naltera');
  });

  test('texts of the Bibliothek der Kirchenväter', () {
    const head =
        'Source: Bibliothek der Kirchenväter, https://bkv.unifr.ch\n\nTitel Werk: Regula\n';
    final p = Pack.open(
      importBkv(
        '${head}Es hebt an der Prolog1 .\nS. 241Lausche, neige das Ohr deines Herzens2 , s. S. 24 f.\n'
        'XL KAPITEL. Vom Rat.\nIm Jahre 529 kam3 er.\nVgl. Kap. 4.↩︎\nPs. 33.↩︎\nCassian.↩︎\n',
        info(),
      ).pack.build(),
    );
    expect(
      {for (var i = 0; i < p.passageCount; i++) p.refs[i]: p.passageText(i)},
      {
        '0.1': 'Es hebt an der Prolog.',
        '0.2': 'Lausche, neige das Ohr deines Herzens, s. S. 24 f.',
        '1.head1': 'XL KAPITEL. Vom Rat.',
        '1.1': 'Im Jahre 529 kam er.',
      },
    );
    expect(p.annotationsOf(1).single.data, {'n': '2', 'text': 'Ps. 33.'});
    expect(p.page(p.start(1)), '241');

    // Real BKV EPUBS write "Kapitel" in mixed case and put a space after page numbers.
    final real = Pack.open(
      importBkv(
        'I. Kapitel. Anfang\nS. 8 So begann es.\nVgl. S. 24 f.\nII. Kapitel\nWeiter.\n',
        info(),
      ).pack.build(),
    );
    expect(
      {for (var i = 0; i < real.passageCount; i++) real.refs[i]: real.passageText(i)},
      {
        '1.head1': 'I. Kapitel. Anfang',
        '1.1': 'So begann es.',
        '1.2': 'Vgl. S. 24 f.',
        '2.head1': 'II. Kapitel',
        '2.1': 'Weiter.',
      },
    );
    expect(real.page(real.start(1)), '8');

    // The second has no number in the text, only a later "2" that is none.
    final gap = Pack.open(
      importBkv(
        'Eins1 zwei.\n3 Drei vier4 fünf5.\nIm2 sechs.\na↩︎\nb↩︎\nc↩︎\nd↩︎\ne↩︎',
        info(),
      ).pack.build(),
    );
    expect(
      [for (var i = 0; i < gap.passageCount; i++) gap.passageText(i)],
      ['Eins zwei.', 'Drei vier fünf.', 'Im2 sechs.'],
    );

    // Notes that start anew in each chapter stay at the end.
    final legend = Pack.open(
      importBkv('Le saint2.\nLe 1er mai1.\nLiv. IV.↩︎\nBède.↩︎\nSermon.↩︎', info()).pack.build(),
    );
    expect(
      [for (var i = 0; i < legend.passageCount; i++) legend.refs[i]],
      ['1', '2', '3', '4', '5'],
    );
    expect(legend.passageText(0), 'Le saint2.');
  });

  test('multi-paragraph Google Books front matter is removed as one scanner unit', () {
    final r = importOcr(
      'Google\n\n'
      'This is a digital copy of a book that was preserved for generations on library shelves before it was carefully scanned by Google as part of a project to make the world’s books discoverable online.\n\n'
      'It has survived long enough for the copyright to expire and the book to enter the public domain.\n\n'
      'Marks, notations and other marginalia present in the original volume will appear in this file.\n\n'
      'Usage guidelines\n\nGoogle is proud to partner with libraries to digitize public domain materials.\n\n'
      'The public and we are merely their custodians.\n\nWe also ask that you:\n\n'
      '+ Make non-commercial use of the files\n\n'
      '+ Maintain attribution The Google “watermark” you see on each file is essential.\n\n'
      '+ Keep it legal Whatever your use, remember that you are responsible.\n\n'
      'About Google Book Search\n\n'
      'Google’s mission is to organize the world’s information and make it universally accessible and useful.\n\n'
      'alkttp: /7sooks. google. com/]\n\nGoogle\n\nDIALEKTIK\n\nErster Abschnitt.\n',
      info(),
    );
    final p = Pack.open(r.pack.build());
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.passageText(i)],
      ['DIALEKTIK', 'Erster Abschnitt.'],
    );
  });
}
