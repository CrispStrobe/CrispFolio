// Standalone VM integration harness: uses a persistent file handle, no Flutter.
// dart tool/compact_lexical_check.dart PACK NATIVE_CLI LANG
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../lib/src/compact_lexical_pack.dart';

Future<void> main(List<String> args) async {
  if (args.length != 3) throw ArgumentError('expected PACK NATIVE_CLI LANG');
  final file = File(args[0]).openSync();
  try {
    var bytes = 0, calls = 0;
    final pack = await CompactLexicalPack.open(file.lengthSync(), (
      offset,
      length,
    ) async {
      calls++;
      bytes += length;
      file.setPositionSync(offset);
      return file.readSync(length);
    });
    final lang = args[2],
        questions = [
          'غفر',
          'استغفر',
          'ٱِسْتَغْفَر',
          'قَالَ',
          'قول',
          'قُلْ',
          'كتب',
          'عقل',
          'كِتَاب',
          'سأل',
          'سؤال',
          'على',
          'مدرسة',
          'غغغغغغغ',
          'λόγος',
          'َ',
        ];
    var queries = 0, records = 0;
    for (final q in questions) {
      for (final field in CompactLexicalQuery.values) {
        for (final fold in [false, true]) {
          final got = await pack.lookup(lang, q, field: field, fold: fold);
          final native = await Process.run(args[1], [
            lang,
            field.name,
            q,
            args[0],
            if (!fold) '--exact',
          ]);
          if (native.exitCode != 0) throw StateError('${native.stderr}');
          // Re-encode to compare JSON structure and stable entry order.
          if (jsonEncode(got) !=
              jsonEncode(jsonDecode(native.stdout as String))) {
            throw StateError(
              'native/Dart disagreement: $q ${field.name} fold=$fold',
            );
          }
          final paged = <CompactLexicalJson>[];
          var more = true;
          while (more) {
            final page = await pack.lookupPage(
              lang,
              q,
              field: field,
              fold: fold,
              offset: paged.length,
              limit: 7,
            );
            if (page.total != got.length ||
                (page.hasMore && page.entries.isEmpty)) {
              throw StateError('page totals mismatch');
            }
            paged.addAll(page.entries);
            more = page.hasMore;
          }
          if (jsonEncode(paged) != jsonEncode(got)) {
            throw StateError('pagination mismatch: $q');
          }
          queries++;
          records += got.length;
        }
      }
    }
    // Verify that short input and bad headers/lengths fail closed.
    for (final bad in [
      Uint8List(20),
      Uint8List(_min(file.lengthSync(), 200)),
    ]) {
      try {
        await CompactLexicalPack.fromBytes(bad);
        throw StateError('invalid pack accepted');
      } on FormatException {
        /* expected */
      }
    }
    if (compactLexicalFold('ar', 'سُؤَال') != 'سؤال' ||
        compactLexicalFold('ar', 'عَلَى') != 'على' ||
        compactLexicalFold('ar', 'مَدْرَسَة') != 'مدرسة' ||
        compactLexicalFold('grc', 'λόγος') != 'λόγος') {
      throw StateError('normalization disagreement');
    }
    stdout.writeln(
      '${pack.source.id}: $queries queries, $records returned records, $calls range reads ($bytes cumulative bytes)',
    );
  } finally {
    file.closeSync();
  }
}

int _min(int a, int b) => a < b ? a : b;
