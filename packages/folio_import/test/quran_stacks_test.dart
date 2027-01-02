import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String id) => PackInfo(
  id: id,
  title: id,
  language: 'ar',
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Test fixture',
  source: 'test://fixture',
  references: 'plain',
);

void main() {
  test('imports EQTB CoNLL-X with traditional irab edges, parallel Imlai, and virtual taqdir', () {
    const conllx = '''
# sent_id = Q1:1
# EQTB traditional irab
1\tبِسْمِ\tاسم\tN\tN\tGEN|ROOT=سمو|IMLAI=بسم\t1.1\tPP\t_\t_
1.1\t*\tأبدأ\tV\tV\tTAQDIR|IMPF\t0\tROOT\t_\tTAQDIR=yes
2\tٱللَّهِ\tالله\tPN\tPN\tGEN|ROOT=أله|IMLAI=الله\t1\tMUD\t_\t_
''';
    expect(isEqtbConllx(conllx), isTrue);
    expect(isEqtbConllx('# sent_id = 1.1\n1\tword\tword\tNOUN\t_\t_\t0\troot\t_\t_'), isFalse);
    final pack = Pack.open(importEqtbConllx(conllx, _info('eqtb-test')).pack.build());
    expect(pack.passageCount, 1);
    expect(pack.refs[0], '1.1');
    expect(pack.layer('imlai')!.value(0), 'بسم');
    expect(pack.layer('taqdir')!.value(1), 'yes');
    expect(pack.layer('relation')!.value(2), 'MUD');

    final g = CorpusGraph.of(pack);
    expect(g.nodeCountOfType('taqdir'), 1);
    expect(g.edgesOut('dep', 2).single.to, 0);
    expect(g.edgesOut('dep', 2).single.value, 'MUD');
    expect(eqtbIrabGlossary['MUD']?.arabic, 'مضاف إليه');
  });

  test('imports private Shamela JSON preserving volume, page, heading, and footnotes', () {
    final shamela = jsonEncode({
      'title': 'تفسير الطبري',
      'pages': [
        {
          'part': 1,
          'page': 42,
          'heading': 'تفسير سورة الفاتحة',
          'body': 'القول في تأويل بسم الله الرحمن الرحيم',
          'foot': 'انظر الطبعة الأولى ص ٤٢',
        },
      ],
    });
    expect(isShamelaJson(shamela), isTrue);
    final pack = Pack.open(importShamelaJson(shamela, _info('shamela-test')).pack.build());
    expect(pack.passageCount, 1);
    expect(pack.refs[0], '1.42');
    expect(pack.annotations.where((a) => a.type == 'page' && a.data['n'] == '1:42'), hasLength(1));
    expect(pack.annotations.where((a) => a.type == 'head'), hasLength(1));
    expect(pack.annotations.where((a) => a.type == 'note'), hasLength(1));
  });

  test('parses KITAB passim JSONL and TSV reuse records with OpenITI AH dates and Quran refs', () {
    final jsonl = jsonEncode({
      'id1': '0310Tabari.JamicBayan.Shamela0007798-ara1.ms001',
      'id2': '0774IbnKathir.Tafsir.Shamela0008473-ara1.ms004',
      'begin1': 10,
      'end1': 95,
      'begin2': 40,
      'end2': 125,
      's1': 'قال ابن عباس في قوله تعالى',
      's2': 'وقال ابن عباس في قوله تعالى',
      'matches': 24,
      'quran_ref': '1:1',
    });
    final recs = parsePassimReuse(jsonl);
    expect(recs, hasLength(1));
    expect(recs.single.authorYearAh1, 310);
    expect(recs.single.authorYearAh2, 774);
    expect(recs.single.quranRef, '1.1');

    const tsv =
        'id1\tid2\tbegin1\tend1\tbegin2\tend2\ts1\ts2\tmatches\n'
        'quran-2.255\t0310Tabari.JamicBayan\t0\t30\t12\t42\tالله لا إله إلا هو\tالله لا إله إلا هو\t19\n';
    final recsTsv = parsePassimReuse(tsv);
    expect(recsTsv.single.quranRef, '2.255');
    expect(recsTsv.single.authorYearAh2, 310);
  });
}
