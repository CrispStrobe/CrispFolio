// Rebuild the seven real HF payloads as reader packs, then check every link.
// Run after downloading the files under their paths in the verified revision.
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/neoplatonic_links.g.dart';
import 'package:folio_import/src/neoplatonic_timaeus.g.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) throw ArgumentError('HF payload directory required');
  final refs = <String, Set<String>>{};
  final group = collections.singleWhere((c) => c.id == 'neoplatonic');
  for (final w in await worksOf(group)) {
    final [path, revision, _] = w.place.split('|');
    final entry = group.entry(w);
    final raw = File('${args.single}/$path').readAsBytesSync();
    final result = await entry.build((uri, {range}) async {
      if (uri.toString() !=
          'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$revision/$path') {
        throw StateError('unverified address: $uri');
      }
      return raw;
    });
    final pack = Pack.open(result.pack.build());
    final places = {for (var i = 0; i < pack.passageCount; i++) pack.refs[i]};
    if (pack.info.revision != revision ||
        places.length != pack.passageCount ||
        places.isEmpty ||
        !pack.info.licence.storeSafe ||
        result.warnings.isNotEmpty) {
      throw StateError('Invalid pack ${w.id} ${result.warnings}');
    }
    refs[w.id] = places;
    if (w.id == 'neoplatonic.elements-creuzer') {
      final notes = pack.annotations.where((a) => a.type == 'note');
      if (notes.map((a) => pack.refs[pack.passageOf(a.start)]).join(',') != '12,57') {
        throw StateError('Misplaced Creuzer supplement');
      }
    }
    if (w.id == 'neoplatonic.timaeus-taylor') {
      for (final line in neoplatonicTimaeusRows.trim().split('\n')) {
        final [ref, first, last] = line.split('\t');
        final p = pack.find(ref).singleWhere((i) => pack.refs[i] == ref);
        if (!pack.passageText(p).startsWith('[Tim. $first–$last]')) {
          throw StateError('Incorrect Taylor anchor $ref');
        }
      }
    }
    stdout.writeln('${w.id}: ${places.length} passages, ${pack.tokenCount} tokens');
  }
  if (refs.length != 7) throw StateError('Missing historical edition');
  for (final line in neoplatonicRows.trim().split('\n')) {
    final [a, x, b, y, _] = line.split('\t');
    for (final (id, ref) in [(a, x), (b, y)]) {
      if (!id.startsWith('vetera-') && !refs['neoplatonic.$id']!.contains(ref)) {
        throw StateError('Unavailable historical link $id $ref');
      }
    }
  }
  stdout.writeln('All independent edition endpoints present.');
}
