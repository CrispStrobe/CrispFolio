// Measures how well folio adds accents and vowel points to words:
//
//   dart run packages/folio_tools/tool/marks.dart <learn from> <test on> [model.gguf [sure [surer]]]
//   dart run packages/folio_tools/tool/marks.dart <learn from> <test on> rules.cdr+model.gguf
//
// Both are ids of installed texts, with commas. A part of a text is written
// `wlc:RUT+JON`. What is tested on is never learnt from. The other texts also
// give their marks where they have the same words. A model marks the words without a
// reading that has at least the share `sure`, with `surer` only where it is surer
// than the texts; it needs $CRISPEMBED_LIBRARY, which a file with rules does not. If the file is one that folio
// offers, its shares are those that a reader sees. With $BINS, it also shows how
// many words were right by the share that they had. With rules and a model, the
// model reads the words that it is sure of, as in [readMarks].
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/native.dart';

Future<void> main(List<String> args) async {
  if (args.length < 2 || args.length > 5) {
    stderr.writeln('Usage: marks.dart <learn from> <test on> [model.gguf [sure [surer]]]');
    exit(64);
  }
  final library = FolderLibrary.standard();
  final test = <String, List<String>>{
    for (final t in args[1].split(','))
      t.split(':').first: t.contains(':') ? t.split(':').last.split('+') : const [],
  };
  bool held(Pack pack, int p) {
    final parts = test[pack.info.id];
    return parts != null && (parts.isEmpty || parts.contains(pack.refs[p].split('.').first));
  }

  final watch = Stopwatch()..start();
  Marker? marker;
  final editions = <Pack>[];
  var skipped = 0;
  for (final id in args[0].split(',')) {
    final pack = await library.open(id);
    marker ??= Marker(pack.info.language);
    if (!test.containsKey(id)) editions.add(pack);
    for (var p = 0; p < pack.passageCount; p++) {
      if (held(pack, p)) continue;
      if (!marker.learn(pack.text(pack.start(p), pack.end(p)))) skipped++;
    }
  }
  final learning = watch.elapsedMilliseconds;
  watch.reset();
  var words = 0,
      right = 0,
      agreeing = 0,
      unknown = 0,
      sure = 0,
      sureRight = 0,
      listed = 0,
      letters = 0,
      quoted = 0,
      quotedRight = 0,
      modelled = 0,
      modelledRight = 0;
  final bins = <int, List<int>>{};
  final files = args.length < 3 ? const <String>[] : args[2].split('+');
  final file = files.isEmpty ? null : File(files.first).readAsBytesSync();
  final rules = file != null && RuleMarker.isRules(file) ? RuleMarker.ofFile(file) : null;
  final model = file == null || rules != null
      ? null
      : NativeMarker(nativeLibrary('crispembed')!, files.first);
  final helper = files.length < 2 ? null : NativeMarker(nativeLibrary('crispembed')!, files[1]);
  // Folio keeps a model under its id. Others have the shares that they give.
  final offered = markModels.where((m) => files.isNotEmpty && files.first.endsWith('${m.id}.gguf'));
  for (final id in test.keys) {
    final pack = await library.open(id), language = pack.info.language;
    final texts = [
      for (var p = 0; p < pack.passageCount; p++)
        if (held(pack, p)) _onlyWordMarks(pack.text(pack.start(p), pack.end(p)), language),
    ];
    final bare = [for (final t in texts) withoutMarks(t, language)];
    final read = [
      for (final words
          in rules == null
              ? await model?.mark(bare) ?? const <List<Reading>>[]
              : bare.map(rules.read))
        [for (final r in words) offered.firstOrNull?.judged(r) ?? r],
    ];
    final second = await helper?.mark(bare) ?? const <List<Reading>>[];
    if (second.isNotEmpty) takeSure(read, second, args.length > 3 ? double.parse(args[3]) : 0.8);
    final trust = helper == null && args.length > 3
        ? double.parse(args[3])
        : rules == null
        ? sureShare
        : marker!.sureAgainstRules(bare);
    for (final (p, truth) in texts.indexed) {
      final bare = withoutMarks(truth, language);
      final done = marker!.restore(
        bare,
        quoted: quotedIn(editions, bare),
        model: read.isEmpty ? const [] : read[p],
        sure: trust,
        surer: args.length == 5,
        rules: rules != null,
      );
      if (withoutMarks([for (final w in done) w.text].join(), language) != bare) letters++;
      // A mark without a letter, as typists leave it, is no word.
      final expected = [
        for (final m in wordPattern.allMatches(truth))
          if (withoutMarks(m[0]!, language).isNotEmpty) compose(m[0]!),
      ];
      final found = [
        for (final w in done)
          if (w.marking != null) w,
      ];
      for (final (i, w) in found.indexed) {
        // An edition that points its words but not this one does not say how it is read.
        if (familyOf(language) != 'greek' &&
            expected[i].length > 1 &&
            withoutMarks(expected[i], language) == expected[i]) {
          continue;
        }
        final ok = compose(w.text) == expected[i];
        words++;
        if (ok) right++;
        if (ok || _agrees(expected[i], compose(w.text))) agreeing++;
        if (w.marking == Marking.unknown) unknown++;
        if (w.marking == Marking.quoted) {
          quoted++;
          if (ok) quotedRight++;
        }
        if (w.marking == Marking.modelled) {
          modelled++;
          if (ok) modelledRight++;
        }
        if (Platform.environment['BINS'] != null &&
            const {Marking.added, Marking.modelled}.contains(w.marking)) {
          final b = bins[(w.share * 10).floor().clamp(0, 9)] ??= [0, 0];
          b[0]++;
          if (ok) b[1]++;
        }
        if (w.share >= 0.9) {
          sure++;
          if (ok) sureRight++;
        }
        if (ok || w.readings.any((r) => compose(r.text) == expected[i])) listed++;
      }
    }
  }
  String share(int n, int of) => '${(100 * n / of).toStringAsFixed(2)} %';
  print(
    'learnt     ${marker!.words} words, ${marker.differentWords} different, $learning ms, $skipped passages without marks',
  );
  if (bins.isNotEmpty) {
    final by = bins.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    print(
      'by share   ${[for (final b in by) '0.${b.key}: ${share(b.value[1], b.value[0])} of ${b.value[0]}'].join(', ')}',
    );
  }
  print('tested     $words words, ${watch.elapsedMilliseconds} ms');
  print('right      ${share(right, words)}');
  print('agreeing   ${share(agreeing, words)}, with those where the text only lacks marks');
  print('unknown    ${share(unknown, words)}');
  print('sure       ${share(sure, words)}, right ${share(sureRight, sure)}');
  if (quoted > 0) {
    print('edition    ${share(quoted, words)}, right ${share(quotedRight, quoted)}');
  }
  if (modelled > 0) {
    print('model      ${share(modelled, words)}, right ${share(modelledRight, modelled)}');
  }
  print('listed     ${share(listed, words)} have the right reading among those shown');
  print('passages whose letters changed: $letters; memory ${ProcessInfo.currentRss >> 20} MB');
}

/// Whether [found] has each mark of [truth] on the same letter, and perhaps more.
bool _agrees(String truth, String found) {
  List<(int, Set<int>)> letters(String word) {
    final out = <(int, Set<int>)>[];
    for (final rune in word.runes) {
      if (!isMark(rune)) {
        out.add((rune, {}));
      } else if (out.isNotEmpty) {
        out.last.$2.add(rune);
      }
    }
    return out;
  }

  final a = letters(truth), b = letters(found);
  return a.length == b.length &&
      a.indexed.every((x) => x.$2.$1 == b[x.$1].$1 && b[x.$1].$2.containsAll(x.$2.$2));
}

/// [text] without Hebrew accents, meteg and signs of recitation, which no word
/// has by itself.
String _onlyWordMarks(String text, String language) {
  if (language.startsWith('grc')) return compose(text);
  return compose(
    String.fromCharCodes([
      for (final rune in text.runes)
        if (!isMark(rune) ||
            const {0x653, 0x654, 0x655}.contains(rune) ||
            withoutMarks('a${String.fromCharCode(rune)}', language) == 'a')
          rune == 0x5BA
              ? 0x5B9
              : rune == 0x5C7
              ? 0x5B8
              : rune,
    ]),
  );
}
