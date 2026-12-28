// Local verification of exact source payloads through the real reader importer.
// The placeholder revision is used only inside a Loader returning local bytes;
// no network requests or reader catalogue entries are created by this command.
import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/hq_etext.dart';
import 'package:folio_import/src/loader.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('usage: dart run tool/verify_torahcloud_packs.dart REGISTRY PAYLOAD_DIRECTORY');
    exitCode = 64;
    return;
  }
  final registry = jsonDecode(File(args[0]).readAsStringSync()) as Map;
  int ok = 0, passages = 0;
  final failures = <String>[];
  for (final raw in registry['works'] as List) {
    final r = raw as Map<String, Object?>;
    final path = r['path'] as String;
    try {
      final info = PackInfo(
        id: r['id'] as String,
        title: r['title'] as String,
        language: r['language'] as String,
        licence: Licence.parse(r['licence'] as String),
        attribution: r['credit'] as String,
        source: r['source_url'] as String,
      );
      final bytes = File('${args[1]}/$path').readAsBytesSync();
      final result = await importHqEtext(
        info,
        '$path|${r['sha256']}',
        Loader((_, {range}) async => bytes),
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      );
      final pack = Pack.open(result.pack.build());
      if (pack.passageCount <= 0) throw StateError('empty pack');
      ok++;
      passages += pack.passageCount;
      print('PASS ${r['id']} ${pack.passageCount}');
    } catch (e) {
      failures.add('${r['title']} ${r['version']}: $e');
      print('FAIL ${failures.last}');
    }
  }
  print(jsonEncode({'verified_packs': ok, 'passages': passages, 'failures': failures}));
  if (failures.isNotEmpty) exitCode = 1;
}
