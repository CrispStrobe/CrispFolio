/// Verify the actual reader packs from the six-payload deposit, offline.
///
/// `dart run packages/folio_import/tool/verify_reichenau.dart <download-directory>`
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:xml/xml.dart';

void require(bool condition, String message) {
  if (!condition) throw StateError(message);
}

Future<void> main(List<String> args) async {
  if (args.length != 1) throw ArgumentError('Supply the download directory');
  final collection = collections.singleWhere((c) => c.id == 'reichenau-ground-truth');
  const expected = {'de': (205, 9671), 'mul': (393, 18610), 'la': (1609, 97047)};
  for (final work in await worksOf(collection)) {
    final path = work.place.split('|').first;
    final file = File('${args.single}/${path.split('/').last}');
    final raw = await file.readAsBytes();
    final entry = collection.entry(work);
    final result = await entry.build((uri, {range}) async {
      require(uri.path.endsWith(path) && range == null, 'Unexpected source request: $uri');
      return Uint8List.fromList(raw);
    });
    final pack = Pack.open(result.pack.build());
    final doc = XmlDocument.parse(await file.readAsString());
    final pages = doc.descendantElements.where(
      (e) => e.localName == 'div' && e.getAttribute('type') == 'page-excerpt',
    );
    final pageMarks = pack.annotations.where((a) => a.type == 'page').toList();
    final lineMarks = pack.annotations.where((a) => a.type == 'line').toList();
    final (pageCount, lineCount) = expected[work.language]!;
    require(
      pack.passageCount == lineCount &&
          lineMarks.length == lineCount &&
          pages.length == pageCount &&
          pageMarks.length == pageCount,
      'Passage counts: ${work.id}',
    );
    var pos = 0;
    for (final (p, page) in pages.indexed) {
      require(pageMarks[p].data['id'] == page.getAttribute('xml:id'), 'Page ID $p');
      final lines = page.childElements.where((e) => e.localName == 'l');
      for (final (l, line) in lines.indexed) {
        final ref = '${p + 1}.${l + 1}';
        final printed = StringBuffer(pack.lead(pos));
        for (var t = pack.start(pos); t < pack.end(pos); t++) {
          printed
            ..write(pack.layer('text')!.value(t))
            ..write(pack.layer('after')!.value(t));
        }
        require(
          pack.refs[pos] == ref &&
              printed.toString() == line.innerText &&
              lineMarks[pos].data['id'] == line.getAttribute('xml:id') &&
              lineMarks[pos].data['n'] == line.getAttribute('n'),
          'Line mismatch: ${work.id} $ref',
        );
        pos++;
      }
    }
    require(
      !pack.info.licence.storeSafe && pack.info.licence.openCorpus,
      'Wrong distribution tier',
    );
    print('${work.language}: $pageCount pages, $lineCount lines, exact text and source IDs');
  }
}
