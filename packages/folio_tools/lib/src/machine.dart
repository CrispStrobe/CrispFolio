import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show addPassage;
import 'package:folio_translate/folio_translate.dart';

import 'models.dart';

/// A passage as a machine translated it. [links] has a value for each word, as
/// the layer `link:<source>` holds them.
typedef MachinePassage = ({int passage, String text, List<String> links});

/// Something that translates passages: a model on this device or a service.
abstract interface class Machine {
  /// How to call it, for the user to choose.
  String get title;

  /// Whom to name with the translation.
  String get credit;

  Stream<MachinePassage> translate(Pack pack, List<int> passages, String target);
}

/// A model of [library].
class LocalMachine implements Machine {
  LocalMachine(this.library, this.model);

  final ModelLibrary library;
  final TranslationModel model;

  @override
  String get title => model.title;

  @override
  String get credit => model.credit;

  @override
  Stream<MachinePassage> translate(Pack pack, List<int> passages, String target) async* {
    yield* translatePassages(await library.translator(model), model, pack, passages, target);
  }
}

/// Translates [passages] of [pack] one after the other.
Stream<MachinePassage> translatePassages(
  Translator engine,
  TranslationModel model,
  Pack pack,
  List<int> passages,
  String target,
) async* {
  final jobs = [for (final p in passages) (p, sentencesOf(pack, p))];
  final answers = StreamIterator(
    engine.translate([
      for (final (_, sentences) in jobs)
        for (final s in sentences) s.text,
    ], target: model.to[target]),
  );
  try {
    for (final (p, sentences) in jobs) {
      final text = StringBuffer(), links = <String>[];
      for (final sentence in sentences) {
        if (!await answers.moveNext()) return;
        final answer = answers.current;
        if (answer.text.isEmpty) continue;
        if (_loop.hasMatch(answer.text)) {
          text.write(text.isEmpty ? '[…]' : ' […]');
          continue;
        }
        if (text.isNotEmpty) text.write(' ');
        text.write(answer.text);
        links.addAll(_links(answer, sentence.words));
      }
      yield (passage: p, text: text.toString(), links: links);
    }
  } finally {
    await answers.cancel();
  }
}

/// A model that has lost the thread says the same thing again and again.
final _loop = RegExp(r'(\S+(?: \S+){0,7}?)(?: \1){3}');

/// A sentence, and for each of its words, counted between spaces, the words of
/// the passage it consists of, from 1.
typedef Sentence = ({String text, List<List<int>> words});

final _stop = RegExp(r'[.;:!?…·؟؛۔׃]["”’»)\]]*$');
final _pause = RegExp(r'[,،–—]$');

/// Models work best with single sentences, and lose the thread in long ones.
List<Sentence> sentencesOf(Pack pack, int passage) {
  final text = pack.layer('text')!, after = pack.layer('after')!;
  final start = pack.start(passage), end = pack.end(passage);
  final out = <Sentence>[];
  var written = <String>[], words = <List<int>>[], tokens = <int>[];
  final word = StringBuffer();
  void close() {
    if (words.isNotEmpty) out.add((text: written.join(' '), words: words));
    written = [];
    words = [];
  }

  for (var t = start; t < end; t++) {
    tokens.add(t - start + 1);
    word.write(plainForMachine(text.value(t), pack.info.language));
    final gap = after.value(t), space = gap.indexOf(RegExp(r'\s'));
    word.write(space < 0 ? gap : gap.substring(0, space));
    if (space < 0 && t + 1 < end) continue;
    final whole = word.toString().replaceAll(RegExp(r'\s'), '');
    word.clear();
    if (whole.isNotEmpty) {
      written.add(whole);
      words.add(tokens);
    }
    tokens = [];
    // Marks may stand apart from the word, as in French or in verse.
    final mark = '$whole${space < 0 ? '' : gap.substring(space).trim()}';
    if (words.length >= 60 || _stop.hasMatch(mark) || words.length >= 25 && _pause.hasMatch(mark)) {
      close();
    }
  }
  close();
  return out;
}

/// Models learnt from texts without vowel signs and accents for singing.
String plainForMachine(String word, String language) => switch (familyOf(language)) {
  'arabic' ||
  'hebrew' => String.fromCharCodes(decompose(word).where((r) => !isMark(r) && r != 0x640)),
  _ => word,
};

/// For each word of the answer the value of its link.
List<String> _links(Rendering answer, List<List<int>> source) {
  if (answer.links.isEmpty) return List.filled(wordPattern.allMatches(answer.text).length, '');
  final out = <String>[];
  var word = 0, at = 0;
  for (final m in wordPattern.allMatches(answer.text)) {
    word += ' '.allMatches(answer.text.substring(at, m.start)).length;
    at = m.start;
    final link = answer.links.elementAtOrNull(word);
    if (link == null) {
      out.add('');
      continue;
    }
    // A model may count words differently where it rewrites characters.
    final place = source[min(link.source, source.length - 1)];
    out.add([for (final n in place) link.weight < 0.18 ? '$n?' : '$n'].join(' '));
  }
  return out;
}

const _by = '. Translated by a machine: ';

/// Puts translated passages together to a pack linked to its source. It
/// carries the licence of the source and names the machine, [credit], besides
/// those that worked on an [earlier] state.
Uint8List machinePack(
  Pack source,
  String credit,
  String target,
  Iterable<MachinePassage> passages, {
  String? id,
  Pack? earlier,
}) {
  final info = source.info;
  final before = earlier?.info.attribution.split(_by).elementAtOrNull(1)?.split('; ');
  final pack = PackBuilder(
    PackInfo(
      id: id ?? '${info.id}-$target-machine',
      title: info.title,
      author: info.author,
      edition: 'Machine translation, not checked by anyone',
      language: target,
      licence: info.licence,
      attribution: '${info.attribution}$_by${{...?before, credit}.join('; ')}',
      source: info.source,
      references: info.references,
      numbering: info.numbering,
      notes: const ['Machine translation. It can be wrong anywhere, and sound right.'],
    ),
  );
  final links = <String>[];
  for (final p in passages) {
    addPassage(pack, source.refs[p.passage], p.text);
    // Services do not say which words belong together.
    links.addAll(p.links);
    links.addAll(List.filled(pack.tokenCount - links.length, ''));
  }
  if (links.any((l) => l.isNotEmpty)) pack.layer(linkLayer(info.id), links);
  return pack.build();
}

/// The passages of [machine], a pack from [machinePack], to continue it.
List<MachinePassage> machinePassages(Pack source, Pack machine) {
  final links = machine.layer(linkLayer(source.info.id));
  return [
    for (var p = 0; p < machine.passageCount; p++)
      for (final at in source.find(machine.refs[p]))
        (
          passage: at,
          text: machine.passageText(p),
          links: [for (var t = machine.start(p); t < machine.end(p); t++) links?.value(t) ?? ''],
        ),
  ];
}
