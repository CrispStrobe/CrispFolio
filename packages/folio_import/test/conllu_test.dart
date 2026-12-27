import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info() => PackInfo(
  id: 't',
  title: 'Test',
  language: 'cop',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
);

const greek = '''
# sent_id = JHN.1.1
# text_en = In the beginning was the word.
1\tἘν\tἐν\tADP\t_\t_\t3\tcase\t_\t_
2\tἀρχῇ\tἀρχή\tNOUN\t_\tCase=Dat|Number=Sing\t3\tobl\t_\t_
3\tἦν\tεἰμί\tAUX\t_\t_\t0\troot\t_\t_
4\tλόγος\tλόγος\tNOUN\t_\tCase=Nom|Number=Sing\t3\tnsubj\t_\tSpaceAfter=No
5\t.\t.\tPUNCT\t_\t_\t3\tpunct\t_\t_

''';

void main() {
  test('sentences become passages with words, analysis and syntax', () {
    final r = importConllu(info(), [greek]);
    final p = Pack.open(r.pack.build());
    expect(r.warnings, isEmpty);
    expect([for (var i = 0; i < p.passageCount; i++) p.refs[i]], ['1.JHN.1.1']);
    expect(p.passageText(0), 'Ἐν ἀρχῇ ἦν λόγος.');
    expect(p.token(0), allOf(containsPair('lemma', 'ἐν'), containsPair('pos', 'ADP')));
    expect(p.token(1), containsPair('morph', 'Case=Dat|Number=Sing'));
    final head = p.layer('head')!;
    expect([for (var t = 0; t < 5; t++) head.value(t)], ['2', '2', '', '2', '2']);
    final relation = p.layer('relation')!;
    expect(
      [for (var t = 0; t < 5; t++) relation.value(t)],
      ['case', 'obl', 'root', 'nsubj', 'punct'],
    );
    expect(p.annotationsOf(0).single.type, 'note');
    expect(p.annotationsOf(0).single.data, {'text': 'In the beginning was the word.'});
  });

  test('a sentence is a tree of its words', () {
    final p = Pack.open(importConllu(info(), [greek]).pack.build());
    final tree = sentenceTree(p, 0)!;
    String line((int, SyntaxWord) l) => '${l.$1} ${l.$2.text(p)} ${relationName(l.$2)}';
    expect(tree.lines.map(line), [
      '0 ἦν null',
      '1 Ἐν preposition',
      '1 ἀρχῇ adverbial noun',
      '1 λόγος subject',
    ]);
    expect(sentenceTree(p, 3)!.from, tree.from, reason: 'the same sentence from every word');
  });

  test('syntax that goes in a circle ends somewhere', () {
    final r = importConllu(info(), [
      '1\ta\ta\tX\t_\t_\t2\tdep\t_\t_\n2\tb\tb\tX\t_\t_\t1\tdep\t_\t_\n',
    ]);
    expect(sentenceTree(Pack.open(r.pack.build()), 0)!.lines, hasLength(2));
  });

  test('the parts of a written word stay one word when they spell it', () {
    final r = importConllu(info(), [
      '1-2\tⲉϥ\t_\t_\t_\t_\t_\t_\t_\t_\n'
          '1\tⲉ\tⲉⲣⲉ\tSCONJ\t_\t_\t2\tmark\t_\t_\n'
          '2\tϥ\tⲛⲧⲟϥ\tPRON\t_\t_\t3\tnsubj\t_\t_\n'
          '3\tϫⲱ\tϫⲱ\tVERB\t_\t_\t0\troot\t_\t_\n',
    ]);
    final p = Pack.open(r.pack.build());
    expect(r.warnings, isEmpty);
    expect(p.tokenCount, 3);
    expect(p.passageText(0), 'ⲉϥ ϫⲱ');
    expect(p.layer('head')!.value(0), '1', reason: 'word 2 is the second token');
    expect(p.layer('head')!.value(1), '2');
  });

  test('what follows a written word stands on its own line', () {
    final r = importConllu(info(), [
      '1-2\tdu\t_\t_\t_\t_\t_\t_\t_\tSpaceAfter=No\n'
          '1\tde\t_\tADP\t_\t_\t0\troot\t_\t_\n'
          '2\tle\t_\tDET\t_\t_\t1\tdet\t_\t_\n'
          '3\t,\t,\tPUNCT\t_\t_\t1\tpunct\t_\t_\n'
          '4-5\tdamelo\t_\t_\t_\t_\t_\t_\t_\tSpaceAfter=No\n'
          '4\tdame\t_\tVERB\t_\t_\t1\tdep\t_\t_\n'
          '5\tlo\t_\tPRON\t_\t_\t4\tobj\t_\t_\n'
          '6\t.\t.\tPUNCT\t_\t_\t1\tpunct\t_\t_\n',
    ]);
    expect(Pack.open(r.pack.build()).passageText(0), 'du, damelo.');
  });

  test('a written word that its parts do not spell is kept whole', () {
    final r = importConllu(info(), [
      '1-2\tdu\t_\t_\t_\t_\t_\t_\t_\t_\n'
          '1\tde\t_\tADP\t_\t_\t3\tcase\t_\t_\n'
          '2\tle\t_\tDET\t_\t_\t3\tdet\t_\t_\n'
          '3\tchat\tchat\tNOUN\t_\t_\t0\troot\t_\t_\n',
    ]);
    final p = Pack.open(r.pack.build());
    expect(p.passageText(0), 'du chat');
    expect(r.warnings.keys, contains(startsWith('parts of a written word')));
    expect(p.layer('head')!.value(0), '1', reason: 'the head is the whole written word');
  });

  test('references of several files do not meet', () {
    final r = importConllu(info(), [
      '# sent_id = one\n1\ta\ta\tX\t_\t_\t0\troot\t_\t_\n',
      '1\tb\tb\tX\t_\t_\t0\troot\t_\t_\n',
    ]);
    final p = Pack.open(r.pack.build());
    expect([for (var i = 0; i < p.passageCount; i++) p.refs[i]], ['1.one', '2.1']);
  });

  test('a line without enough columns is counted', () {
    final r = importConllu(info(), ['1\tword\n']);
    expect(r.warnings, {'line with too few columns': 1});
  });

  test('the Knesset catalogue entry pairs the pinned syntax and entity files by split', () async {
    final entry = entryOf('iahlt-knesset');
    final paths = <String>[];
    final source = await entry.build((address, {range}) async {
      expect(address.host, 'raw.githubusercontent.com');
      paths.add(address.path);
      return utf8.encode(address.path.endsWith('.biose') ? hebrewBiose : hebrewConllu);
    });
    const root = '/IAHLT/UD_Hebrew-IAHLTKnesset/604cb05eacc95e2fc83a5b7b888815f22953b829';
    expect(
      paths,
      unorderedEquals([
        for (final split in ['train', 'dev', 'test'])
          for (final extension in ['conllu', 'biose'])
            '$root/he_iahltknesset-ne-ud-$split.$extension',
      ]),
    );
    expect(source.warnings, isEmpty);
    final pack = Pack.open(source.pack.build());
    expect(pack.info.language, 'he');
    expect(pack.info.licence.id, 'CC-BY-4.0');
    expect(pack.info.attribution, contains('Israeli Association of Human Language Technologies'));
    expect(
      [for (var i = 0; i < pack.passageCount; i++) pack.refs[i]],
      ['train.Knesset:example:2:1:1', 'dev.Knesset:example:2:1:1', 'test.Knesset:example:2:1:1'],
    );
    expect(pack.passageText(0), 'חברת הכנסת.');
    expect(pack.token(2), allOf(containsPair('lemma', 'כנסת'), containsPair('pos', 'PROPN')));
    expect(pack.layer('relation')!.value(2), 'compound');
    final tags = pack.layer('ner')!;
    expect(
      [for (var i = 0; i < 4; i++) tags.value(i)],
      ['B-TTL', 'B-ORG|I-TTL', 'E-ORG|E-TTL', 'O'],
    );
  });

  test('BIOSE companion records must match every CoNLL-U sentence and word', () {
    for (final biose in [
      '',
      hebrewBiose.replaceFirst('ה\t', 'ו\t'),
      '$hebrewBiose\n\n$hebrewBiose',
    ]) {
      expect(() => importConllu(info(), [hebrewConllu], biose: [biose]), throwsFormatException);
    }
  });

  test('a sentence loses its NER labels if an annotated word must be collapsed', () {
    final source = importConllu(
      info(),
      [hebrewConllu.replaceFirst('הכנסת\t', 'הכנסת׳\t')],
      biose: [hebrewBiose],
    );
    final pack = Pack.open(source.pack.build());
    expect(pack.passageText(0), 'חברת הכנסת׳.');
    expect(source.warnings['sentence without exact named entity alignment'], 1);
    final tags = pack.layer('ner')!;
    expect([for (var i = 0; i < pack.tokenCount; i++) tags.value(i)], everyElement(isEmpty));
  });
}

const hebrewConllu = '''
# sent_id = Knesset:example:2:1:1
1\tחברת\tחברה\tNOUN\t_\tGender=Fem\t0\troot\t_\t_
2-3\tהכנסת\t_\t_\t_\t_\t_\t_\t_\tSpaceAfter=No
2\tה\tה\tDET\t_\t_\t3\tdet\t_\t_
3\tכנסת\tכנסת\tPROPN\t_\t_\t1\tcompound\t_\t_
4\t.\t.\tPUNCT\t_\t_\t1\tpunct\t_\t_
''';

const hebrewBiose = 'חברת\tB-TTL\r\nה\tB-ORG|I-TTL\r\nכנסת\tE-ORG|E-TTL\r\n.\tO';
