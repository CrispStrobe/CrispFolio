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

const transfer = [
  ('GEN.1.27', 'MAT.19.4'),
  ('GEN.12.3', 'GAL.3.8'),
  ('GEN.21.12', 'ROM.9.7'),
  ('EXO.3.6', 'MAT.22.32'),
  ('EXO.16.18', '2CO.8.15'),
  ('LEV.18.5', 'ROM.10.5'),
  ('DEU.6.16', 'MAT.4.7'),
  ('DEU.32.35', 'ROM.12.19'),
  ('ISA.6.9', 'MAT.13.14'),
  ('ISA.53.4', 'MAT.8.17'),
  ('JOL.2.28', 'ACT.2.17'),
  ('MAL.3.1', 'MAT.11.10'),
];

const fresh = [
  ('GEN.22.17', 'HEB.6.14'),
  ('GEN.25.23', 'ROM.9.12'),
  ('EXO.9.16', 'ROM.9.17'),
  ('EXO.33.19', 'ROM.9.15'),
  ('LEV.11.44', '1PE.1.16'),
  ('DEU.18.15', 'ACT.3.22'),
  ('2SA.7.14', 'HEB.1.5'),
  ('1KI.19.18', 'ROM.11.4'),
  ('ISA.7.14', 'MAT.1.23'),
  ('ISA.29.13', 'MRK.7.6'),
  ('ISA.61.1', 'LUK.4.18'),
  ('MIC.5.2', 'MAT.2.6'),
];

Future<void> main(List<String> args) async {
  final source = await read(args.first);
  print(
    'source,target,group,query,expected,similarity_rank,context_rank,without_counterpart_rank,related_rank',
  );
  for (final path in args.skip(1)) {
    final target = await read(path);
    for (final (name, probes) in [
      ('translation', [for (final (mt, _) in pairs) ('MAT.$mt', 'MAT.$mt')]),
      ('parallel', [for (final (mt, lk) in pairs) ('MAT.$mt', 'LUK.$lk')]),
      ('reception', reception),
      ('transfer', transfer),
      ('fresh', fresh),
    ]) {
      final counts = List.filled(8, 0);
      for (final (locus, expected) in probes) {
        // Segond numbers the Bethlehem oracle one verse earlier than KJV.
        final ref = source.pack.info.id == 'segond' && locus == 'MIC.5.2' ? 'MIC.5.1' : locus;
        if (locus == 'MIC.5.2' &&
            !source.pack.passageText(source.pack.find(ref).single).toLowerCase().contains('beth')) {
          throw StateError('Check Micah numbering for $path');
        }
        final from = source.pack.find(ref).single;
        if (target.pack.find(expected).isEmpty) throw StateError('Missing $expected in $path');
        final rankings = source.crossLanguageRankings(from, target, limit: 6);
        final ranks = <int>[];
        for (final (i, results) in [
          rankings.semantic,
          rankings.contextual,
          rankings.contextual.where((h) => h.passage != rankings.counterpart).toList(),
          rankings.related,
        ].indexed) {
          final rank =
              results.take(5).toList().indexWhere((h) => target.pack.refs[h.passage] == expected) +
              1;
          if (rank == 1) counts[i * 2]++;
          if (rank > 0) counts[i * 2 + 1]++;
          ranks.add(rank);
        }
        print(
          '${source.pack.info.id},${target.pack.info.id},$name,$ref,$expected,${ranks.join(",")}',
        );
      }
      stderr.writeln('$path $name $counts');
    }
  }
}
