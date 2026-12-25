import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_translate/folio_translate.dart' show toLength1;
import 'package:http/http.dart' as http;

/// Bibles in the public domain, one for each language.
const _books = [
  ...['elberfelder', 'ylt', 'segond', 'reina-valera', 'vulgata', 'vandyck', 'persian-bible'],
];

/// Writes `lib/src/meaning_styles.g.dart`: the directions that single words,
/// everyday sentences and verses have in common, whatever they say, in several
/// languages. See `withoutStyle`. The library at `$FOLIO_HOME` needs the models
/// of the search by meaning for nearly all languages.
///
///     dart run tool/meaning_styles.dart
Future<void> main() async {
  final library = FolderLibrary.standard(), client = http.Client();
  final everyday =
      jsonDecode(File('tool/everyday.json').readAsStringSync()) as Map<String, Object?>;
  final out = StringBuffer(
    '// Made by tool/meaning_styles.dart.\n\n'
    '/// For each model, directions of a size, at right angles to each other, in\n'
    '/// base64 with eight bits a number. See `withoutStyle`.\n'
    'const meaningStyles = {\n',
  );
  for (final model in meaningModels.where((m) => m.languages.isEmpty)) {
    final encoder = await library.encoder(model), basis = <Float32List>[];
    Future<void> add(List<String> texts) async {
      final sum = await encoder.encode(texts).reduce((a, b) => _plus(a, b, 1));
      toLength1(sum);
      // Twice, because of rounding.
      for (var turn = 0; turn < 2; turn++) {
        for (final b in basis) {
          _plus(sum, b, -_dot(sum, b));
        }
        toLength1(sum);
      }
      basis.add(sum);
    }

    for (final list in everyday.values) {
      await add([for (final t in (list as List).cast<String>()) '${model.prompt}$t']);
    }
    for (final id in _books) {
      if (!File('${library.folder.path}/$id.folio').existsSync()) {
        final entry = catalogue.firstWhere((e) => e.info().id == id);
        await library.store((await download(entry, client)).bytes);
      }
      final index = MeaningIndex(await library.open(id), model.id);
      final step = (index.pieces.length / 250).ceil();
      await add([for (var i = 3; i < index.pieces.length; i += step) index.textOf(i)]);
    }
    final bytes = BytesBuilder();
    for (final b in basis) {
      final top = b.fold(0.0, (m, x) => max(m, x.abs()));
      bytes.add([for (final x in b) (x / top * 127).round() & 255]);
    }
    final size = basis.first.length, data = base64.encode(bytes.takeBytes());
    out.writeln("  '${model.id}': (\n    size: $size,\n    data:\n        '$data',\n  ),");
    stdout.writeln('${model.id}: ${basis.length} directions');
  }
  File('lib/src/meaning_styles.g.dart').writeAsStringSync('$out};\n');
  exit(0);
}

double _dot(Float32List a, Float32List b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}

/// Adds [b], [times] as much, to [a].
Float32List _plus(Float32List a, Float32List b, double times) {
  for (var i = 0; i < a.length; i++) {
    a[i] += b[i] * times;
  }
  return a;
}
