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
// Fixed before inspecting scores on these Old Testament to New Testament links.
const reception = [
  ('GEN.15.6', 'ROM.4.3'),
  ('GEN.2.24', 'EPH.5.31'),
  ('EXO.20.12', 'EPH.6.2'),
  ('LEV.19.18', 'GAL.5.14'),
  ('DEU.6.5', 'MRK.12.30'),
  ('DEU.8.3', 'MAT.4.4'),
  ('DEU.25.4', '1CO.9.9'),
  ('ISA.40.3', 'JHN.1.23'),
  ('ISA.53.7', 'ACT.8.32'),
  ('JER.31.31', 'HEB.8.8'),
  ('HOS.11.1', 'MAT.2.15'),
  ('HAB.2.4', 'ROM.1.17'),
];

Future<void> main(List<String> args) async {
  final source = await read(args.first);
  for (final path in args.skip(1)) {
    final target = await read(path);
    for (final contextual in [false, true]) {
      for (final group in ['translation', 'parallel', 'reception']) {
        var first = 0, top5 = 0;
        final probes = group == 'reception'
            ? reception
            : [
                for (final (mt, lk) in pairs)
                  ('MAT.$mt', group == 'translation' ? 'MAT.$mt' : 'LUK.$lk'),
              ];
        for (final (ref, expected) in probes) {
          final from = source.pack.find(ref).single;
          if (target.pack.find(expected).isEmpty) throw StateError('Missing $expected in $path');
          final rankings = source.crossLanguageRankings(from, target);
          final results = contextual ? rankings.contextual : rankings.semantic;
          final rank = results.indexWhere((h) => target.pack.refs[h.passage] == expected);
          if (rank == 0) first++;
          if (rank >= 0) top5++;
          print('$ref -> $expected rank=${rank + 1}');
        }
        print(
          '${target.pack.info.id} contextual=$contextual $group first=$first top5=$top5 n=${probes.length}',
        );
      }
    }
  }
}
