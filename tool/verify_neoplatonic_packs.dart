// Rebuild the seven real HF payloads as reader packs, then check every link.
// Run after downloading the files under their paths in the verified revision.
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/neoplatonic_links.g.dart';
import 'package:folio_import/src/neoplatonic_timaeus.g.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1 && args.length != 5) {
    throw ArgumentError(
      'HF directory and optionally Pasquali XML, First1K XML, Greek and English Ethics JSON',
    );
  }
  final refs = <String, Set<String>>{};
  final group = collections.singleWhere((c) => c.id == 'neoplatonic');
  for (final w in await worksOf(group)) {
    final [path, revision, _] = w.place.split('|');
    final entry = group.entry(w);
    final raw = File('${args.first}/$path').readAsBytesSync();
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
      if (notes.map((a) => pack.refs[pack.passageOf(a.start)]).join(',') != '12,57,171') {
        throw StateError('Misplaced Creuzer supplement');
      }
      const citations = {'12': '22, ll. 10–22', '57': '92, ll. 1–4', '171': '256, ll. 1–2'};
      for (final note in notes) {
        final index = pack.passageOf(note.start);
        final expected = citations[pack.refs[index]]!;
        if (!note.data['n']!.contains(expected) ||
            !note.data['source']!.contains(expected) ||
            !note.data['n']!.contains('awaiting review') ||
            pack.passageText(index).contains(note.data['text']!)) {
          throw StateError('Invalid Creuzer supplement at $expected');
        }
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
  if (args.length == 5) {
    for (final (collection, id, index, digest) in [
      (
        'vetera-novis',
        'vetera-novis.proclus-in-platonis-cratylum',
        1,
        '8ef852cc806e8300f3918e536e75e0f2b165a7b55faff65b1c241b747976c1aa',
      ),
      (
        'vetera-commentaries-a',
        'vetera-commentaries-a.proclus-in-platonis-cratylum-grc',
        1,
        '8ef852cc806e8300f3918e536e75e0f2b165a7b55faff65b1c241b747976c1aa',
      ),
      (
        'first1k',
        EthicsLemmaLink.michael,
        2,
        '89ed867f3d0cb6887087e3b42ef8be7580ec104f0303081f3ae4a44d60d53ab7',
      ),
      (
        'aristotle',
        EthicsLemmaLink.greek,
        3,
        'c2a26d5c998c23a6c36395fa39956d68da8d4d6de6302effa3e92b4fa39c45ce',
      ),
      (
        'aristotle',
        EthicsLemmaLink.english,
        4,
        '0cbefcd4d26e934fb6ded1f81b82206b47018a9a20144d1c1f1d134227e73d4e',
      ),
    ]) {
      final c = collections.singleWhere((c) => c.id == collection);
      final work = (await worksOf(c)).singleWhere((w) => w.id == id);
      final bytes = File(args[index]).readAsBytesSync();
      if (sha256.convert(bytes).toString() != digest) throw StateError('Wrong source for $id');
      final result = await c.entry(work).build((uri, {range}) async => bytes);
      final pack = Pack.open(result.pack.build());
      refs[id] = {for (var i = 0; i < pack.passageCount; i++) pack.refs[i]};
      stdout.writeln('$id: ${refs[id]!.length} references');
    }
    for (final id in [EthicsLemmaLink.greek, EthicsLemmaLink.english]) {
      var count = 0;
      for (final ref in refs[id]!) {
        for (final link in ethicsLemmaLinks(id, ref, forStore: false)) {
          if (!refs[link.id]!.contains(link.ref)) throw StateError('Missing lemma ${link.ref}');
          count++;
        }
      }
      if (count != 76) throw StateError('Missing Ethics links for $id');
    }
  }
  for (final line in neoplatonicRows.trim().split('\n')) {
    final [a, x, b, y, _] = line.split('\t');
    for (final (id, ref) in [(a, x), (b, y)]) {
      if (id.startsWith('vetera-') && args.length == 1) continue;
      if (!refs[id.contains('.') ? id : 'neoplatonic.$id']!.contains(ref)) {
        throw StateError('Unavailable historical link $id $ref');
      }
    }
  }
  stdout.writeln('All independent edition endpoints present.');
}
