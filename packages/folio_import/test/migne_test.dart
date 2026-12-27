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

/// More than a heading has.
final words = '${List.filled(15, 'verba').join(' ')}.';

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

  test('chapters and verses of the Bible in a commentary', () {
    final text =
        'Prologus.\n\nLIBER PRIMUS.\n\nDe libro.\n\n$words\n\n(CAP. I) (Cap. I.--Vers. 1.) Verba. (Vers. 3, 4.) Alia, ut '
        'scriptum est (Vers. 16): Hi sunt, (Cap. VI) et (Vers. 2.) illud.\n\nCap. II\n(Cap. II.--Vers. 1 seqq.) Vae.\n\n'
        'LIBER SECUNDUS.\n\nPraefatio.\n\n$words\n\n(Vers. 5.) Item.';
    expect(read([page(text)], '-LIBER,CAP,@'), {
      '0.1': 'Prologus.',
      '0.2': '[LIBER PRIMUS. De libro.] $words',
      '1.1': 'Verba.',
      '1.3':
          '(Vers. 3, 4.) Alia, ut scriptum est (Vers. 16): Hi sunt, (Cap. VI) et (Vers. 2.) illud.',
      '2.1': '(Cap. II.--Vers. 1 seqq.) Vae.',
      '0.3': '[LIBER SECUNDUS. Praefatio.] $words',
      // The chapter goes on in the second book.
      '2.5': 'Item.',
    });
    expect(read([page(text)], '-LIBER,CAP,@').keys, [
      '0.1',
      '0.2',
      '1.1',
      '1.3',
      '2.1',
      '0.3',
      '2.5',
    ]);
    // The second time in another book of the commentary.
    const twice =
        'LIBER PRIMUS.\n\n(Cap. XIII.--Vers. 1.) Onus. (Cap. XIV.--Vers. 1.) Prope.\n\n'
        'LIBER SECUNDUS.\n\n(Cap. XIII.--Vers. 1.) Iterum.';
    expect(read([page(twice)], 'LIBER,CAP,@').keys, ['1.13.1', '1.14.1', '2.13.1']);
  });

  test('paragraphs and lines are counted where there are no numbers', () {
    final long = [
      for (var i = 0; i < 200; i++) 'Verbum bonum${String.fromCharCode(97 + i % 26)} dixit. ',
    ].join();
    const text = 'LIBER PRIMUS.\n(0307)\n(0307A)Sancta.\n\nCAPUT II. De re.\nUnum.\n\n(0307B)Duo.';
    expect(read([page(text)], 'LIBER,CAPUT,¶'), {
      '1.0.1': '[LIBER PRIMUS] Sancta.',
      '1.2.1': '[CAPUT II. De re.] Unum.',
      '1.2.2': 'Duo.',
    });
    final parts = read([page('CAPUT I.\n\n$long\n\nFinis.')], 'CAPUT,¶');
    expect(parts.keys, ['1.1', '1.2', '1.3', '1.4']);
    expect(parts['1.1']!.split(' ').length, inInclusiveRange(200, 260));
    expect(read([page('==Hymnus I.==\n<poem>\nAeterne\nrerum\n\nconditor\n</poem>')], 'Hymnus,/'), {
      '1.1': '[Hymnus I] Aeterne',
      '1.2': 'rerum',
      '1.3': 'conditor',
    });
  });

  test('parts with only a heading of the wiki', () {
    const text =
        '==PROLOGUS.==\n\nSeptem.\n\n==IN I EPISTOLAM.==\n\nCAPUT PRIMUM.\nUnum.\n\n==IN II EPISTOLAM.==\n\nDuo.';
    expect(read([page(text)], '=,CAPUT,¶'), {
      '0.1': 'PROLOGUS.',
      '0.2': 'Septem.',
      '1.1.1': '[IN I EPISTOLAM.] [CAPUT PRIMUM] Unum.',
      '2.0.1': '[IN II EPISTOLAM.] Duo.',
    });
  });

  test('a misprinted heading has the number that its place gives', () {
    const text = 'CAPUT VI.\nUnum.\n\nCAPUT XXVIII. [sic!]\nDuo.\n\nCAPUT VIII.\nTria.';
    expect(read([page(text)], 'CAPUT,¶').keys, ['6.1', '7.1', '8.1']);
  });

  test('page numbers of an earlier edition become marks', () {
    final pack = open([
      page('CAPUT I. 1. Unum 306 duo (1 Cor. VII, 7). 307 Tria 12 dies, 308 et sex 309 Finis.'),
    ], 'CAPUT,#,~Vall.');
    expect(pack.passageText(0).trim(), 'Unum duo (1 Cor. VII, 7). Tria 12 dies, et sex Finis.');
    expect(
      [
        for (final a in pack.annotations)
          if (a.data['unit'] == 'Vall.') a.data['n'],
      ],
      ['306', '307', '308', '309'],
    );
  });

  test('letters of which the first paragraph has no number', () {
    final text =
        'EPISTOLA I. De re.\n\n$words 2. Altera (1. Cor. 11).\n\nEPISTOLA II. Item.\n\n1. Tertia.';
    expect(read([page(text)], 'EPISTOLA,#').keys, ['1', '1.2', '2.1']);
  });

  test('pages in another order than their numbers', () {
    final pages = [
      page('EPISTOLA I.\n\nUnum.\n\nEPISTOLA XXX.\n\nTria.\n\nEPISTOLA XXXI.\n\nItem.'),
      page('EPISTOLA II.\n\nDuo.\n\nEPISTOLA III.\n\nTres.'),
    ];
    expect(read(pages, 'EPISTOLA,#').keys, ['1', '2', '3', '30', '31']);
  });

  test('what a page has twice counts once, and its page numbers twice', () {
    String chapter(String n, String word, int from) => [
      'CAPUT $n.\n1. Hic',
      for (var i = 0; i < 20; i++) '$word bonum ${from + i} dixit multum',
      'et finis.\n\n',
    ].join(' ');
    final first = chapter('PRIMUM', 'unum', 101) + chapter('II', 'duo', 121);
    final found = read([
      page('LIBER PRIMUS.\n\n$first', '1'),
      page('${first}LIBER II.\n\n${chapter('III', 'tria', 141)}', '2'),
    ], 'LIBER,CAPUT,#,~Vall.');
    expect(found.keys, ['1.1.1', '1.2.1', '2.3.1']);
    expect(found.values.join(), isNot(contains(RegExp(r'\d'))));
  });

  test('a page has the number that is given, not that of its heading', () {
    expect(read([page('PSALMUS CXXXIII.\n\n1. Unum.\n2. Duo.', '123')], 'PSALMUS,#').keys, [
      '123.1',
      '123.2',
    ]);
  });

  test('verses of the Bible are not paragraphs', () {
    const text = 'HOMILIA VIII.\nLUC. II, 1-14. In illo tempore.\n\n1. Unum.\n\n2. Duo.';
    expect(read([page(text)], 'HOMILIA,#').keys, ['8.1', '8.2']);
  });

  test('a translation into Greek is left out', () {
    const text = 'CAPUT I.\n\nQuadam die λόγος dixit.\n\nΜίᾳ τῶν ἡμερῶν.\n\nPETR. Placet.';
    expect(read([page(text)], 'CAPUT,¶,!grc').values, [
      '[CAPUT I] Quadam die λόγος dixit.',
      'PETR. Placet.',
    ]);
  });

  test('the title before the text is not a paragraph', () {
    const text =
        '{{titulus2\n|OperaeTitulus=De divisione \n}}\nDe divisione\n\nQuam magnos.\n\nDivisio.';
    expect(read([page(text)], '¶'), {'1': 'Quam magnos.', '2': 'Divisio.'});
  });

  test('a number before the first word of a page belongs to what follows', () {
    final pages = [page('EPISTOLA I.\n\nUnum.'), page('642\n\nEPISTOLA II.\n\nDuo.')];
    expect(read(pages, 'EPISTOLA,¶').keys, ['1.1', '2.1']);
  });

  test('columns of volumes with three digits, and those without a volume', () {
    const text =
        "'''[[Patrologia Latina/120|Migne]]'''\n\nLIBER PRIMUS.\n111.0028A|\n\nUnum 111.0028B| idem.\n\n"
        'p. 0029| Duo.\n\n1 MONITUM PRAEVIUM. Editor';
    final pack = open([page(text)], 'LIBER,¶');
    expect([for (var i = 0; i < 2; i++) pack.passageText(i).trim()], ['Unum idem.', 'Duo.']);
    expect([for (final a in pack.annotations) a.data['n']].nonNulls, [
      '111.28',
      '111.28B',
      '120.29',
    ]);
  });

  test('numbers with long texts have paragraphs, and a book may lack its first number', () {
    const text =
        'LIBER PRIMUS.\n\n1.\nUnum.\n\nIterum.\n\n2.\nDuo.\n\n'
        'LIBER SECUNDUS.\n\nSine numero.\n\n2.\nDuo.\n\nFinis.';
    expect(read([page(text)], 'LIBER,#,¶').keys, [
      '1.1.1', '1.1.2', '1.2.1', //
      '2.1.1', '2.2.1', '2.2.2',
    ]);
  });

  test('numbers of psalms that do not count up are right if the division says so', () {
    const text = 'PSALMUS VI.\n\nUnum.\n\nPSALMUS CI.\n\nDuo.\n\nPSALMUS XXXI.\n\nTria.';
    expect(read([page(text)], '^PSALMUS,¶').keys, ['6.1', '31.1', '101.1']);
  });

  test('a letter before the first book is not a table of contents', () {
    final letter = 'I.\n${List.filled(150, 'verba').join(' ')}.\n\nII.\n$words';
    final text = '$letter\n\nLIBER PRIMUS.\n\nI.\nUnum.\n\nII.\nDuo.';
    expect(read([page(text)], 'LIBER,%').keys, ['0.1', '0.2', '1.1', '1.2']);
    expect(read([page('I. De uno.\n\nII. De duobus.\n\nLIBER PRIMUS.\n\nI.\nUnum.')], 'LIBER,%'), {
      '1.1': '[LIBER PRIMUS] Unum.',
    });
  });

  test('two versions on one page that begin alike are both kept, a repeated one is not', () {
    const start = 'Quod si in quibuslibet gradibus providenter curandum est, ';
    final one = '$start$words $words', two = '${start}aliter ${words.toUpperCase()} $words';
    String twice(String a, String b) => 'EPISTOLA XII.\n\n$a\n\nEPISTOLA XII.\n\n$b';
    String version(String text) => 'CAPUT I.\n\n$text\n\nCAPUT II.\n\n$words';
    final both = 'EPISTOLA XII.\n\n${version(one)}\n\n${version(two)}';
    expect(read([page(both)], 'EPISTOLA,CAPUT,#').keys, ['12.1', '12.2', '12.1/2']);
    expect(read([page(twice(one, '$one Finis.'))], 'EPISTOLA,#').keys, ['12']);
  });

  test('a verse after its chapter is not a page number', () {
    final text = [
      for (var i = 1; i < 12; i++)
        '$i. Verba ${20 + i} nostra (Psal. XXXVIII, ${i + 1} et seq.) sunt.',
    ].join('\n\n');
    final found = read([page(text)], '#,~Maur.');
    expect(found['3'], 'Verba nostra (Psal. XXXVIII, 4 et seq.) sunt.');
  });

  test('verses of a commentary without brackets', () {
    const text =
        'LIBER PRIMUS.\n\nCAP.I.--VERS. 1.\n\nUnum.\n\nVERS. 2, 3.\n\nDuo.\n\n'
        'Sic subjungit, VERS. 5:-- Quinque (I Cor. VERS. 9).\n\nLIBER SECUNDUS.\n\nPraefatio.\n\n'
        'CAP. II.\n\nVERS.1.-- Iterum.';
    expect(read([page(text)], '-LIBER,CAP,@'), {
      '1.1': '[LIBER PRIMUS] Unum.',
      '1.2': 'VERS. 2, 3. Duo. Sic subjungit,',
      '1.5': 'Quinque (I Cor. VERS. 9).',
      '2.1': '[LIBER SECUNDUS. Praefatio.] Iterum.',
    });
  });

  test('one Roman number may be missing within a paragraph, unless it still comes', () {
    const missing = 'I.\nUnum erat. II. Duo erant verba. IV. Quattuor (Psal. VI. Verba).';
    expect(read([page(missing)], '%').keys, ['1', '2', '4']);
    const later = 'I.\nUnum erat. II. Duo erant verba. IV. Quattuor sunt. III. Tria.';
    expect(read([page(later)], '%').keys, ['1', '2', '3']);
  });

  test('a stop after the word of a heading', () {
    const text = 'CAPUT PRIMUM.\n\nUnum.\n\nCAPUT. II.\n\nDuo.';
    expect(read([page(text)], 'CAPUT,¶').keys, ['1.1', '2.1']);
  });

  test('the title before and after the line that names the edition is not text', () {
    const text =
        'Ad regem\n\nAd regem (Auctor incertus (Hincmarus?)), J. P. Migne\n125.0989A\n\n'
        'Ad regem\n\nCAPUT PRIMUM.\n\nUnum.';
    expect(read([page(text)], 'CAPUT,¶').keys, ['0.1', '1.1']);
  });

  test('verses in small letters at the beginning of a line, also after a column', () {
    const text =
        'CAPUT PRIMUM.\n\nVers. 1 et 2.-- Verbum. Sic et Vers. 9 infra.\n\n131.0068C| Vers. 3. Tria.\n\n'
        'CAPUT II.\n\nVers. 14.-17.-- Propter hoc.';
    expect(read([page(text)], 'CAPUT,^@').keys, ['1.1', '1.3', '2.14']);
    expect(read([page(text)], 'CAPUT,@').keys, ['1', '2']);
  });

  test('a chapter without a heading begins where the verses do, if the next leaves it out', () {
    String text(String next) =>
        'CAPUT IV.\n\nVers. 1. Unum.\n\nVers. 26. Sed.\n\nVers. 5. Et factum.\n\nCAPUT $next.\n\nVers. 1. Cum.';
    expect(read([page(text('VI'))], '^CAPUT,^@').keys, ['4.1', '4.26', '5.5', '6.1']);
    expect(read([page(text('V'))], '^CAPUT,^@').keys, ['4.1', '4.26', '5.1']);
  });

  test('a heading printed twice is the next one, if the one after it leaves that out', () {
    const text =
        'CAPUT PRIMUM.\n\nUnum.\n\nCAPUT II.\n\nDuo.\n\nCAPUT II.\n\nTria.\n\nCAPUT IV.\n\nQuattuor.';
    expect(read([page(text)], 'CAPUT,¶').keys, ['1.1', '2.1', '3.1', '4.1']);
    // The word again within the heading of a psalm is not the next heading.
    const psalms =
        'PSALMUS LXIV. PSALMUS CANTICI DAVID.\n\nUnum.\n\nPSALMUS LXV. CANTICUM.\n\nDuo.\n\n'
        'PSALMUS LXV. IN FINEM PSALMUS CANTICI DAVID.\n\nTria.\n\nPSALMUS LXVII. PSALMUS CANTICI.\n\nQuattuor.';
    expect(read([page(psalms)], 'PSALMUS,¶').keys, ['64.1', '65.1', '66.1', '67.1']);
  });

  test('what a later editor has added is left out', () {
    const text = 'CAPUT PRIMUM.\n\nUnum.\n\nVITAE COMPENDIUM. (Apud Mabill.)\n\nAliud.';
    expect(read([page(text)], 'CAPUT,¶,!from VITAE COMPENDIUM').keys, ['1.1']);
  });

  test('a heading that the page has lost is put back before the words it stood before', () {
    final text =
        'LIBER PRIMUS.\n\nCAPUT IV.\n\n:7.\n\nQuae sit doctrina. Omnes ${words * 6}\n\n:8.\n\n42.0824| Difficultates de '
        'Trinitate.\n\nCAPUT VI.\n\n:9.\n\nQui dixerunt.';
    const lost = 'LIBER,^CAPUT,#,+CAPUT V:Difficultates de Trinitate';
    expect(read([page(text)], 'LIBER,^CAPUT,#').keys, ['1.4.7', '1.4.8', '1.6.9']);
    expect(read([page(text)], lost).keys, ['1.4.7', '1.5.8', '1.6.9']);
    // Within a paragraph, whose number then stands in both chapters.
    expect(read([page(text)], 'LIBER,^CAPUT,#,+CAPUT V:Omnes').keys, [
      '1.4.7',
      '1.5.7',
      '1.5.8',
      '1.6.9',
    ]);
  });

  test('a chapter that begins without a number has that of the paragraph it begins in', () {
    String text(int next) =>
        'CAPUT PRIMUM.\n\n1. Unum.\n\nCAPUT II.\n\nMedium ${words * 6}\n\n$next. Tum.';
    expect(read([page(text(2))], 'CAPUT,#').keys, ['1.1', '2.1', '2.2']);
    // The number of the beginning is missing.
    expect(read([page(text(3))], 'CAPUT,#').keys, ['1.1', '2.2', '2.3']);
    // The numbers begin again, or the editor has written it.
    expect(read([page(text(1))], 'CAPUT,#').keys, ['1.1', '2', '2.1']);
    expect(read([page(text(2))], 'CAPUT,#,~Maur.').keys, ['1.1', '2', '2.2']);
  });

  test('a text that a page has twice is read once', () {
    const text = 'De rebus (Haymo), J. P. Migne\n\nCAPUT PRIMUM.\n\nUnum.\n\n';
    expect(read([page('$text${text}Nota.')], 'CAPUT,¶,!from De rebus'), {
      '1.1': '[CAPUT PRIMUM] Unum.',
    });
  });

  test('neither the title nor a column before what is cut off stays', () {
    const text = 'De rebus (Haymo), J. P. Migne\n\nCAPUT PRIMUM.\n\nUnum.\n\n';
    expect(read([page('${text}De rebus\n$text')], 'CAPUT,¶,!from De rebus (H'), {
      '1.1': '[CAPUT PRIMUM] Unum.',
    });
    const note = '139.0569| Cetera desiderantur in codice.';
    expect(read([page('$text$note')], 'CAPUT,¶,!from Cetera desiderantur'), {
      '1.1': '[CAPUT PRIMUM] Unum.',
    });
  });

  test('numbers that are right may have a list within a part', () {
    const text =
        'I.\n\nUnum.\n\nII.\n\nDuo.\n\nIII.\n\nHaec sunt nomina:\n\nI. Petrus.\n\nII. Paulus.\n\nIV.\n\nQuattuor.';
    expect(read([page(text)], '^%,¶').keys, ['1.1', '2.1', '3.1', '3.2', '3.3', '4.1']);
  });

  test('a link to another version is not part of the text', () {
    const text = "''(cf. et [[Vita sancti Ursmari|hanc versionem]])''\n\nCAPUT PRIMUM.\n\nUnum.";
    expect(read([page(text)], 'CAPUT,¶').keys, ['1.1']);
  });

  test('letters of which some have only a number before their title', () {
    const text =
        'LIBER PRIMUS.\n\nEPISTOLA PRIMA. FAUSTO.\n\nUnum. Vide\n\nII. Quod dixi.\n\n'
        '178 II. EDICTUM ATHALARICI REGIS.\n\nDuo.\n\nIII FORMULA PRAEFECTI.\n\nTria.\n\n'
        'IV. DE ARMIS.\n\nQuattuor.';
    expect(read([page(text)], 'LIBER,EPISTOLA|%,¶').keys, [
      '1.1.1',
      '1.1.2',
      '1.2.1',
      '1.3.1',
      '1.4.1',
    ]);
  });

  test('letters are found by their numbers up to several hundred', () {
    // Pages of the wiki may be missing between them.
    const numbers = {
      ...{'LX': 60, 'CXX': 120, 'CLXXX': 180, 'CCXL': 240, 'CCC': 300, 'CCCLX': 360},
      ...{'CDXX': 420, 'CDLXXX': 480, 'D': 500, 'DI': 501, 'DLXXV': 575},
    };
    final text = [for (final n in numbers.keys) '$n. Ad Hugonem.\n\nUnum.'].join('\n\n');
    final all = read([page(text)], '^%,¶').keys;
    expect(all, containsAll(['60.1', '420.2', '500.1', '501.2', '575.2']));
  });

  test('a letter whose number has lost its point, between two that have theirs', () {
    const text =
        'I. Ad Hugonem.\n\nUnum.\n\nII Privilegium pro Cluniaco.\n\nDuo.\n\n'
        'III. Ad Paulum.\n\nTria.\n\nCI Ad nihil.';
    expect(read([page(text)], '^%,¶').keys, ['1.1', '1.2', '2.1', '2.2', '3.1', '3.2', '3.3']);
  });

  test('a letter may begin in the line of the last, after the source of that one', () {
    const text =
        'I. Ad Hugonem.\n\nUnum.\n\nII. Bullam tribuit. (Anno 1089.)[MABILLON, III, 51.] '
        'III. Ad Gaufridum.\n\nTria.\n\nIV. Ad Annam.\n\nQuattuor.';
    expect(read([page(text)], '^%,¶').keys, ['1.1', '1.2', '2.1', '3.1', '3.2', '4.1', '4.2']);
  });

  test('the year may stand before the number of a letter', () {
    const text =
        '(Anno 863.) I. AD CAROLUM.\n\nUnum.\n\n(Anno 863.)II. AD HILDUINUM.\n\nDuo.\n\n'
        '( Anno 864.) III. AD LOTHARIUM.\n\nTria.';
    expect(read([page(text)], '^%,¶').keys.where((k) => k.endsWith('.2')).toList(), [
      '1.2',
      '2.2',
      '3.2',
    ]);
  });

  test('the list of contents of the wiki is not part of the text', () {
    const text =
        '- I. Ad Hugonem. (Anno 1099...\n\n- II. Ad Petrum...\n\n- V. Ad Annam...\n\n'
        'I. Ad Hugonem.\n\nUnum.\n\nII. Ad Petrum.\n\nDuo.';
    expect(read([page(text)], '%,¶').keys, ['1.1', '1.2', '2.1', '2.2']);
  });

  test('headings of the wiki with only a number are smaller parts', () {
    const text =
        "===EPISTOLA AD ROMANOS.===\n\n====1.====\nUnum.\n\n====<span id='2_Rom'></span>2.====\nDuo.\n\n"
        '===EPISTOLA AD GALATAS.===\n\n====1.====\nTria.';
    final all = read([page(text)], '=,=#');
    expect(all.keys, ['1.1', '1.2', '2.1']);
    expect(all['2.1'], contains('Tria.'));
  });

  test('a page with other signs for columns and chapters, and lost characters', () {
    const text =
        '== LIBER PRIMUS ==\n\n=== INTRODUCTIO ===\n[159A] Unum\nquae\uFFFD est.\n\n=== [01] ===\n'
        '[159B] Duo (anno 159).\n\n== LIBER SECUNDUS ==\n\n=== [02] ===\n[160A] Tria.';
    final all = read([page(text)], 'LIBER,=#,¶');
    expect(all.keys, ['1.0.1', '1.1.1', '2.2.1']);
    expect(all['1.0.1'], '[LIBER PRIMUS] INTRODUCTIO Unum quae est.');
    expect(all['1.1.1'], '[1] Duo (anno 159).');
  });

  test('pages that go back to what others have too are read up to there', () {
    String homily(String n, String w) => 'HOMILIA $n. DOMINICA.\n\n$w ${words * 12}\n\n';
    final one = homily('PRIMA', 'Unum'), two = homily('II', 'Duo'), three = homily('III', 'Tria');
    final pages = [page('$one$two'), page('$two$three$two')];
    expect(read(pages, '*,HOMILIA,¶,!again HOMILIA II.').keys, ['1.1.1', '1.2.1', '1.3.1']);
  });

  test('a homily that a page has twice is left out with its short last paragraph', () {
    final homily = 'HOMILIA II. DOMINICA.\n\nDuo ${words * 12}\n\nAmen dico vobis.\n\n';
    final all = read([
      page('HOMILIA PRIMA.\n\nUnum.\n\n$homily${homily}HOMILIA III.\n\nTria.'),
    ], 'HOMILIA,¶');
    expect(all.keys, ['1.1', '2.1', '2.2', '3.1']);
  });

  test('a misprinted Roman number is the one that is due, if the next goes on from there', () {
    const text = 'XXI. Unum.\n\nXII. Duo.\n\nXXIII. Tria.\n\n XXIV [Al. XXIII]. Quattuor.';
    final before = [for (final n in _roman) '$n. Primum.'].join('\n\n');
    expect(read([page('$before\n\n$text')], '%').keys.skip(20), ['21', '22', '23', '24']);
  });

  test('the list of chapters before each book is left out', () {
    String book(String name, String first) =>
        'LIBER $name.\n\nI. De uno.\nII. De duobus.\nIII. De tribus.\nIV. De quattuor.\n\n'
        '${first}Unum fuit.\n\nII.\nDuo.\n\nIII.\nTria.\n\n';
    final all = read([page(book('PRIMUS', 'I.\n') + book('SECUNDUS', ''))], 'LIBER,%');
    expect(all.keys, ['1.1', '1.2', '1.3', '2.1', '2.2', '2.3']);
    expect(all['2.1'], '[LIBER SECUNDUS] Unum fuit.');
  });

  test('a Roman number is found after a column and the page of an earlier edition', () {
    const text = '(0101)\n\n(0101A)12 I. Unum.\n\n(0101B)II. Duo.\n\n13 III. Tria.';
    expect(read([page(text)], '%').keys, ['1', '2', '3']);
  });

  test('80 may be written XXC', () {
    final all = read([
      page('CAPUT LXXIX.\n\nUnum.\n\nCAPUT XXC.\n\nDuo.\n\nCAPUT XXCI.\n\nTria.'),
    ], 'CAPUT');
    expect(all.keys, ['79', '80', '81']);
  });

  test('a letter to the author is left out', () {
    const text =
        '==EPISTOLA PRIMA.==\n\nUnum.\n\n==EPISTOLA XXVII (Al. XXXII) AUGUSTINI.==\n\nAliud.\n\n'
        '==EPISTOLA II.==\n\nDuo.';
    expect(read([page(text)], 'EPISTOLA,¶,!without EPISTOLA XXVII (Al').keys, ['1.1', '2.1']);
  });

  test('a list of chapters between two lines is left out', () {
    String book(String name) =>
        'LIBER $name.\n\nINCIPIUNT CAPITULA.\n1. De uno.\n2. De duobus.\n\n'
        'INCIPIT LIBER $name.\n\n1.\nUnum.\n\n2.\nDuo.\n\n';
    final all = read([
      page(book('PRIMUS') + book('SECUNDUS')),
    ], 'LIBER,#,!skip INCIPIUNT CAPITULA>INCIPIT LIBER');
    expect(all.keys.where((r) => r.contains('.')), ['1.1', '1.2', '2.1', '2.2']);
    expect(all.values.join(), isNot(contains('De uno')));
  });

  test('the years of a chronicle may be headings', () {
    const text =
        'Praefatio brevis.\n\nDCCCCXIX\n\nCecidit grando.\n\nDCCCCXX.\n\nVinum fuit.\n\nDum pluit.';
    final all = read([page(text)], '=,¶,!heads D[CLXVI]+');
    expect(all.keys, ['0.1', '1.1', '2.1', '2.2']);
    expect(all['1.1'], contains('DCCCCXIX'));
    expect(all['2.2'], 'Dum pluit.');
  });

  test('a heading may stand after the page of an old edition', () {
    const text =
        '[CXXIV] FERIA QUARTA.\n\nLauda.\n\n146 FERIA QUINTA.\n\nAntiphona.\n\nFERIA est hodie.';
    final all = read([page(text)], '=,¶,!heads FERIA');
    expect(all.keys, ['1.1', '2.1', '2.2']);
    expect(all['1.1'], '[FERIA QUARTA.] Lauda.');
  });

  test('the titles of hymns are headings in any letters', () {
    const text = '[XCI] Ymnus de Vespera.\n\nO lux.\n\nYmnus ad quietem.\n\nTe lucis.';
    final all = read([page(text)], '=,¶,!lines Ymnus|Item');
    expect(all.keys, ['1.1', '2.1']);
    expect(all['2.1'], '[Ymnus ad quietem.] Te lucis.');
  });

  test('councils in Roman numbers have canons in Roman numbers', () {
    const text =
        'I. CONCILIUM NICAENUM. Trecentorum.\n\nCum convenisset.\n\nI.\nSi quis.\n\n'
        'II.\nQuoniam.\n\nII CONCILIUM ANCYRITANUM.\n\nI.\nPresbyteros.\n\n'
        '85 III. CONCILIUM GANGRENSE.\n\nPlacuit.';
    final all = read([page(text)], '%CONCILIUM,%,¶');
    expect(all.keys, ['1.0.1', '1.1.1', '1.2.1', '2.1.1', '3.0.1']);
    expect(all['3.0.1'], startsWith('[III. CONCILIUM GANGRENSE'));
  });

  test('the name of a speaker stands before the words', () {
    const text =
        '====Scena I.====\n\nCONSTANTINUS.\n \nTaedet me morarum.\n\nGALLICANUS.\n\nTua res est.';
    final all = read([page(text)], '=,¶,!speakers');
    expect(all.keys, ['1.1', '1.2']);
    expect(all['1.2'], 'GALLICANUS. Tua res est.');
  });

  test('the months of a martyrology are headings, though the wiki indents them', () {
    const text = ':MENSIS MAIUS.\n\nKalendis.\n\nVI Nonas.\n\n:MENSIS JUNIUS.\n\nKalendis.';
    expect(read([page(text)], '=,¶,!heads MENSIS').keys, ['1.1', '1.2', '2.1']);
  });

  test('a note that is cut off at the end of a page is not part of the text', () {
    for (final note in ['(n', '(no', '(no app', '(no apparatu', '(no apparatus)']) {
      final all = read([page('CAPUT PRIMUM.\n\nUnum. Amen.\n\n$note\n')], 'CAPUT,¶');
      expect(all.values.single, endsWith('Unum. Amen.'), reason: note);
    }
  });

  test('a column may be named with its volume', () {
    const text = 'CAPUT PRIMUM.\n\n(PL 74 0015A)\nUnum.\n\n(PL 74 0016B)\n\nCAPUT II.\n\nDuo.';
    final all = read([page(text)], 'CAPUT,¶');
    expect(all.keys, ['1.1', '2.1']);
    expect(all.values.join(), isNot(contains('PL')));
  });

  test('the note on the file may stand in one line with the first heading', () {
    const text =
        'Sen 73 J. P. Migne 1849 Corpus Corporum project (uzh) Classical Latin orthography latin '
        'LIBELLUS PRIMUS. De silentio.\n\nTace.\n\nLIBELLUS II.\n\nQuiesce.';
    expect(read([page(text)], 'LIBELLUS,¶').keys, ['1.1', '2.1']);
  });

  test('a dash may follow a Roman number', () {
    const text = 'I. De honore.\nII. De rege.\n\n:I.-- De honore. Unum.\n\n:II.-- De rege. Duo.';
    final all = read([page(text)], '%');
    // The list that comes first is part of what stands before the chapters.
    expect(all.keys, ['0.1', '1', '2']);
    expect(all['0.1'], contains('De rege'));
    expect(all['2'], contains('Duo.'));
  });
}

const _roman = [
  ...['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII', 'XIII', 'XIV'],
  ...['XV', 'XVI', 'XVII', 'XVIII', 'XIX', 'XX'],
];
