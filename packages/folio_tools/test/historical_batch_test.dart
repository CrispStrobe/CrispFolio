import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

Map<String, Object?> capture({String number = '100', String line = 'Die ſchöne Geſchich-'}) => {
  'schema_version': 1,
  'id': 'drey_p100',
  'source': {'image_name': 'drey_p100.jpg', 'leaf': 'n109', 'printed_page': '100'},
  'page': {
    'printed_page': number,
    'blocks': [
      {
        'type': 'paragraph',
        'lines': [line, 'te & "Welt".'],
      },
      {
        'type': 'footnote',
        'marker': '*',
        'lines': ['Eine Note.'],
      },
    ],
  },
  'review': {'confidence': 'high', 'changes': <Object?>[], 'notes': <String>[]},
  'provenance': {'ocr_model': 'draft', 'review_model': 'review', 'passes_used': 2},
};

void main() {
  test('review beside page blocks is accepted only without a top-level review', () {
    final raw = capture();
    final page = raw['page']! as Map<String, Object?>;
    page['review'] = raw.remove('review');
    expect(HistoricalOcrRecord.fromJson(raw).result.review.confidence, 'high');
    raw['review'] = null;
    expect(() => HistoricalOcrRecord.fromJson(raw), throwsA(isA<UserError>()));
    raw['review'] = {'confidence': 'maybe'};
    expect(() => HistoricalOcrRecord.fromJson(raw), throwsA(isA<UserError>()));
  });

  test('continuous reading respects gaps, notes, elisions and punctuation', () {
    HistoricalOcrPage page(String n, List<String> lines, [String type = 'paragraph']) =>
        HistoricalOcrPage(
          printedPage: n,
          blocks: [HistoricalOcrBlock(type: type, lines: lines)],
        );
    final first = page('1', ['Vor-', 'und Nachteil. -', 'Particular=', 'Concilien. Ge⸗']);
    final second = page('2', ['ſchichte']);
    expect(
      historicalReading([first, second]),
      'Vor- und Nachteil. - Particular-Concilien. Geschichte',
    );
    expect(
      historicalReading([
        first,
        page('3', ['ſchichte']),
      ]),
      endsWith('Ge⸗\n\nschichte'),
    );
    expect(
      historicalReading([
        first,
        page('2', ['text'], 'footnote'),
      ]),
      endsWith('Ge⸗\n\ntext'),
    );
    expect(first.diplomaticText, endsWith('Concilien. Ge⸗'));
  });

  test('a signature captured as both marker and sole line is printed once', () {
    const block = HistoricalOcrBlock(type: 'other', lines: ['13*'], marker: '13*');
    expect(block.fullLines, ['13*']);
  });

  test('partial long s loss and merged lines remain available for review', () {
    final page = HistoricalOcrRecord.fromJson(
      capture(line: 'ſein ${'es ist ' * 90}'),
      fraktur: true,
    );
    expect(page.warnings, hasLength(2));
    expect((page.toJson()['validation'] as Map<String, Object?>)['warnings'], page.warnings);
  });

  test('page maps preserve witnesses and verify the actual input bytes', () {
    final row = {
      'image': 'n1.png',
      'printed_page': 14,
      'leaf': 'n1',
      'witness': 'Bern',
      'sha256': 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    };
    final scan = historicalOcrPageMap({
      'pages': [row],
    }).single;
    expect(scan.witness, 'Bern');
    expect(scan.checkImage(utf8.encode('abc')), row['sha256']);
    expect(() => scan.checkImage(utf8.encode('abd')), throwsA(isA<UserError>()));
    for (final invalid in [
      [row, row],
      [
        {...row, 'image': '../a.jpg'},
      ],
      [
        {...row, 'sha256': 'bad'},
      ],
      [
        {...row, 'image_sha256': '0' * 64},
      ],
    ]) {
      expect(() => historicalOcrPageMap(invalid), throwsA(isA<UserError>()));
    }
  });

  test('map images to physical leaves and printed pages independently', () {
    final scan = historicalOcrScans(['drey_p100.jpg'], firstLeaf: 109).single;
    expect(scan.printedPage, '100');
    expect(scan.leaf, 'n109');
    expect(historicalOcrScans(['n109.png'], firstPage: 100).single.printedPage, '100');
    for (final names in [
      ['a.jpg', 'a.png'],
      ['a1.png', 'b1.png'],
      ['../unsafe.jpg'],
    ]) {
      expect(() => historicalOcrScans(names), throwsA(isA<UserError>()));
    }
  });

  test('reject a wrong printed page or lost long s even on offline replay', () {
    expect(() => HistoricalOcrRecord.fromJson(capture(number: '101')), throwsA(isA<UserError>()));
    expect(
      () => HistoricalOcrRecord.fromJson(capture(line: 'es ist ' * 100), fraktur: true),
      throwsA(isA<UserError>()),
    );
  });

  test('live capture repairs the page mapping, checkpoints then honors cancellation', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      final payload = capture(number: calls == 2 ? '101' : '100');
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'choices': [
              {
                'message': {'content': jsonEncode(payload)},
              },
            ],
          }),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final saved = <HistoricalOcrRecord>[];
    final future = runHistoricalOcrBatch(
      service: TranslationService(
        ServiceKind.chat,
        address: 'https://openrouter.ai/api/v1',
        key: 'test',
      ),
      scans: historicalOcrScans(['drey_p100.jpg', 'drey_p101.jpg']),
      readImage: (_) async => Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]),
      id: 'drey',
      title: 'Drey',
      language: 'de',
      source: 'scan',
      licence: 'LicenseRef-Public-Domain',
      client: client,
      cancelled: () => saved.isNotEmpty,
      onPage: (record) async {
        saved.add(record);
      },
    );
    await expectLater(future, throwsA(isA<UserError>()));
    expect(calls, 3);
    expect(saved.single.result.passesUsed, 3);
    expect(saved.single.imageSha256, hasLength(64));
    expect(jsonEncode(saved.single.toJson()), isNot(contains('openrouter.ai')));
  });

  for (final mode in ['from-json', 'from-raw']) {
    test('offline $mode exports both TEI layers, page images and diplomatic pack', () async {
      final dir = await Directory.systemTemp.createTemp('folio-replay');
      addTearDown(() => dir.delete(recursive: true));
      final library = FolderLibrary(dir);
      addTearDown(library.close);
      final input = await Directory('${dir.path}/pages').create();
      final manifest = File('${dir.path}/mapping.json');
      await manifest.writeAsString(
        jsonEncode({
          'id': 'drey-50',
          'title': 'Drey & Co.',
          'language': 'de',
          'licence': 'LicenseRef-Public-Domain',
          'pages': [
            {'id': 'drey_p100', 'image': 'drey_p100.jpg', 'leaf': 'n109', 'printed_page': '100'},
          ],
        }),
      );
      for (final suffix in ['json', 'pass1.txt', 'pass2.txt']) {
        await File('${input.path}/drey_p100.$suffix').writeAsString(jsonEncode(capture()));
      }
      final dest = '${dir.path}/output';
      final exit = await runCli(
        ['historical-ocr', input.path, '--$mode', '--out=$dest', '--manifest=${manifest.path}'],
        library: library,
        cancel: CancellationToken(),
        client: MockClient((_) => fail('Offline replay sent a request')),
      );
      expect(exit, 0);
      expect(
        await File('$dest/reading/drey-50.txt').readAsString(),
        'Die schöne Geschichte & "Welt".\n\n* Eine Note.',
      );
      final xml = XmlDocument.parse(await File('$dest/tei/drey-50.tei.xml').readAsString());
      expect(xml.findAllElements('pb'), hasLength(2));
      expect(
        xml.findAllElements('div').last.innerText,
        contains('Die schöne Geschichte & "Welt".'),
      );
      final pack = Pack.open(await File('$dest/packs/drey-50.folio').readAsBytes());
      expect(pack.refs[0], '100.1');
      expect(pack.annotations.firstWhere((a) => a.type == 'page').data['image'], 'drey_p100.jpg');
      expect(pack.annotations.firstWhere((a) => a.type == 'note').data['text'], '* Eine Note.');
      expect(pack.info.revision, startsWith('sha256:'));
      expect(
        await File('$dest/pages/drey_p100.diplomatic.txt').readAsString(),
        contains('Geſchich-\nte'),
      );
    });
  }
}
