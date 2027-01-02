import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/tei.dart';
import 'package:folio_import/src/collections.dart';

Future<void> main(List<String> args) async {
  if (args.length == 2 && args.first == '--published') {
    final c = collections.singleWhere((c) => c.id == 'vn-spanish-wikisource');
    var tokens = 0, passages = 0;
    final works = await worksOf(c);
    for (final work in works) {
      final entry = c.entry(work);
      final [path, rev, _] = work.place.split('|');
      final result = await entry.build((url, {range}) async {
        if (range != null ||
            url.toString() !=
                'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$rev/$path') {
          throw StateError('Unexpected URL for ${work.id}');
        }
        return File('${args.last}/$rev/$path').readAsBytes();
      });
      final pack = Pack.open(result.pack.build());
      if (pack.info.licence.storeSafe ||
          !pack.info.licence.openCorpus ||
          pack.info.language != 'es' ||
          pack.info.revision != rev ||
          pack.info.id != work.id ||
          pack.passageCount == 0) {
        throw StateError('Invalid Spanish pack ${work.id}');
      }
      tokens += pack.tokenCount;
      passages += pack.passageCount;
    }
    if (works.length != 9 || passages != 5495 || tokens != 101091) {
      throw StateError('Unexpected published coverage ${works.length}, $passages, $tokens');
    }
    print('Verified ${works.length} published Spanish packs, $passages passages, $tokens tokens');
    return;
  }
  final rows = (jsonDecode(File(args.single).readAsStringSync()) as List<dynamic>)
      .cast<Map<String, Object?>>();
  var failed = 0, tokens = 0, passages = 0;
  for (final r in rows) {
    final id = r['slug'] as String;
    try {
      final info = PackInfo(
        id: id,
        title: id,
        language: 'es',
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: 'Azcárate; Spanish Wikisource contributors',
        source: 'https://es.wikisource.org',
      );
      final pack = Pack.open(
        importTei(
          File(r['file'] as String).readAsStringSync(),
          info,
          paragraphs: true,
        ).pack.build(),
      );
      if (pack.passageCount != r['paragraphs']) {
        throw FormatException('Passages ${pack.passageCount}/${r['paragraphs']}');
      }
      if (pack.tokenCount == 0) throw FormatException('No tokens');
      tokens += pack.tokenCount;
      passages += pack.passageCount;
      print('OK $id ${pack.passageCount} ${pack.tokenCount}');
    } catch (e) {
      failed++;
      stderr.writeln('FAIL $id $e');
    }
  }
  print('Witnesses ${rows.length - failed}/${rows.length}, $passages passages, $tokens tokens');
  if (failed > 0) exitCode = 1;
}
