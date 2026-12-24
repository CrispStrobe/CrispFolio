/// Measures how well the words of Bible translations are linked to the Hebrew,
/// against links that people have made.
///
///     dart run packages/folio_tools/tool/bible_links.dart <Alignments> [option …] <eng/YLT> …
///
/// `<Alignments>` is a copy of github.com/Clear-Bible/Alignments (CC BY 4.0),
/// whose folder `data` has `sources/WLCM.tsv`, translations in
/// `eng/targets/YLT/ot_YLT.tsv` and links in `eng/alignments/YLT/…-manual.json`.
/// The Hebrew text is `wlc` in `$FOLIO_HOME`. It comes from the same data, so
/// its words are theirs one by one.
///
/// Links are judged by written words, as a reader sees them (`word`), and by
/// the parts of these, such as prefixes (`part`). Words of the translation that
/// people left without a link are counted apart (`added`), because they did not
/// link articles and the like that have no word of their own in Hebrew. The
/// English *of* is not judged: Hebrew has no word for it, and people link it now
/// to the noun before it and now to the one after.
///
/// Options:
/// - `--helper=kjv`: learns also from an installed translation, more than once
///   if wanted.
/// - `--books=RUT,JON`: the translation has only these books, which teaches
///   the aligner less.
/// - `--judge=RUT,JON`: the whole is linked, but only these are judged.
/// - `--model=links`: takes the help of an installed model.
/// - `--parts`: shows the results for each part of speech of the Hebrew.
/// - `--show=GEN.12.3`: shows the links of a verse beside those of people.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/src/folder.dart';

Future<void> main(List<String> arguments) async {
  final names = [...arguments.where((a) => !a.startsWith('--'))];
  List<String> option(String name) => [
    for (final a in arguments)
      if (a.startsWith('--$name=')) ...a.substring(name.length + 3).split(','),
  ];
  final data = '${names.removeAt(0)}/data';
  final home = Platform.environment['FOLIO_HOME'] ?? '${Platform.environment['HOME']}/.crispfolio';
  Pack open(String id) => Pack.open(File('$home/$id.folio').readAsBytesSync());
  final hebrew = open('wlc');
  final numbers = {
    for (final (i, row) in _rows('$data/sources/WLCM.tsv').indexed) _number(row.first): i,
  };
  if (numbers.length != hebrew.tokenCount) {
    throw FormatException('${numbers.length} words, but wlc has ${hebrew.tokenCount}');
  }
  final only = option('books'), judged = {...option('judge'), if (only.isNotEmpty) ...only};
  final shown = {...option('show')}, wanted = option('model').firstOrNull;
  final model = wanted == null ? null : linkModels.singleWhere((m) => m.id == wanted);
  final helpers = [for (final h in option('helper')) (source: hebrew, translation: open(h))];

  for (final name in names) {
    final [language, id] = name.split('/');
    final folder = Directory('$data/$language/alignments/$id');
    final gold = folder.listSync().whereType<File>().firstWhere(
      (f) => RegExp(r'WLCM?-.*-manual\.json$').hasMatch(f.path),
    );
    final (translation, places) = _translation(
      '$data/$language/targets/$id/ot_$id.tsv',
      language,
      only,
    );
    final watch = Stopwatch()..start();
    final work = TranslationLinks(hebrew, translation, helpers: helpers)..learn().forEach((_) {});
    if (model == null) {
      work.finish();
    } else {
      final judged = await FolderLibrary(Directory(home)).judge(model, work.sentences).toList();
      work.finish(model, judged);
    }
    watch.stop();

    final right = <(int, int)>{};
    for (final r in (jsonDecode(gold.readAsStringSync()) as Map)['records'] as List) {
      for (final s in (r as Map)['source'] as List) {
        for (final t in r['target'] as List) {
          if (places[t] case final place?) right.add((numbers[_number(s as String)]!, place));
        }
      }
    }
    final linked = Pack.open(work.pack);
    bool counts(int passage) =>
        judged.isEmpty || judged.contains(linked.refs[passage].split('.').first);
    final ours = <(int, int)>{
      for (var p = 0; p < hebrew.passageCount; p++)
        if (judged.isEmpty || judged.contains(hebrew.refs[p].split('.').first))
          for (final l in linksOf(hebrew, p, linked)) (l.source, l.word),
    };
    final forms = linked.layer('form')!;
    for (final links in [right, ours]) {
      links.removeWhere((l) => forms.value(l.$2) == 'of' || !counts(linked.passageOf(l.$2)));
    }

    final written = _writtenWords(hebrew);
    Set<(int, int)> whole(Set<(int, int)> links) => {for (final (s, t) in links) (written[s], t)};
    stdout
      ..writeln('$name: ${watch.elapsed.inSeconds} s')
      ..writeln('  word  ${_score(whole(ours), whole(right))}')
      ..writeln('  part  ${_score(ours, right)}');
    if (arguments.contains('--parts')) {
      final pos = hebrew.layer('pos')!, words = {for (final l in right) l.$2};
      for (var i = 0; i < pos.terms.length; i++) {
        final p = pos.terms[i];
        bool of((int, int) l) => pos.value(l.$1) == p;
        final there = {...right.where(of)};
        if (there.length < 100) continue;
        stdout.writeln('    ${p.padRight(12)} ${_score({...ours.where(of)}, there, words: words)}');
      }
    }
    for (final ref in shown) {
      final p = [for (var p = 0; p < linked.passageCount; p++) linked.refs[p]].indexOf(ref);
      if (p < 0) continue;
      String line(Set<(int, int)> links) => [
        for (var t = linked.start(p); t < linked.end(p); t++)
          '${linked.text(t, t + 1).trim()}='
              '${[for (final l in links)
                if (l.$2 == t) hebrew.text(l.$1, l.$1 + 1).trim()].join('+')}',
      ].join('  ');
      stdout
        ..writeln('  $ref people:  ${line(right)}')
        ..writeln('  $ref program: ${line(ours)}');
    }
  }
}

