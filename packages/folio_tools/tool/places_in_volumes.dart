/// Finds where in a volume each of the works begins that `worksWithin` says it holds, by the
/// words of other texts of these works. What it finds goes into `placesWithin` in
/// `folio_core/lib/src/work_titles.dart`, once somebody has looked at it.
///
///     folio get …        # the volumes and the other texts of their works, first
///     dart run packages/folio_tools/tool/places_in_volumes.dart [volume …]
///
/// Prints for each work its place, how many percent of its word sequences are in the volume
/// from there on, the text it was found by, and the words at the place.
library;

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_tools/folio_tools.dart';

Future<void> main(List<String> names) async {
  final library = FolderLibrary.standard();
  final here = {for (final p in library.packs) p.id};
  final corpus = corpusOf(await corpusTexts(collections));
  final byKey = {
    for (final author in corpus.authors)
      for (final work in author.works) work.key: work,
  };
  for (final MapEntry(key: id, value: works) in worksWithin.entries) {
    if (names.isNotEmpty && !names.contains(id)) continue;
    if (!here.contains(id)) {
      print('$id\tis not here');
      continue;
    }
    final volume = await openOnce(library, id);
    final language = volume.info.language.split('-').first;
    final passages = [for (var i = 0; i < volume.passageCount; i++) _words(volume, i, language)];
    for (final key in works) {
      final work = byKey['cts:$key'] ?? corpus.workOf(_facts(key));
      final others = [
        for (final t in work?.variants ?? const <CorpusText>[])
          if (!t.isScan &&
              here.contains(t.id) &&
              !work!.holdsMore(t.id) &&
              t.language.split('-').first == language)
            t.id,
      ];
      // What the list has, if it is another place or one that is no longer there.
      final listed = placesWithin[id]?[key];
      final known = listed == null
          ? ''
          : volume.find(listed).isEmpty
          ? '\tLOST $listed'
          : '\tlisted $listed';
      ({int at, int share, String by})? best;
      for (final other in others) {
        final pack = await openOnce(library, other);
        final found = _begin(passages, [
          for (var i = 0; i < pack.passageCount; i++) ..._words(pack, i, language),
        ]);
        if (found != null && found.share > (best?.share ?? 0)) {
          best = (at: _heading(volume, found.at), share: found.share, by: other);
        }
      }
      if (best == null) {
        print('$id\t$key\t-\t${others.isEmpty ? 'no other text here' : 'not found'}$known');
        continue;
      }
      final text = volume.text(volume.start(best.at), volume.end(best.at));
      final start = text.replaceAll(RegExp(r'\s+'), ' ').trim();
      print(
        '$id\t$key\t${volume.refs[best.at]}\t${best.share}\t${best.by}\t'
        '${start.length > 70 ? start.substring(0, 70) : start}'
        '${listed == volume.refs[best.at] ? '' : known}',
      );
    }
  }
}

WorkFacts _facts(String id) =>
    (id: id, author: null, title: '', language: '', references: 'plain', book: null);

/// The first of the headings right above [passage], or [passage] itself.
int _heading(Pack volume, int passage) {
  var at = passage;
  while (at > 0 && passage - at < 4) {
    final text = volume.text(volume.start(at - 1), volume.end(at - 1)).trim();
    final letters = text.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
    final capitals = RegExp(r'\p{Lu}', unicode: true).allMatches(letters).length;
    if (text.length > 120 || letters.length < 4 || capitals < 0.7 * letters.length) break;
    at--;
  }
  return at;
}

List<int> _words(Pack pack, int passage, String language) => [
  for (final w in wordsOf(pack.text(pack.start(passage), pack.end(passage)), language))
    if (plainName(fold(w, language)) case final word when word.isNotEmpty)
      word.replaceAll('ae', 'e').replaceAll('oe', 'e').hashCode,
];

/// The passage where the stretch of [volume] begins that has the most of the sequences of three
/// words of [work], and how many percent of them it has.
({int at, int share})? _begin(List<List<int>> volume, List<int> work) {
  final sought = {
    for (var i = 0; i + 3 <= work.length; i++) Object.hash(work[i], work[i + 1], work[i + 2]),
  };
  if (sought.length < 8) return null;
  // The sequences run on from passage to passage.
  final all = <int>[], passageOf = <int>[];
  for (var p = 0; p < volume.length; p++) {
    for (final w in volume[p]) {
      all.add(w);
      passageOf.add(p);
    }
  }
  var sum = 0.0, from = 0, most = 0.0, at = -1, to = -1;
  for (var i = 0; i + 3 <= all.length; i++) {
    if (sum <= 0) {
      sum = 0;
      from = i;
    }
    sum += sought.contains(Object.hash(all[i], all[i + 1], all[i + 2])) ? 1 : -0.35;
    if (sum > most) {
      most = sum;
      at = from;
      to = i;
    }
  }
  if (at < 0) return null;
  bool has(int i) => sought.contains(Object.hash(all[i], all[i + 1], all[i + 2]));
  // A phrase that both have may stand before it: it begins where most of what follows is there.
  for (var i = at; i + 40 <= to; i++) {
    if (!has(i)) continue;
    var some = 0, atOnce = 0;
    for (var j = i; j < i + 40; j++) {
      if (!has(j)) continue;
      some++;
      if (j < i + 8) atOnce++;
    }
    if (some >= 24 && atOnce >= 6) {
      at = i;
      break;
    }
  }
  final found = {
    for (var i = at; i <= to; i++)
      if (has(i)) Object.hash(all[i], all[i + 1], all[i + 2]),
  };
  return (at: passageOf[at], share: 100 * found.length ~/ sought.length);
}
