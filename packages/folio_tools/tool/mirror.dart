import 'dart:io';
import 'dart:isolate';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:http/http.dart' as http;

/// Copies the sources whose servers refuse web pages into a folder, for the web
/// app to fetch from its own site. Only what is in the public domain.
///
///     dart run tool/mirror.dart folder [cache]
Future<void> main(List<String> arguments) async {
  final target = arguments[0], cache = arguments.elementAtOrNull(1) ?? target;
  Directory(target).createSync(recursive: true);
  Directory(cache).createSync(recursive: true);
  final ids = [
    for (final e in catalogue)
      if (e.closedToBrowsers) e.info().id,
  ];
  await Future.wait([
    for (var worker = 0; worker < 3; worker++)
      Isolate.run(() async {
        for (var i = worker; i < ids.length; i += 3) {
          await _copy(ids[i], target, cache);
        }
      }),
  ]);
}

Future<void> _copy(String id, String target, String cache) async {
  final entry = catalogue.firstWhere((e) => e.info().id == id), licence = entry.info().licence;
  if (licence.distribution != Distribution.bundle) {
    throw StateError('$id must not be passed on: ${licence.id}');
  }
  final result = await entry.build((address, {range}) async {
    if (range != null) throw UnsupportedError('Only whole files are mirrored');
    final kept = File('$cache/${mirrorName(address)}');
    if (!kept.existsSync()) {
      final response = await http.get(address);
      if (response.statusCode != 200) throw HttpException('${response.statusCode}', uri: address);
      kept.writeAsBytesSync(toMirror(address, response.bodyBytes));
    }
    final copy = File('$target/${mirrorName(address)}');
    if (copy.absolute.path != kept.absolute.path) kept.copySync(copy.path);
    return fromMirror(address, copy.readAsBytesSync());
  });
  // Building it shows that the copy is whole.
  stdout.writeln('$id: ${result.pack.build().length ~/ 1000000} MB as a pack');
}
