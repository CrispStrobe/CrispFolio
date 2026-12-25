import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;

/// Makes the finished packs of scans whose misread words are corrected, as
/// `tool/corrected_works.json` lists them, and writes their sizes there.
///
///     dart run tool/corrected.dart folder [beginning of the ids …]
///
/// Run it in `packages/folio_tools`. The texts named under `reference` there have to be in
/// `$FOLIO_HOME` (`folio get …`), since it takes from them which words there are. Afterwards
/// `tool/generate_works.py` brings the sizes into the catalogue.
Future<void> main(List<String> arguments) async {
  final folder = Directory(arguments.first)..createSync(recursive: true);
  final file = File('../../tool/corrected_works.json');
  final all = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final works = (all['works'] as Map).cast<String, Map<String, dynamic>>();
  final chosen = [
    for (final id in works.keys)
      if (arguments.length == 1 || arguments.skip(1).any(id.startsWith)) id,
  ];
  final reference = (all['reference'] as Map).cast<String, List<dynamic>>();
  final missing = {
    for (final id in reference.values.expand((ids) => ids))
      if (!_stored('$id').existsSync()) '$id',
  };
  if (missing.isNotEmpty) throw StateError('Not in the library: ${missing.join(' ')}');

  final workers = math.min(4, Platform.numberOfProcessors);
  var next = 0;
  await Future.wait([
    for (var w = 0; w < workers; w++)
      () async {
        while (next < chosen.length) {
          final id = chosen[next++], work = works[id]!, from = '${work['from']}';
          final language = (await findEntry(id))!.info().language;
          final by = reference[language]!.cast<String>();
          final bytes = await Isolate.run(() => _make(id, from, by, folder.path));
          work['bytes'] = bytes;
        }
      }(),
  ]);
  file.writeAsStringSync(const JsonEncoder.withIndent(' ').convert(all));
}

File _stored(String id) => File(
  '${Platform.environment['FOLIO_HOME'] ?? '${Platform.environment['HOME']}/.crispfolio'}/$id.folio',
);

/// Our copies of the sources, at a commit that has all of them.
const _copies =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    'ddcb4899a1c22bb6ebe4d3b75502f6021de8b0d2/';

Future<int> _make(String id, String from, List<String> by, String folder) async {
  final address = Uri.parse(from.startsWith('https:') ? from : '$_copies$from');
  final response = await http.get(address);
  if (response.statusCode != 200) throw HttpException('${response.statusCode}', uri: address);
  final scan = importOcr(utf8.decode(response.bodyBytes), (await findEntry(id))!.info());
  final made = correctMisreadings(
    Pack.open(scan.pack.build()),
    by.map((id) => Pack.open(_stored(id).readAsBytesSync())),
  );
  final packed = GZipCodec(level: 9).encode(made);
  File('$folder/$id.folio.gz').writeAsBytesSync(packed);
  final pack = Pack.open(made);
  stdout.writeln(
    '$id: ${correctedWords(pack)} of ${pack.tokenCount} words corrected, '
    '${(packed.length / 1e6).toStringAsFixed(1)} MB',
  );
  return packed.length;
}
