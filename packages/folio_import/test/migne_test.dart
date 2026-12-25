import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

/// The text of each passage by its reference, its headings before it in brackets.
Map<String, String> read(List<TextPage> pages, String division, {String? volume}) {
  final pack = open(pages, division, volume: volume);
  return {
    for (var i = 0; i < pack.passageCount; i++)
      pack.refs[i]: [
        for (final a in pack.annotations)
          if (a.type == 'head' && pack.passageOf(a.start) == i) '[${a.data['text']}] ',
        pack.passageText(i).trim(),
      ].join(),
  };
}

Pack open(List<TextPage> pages, String division, {String? volume}) => Pack.open(
  importMigne(
    pages,
    PackInfo(
      id: 'migne',
      title: 'Migne',
      language: 'la',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution: 'Test',
      source: 'Test',
    ),
    division: division,
    volume: volume,
  ).pack.build(),
);

TextPage page(String text, [String? part]) => (part: part, text: text);

void main() {
  test('books, chapters and paragraphs, also inside a line', () {
    const text =
        "{{titulus2\n|Editio=Migne {{x}}\n}}\n'''[[Patrologia Latina/32|Migne]]'''\n\n"
        "'''Liber de rebus'''\n\nDe rebus (Augustinus Hipponensis), J. P. Migne\n32.0650\n\n"
        '- CAPUT PRIMUM.\n\n- CAPUT II.\n\n'
        'LIBER PRIMUS.\n\nDe rebus magnis.\n\nCAPUT PRIMUM.--Quid sit\nres (0661)magna.\n\n'
        '1. Res magna est. 2. Vidit tres. Anno 14. venit. CAPUT II.\nQuid parva.\n\n'
        '3. Res [[parva|minor]] est.\n\nCAPUT III.--Vide\n5. Finis alius rei. 4. Non finis.\n\n'
        'LIBER SECUNDUS.\n\nCAPUT PRIMUM.\n\n:1.\nIterum.\n[[Categoria:Libri]]';
    expect(read([page(text)], 'LIBER,CAPUT,#'), {
      '1.1.1':
          '[LIBER PRIMUS. De rebus magnis.] [CAPUT PRIMUM. Quid sit res magna.] '
          'Res magna est.',
      '1.1.2': 'Vidit tres. Anno 14. venit.',
      '1.2.3': '[CAPUT II. Quid parva.] Res minor est.',
      // The fifth cannot be before the fourth.
      '1.3.4': '[CAPUT III. Vide 5. Finis alius rei.] Non finis.',
      '2.1.1': '[LIBER SECUNDUS] [CAPUT PRIMUM] Iterum.',
    });
  });

  test('columns are found by their number', () {
    final pack = open([
      page(
        "'''[[Patrologia Latina/42|Migne]]'''\nCAPUT I. 1. Unum (0819)duo. 2. Tria 42.0820| sex.",
      ),
    ], 'CAPUT,#');
    expect(pack.resolve('42.819'), [0, 1]);
    expect(pack.resolve('42.820'), [1]);
    expect(pack.passageText(1).trim(), 'Tria sex.');
    final other = open([page('CAPUT I. 1. Unum 31.0659| duo.')], 'CAPUT,#', volume: '32');
    expect(other.resolve('32.659'), [0]);
  });

  test('a page may be a book, and its heading then does not count again', () {
    final found = read([
      page('LIBER VIGESIMUS.\n\nCAPUT PRIMUM.\n\nUnum.', '20'),
      page('Sine titulo. CAPUT PRIMUM.\n\nDuo.', '21'),
    ], 'LIBER,CAPUT,#');
    expect(found.keys, ['20.1', '21', '21.1']);
  });

  test('chapters of letters are headings only', () {
    expect(
      read([
        page(
          'EPISTOLA PRIMA.\n\nDe re.\n\nCAPUT PRIMUM. 1. Unum.\n\nCAPUT II. 2. Duo.\nEPISTOLA II.\n\nTria et multa alia de rebus magnis. SALUTEM.',
        ),
        // The next page begins with the end of the last once more.
        page(
          'EPISTOLA II.\n\nTria et multa alia de rebus magnis. Vale.\n\nSECUNDA CLASSIS. Aliae.\n\nEPISTOLA III.\n\nQuattuor.',
        ),
      ], 'EPISTOLA,-CAPUT,#'),
      {
        '1.1': '[EPISTOLA PRIMA. De re.] [CAPUT PRIMUM] Unum.',
        '1.2': '[CAPUT II] Duo.',
        '2': '[EPISTOLA II] Tria et multa alia de rebus magnis. Vale.',
        '3': '[EPISTOLA III] Quattuor.',
      },
    );
  });

  test('sermons on a psalm, where there are several', () {
    const text =
        '- IN PSALMUM IX. ENARRATIO.\n\nIN PSALMUM IX ENARRATIO. SERMO AD PLEBEM. 1. [vers. 1.] Unum.\n\n'
        'IN PSALMUM ALTERUM IX. 2. Duo. IN PSALMUM X\n\nENARRATIO I.\n\n1. Tria.\n\n'
        'ENARRATIO II.\n\nSERMO I.\n\n1. Quattuor.\n\nSERMO II. 1. Quinque.';
    expect(read([page(text)], '(?:IN )?PSALM(?:UM|I),?ENARRATIO,?SERMO,#').keys, [
      '9.1',
      '9.2',
      '10.1.1',
      '10.2.1.1',
      '10.2.2.1',
    ]);
  });

  test('Roman numbers, but not those of the contents', () {
    const questions =
        'Prologus.\n\nI. De uno.\nII. De duobus.\nLIBER PRIMUS.\n\n'
        'I. [Ib. 2.] Unum. II. Duo.\n\nQUAEST. III. De tribus. 1. Tria. 2. Item.\n\nIV. Quattuor.';
    expect(read([page(questions)], 'LIBER,%,#'), {
      '0.1': 'Prologus.',
      '1.1': '[LIBER PRIMUS] [Ib. 2.] Unum.',
      '1.2': 'Duo.',
      '1.3': 'De tribus.',
      '1.3.1': 'Tria.',
      '1.3.2': 'Item.',
      '1.4': 'Quattuor.',
    });
    const preface = 'Hi sunt: I. Primi. II. Alteri.\n\nI. PRIMI docent.\n\nII. ALTERI negant.';
    expect(read([page(preface)], '%').keys, ['0.1', '1', '2']);
  });

  test('parts without a sign, in each of which the chapters begin again', () {
    expect(
      read([
        page('CAPUT PRIMUM.--1. Unum.\n\nCAPUT II.--2. Duo.\n\nCAPUT PRIMUM.--1. Tria.'),
      ], '*,CAPUT,#').keys,
      ['1.1.1', '1.2.2', '2.1.1'],
    );
  });
}
