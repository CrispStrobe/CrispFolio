import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

/// Builds the works of the collections as the app does, but from checkouts of
/// their sources, and says which of them give no text.
///
///     dart run tool/check_works.dart folder [collection…] [--every=n] [--show]
///
/// The folder is that of `tool/generate_works.py`. Lines on standard output can
/// go to `tool/works_without_text.txt`; all else goes to standard error.
Future<void> main(List<String> arguments) async {
  final options = arguments.where((a) => a.startsWith('--')).toSet();
  final [folder, ...wanted] = arguments.where((a) => !a.startsWith('--')).toList();
  final every = int.parse(
    options.where((o) => o.startsWith('--every=')).firstOrNull?.substring(8) ?? '1',
  );
  final show = options.contains('--show');
  final tickets = <String>[];
  for (final c in collections) {
    if (wanted.isNotEmpty && !wanted.contains(c.id)) continue;
    final works = await worksOf(c);
    for (var i = every ~/ 2; i < works.length; i += every) {
      tickets.add(c.entry(works[i]).ticket);
    }
  }
  final hands = Platform.numberOfProcessors;
  final reports = await Future.wait([
    for (var h = 0; h < hands; h++)
      Isolate.run(
        () async => [
          for (var i = h; i < tickets.length; i += hands) await _check(folder, tickets[i], show),
        ],
      ),
  ]);
  final counts = <String, List<int>>{}, problems = <String, int>{};
  for (final r in reports.expand((r) => r)) {
    final sums = counts[r.collection] ??= [0, 0, 0, 0];
    sums[0]++;
    sums[1] += r.passages;
    sums[2] += r.words;
    sums[3] += r.repeated;
    r.warnings.forEach(
      (k, n) => problems.update('${r.collection}: $k', (v) => v + n, ifAbsent: () => n),
    );
    if (r.empty != null) stdout.writeln('${r.id} ${r.empty}');
    if (r.passages > 20 && r.repeated * 5 > r.passages) {
      stderr.writeln('${r.id}: ${r.repeated} of ${r.passages} places are named twice');
    }
    r.sample.forEach(stderr.writeln);
  }
  counts.forEach(
    (c, n) =>
        stderr.writeln('$c: ${n[0]} works, ${n[1]} passages, ${n[2]} words, ${n[3]} repeated'),
  );
  problems.forEach((k, n) => stderr.writeln('$k: $n'));
}

typedef _Report = ({
  String collection,
  String id,
  int passages,
  int words,
  int repeated,
  String? empty,
  Map<String, int> warnings,
  List<String> sample,
});

Future<_Report> _check(String folder, String ticket, bool show) async {
  final entry = entryOf(ticket), collection = ticket.split('\t').first, id = entry.info().id;
  _Report report(
    ImportResult? r,
    String? empty, [
    int repeated = 0,
    List<String> sample = const [],
  ]) => (
    collection: collection,
    id: id,
    passages: r?.pack.passageCount ?? 0,
    words: r?.pack.tokenCount ?? 0,
    repeated: repeated,
    empty: empty,
    warnings: r?.warnings ?? const {},
    sample: sample,
  );
  try {
    final r = await entry.build((address, {range}) async => _read(folder, address, range));
    if (r.pack.tokenCount < 10) return report(r, 'has ${r.pack.tokenCount} words');
    final pack = Pack.open(r.pack.build());
    var repeated = 0;
    for (var i = 0; i < pack.passageCount; i++) {
      if (pack.refs[i].contains('~')) repeated++;
    }
    return report(r, null, repeated, [
      if (show)
        '$id | ${entry.info().author} | ${entry.info().title} | ${entry.info().edition}\n'
            '${[
              for (final i in {0, pack.passageCount ~/ 2, pack.passageCount - 1}) '    ${pack.refs[i]}: ${_short(pack.passageText(i))} ${pack.annotationsOf(i).take(2).map((a) => _short('${a.type} ${a.data}'))}',
            ].join('\n')}',
    ]);
  } on FileSystemException {
    rethrow;
  } catch (e) {
    return report(null, 'fails: ${'$e'.split('\n').first}');
  }
}

String _short(String s) => s.length > 110 ? '${s.substring(0, 110)}…' : s;

const _large = {
  '11296247': 'Diorisis.zip',
  'PG.zip': 'PG.zip',
  'EDCS_text_cleaned_2022-09-12.json': 'EDCS.json',
};

/// The file of the checkout that stands for an address.
Uint8List _read(String folder, Uri address, (int, int)? range) {
  final parts = address.pathSegments;
  final path = parts.where(_large.containsKey).map((p) => _large[p]).firstOrNull;
  final file = File('$folder/${path ?? [parts[1], ...parts.skip(3)].join('/')}').openSync();
  try {
    if (range == null) return file.readSync(file.lengthSync());
    file.setPositionSync(range.$1);
    return file.readSync(range.$2);
  } finally {
    file.closeSync();
  }
}
