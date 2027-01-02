// Explicit integration test. SOURCE_FIXTURES can supply the pinned files by
// edition ID for offline reruns. Network access is only used without it.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

Future<Pack> _open(CatalogueEntry entry) async {
  final folder = Platform.environment['SOURCE_FIXTURES'];
  final client = HttpClient();
  try {
    final built = await entry.build((uri, {range}) async {
      expect(uri.host, 'huggingface.co');
      expect(uri.path, contains(RegExp(r'/resolve/[0-9a-f]{40}/')));
      if (folder != null) return File('$folder/${entry.info().id}').readAsBytes();
      final response = await (await client.getUrl(uri)).close();
      expect(response.statusCode, 200);
      final bytes = BytesBuilder(copy: false);
      await response.forEach(bytes.add);
      return bytes.takeBytes();
    });
    return Pack.open(built.pack.build());
  } finally {
    client.close(force: true);
  }
}

void main() {
  for (final id in [
    'quran',
    'bubenheim',
    'quran-uthmani',
    'quran-simple-clean',
    'quran-uthmani-min',
    'quran-de-rwwad',
    'quran-de-aburida',
    'quran-fr-hameedullah',
  ]) {
    test('local $id preserves every verse and the original source notice', () async {
      final folder = Platform.environment['SOURCE_FIXTURES'];
      final client = HttpClient();
      try {
        final Uint8List bytes;
        if (folder != null) {
          bytes = await File('$folder/$id.json').readAsBytes();
        } else {
          final response = await (await client.getUrl(localQuranSource(id)!)).close();
          expect(response.statusCode, 200);
          final buffer = BytesBuilder(copy: false);
          await response.forEach(buffer.add);
          bytes = buffer.takeBytes();
        }
        final pack = Pack.open(importLocalQuran(id, bytes).pack.build());
        expect(isQuran(pack), isTrue);
        expect(pack.info.licence.openCorpus, isFalse);
        final data = jsonDecode(utf8.decode(bytes)) as List;
        if (id == 'quran') expect(pack.info.notes, contains(data.first['notice']));
        var index = 0;
        for (final chapter in data) {
          for (final verse in chapter['verses'] as List) {
            expect(pack.refs[index], "${chapter['id']}.${verse['id']}");
            expect(pack.passageText(index++), verse['text'] ?? verse['translation']);
          }
        }
        expect(index, 6236);
      } finally {
        client.close(force: true);
      }
    });
  }

  for (final (i, count) in [1541, 1598, 1047, 1051, 1771].indexed) {
    final work = i == 0 ? 'tahdhib-al-ahkam.' : 'tahdhib-al-ahkam-vol-${i + 1}.';
    test('published Hadith volume ${i + 1} retains all $count reports and Arabic marks', () async {
      final pack = await _open(hadithEditions.singleWhere((e) => e.info().id.contains(work)));
      expect(pack.passageCount, count);
      expect(pack.refs[0], '${41 + i}.1.1.1');
      expect(pack.passageText(0), matches(RegExp(r'[ً-ْ]')));
    });
  }
  for (final (work, count, prefix) in const [
    ('al-kafi-vol-1-book-1', 36, '1.1.'),
    ('al-kafi-vol-1-book-2', 176, '1.2.'),
    ('al-kafi-vol-1-book-3', 214, '1.3.'),
    ('al-kafi-vol-2-book-2', 409, '2.2.'),
    ('al-kafi-vol-2-book-3', 124, '2.3.'),
    ('al-kafi-vol-2-book-4', 204, '2.4.'),
    ('kamil-al-ziyarat', 752, '24.'),
    ('uyun-akhbar-al-rida-vol-1', 347, '11.'),
    ('uyun-akhbar-al-rida-vol-2', 607, '12.'),
  ]) {
    test('early Hadith $work preserves $count reports and their references', () async {
      final pack = await _open(hadithEditions.singleWhere((e) => e.info().id.contains(work)));
      expect(pack.passageCount, count);
      final marks = RegExp(r'[ً-ْ]');
      final unmarked = <String>[];
      for (var i = 0; i < count; i++) {
        expect(pack.refs[i], startsWith(prefix));
        if (!marks.hasMatch(pack.passageText(i))) unmarked.add(pack.refs[i]);
      }
      expect(unmarked, switch (prefix) {
        '2.2.' => ['2.2.5.1', '2.2.5.2', for (var n = 16; n <= 35; n++) '2.2.60.$n'],
        '24.' => ['24.2.29.8', '24.2.56.6', '24.2.79.10', '24.2.79.12', '24.2.79.18'],
        '11.' => ['11.1.1.1'],
        '12.' => ['12.1.21.1', '12.1.21.2'],
        _ => <String>[],
      });
    });
  }
  for (final ms in const {687: 5, 688: 26, 758: 15, 762: 5}.entries) {
    test('Leipzig ${ms.key} keeps folio references and source canvases', () async {
      final collection = collections.firstWhere((c) => c.id == 'medieval-tei');
      final work = (await worksOf(
        collection,
      )).singleWhere((w) => w.id == 'medieval-tei.leipzig-${ms.key}');
      final pack = await _open(collection.entry(work));
      final pages = pack.annotations.where((a) => a.data.containsKey('canvas'));
      expect(pages, hasLength(ms.value));
      expect(
        pack.annotations.where(
          (a) => a.type == 'page' && a.data['image']!.startsWith('https://iiif.ub.uni-leipzig.de/'),
        ),
        hasLength(ms.value),
      );
      expect(
        pack.annotations.where((a) => a.type == 'line' && a.data.containsKey('bbox')),
        isNotEmpty,
      );
      for (final page in pages) {
        expect(page.data['canvas'], startsWith('https://iiif.ub.uni-leipzig.de/'));
        expect(pack.refs[pack.passageOf(page.start)], startsWith("${page.data['n']}."));
      }
    });
  }
  test('Bonaventure OCR builds the published Strasbourg witness', () async {
    final collection = collections.firstWhere((c) => c.id == 'medieval-ocr');
    final work = (await worksOf(collection)).singleWhere((w) => w.id == 'medieval-ocr.blb-7621173');
    final pack = await _open(collection.entry(work));
    expect(pack.info.author, 'Bonaventure');
    expect(pack.tokenCount, greaterThan(100000));
  });
}
