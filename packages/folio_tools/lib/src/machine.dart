import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show addPassage, noteOf;
import 'package:folio_translate/folio_translate.dart';

import 'guide.dart';
import 'models.dart';
import 'text_translation.dart' show Doubt;

/// A passage as a machine translated it. [links] has a value for each word, as
/// the layer `link:<source>` holds them.
typedef MachinePassage = ({int passage, String text, List<String> links});

/// Something that translates passages: a model on this device or a service.
abstract interface class Machine {
  /// How to call it, for the user to choose.
  String get title;

  /// Whom to name with the translation.
  String get credit;

  /// How many batches it can work on at the same time.
  int get parallel;

  /// Divides [passages] into groups that go together.
  List<List<int>> batches(Pack pack, List<int> passages);

  Stream<MachinePassage> translate(
    Pack pack,
    List<int> passages,
    String target, {
    Guide guide = const Guide(),
  });
}

/// Groups of up to [passages] neighbours with up to [characters] together. A
/// longer passage stands alone.
List<List<int>> batchesOf(
  Pack pack,
  List<int> all, {
  required int characters,
  required int passages,
}) {
  final out = <List<int>>[];
  var size = 0;
  for (final p in all) {
    final length = pack.passageText(p).length;
    if (out.isEmpty ||
        out.last.length >= passages ||
        size + length > characters ||
        out.last.last + 1 != p) {
      out.add([]);
      size = 0;
    }
    out.last.add(p);
    size += length;
  }
  return out;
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
  int get parallel => 1;

  @override
  List<List<int>> batches(Pack pack, List<int> passages) =>
      batchesOf(pack, passages, characters: 3000, passages: 10);

  @override
  Stream<MachinePassage> translate(
    Pack pack,
    List<int> passages,
    String target, {
    Guide guide = const Guide(),
  }) async* {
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
    engine.translate(
      [
        for (final (_, sentences) in jobs)
          for (final s in sentences) s.text,
      ],
      source: pack.info.language,
      target: model.to[target],
    ),
  );
  try {
    for (final (p, sentences) in jobs) {
      final text = StringBuffer(),
          links = <String>[],
          scores = <double?>[],
          weights = <double?>[],
          alternatives = <String>[];
      for (final sentence in sentences) {
        if (!await answers.moveNext()) return;
        final answer = answers.current;
        if (answer.text.isEmpty) continue;
        if (repeatsItself.hasMatch(answer.text)) {
          text.write(text.isEmpty ? '[…]' : ' […]');
          continue;
        }
        if (text.isNotEmpty) text.write(' ');
        text.write(answer.text);
        links.addAll(_links(answer, sentence.words, scores, weights, alternatives));
      }
      yield (
        passage: p,
        text: text.toString(),
        links:
            scores.length == links.length &&
                (scores.any((v) => v != null) || weights.any((v) => v != null))
            ? ScoredLinks(links, scores, alignment: weights, alternatives: alternatives)
            : links,
      );
    }
  } finally {
    await answers.cancel();
  }
}

