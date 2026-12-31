/// Tells who says what in Schleiermacher's dialogues, without dividing them again.
///
///     dart run packages/folio_tools/tool/name_speakers.dart tool/schleiermacher_works.json <folder> [<number> …]
///
/// Reads the texts and the Greek beside them from `$FOLIO_HOME`, and writes the new ones to the
/// folder. Prints for each how many of its words have a speaker.
library;

import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/io.dart';

import 'src/who_speaks.dart';

Future<void> main(List<String> arguments) async {
  final [file, out, ...only] = arguments;
  final library = FolderLibrary.standard();
  Directory(out).createSync(recursive: true);
  for (final MapEntry(key: number, value: persons) in personsIn(File(file)).entries) {
    if (only.isNotEmpty && !only.contains(number)) continue;
    final work = 'tlg0059.tlg$number', id = '$work.schleiermacher-deu';
    final made = whoSpeaks(await library.open(id), await library.open('$work.plato-grc'), persons);
    File('$out/$id.folio').writeAsBytesSync(made.bytes);
    final names = made.layer(speakerLayer)!;
    final said = [
      for (var t = 0; t < made.tokenCount; t++)
        if (names.value(t).isNotEmpty) t,
    ].length;
    stdout.writeln('$id: ${(100 * said / made.tokenCount).toStringAsFixed(1)} % of the words');
  }
}