/// How far [ours] agree with the links [right], for the [words] of the
/// translation that people linked.
String _score(Set<(int, int)> ours, Set<(int, int)> right, {Set<int>? words}) {
  final known = words ?? {for (final l in right) l.$2};
  final fair = {
    for (final l in ours)
      if (known.contains(l.$2)) l,
  };
  final hits = fair.intersection(right).length;
  String share(num a, num b) => b == 0 ? '-' : (100 * a / b).toStringAsFixed(1).padLeft(5);
  return '${right.length} links, ${share(hits, fair.length)} % right, '
      '${share(hits, right.length)} % found, '
      'error rate ${share(fair.length + right.length - 2 * hits, fair.length + right.length)} %, '
      'added ${share(ours.length - fair.length, ours.length)} %';
}

/// For each part of a word the first part of the same written word.
List<int> _writtenWords(Pack pack) {
  final after = pack.layer('after')!, out = <int>[];
  for (var t = 0; t < pack.tokenCount; t++) {
    final goes = t > 0 && after.value(t - 1).isEmpty && pack.passageOf(t) == pack.passageOf(t - 1);
    out.add(goes ? out.last : t);
  }
  return out;
}

/// The words of the file at [path], and the place of each by its number.
(Pack, Map<String, int>) _translation(String path, String language, List<String> only) {
  final rows = _rows(path).toList(), sourced = _header(path).contains('source_verse');
  final pack = PackBuilder(
    PackInfo(
      id: 'measured',
      title: path,
      language: const {'eng': 'en', 'fra': 'fr', 'spa': 'es', 'rus': 'ru', 'arb': 'ar'}[language]!,
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Clear Bible',
      source: 'https://github.com/Clear-Bible/Alignments',
      references: 'bible',
      numbering: sourced ? 'original' : 'eng',
    ),
  );
  final places = <String, int>{};
  var before = '';
  for (final row in rows) {
    // Some files say which verse of the Hebrew a word belongs to.
    final verse = sourced && row[1].length >= 8 ? row[1] : row.first.substring(0, 8);
    final book = _books[int.parse(verse.substring(0, 2)) - 1];
    if (only.isNotEmpty && !only.contains(book)) continue;
    final word = row[2];
    if (verse != before) {
      pack.passage('$book.${int.parse(verse.substring(2, 5))}.${int.parse(verse.substring(5, 8))}');
      before = verse;
    }
    if (wordPattern.hasMatch(word)) {
      places[row.first] = pack.tokenCount;
      pack.token(word);
    } else if (pack.tokenCount > 0) {
      pack.attach('$word ');
    }
  }
  return (Pack.open(pack.build()), places);
}

/// The number of a word, which some files write with a letter before it.
String _number(String id) => id.startsWith('o') ? id.substring(1) : id;

List<String> _header(String path) => File(path).readAsLinesSync().first.split('\t');

Iterable<List<String>> _rows(String path) =>
    File(path).readAsLinesSync().skip(1).where((l) => l.isNotEmpty).map((l) => l.split('\t'));

final _books =
    ('GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH EZR NEH EST JOB PSA PRO ECC SNG ISA '
            'JER LAM EZK DAN HOS JOL AMO OBA JON MIC NAM HAB ZEP HAG ZEC MAL')
        .split(' ');
