/// Time a single reading edit on an analyzed al-Munqidh pack.
import 'dart:io';
import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  final pack = Pack.open(File(args.single).readAsBytesSync());
  final token = pack.start(pack.find('1.1').first) + 13;
  final layer = pack.layer('camelCandidates')!;
  const choice = 'النُّبُوَّةِ';
  final samples = <int>[];
  for (var i = 0; i < 6; i++) {
    final timer = Stopwatch()..start();
    final bytes = withReading(pack, [token], choice);
    timer.stop();
    if (i > 0) samples.add(timer.elapsedMicroseconds);
    final edited = Pack.open(bytes);
    if (chosenReadings(edited).single.reading != choice) throw StateError('Choice lost');
    if (i == 0) {
      final result = edited.layer('camelCandidates')!;
      for (var t = 0; t < pack.tokenCount; t++) {
        if (result.value(t) != layer.value(t)) throw StateError('Changed candidate at $t');
      }
    }
  }
  samples.sort();
  print('${pack.tokenCount} tokens, median ${samples[2] / 1000} ms, samples in µs $samples');
}
