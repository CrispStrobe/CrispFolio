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
    if (r['reader_passages'] != null && pack.passageCount != r['reader_passages']) {
      throw StateError('Reviewed passage count changed: ${r['id']}');
    }
    if ((r['provider'] == 'sefaria' ||
            r['provider'] == 'opensiddur' ||
            r['root_witness'] == true) &&
        r['source_structure'] != null) {
      final source = jsonDecode(utf8.decode(raw)) as Map;
      final allowed = <String>{}, required = <String>{};
      final daf = (source['sectionNames'] as List?)?.firstOrNull == 'Daf';
      final letters = ['en', 'fr'].contains(r['language'])
          ? RegExp(r'[A-Za-z\u00c0-\u024f\u1e00-\u1eff]')
          : RegExp(r'[\u05d0-\u05ea]');
      final tags = RegExp(r'<[^>]*>');
      bool textBearing(Object? node) => switch (node) {
        final String s => letters.hasMatch(s.replaceAll(tags, '')),
        final List<Object?> xs => xs.any(textBearing),
        final Map<Object?, Object?> xs => xs.values.any(textBearing),
        _ => false,
      };
      void record(List<String> path, Object? node) {
        final ref = path.join('.');
        if (!allowed.add(ref)) throw StateError('Ambiguous source reference: $ref');
        if (textBearing(node)) required.add(ref);
      }

      void visit(Object? node, List<String> path, int depth) {
        switch (node) {
          case final List<Object?> xs when daf && depth == 2:
            record(path, xs);
          case final List<Object?> xs:
            for (final (i, part) in xs.indexed) {
              final slot = daf && depth == 0 ? '${i ~/ 2 + 1}${i.isEven ? 'a' : 'b'}' : '${i + 1}';
              visit(part, [...path, slot], depth + 1);
            }
          case final Map<Object?, Object?> xs:
            for (final entry in xs.entries) {
              final name = '${entry.key}'.trim();
              visit(entry.value, [...path, if (name.isNotEmpty) name], 0);
            }
          case final String text:
            record(path, text);
        }
      }

      visit(source['text'], [], 0);
      final refs = List.generate(pack.refs.length, (i) => pack.refs[i]);
      final actual = refs.toSet();
      if (refs.length != actual.length ||
          !allowed.containsAll(actual) ||
          !actual.containsAll(required)) {
        throw StateError(
          'Source passage references shifted or lost: ${r['id']} '
          'missing=${required.difference(actual).take(5)} unexpected=${actual.difference(allowed).take(5)}',
        );
      }
    }
    if (r['provider'] == 'opensiddur') {
      final notes = pack.annotations.where((a) => a.type == 'note').length;
      if (notes != r['source_structure']['notes']) {
        throw StateError('Open Siddur notes lost: ${r['id']} ($notes)');
      }
    }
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
      final source = jsonDecode(utf8.decode(raw)) as Map;
      final text = source['text'] as Map;
      final refs = List.generate(pack.refs.length, (i) => pack.refs[i]).toSet();
      final allowed = <String>{};
      final required = <String>{};
      final letters = r['language'] == 'en' ? RegExp(r'[A-Za-z]') : RegExp(r'[\u05d0-\u05ea]');
      for (final key in keys) {
        final blocks = text[key] as List;
        for (final (i, block) in blocks.indexed) {
          final ref = '$key.${i + 1}';
          allowed.add(ref);
          // Punctuation-only blocks may be omitted by the pack builder;
          // every Hebrew text-bearing source block must survive.
          if (letters.hasMatch(block as String)) required.add(ref);
        }
      }
      if (!allowed.containsAll(refs) ||
          !refs.containsAll(required) ||
          keys.any((key) => !refs.any((ref) => ref.startsWith('$key.'))) ||
          (r['reader_passages'] != null && pack.passageCount != r['reader_passages'])) {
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
