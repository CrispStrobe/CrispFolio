import 'dart:typed_data';

import 'gguf.dart';
import 'marian.dart';
import 'meaning.dart';

/// Something that translates sentences.
abstract interface class Translator {
  /// Translates [sentences] one after the other. Each gives its translation
  /// and, if the engine knows them, the links between the words.
  Stream<Rendering> translate(List<String> sentences, {String? source, String? target});
}

/// An engine that holds memory outside of Dart until it is closed.
abstract interface class Closeable {
  Future<void> close();
}

/// Translates with the engine written in Dart.
class DartTranslator implements Translator {
  DartTranslator(this.model, {this.beams = 4});

  factory DartTranslator.ofFile(Uint8List bytes, {bool fast = false, int beams = 4}) =>
      DartTranslator(MarianModel(GgufFile(bytes), fast: fast), beams: beams);

  final MarianModel model;
  final int beams;

  @override
  Stream<Rendering> translate(List<String> sentences, {String? source, String? target}) async* {
    final breath = _Breath();
    for (final sentence in sentences) {
      for (final step in model.translate(sentence, target: target, beams: beams)) {
        if (step != null) yield step;
        await breath.take();
      }
    }
  }
}

/// Lets other work in between now and then. Not after every step, since
/// browsers make each pause last some milliseconds.
class _Breath {
  final _clock = Stopwatch()..start();

  Future<void> take() async {
    if (_clock.elapsedMilliseconds < 30) return;
    await Future<void>.delayed(Duration.zero);
    _clock.reset();
  }
}

/// Something that finds the direction of texts, see [MeaningModel].
abstract interface class Encoder {
  /// One direction of length 1 for each text, in their order.
  Stream<Float32List> encode(List<String> texts);
}

/// Uses the engine written in Dart.
class DartEncoder implements Encoder {
  DartEncoder(this.model);

  factory DartEncoder.ofFile(Uint8List bytes) => DartEncoder(MeaningModel(GgufFile(bytes)));

  final MeaningModel model;

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    final breath = _Breath();
    for (final text in texts) {
      for (final direction in model.steps(text)) {
        if (direction != null) yield direction;
        await breath.take();
      }
    }
  }
}