/// A model that has lost the thread says the same thing again and again.
final repeatsItself = RegExp(r'(\S+(?: \S+){0,7}?)(?: \1){3}');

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
List<String> _links(
  Rendering answer,
  List<List<int>> source,
  List<double?> scores,
  List<double?> weights,
  List<String> alternatives,
) {
  final probabilities = answer.links is ScoredLinks<Object?>
      ? (answer.links as ScoredLinks<Object?>).scores
      : null;
  final out = <String>[];
  var word = 0, at = 0;
  for (final m in wordPattern.allMatches(answer.text)) {
    word += ' '.allMatches(answer.text.substring(at, m.start)).length;
    at = m.start;
    final candidate = answer.links is ScoredLinks<Object?>
        ? (answer.links as ScoredLinks<Object?>).alternatives?.elementAtOrNull(word)
        : null;
    // A decoder word may cover several reader tokens. Avoid attaching a
    // phrase-level alternative to an arbitrary subtoken.
    final whole =
        (m.start == 0 || answer.text[m.start - 1] == ' ') &&
        (m.end == answer.text.length || answer.text[m.end] == ' ');
    alternatives.add(
      whole &&
              candidate != null &&
              wordPattern.matchAsPrefix(candidate.split(' · MT ').first)?.end ==
                  candidate.split(' · MT ').first.length
          ? candidate
          : '',
    );
    scores.add(probabilities?.elementAtOrNull(word));
    final link = answer.links.elementAtOrNull(word);
    weights.add(link?.weight);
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
/// those that worked on an [earlier] state. [notes] are the translated notes of
/// a passage by their number in it.
Uint8List machinePack(
  Pack source,
  String credit,
  String target,
  Iterable<MachinePassage> passages, {
  String? id,
  Pack? earlier,
  Map<int, Set<Doubt>> doubts = const {},
  Map<int, Map<int, String>> notes = const {},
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
      attribution:
          '${info.attribution}$_by${{...?before, if (credit.isNotEmpty) ...credit.split('; ')}.join('; ')}',
      source: info.source,
      references: info.references,
      numbering: info.numbering,
      notes: const ['Machine translation. It can be wrong anywhere, and sound right.'],
    ),
  );
  final links = <String>[],
      probabilities = <String>[],
      alignment = <String>[],
      alternatives = <String>[];
  for (final p in passages) {
    final start = pack.tokenCount;
    addPassage(pack, source.refs[p.passage], p.text);
    if (doubts[p.passage] case final why? when pack.tokenCount > start) {
      pack.annotations.add(
        Annotation(Doubt.mark, start, pack.tokenCount, {
          'why': why.map((d) => d.name).join(' '),
          'text': why.map((d) => d.reason).join('; '),
        }),
      );
    }
    if (notes[p.passage] case final own? when pack.tokenCount > start) {
      final all = notesOf(source, p.passage);
      for (final MapEntry(key: n, value: text) in own.entries) {
        final word = all[n].start - source.start(p.passage);
        final at = start + _rendering(p.links, word, source, p.passage, pack.tokenCount - start);
        pack.annotations.add(Annotation('note', at, at + 1, {'text': text, noteOf: '$n'}));
      }
    }
    // Services do not say which words belong together.
    if (p.links case ScoredLinks<String> values when values.length == pack.tokenCount - start) {
      alternatives.addAll(values.alternatives ?? const []);
      alignment.addAll([
        for (final v in values.alignment ?? const <double?>[])
          v == null ? '' : v.toStringAsFixed(6),
      ]);
      probabilities.addAll([for (final v in values.scores) v == null ? '' : v.toStringAsFixed(6)]);
    }
    alignment.addAll(List.filled(pack.tokenCount - alignment.length, ''));
    alternatives.addAll(List.filled(pack.tokenCount - alternatives.length, ''));
    probabilities.addAll(List.filled(pack.tokenCount - probabilities.length, ''));
    links.addAll(p.links);
    links.addAll(List.filled(pack.tokenCount - links.length, ''));
  }
  if (alignment.any((v) => v.isNotEmpty)) pack.layer('alignment-score:${info.id}', alignment);
  if (alternatives.any((v) => v.isNotEmpty)) pack.layer('mt-alternative', alternatives);
  if (probabilities.any((v) => v.isNotEmpty)) pack.layer('mt-score', probabilities);
  if (links.any((l) => l.isNotEmpty)) pack.layer(linkLayer(info.id), links);
  return pack.build();
}

/// The notes of [passage] that have a text.
List<Annotation> notesOf(Pack pack, int passage) => [
  for (final a in pack.annotationsOf(passage))
    if (a.type == 'note' && (a.data['text'] ?? '').trim().isNotEmpty) a,
];

/// Which of the [count] words of a translation renders the [word] of [passage]:
/// the last one with a link to it, or else one in the same place in proportion.
int _rendering(List<String> links, int word, Pack source, int passage, int count) {
  final linked = links.lastIndexWhere((l) => l.split(' ').contains('${word + 1}'));
  if (linked >= 0 && linked < count) return linked;
  final all = max(1, source.end(passage) - source.start(passage));
  return ((word + 1) * count / all).round().clamp(1, count) - 1;
}

/// The passages of [machine], a pack from [machinePack], to continue it.
List<MachinePassage> machinePassages(Pack source, Pack machine) {
  final links = machine.layer(linkLayer(source.info.id));
  final alternatives = machine.layer('mt-alternative');
  final scores = machine.layer('mt-score');
  final alignment = machine.layer('alignment-score:${source.info.id}');
  List<String> resume(int p) {
    final values = [for (var t = machine.start(p); t < machine.end(p); t++) links?.value(t) ?? ''];
    if (scores == null && alignment == null) return values;
    return ScoredLinks(
      values,
      [
        for (var t = machine.start(p); t < machine.end(p); t++)
          double.tryParse(scores?.value(t) ?? ''),
      ],
      alternatives: [
        for (var t = machine.start(p); t < machine.end(p); t++) alternatives?.value(t) ?? '',
      ],
      alignment: [
        for (var t = machine.start(p); t < machine.end(p); t++)
          double.tryParse(alignment?.value(t) ?? ''),
      ],
    );
  }

  return [
    for (var p = 0; p < machine.passageCount; p++)
      for (final at in source.find(machine.refs[p]))
        (passage: at, text: machine.passageText(p), links: resume(p)),
  ];
}
