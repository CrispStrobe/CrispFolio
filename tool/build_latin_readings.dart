import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/latin_reading.dart';

/// Build opt-in companions in a new directory. Never modify the source corpus.
void main(List<String> args) {
  if (args.length < 2) throw ArgumentError('OUTPUT_DIRECTORY PACK_OR_DIRECTORY ...');
  final out = Directory(args.first);
  if (out.existsSync()) throw ArgumentError('Choose a new output directory');
  final files = [
    for (final path in args.skip(1))
      if (Directory(path).existsSync())
        ...Directory(path).listSync(recursive: true, followLinks: false).whereType<File>()
      else
        File(path),
  ];
  out.createSync(recursive: true);
  Pack read(File file) {
    final bytes = file.readAsBytesSync();
    return Pack.open(file.path.endsWith('.gz') ? Uint8List.fromList(gzip.decode(bytes)) : bytes);
  }

  final copies = [
    for (final file in files)
      if (duxPrints.keys.any(
        (id) =>
            file.uri.pathSegments.last == '$id.folio.gz' ||
            file.uri.pathSegments.last == '$id.folio',
      ))
        read(file),
  ];
  final maps = <Map<String, Object?>>[];
  for (final file in files) {
    final path = file.path;
    if (!path.endsWith('.folio') && !path.endsWith('.folio.gz')) continue;
    final source = read(file);
    if (!hasLatinLines(source)) continue;
    final reading = Pack.open(buildLatinReading(source, copies: copies));
    if (reading.passageCount >= source.passageCount) continue;
    final links = reading.annotations.where((a) => a.type == 'source-line').toList();
    if (links.length != source.passageCount) throw StateError(path);
    for (var i = 0; i < links.length; i++) {
      if (links[i].data['ref'] != source.refs[i]) throw StateError('Lost reference at $i');
    }
    final map = links.map((a) => a.data['boundary']![0]).join();
    maps.add({
      'id': source.info.id,
      'licence': source.info.licence.id,
      'source_sha256': sha256.convert(source.bytes).toString(),
      'reading': reading.info.id,
      'blocks': reading.passageCount,
      'boundaries': map,
      'evidence': {
        for (final (i, a) in links.indexed)
          '$i': ?a.data['witness'],
      },
    });
    final target = File('${out.path}/${reading.info.id}.folio.gz');
    target.createSync(exclusive: true);
    target.writeAsBytesSync(gzip.encode(reading.bytes));
    print('$path -> ${target.path} (${source.passageCount} to ${reading.passageCount} blocks)');
  }
  File('${out.path}/boundaries.json').writeAsStringSync(jsonEncode(maps));
}
