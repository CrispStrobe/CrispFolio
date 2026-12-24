import 'dart:typed_data';

import 'package:folio_core/folio_core.dart' show compose;

import 'bert.dart';
import 'gguf.dart';
import 'layers.dart';
import 'word_cutter.dart';

/// Tells which words are names, and of what: `person`, `place`, `people` or
/// `other`. It takes a model that was trained for this, such as that of Ugarit
/// for Ancient Greek.
class NameTagger {
  NameTagger(GgufFile file)
    : _encoder = BertEncoder(file),
      _cut = wordCutter(file),
      _start = file.values['tokenizer.ggml.bos_token_id'] as int,
      _end = file.values['tokenizer.ggml.eos_token_id'] as int,
      _kinds = [
        for (final label in file.values[_labels] as List)
          _names[RegExp(r'[^-]+$').firstMatch('$label')?[0]] ?? '',
      ] {
    _judge = BertEncoder.layer(file, 'classifier', columns: _encoder.size, kernel: _encoder.kernel);
  }

  factory NameTagger.ofFile(Uint8List bytes) => NameTagger(GgufFile(bytes));

  /// Whether a model is of this kind.
  static bool fits(GgufFile file) => file.values.containsKey(_labels);

  static const _labels = 'ner.labels';

  /// The usual short forms. NORP stands for nationalities, religious and
  /// political groups.
  static const _names = {
    'PER': 'person', 'LOC': 'place', 'GPE': 'place', 'NORP': 'people', 'MISC': 'other', //
  };

  final BertEncoder _encoder;
  final List<int> Function(String word) _cut;
  final int _start, _end;
  final List<String> _kinds;
  late final Linear _judge;

  /// The kind of name for each of the [words] of a sentence, or nothing, with the
  /// last step; the others give null, so that a page can stay responsive. Signs
  /// are words of their own.
  Iterable<List<String>?> steps(List<String> words) sync* {
    final out = List.filled(words.length, ''), most = _encoder.longest - 2;
    var ids = <int>[], firsts = <(int, int)>[];
    Iterable<Null> read() sync* {
      Float32List? vectors;
      for (final step in _encoder.steps([_start, ...ids, _end])) {
        yield null;
        vectors = step;
      }
      final scores = _judge(vectors!, ids.length + 2), n = _kinds.length;
      for (final (word, at) in firsts) {
        var best = 0;
        for (var k = 1; k < n; k++) {
          if (scores[at * n + k] > scores[at * n + best]) best = k;
        }
        out[word] = _kinds[best];
      }
      ids = [];
      firsts = [];
    }

    for (final (i, word) in words.indexed) {
      final pieces = _cut(compose(word));
      if (pieces.isEmpty) continue;
      // Sentences longer than the model can read are divided.
      if (ids.isNotEmpty && ids.length + pieces.length > most) yield* read();
      // The first piece speaks for the word, as in training. Before it stands the
      // mark for the start.
      firsts.add((i, ids.length + 1));
      ids.addAll(pieces.take(most));
    }
    if (ids.isNotEmpty) yield* read();
    yield out;
  }
}
