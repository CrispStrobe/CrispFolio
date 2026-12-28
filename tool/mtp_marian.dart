// Run via mtp_verify.py. One local model and one JSON object per line.
import 'dart:convert';
import 'dart:io';

import '../packages/folio_translate/lib/src/gguf.dart';
import '../packages/folio_translate/lib/src/marian.dart';

Future<void> main(List<String> args) async {
  final model = MarianModel(GgufFile(await File(args.single).readAsBytes()));
  final targets = model.tokenizer.targets;
  await for (final line
      in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    final request = jsonDecode(line) as Map<String, dynamic>;
    final target = targets.isEmpty ? null : request['target'] as String;
    if (target != null && !targets.contains(target)) {
      throw FormatException('Unsupported Marian target language', target);
    }
    final output = model
        .translate(request['text'] as String, target: target)
        .whereType<Rendering>()
        .single;
    final links = output.links;
    stdout.writeln(
      jsonEncode({
        'id': request['id'],
        'text': output.text,
        if (links is ScoredLinks<({int source, double weight})>)
          'scores': links.scores,
      }),
    );
  }
}
