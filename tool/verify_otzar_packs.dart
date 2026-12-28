// Verify the actual collection builder against local bytes before publishing.
// The synthetic revision is only used by a loader that never makes requests.
import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) throw ArgumentError('registry and payload directory required');
  final registry = jsonDecode(File(args[0]).readAsStringSync()) as Map;
  int passages = 0;
  for (final r in registry['works'] as List) {
    if (r['reader_registered'] != null) continue; // existing PBY direct reader tested separately
    final collectionId = r['provider'] == 'dicta'
        ? 'otzar-dicta'
        : 'otzar-etext-${(r['tier'] as String).toLowerCase()}';
    final collection = collections.singleWhere((c) => c.id == collectionId);
    final path = r['path'] as String;
    const fakeRevision = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    final work = Work(
      [
        '$collectionId.${r['id']}',
        r['language'],
        '1',
        r['author_name'],
        r['title'],
        r['version'],
        '$path|$fakeRevision|${r['sha256']}',
        r['licence'],
        r['credit'],
        'plain',
        '',
        '',
        'Test',
        r['scope'],
        r['source_url'],
      ].join('\t'),
    );
    final entry = collection.entry(work);
    if (entry.info().licence.storeSafe != (r['tier'] == 'A')) {
      throw StateError('store boundary mismatch: ${r['id']}');
    }
    final raw = File('${args[1]}/$path').readAsBytesSync();
    final result = await entry.build((uri, {range}) async {
      if (!uri.path.contains('/resolve/$fakeRevision/$path')) {
        throw StateError('unexpected source URI');
      }
      return raw;
    });
    final pack = Pack.open(result.pack.build());
    if (pack.passageCount < 1) throw StateError('empty pack: ${r['id']}');
    if (r['provider'] == 'dicta') {
      final source = jsonDecode(utf8.decode(raw)) as Map;
      final allowed = (source['sourcePageNumbers'] as List).map((n) => '$n').toSet();
      if (List.generate(
        pack.refs.length,
        (i) => pack.refs[i],
      ).any((ref) => !allowed.contains(ref))) {
        throw StateError('OCR page references shifted: ${r['id']}');
      }
    }
    if (r['provider'] == 'wikisource') {
      final keys = (r['pages'] as List).map((page) => page['key'] as String).toSet();
      final refs = List.generate(pack.refs.length, (i) => pack.refs[i]);
      if (keys.any((key) => !refs.any((ref) => ref.startsWith('$key.'))) ||
          refs.any((ref) => !keys.any((key) => ref.startsWith('$key.'))) ||
          pack.passageCount != r['reader_passages']) {
        throw StateError('Wikisource section coverage or passage count changed');
      }
    }
    if (r['required_sections'] case final Map<String, Object?> sections) {
      for (final section in sections.entries) {
        final count = List.generate(
          pack.refs.length,
          (i) => pack.refs[i],
        ).where((ref) => ref.startsWith('${section.key}.')).length;
        if (count != section.value) {
          throw StateError('Required source section missing or shifted: ${section.key} ($count)');
        }
      }
    }
    passages += pack.passageCount;
    stdout.writeln('PASS ${r['id']} ${pack.passageCount}');
  }
  stdout.writeln('Reader verified $passages passages');
}
