/// Run with a local mirror arranged as `<root>/<HF revision>/<dataset path>`.
/// Optional trailing arguments restrict the run to specific work slugs.
/// Exercises the actual catalogue importer and parallel navigation in both
/// directions, without a network connection or redistributing any texts.
library;

import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/src/parallel_navigation.dart';
import 'package:folio_tools/src/parallel_refinement.dart';
import 'package:folio_tools/src/translation.dart';

Future<void> main(List<String> args) async {
  final mirror = Directory(args.first);
  final requested = args.skip(1).toSet();
  final works = <String, List<(Collection, Work)>>{};
  for (final series in ['vetera-library', 'vetera-commentaries']) {
    for (final tier in ['a', 'b']) {
      final collection = collections.singleWhere((c) => c.id == '$series-$tier');
      for (final work in await worksOf(collection)) {
        final slug = work.place.split('/')[3];
        if (requested.isEmpty || requested.contains(slug)) {
          (works[slug] ??= []).add((collection, work));
        }
      }
    }
  }

  if (works.isEmpty || !works.keys.toSet().containsAll(requested)) {
    throw StateError('Unknown or empty work selection');
  }
  var imports = 0, pairs = 0, matches = 0, omitted = 0, tokens = 0, passages = 0, translations = 0;
  final cautions = <String>{};
  for (final editions in works.values) {
    final packs = <Pack>[];
    for (final (collection, work) in editions) {
      final [path, pin, _] = work.place.split('|');
      final result = await collection.entry(work).build((uri, {range}) async {
        if ('$uri' !=
                'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$pin/$path' ||
            range != null) {
          throw StateError('Unexpected URL for ${work.id}');
        }
        return File('${mirror.path}/$pin/$path').readAsBytes();
      });
      final pack = Pack.open(result.pack.build());
      if (pack.info.revision != pin || !sharesVeteraSections(pack.info, pack.info)) {
        throw StateError('Missing source or pin for ${work.id}');
      }
      packs.add(pack);
      tokens += pack.tokenCount;
      passages += pack.passageCount;
      imports++;
    }
    for (final a in packs) {
      for (final b in packs) {
        if (identical(a, b)) continue;
        final paired = ParallelIndex(a, b);
        final expected = <String, int>{
          for (var p = 0; p < b.passageCount; p++)
            if (b.end(p) > b.start(p)) b.refs[p]: p,
        };
        final label = '${a.info.id} -> ${b.info.id}';
        if (!sameWork(a.info, b.info) || !isParallelCandidate(a.info, b.info)) {
          throw StateError('Missing pair $label');
        }
        pairs++;
        if ([a, b].every((p) => p.info.edition!.contains('translation'))) translations++;
        for (var p = 0; p < a.passageCount; p++) {
          final q = a.end(p) > a.start(p) ? expected[a.refs[p]] : null;
          final result = paired.at(p);
          final side = alongside(a, p, b);
          final window = refinementWindow(a, p, b);
          if (q == null) {
            if (result.choices.isNotEmpty || side.isNotEmpty || window != null) {
              throw StateError('Crossed an omission at $label ${a.refs[p]}');
            }
            omitted++;
            continue;
          }
          for (final pack in [a, b]) {
            if (veteraSectionCaution(pack.info, a.refs[p]) != null) {
              if (window != null) {
                throw StateError('Inferred a cautioned span at $label ${a.refs[p]}');
              }
              cautions.add('${pack.info.id} ${a.refs[p]}');
            }
          }
          if (result.method != 'address' ||
              result.choices.isEmpty ||
              result.choices.any((x) => x.passage != q || b.passageOf(x.token) != q) ||
              side.single != q ||
              (window != null &&
                  window != (from: a.start(p), to: a.end(p), start: b.start(q), end: b.end(q)))) {
            throw StateError('Incorrect address at $label ${a.refs[p]}');
          }
          matches++;
        }
      }
    }
    print(
      'Checked ${packs.first.info.source} · $imports packs, $passages passages, $tokens tokens, '
      '$pairs directed pairs, $translations translation-to-translation, $matches matches, $omitted abstentions',
    );
  }
  print('${cautions.length} distinct cautioned sections checked');
  print('$imports packs, $passages passages, $tokens tokens, ${works.length} works');
  print(
    '$pairs directed pairs including $translations translation-to-translation, '
    '$matches exact section matches, $omitted abstentions',
  );
}
