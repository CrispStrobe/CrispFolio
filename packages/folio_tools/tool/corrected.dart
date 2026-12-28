import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;

/// Makes the finished packs of scans whose misread words are corrected, as
/// `tool/corrected_works.json` lists them, and writes their sizes there.
///
///     dart run tool/corrected.dart folder [beginning of the ids …]
///
/// A work with `columns` there is read column by column from the DjVu XML of its scan. The
/// `columns` are the volumes that the scan has, whose column numbers become marks. In one
/// with `abbreviations` they are written out, too. One with `legible` is a volume of the
/// Patrologia Graeca of which only the columns in that language can be read; the others are
/// left out. With `read` as well, `tool/read_greek.py --packs` has to make its source first, or its Greek would be illegible.
/// One with `leaves` gets marks for the leaves of its print, which are found in the XML of
/// the scan: of each `run`, the first and the last image, the volume and the first leaf.
/// One with `analysed` is a volume of the Patrologia Graeca as Calfa and GREgORI read and analysed it: that file of
/// their archive, `$SOURCES/PG.zip` (https://doi.org/10.5281/zenodo.19915273), gets the `columns` of Migne from
/// the scan. Its words stay as they are.
///
/// Run it in `packages/folio_tools`. The texts named under `reference` there have to be in
/// `$FOLIO_HOME` (`folio get …`), since it takes from them which words there are.
/// `$SOURCES`, if set, is a folder with sources that need not be loaded again, each as
/// `<id>.txt.gz`. Afterwards `tool/generate_works.py` brings the sizes into the catalogue.
Future<void> main(List<String> arguments) async {
  final folder = Directory(arguments.first)..createSync(recursive: true);
  final file = File('../../tool/corrected_works.json');
  final all = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final works = (all['works'] as Map).cast<String, Map<String, dynamic>>();
  final chosen = [
    for (final id in works.keys)
      // `migne-graeca.43` is that volume, not `migne-graeca.43.la` as well.
      if (arguments.length == 1 ||
          arguments.skip(1).any((a) => works.containsKey(a) ? id == a : id.startsWith(a)))
        id,
  ];
  final reference = (all['reference'] as Map).cast<String, List<dynamic>>();
  final languages = {
    for (final id in chosen)
      if (works[id]!['analysed'] == null) (await findEntry(id))!.info().language,
  };
  final missing = {
    for (final id in languages.expand((l) => reference[l]!))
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
          final columns = (work['columns'] as List?)?.cast<String>();
          final language = (await findEntry(id))!.info().language;
          final by = reference[language]!.cast<String>();
          if (work['read'] != null && !_kept(id).existsSync()) {
            throw StateError('${_kept(id).path} is made by ${work['read']}');
          }
          // What an earlier run has made stays.
          final made = File('${folder.path}/$id.folio.gz');
          work['bytes'] = made.existsSync()
              ? made.lengthSync()
              : await Isolate.run(
                  () => _make(
                    id,
                    from,
                    columns,
                    by,
                    made,
                    writeOut: work['abbreviations'] == true,
                    legible: work['legible'] as String?,
                    leaves: work['leaves'] as Map<String, dynamic>?,
                    analysed: work['analysed'] as String?,
                  ),
                );
        }
      }(),
  ]);
  file.writeAsStringSync(const JsonEncoder.withIndent(' ').convert(all));
}

File _kept(String id) => File('${Platform.environment['SOURCES']}/$id.txt.gz');

Future<List<int>> _source(String id, String from) async {
  final kept = _kept(id);
  if (kept.existsSync()) return gzip.decode(kept.readAsBytesSync());
  final address = Uri.parse(from.startsWith('https:') ? from : '$_copies$from');
  final response = await http.get(address);
  if (response.statusCode != 200) throw HttpException('${response.statusCode}', uri: address);
  return response.bodyBytes;
}

File _stored(String id) => File(
  '${Platform.environment['FOLIO_HOME'] ?? '${Platform.environment['HOME']}/.crispfolio'}/$id.folio',
);

/// Our copies of the sources, at a commit that has all of them.
const _copies =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    'ddcb4899a1c22bb6ebe4d3b75502f6021de8b0d2/';

Future<int> _make(
  String id,
  String from,
  List<String>? columns,
  List<String> by,
  File file, {
  required bool writeOut,
  required String? legible,
  required Map<String, dynamic>? leaves,
  required String? analysed,
}) async {
  final source = utf8.decode(await _source(id, from)), info = (await findEntry(id))!.info();
  if (analysed != null) return _analysed(id, analysed, source, info, columns!.single, file);
  final scan = columns == null
      ? importOcr(source, info)
      : importColumns(source, info, volumes: columns, legible: legible);
  if (leaves != null) {
    final missing =
        markLeaves(scan.pack, utf8.decode(await _source('$id.leaves', '${leaves['from']}')), [
          for (final run in (leaves['runs'] as List).cast<Map<String, dynamic>>())
            (
              first: run['first'] as int,
              last: run['last'] as int,
              volume: run['volume'] as String?,
              leaf: run['leaf'] as int,
            ),
        ]);
    if (missing > 0) stdout.writeln('$id: $missing pages not found');
  }
  final others = by.map((id) => Pack.open(_stored(id).readAsBytesSync()));
  var made = correctMisreadings(Pack.open(scan.pack.build()), others);
  if (writeOut) made = writeOutAbbreviations(Pack.open(made), others);
  final pack = Pack.open(made);
  return _write('$id: ${correctedWords(pack)} of ${pack.tokenCount} words corrected', made, file);
}

Future<int> _analysed(
  String id,
  String name,
  String scan,
  PackInfo info,
  String volume,
  File file,
) async {
  final text = await Process.run('unzip', [
    '-p',
    '${Platform.environment['SOURCES']}/PG.zip',
    name,
  ], stdoutEncoding: utf8);
  if (text.exitCode != 0) throw StateError('${text.stderr}');
  final lines = const LineSplitter().convert(text.stdout as String);
  final columns = calfaColumns(lines, scan, volume);
  final made = importCalfa(lines, info, columns: columns).pack.build();
  final marks = [
    for (final a in Pack.open(made).annotations)
      if (a.type == 'milestone') '${a.data['n']}',
  ];
  final letters = marks.where((n) => n.contains(RegExp(r'[A-D]$'))).length;
  return _write(
    '$id: ${marks.length - letters} columns and $letters letters on ${columns.length} pages',
    made,
    file,
  );
}

int _write(String about, Uint8List made, File file) {
  final packed = GZipCodec(level: 9).encode(made);
  stdout.writeln('$about, ${(packed.length / 1e6).toStringAsFixed(1)} MB');
  // Under its name only when it is whole.
  File('${file.path}.part')
    ..writeAsBytesSync(packed)
    ..renameSync(file.path);
  return packed.length;
}
