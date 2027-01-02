import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

/// Supply local .folio and .meaning pairs as path stems, source first.
/// Reference numbers select queries and evaluate rankings, never score them.
Future<MeaningIndex> read(String stem, String model) async {
  final pack = Pack.open(await File('$stem.folio').readAsBytes());
  final index = MeaningIndex.read(pack, model, await File('$stem.$model').readAsBytes());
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
// Reserved before the January 2 reader-depth comparison. Never used in scoring.
const holdout = [
  ('GEN.15.5', 'ROM.4.18'),
  ('EXO.21.24', 'MAT.5.38'),
  ('DEU.19.15', '2CO.13.1'),
  ('DEU.32.21', 'ROM.10.19'),
  ('ISA.40.8', '1PE.1.25'),
  ('ISA.52.7', 'ROM.10.15'),
  ('ISA.53.1', 'JHN.12.38'),
  ('ISA.65.1', 'ROM.10.20'),
  ('HOS.6.6', 'MAT.9.13'),
  ('ZEC.13.7', 'MAT.26.31'),
];

// Previously unscored excerpts from sustained quotations. Neighbouring
// controls are outside the quoted span, not necessarily unrelated in theme.
const splitProbes = [
  ('ISA.6.10', 'ACT.28.27', 'ACT.28.28'),
  ('ISA.53.8', 'ACT.8.33', 'ACT.8.34'),
  ('JER.31.33', 'HEB.8.10', 'HEB.8.13'),
  ('JER.31.34', 'HEB.8.12', 'HEB.8.13'),
  ('JOL.2.29', 'ACT.2.18', 'ACT.2.22'),
  ('JOL.2.30', 'ACT.2.19', 'ACT.2.22'),
  ('ISA.40.4', 'LUK.3.5', 'LUK.3.7'),
  ('ISA.42.2', 'MAT.12.19', 'MAT.12.22'),
  ('ISA.42.3', 'MAT.12.20', 'MAT.12.22'),
  ('DEU.30.14', 'ROM.10.8', 'ROM.10.9'),
];

// Separate final check after the first split set became development data.
const confirmation = [
  ('AMO.5.25', 'ACT.7.42', 'ACT.7.41'),
  ('AMO.5.26', 'ACT.7.43', 'ACT.7.44'),
  ('ISA.59.20', 'ROM.11.26', 'ROM.11.28'),
  ('ISA.65.2', 'ROM.10.21', 'ROM.11.1'),
  ('GEN.2.2', 'HEB.4.4', 'HEB.4.3'),
  ('ISA.28.16', '1PE.2.6', '1PE.2.7'),
  ('ISA.8.17', 'HEB.2.13', 'HEB.2.14'),
  ('ISA.40.6', '1PE.1.24', '1PE.1.23'),
];

// Positive locus and a competing nearby passage outside that quotation.
const reserve = [
  ('GEN.18.14', 'ROM.9.9', 'ROM.9.10'),
  ('GEN.5.24', 'HEB.11.5', 'HEB.11.6'),
  ('EXO.2.14', 'ACT.7.27', 'ACT.7.29'),
  ('EXO.3.5', 'ACT.7.33', 'ACT.7.35'),
  ('EXO.24.8', 'HEB.9.20', 'HEB.9.21'),
  ('DEU.18.19', 'ACT.3.23', 'ACT.3.24'),
  ('ISA.49.6', 'ACT.13.47', 'ACT.13.48'),
  ('ISA.56.7', 'MRK.11.17', 'MRK.11.18'),
];

// Shared narrative details, not claims about textual dependence.
const quranNarratives = [
  ('12.4', 'GEN.37.9', 'GEN.37.7'),
  ('12.18', 'GEN.37.31', 'GEN.37.23'),
  ('12.36', 'GEN.40.17', 'GEN.40.20'),
  ('12.43', 'GEN.41.2', 'GEN.41.14'),
  ('20.20', 'EXO.4.3', 'EXO.4.6'),
  ('26.63', 'EXO.14.21', 'EXO.14.25'),
  ('11.44', 'GEN.8.4', 'GEN.8.7'),
  ('2.60', 'EXO.17.6', 'EXO.17.9'),
];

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

// Twelve harder reception pairs reserved in PLAN.md before tuning.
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

// Non-parallel negative controls (generic monotheistic praise/blessing/creation
// verses paired with unrelated distant loci present in all editions to measure
// parallelomania false positives).
const negativeControls = [
  ('PSA.100.5', '1CO.16.14'),
  ('PSA.117.1', 'JUD.1.24'),
  ('PSA.136.1', '2CO.13.11'),
  ('PSA.145.9', 'PHM.1.3'),
  ('NEH.9.6', '3JN.1.12'),
  ('1CH.16.34', 'TIT.3.15'),
  ('ISA.45.18', '2JN.1.12'),
  ('JER.10.12', '1TH.5.25'),
  ('JOB.38.4', 'COL.4.18'),
  ('PRO.3.19', '2TH.3.18'),
  ('DAN.2.20', 'PHP.4.21'),
  ('EXO.15.11', 'GAL.6.18'),
];

/// Whether [numbering] uses original (Masoretic/LXX-shifted) versification for [book].
bool _usesOriginalNumbering(String? numbering, String book) {
  if (numbering == null || numbering.isEmpty) return false;
  final parts = numbering.split(';');
  if (parts.first == 'original') return true;
  for (final clause in parts.skip(1)) {
    final kv = clause.split('=');
    if (kv.length == 2 && kv[1] == 'original' && kv[0].split(',').contains(book)) {
      return true;
    }
  }
  return false;
}

/// Resolve a canonical English reference in [pack], checking standard original
/// versification shifts (notably Micah 5:2 -> MIC.5.1 in Segond/WLC/LXX,
/// Joel 2:28 -> JOL.3.1 in original versification, Psalm headings, etc.).
int? _resolveRef(Pack pack, String ref) {
  final book = ref.split('.').first;
  if (_usesOriginalNumbering(pack.info.numbering, book)) {
    const origShifts = {
      'MIC.5.2': 'MIC.5.1',
      'JOL.2.28': 'JOL.3.1',
      'JOL.2.29': 'JOL.3.2',
      'JOL.2.30': 'JOL.3.3',
    };
    if (origShifts[ref] case final shifted?) {
      final hit = pack.find(shifted);
      if (hit.isNotEmpty) return hit.single;
    }
  }
  final exact = pack.find(ref);
  if (exact.isNotEmpty) return exact.single;
  const fallbacks = {
    'MIC.5.2': ['MIC.5.1'],
    'JOL.2.28': ['JOL.3.1'],
    'PSA.100.5': ['PSA.99.5'],
    'PSA.117.1': ['PSA.116.1'],
    'PSA.136.1': ['PSA.135.1'],
    'PSA.145.9': ['PSA.144.9'],
  };
  for (final alt in fallbacks[ref] ?? const <String>[]) {
    final hit = pack.find(alt);
    if (hit.isNotEmpty) return hit.single;
  }
  return null;
}

Future<void> main(List<String> args) async {
  final flags = {
    for (final a in args)
      if (a.startsWith('--')) a,
  };
  final stems = [
    for (final a in args)
      if (!a.startsWith('--')) a,
  ];
  final includeNegatives = flags.contains('--negatives');
  final nonParallelOnly = flags.contains('--non-parallel');

  final quran = flags.contains('--quran-only');
  final model = quran ? finishedSemiticModel : finishedModel;
  final source = await read(stems.first, model);
  print(
    'source,target,group,query,expected,similarity_rank,context_rank,without_counterpart_rank,related_rank,related_pool_rank,counterpart_confirmed',
  );
  for (final path in stems.skip(1)) {
    final target = await read(path, model);
    final groups = <(String, List<(String, String)>)>[
      if (!nonParallelOnly) ...[
        ('translation', [for (final (mt, _) in pairs) ('MAT.$mt', 'MAT.$mt')]),
        ('parallel', [for (final (mt, lk) in pairs) ('MAT.$mt', 'LUK.$lk')]),
      ],
      if (flags.contains('--split')) ...[
        ('split', [for (final p in splitProbes) (p.$1, p.$2)]),
        ('nearby', [for (final p in splitProbes) (p.$1, p.$3)]),
      ],
      ('reception', reception),
      ('transfer', transfer),
      ('fresh', fresh),
      if (flags.contains('--holdout')) ('holdout', holdout),
      if (includeNegatives) ('negative', negativeControls),
    ];
    if (flags.contains('--confirmation-only')) {
      groups
        ..clear()
        ..add(('confirmation', [for (final p in confirmation) (p.$1, p.$2)]))
        ..add(('contrast', [for (final p in confirmation) (p.$1, p.$3)]));
    }
    if (quran || flags.contains('--reserve-only')) {
      final rows = quran ? quranNarratives : reserve;
      groups
        ..clear()
        ..add((quran ? 'narrative' : 'reserve', [for (final p in rows) (p.$1, p.$2)]))
        ..add((quran ? 'alternative' : 'adjacent', [for (final p in rows) (p.$1, p.$3)]));
    }
    for (final (name, probes) in groups) {
      final counts = List.filled(10, 0);
      var cpConfirmed = 0;
      var evaluated = 0;
      for (final (locus, expected) in probes) {
        final from = _resolveRef(source.pack, locus);
        final expIdx = _resolveRef(target.pack, expected);
        if (from == null || expIdx == null) {
          if (!nonParallelOnly) {
            throw StateError('Missing $locus ($from) or $expected ($expIdx) in $path');
          }
          continue;
        }
        if (locus == 'MIC.5.2' && !source.pack.passageText(from).toLowerCase().contains('beth')) {
          throw StateError('Check Micah numbering for ${source.pack.info.id}');
        }
        final ref = source.pack.refs[from];
        evaluated++;
        final rankings = source.crossLanguageRankings(from, target, limit: 300);
        if (rankings.counterpart != null) cpConfirmed++;
        final ranks = <int>[];
        for (final (i, results) in [
          rankings.semantic,
          rankings.contextual,
          rankings.contextual.where((h) => h.passage != rankings.counterpart).toList(),
          rankings.related,
        ].indexed) {
          final rank = results.take(5).toList().indexWhere((h) => h.passage == expIdx) + 1;
          if (rank == 1) counts[i * 2]++;
          if (rank > 0) counts[i * 2 + 1]++;
          ranks.add(rank);
        }
        final poolRank = rankings.related.indexWhere((h) => h.passage == expIdx) + 1;
        if (poolRank > 0) counts[8]++;
        counts[9] = evaluated;
        print(
          '${source.pack.info.id},${target.pack.info.id},$name,$ref,$expected,${ranks.join(",")},$poolRank,${rankings.counterpart != null ? 1 : 0}',
        );
      }
      stderr.writeln('$path $name counts=$counts cpConfirmed=$cpConfirmed/$evaluated');
    }
  }
}
