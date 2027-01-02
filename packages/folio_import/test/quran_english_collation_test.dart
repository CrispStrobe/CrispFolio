import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String edition) =>
    quranEditions.singleWhere((e) => e.info().id == 'quran-en-$edition').info();

Pack _fixture(String edition, Map<String, String> examples) {
  final source = jsonEncode([
    for (final s in suras)
      {
        'id': s.number,
        'verses': [
          for (var n = 1; n <= s.verses; n++)
            {'id': n, 'translation': examples['${s.number}.$n'] ?? 'Verse'},
        ],
      },
  ]);
  return Pack.open(importQuran(source, _info(edition), requireComplete: true).pack.build());
}

void main() {
  test('Palmer variants survive the packed round trip and gaps retain their own notes', () {
    final pack = _fixture('palmer', {
      '7.1': 'S',
      '14.1': 'A book which we have sent',
      '30.1': 'Missing',
      '42.2': 'Q',
      '54.16': 'Not identifiable',
      '54.17': 'Not identifiable',
    });
    final first = pack.find('7.1').single;
    expect(pack.passageText(first), 'A. L. M. S.');
    final note = pack.annotationsOf(first).single;
    expect(note.data['original'], 'S');
    expect(note.data['url'], contains('Volume_6'));
    expect(pack.passageText(pack.find('14.1').single), 'A. L. M. A book which we have sent');
    expect(pack.passageText(pack.find('42.2').single), '’H. S. Q.');
    for (final ref in ['30.1', '54.16', '54.17']) {
      final i = pack.find(ref).single;
      expect(pack.start(i), pack.end(i));
      expect(pack.annotationsOf(i).single.data['in'], ref);
      expect(pack.annotationsOf(i).single.data['url'], contains('page='));
    }
    expect(pack.annotationsOf(pack.find('54.18').single), isEmpty);
  });

  test('Sale keeps his own spelling and upstream fixes are left alone', () {
    final pack = _fixture('sale', {
      '2.1': 'M',
      '3.1': 'AL. M.',
      '7.1': 'Something else',
      '10.1': 'These are the signs of the wise book',
      '19.1': 'S',
      '42.2': 'K',
    });
    expect(pack.passageText(pack.find('2.1').single), 'A. L. M.');
    expect(pack.annotationsOf(pack.find('3.1').single), isEmpty);
    expect(pack.passageText(pack.find('7.1').single), 'Something else');
    expect(
      pack.passageText(pack.find('10.1').single),
      'AL. R. These are the signs of the wise book',
    );
    expect(pack.passageText(pack.find('19.1').single), 'C. H. Y. A. S.');
    expect(pack.passageText(pack.find('42.2').single), 'A. S. K.');
  });

  test(
    'Yusuf Ali preserves prose, explicitly leaves 27:1 unresolved, and skips private excerpts',
    () {
      final pack = _fixture('yusuf-ali', {
        '2.1': 'L. M',
        '13.1': 'L. M. R. These are the signs of the Book',
        '27.1': 'These are verses of the Book',
      });
      expect(pack.passageText(pack.find('2.1').single), 'A. L. M.');
      expect(
        pack.passageText(pack.find('13.1').single),
        'A. L. M. R. These are the signs of the Book',
      );
      final i = pack.find('27.1').single;
      expect(pack.passageText(i), 'These are verses of the Book');
      expect(pack.annotationsOf(i).single.data['text'], contains('No insertion'));
      final raw = importQuran('[{"id":2,"verses":[{"id":1,"text":"L. M"}]}]', _info('yusuf-ali'));
      expect(Pack.open(raw.pack.build()).passageText(0), 'L. M');
    },
  );

  if (Platform.environment['FOLIO_LIVE'] == '1') {
    test('live catalogue originals and collated readings agree at every reviewed locus', () async {
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      for (final (edition, repairs, notes) in [
        ('palmer', 27, 7),
        ('sale', 30, 0),
        ('yusuf-ali', 12, 1),
      ]) {
        final info = _info(edition);
        final response = await (await client.getUrl(Uri.parse('${info.source}quran.json'))).close();
        expect(response.statusCode, 200);
        final source = await utf8.decoder.bind(response).join();
        final imported = importQuran(source, info, requireComplete: true);
        final pack = Pack.open(imported.pack.build());
        final records = pack.annotations.where((a) => a.data.containsKey('original'));
        expect(records, hasLength(repairs + notes), reason: edition);
        expect(
          records.where((a) => a.data['text']!.startsWith('Restored opening')),
          hasLength(repairs),
        );
        expect(pack.passageCount, 6236);
        expect(imported.warnings['Missing ayah text'] ?? 0, edition == 'palmer' ? 7 : 0);
      }
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
