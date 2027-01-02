import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

/// Supply local .folio and .meaning pairs as path stems, source first.
/// Reference numbers select queries and evaluate rankings, never score them.
Future<MeaningIndex> read(String stem) async {
  final pack = Pack.open(await File('$stem.folio').readAsBytes());
  final index = MeaningIndex.read(pack, finishedModel, await File('$stem.meaning').readAsBytes());
  if (!index.complete || index.stated != await index.digest()) {
    throw FormatException('Mismatched index: $stem');
  }
  return index;
}

const pairs = [
  ('5.3', '6.20'),
  ('5.6', '6.21'),
  ('5.39', '6.29'),
  ('5.44', '6.27'),
  ('6.11', '11.3'),
  ('6.24', '16.13'),
  ('6.27', '12.25'),
  ('7.1', '6.37'),
  ('7.3', '6.41'),
  ('7.7', '11.9'),
  ('7.8', '11.10'),
  ('7.12', '6.31'),
  ('8.20', '9.58'),
  ('9.37', '10.2'),
  ('10.16', '10.3'),
  ('10.30', '12.7'),
  ('12.34', '6.45'),
  ('13.33', '13.21'),
  ('16.26', '9.25'),
  ('24.35', '21.33'),
];
Future<void> main(List<String> args) async {
  final source = await read(args.first);
  for (final path in args.skip(1)) {
    final target = await read(path);
    for (final parallel in [false, true]) {
      var first = 0, top5 = 0, accepted = 0;
      for (final (mt, lk) in pairs) {
        final from = source.pack.find('MAT.$mt').single;
        final expected = parallel ? 'LUK.$lk' : 'MAT.$mt';
        final results = source.crossLanguageHits(from, target, limit: 5, minimum: 0);
        final rank = results.indexWhere((h) => target.pack.refs[h.passage] == expected);
        if (rank == 0) first++;
        if (rank >= 0) {
          top5++;
          if (results[rank].score >= 0.60) accepted++;
        }
        print(
          '$expected rank=${rank + 1} score=${rank < 0 ? '-' : results[rank].score.toStringAsFixed(3)}',
        );
      }
      print(
        '${target.pack.info.id} ${parallel ? "parallel" : "translation"} first=$first top5=$top5 accepted=$accepted',
      );
    }
  }
}
