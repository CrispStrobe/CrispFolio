import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/src/folder.dart';
import 'package:folio_tools/src/mmap.dart';

/// Repeatable `ARI-05` benchmark measuring bilingual concordance latency,
/// pack-open I/O, and isolated peak resident memory (`ProcessInfo.maxRss`)
/// over a large multi-edition installed library on disk.
///
/// Compares:
/// - **baseline** (full pack opens during target inventory + unpruned target
///   re-opens for every linked source edition, heap)
/// - **opt-heap** (header-only `FolderLibrary.inspectLayerNames` +
///   `BilingualConcordance.hasMatchIn` source pruning, heap)
/// - **opt-mmap** (header-only `FolderLibrary.inspectLayerNames` +
///   `BilingualConcordance.hasMatchIn` source pruning, zero-copy `mmap`)
Future<void> main(List<String> args) async {
  if (args.length >= 2 && args[0] == '--run-mode') {
    await _runMode(Directory(args[2]), args[1]);
    return;
  }

  final pairCount = args.isNotEmpty ? int.parse(args[0]) : 40;
  final passagesPerPack = args.length > 1 ? int.parse(args[1]) : 400;
  final tokensPerPassage = 30;

  final dir = Directory.systemTemp.createTempSync('ari05_bench_');
  try {
    final setupSw = Stopwatch()..start();
    var totalBytes = 0;
    var totalTokens = 0;
    final lib = FolderLibrary(dir, useMmap: false);

    const commonGreek = [
      'και',
      'δε',
      'μεν',
      'γαρ',
      'ουν',
      'ειναι',
      'πολις',
      'ψυχη',
      'αρετη',
      'φυσις',
      'νομος',
      'δικη',
      'αληθεια',
      'επιστημη',
      'τεχνη',
      'πραξις',
      'βιος',
      'κοσμος',
      'χρονος',
      'τοπος',
    ];
    const commonEnglish = [
      'and',
      'but',
      'indeed',
      'for',
      'therefore',
      'be',
      'city',
      'soul',
      'virtue',
      'nature',
      'law',
      'justice',
      'truth',
      'knowledge',
      'craft',
      'action',
      'life',
      'cosmos',
      'time',
      'place',
    ];

    for (var idx = 0; idx < pairCount; idx++) {
      final srcId = 'work-${idx.toString().padLeft(3, '0')}.grc';
      final tgtId = 'work-${idx.toString().padLeft(3, '0')}.en';
      final srcBuilder = PackBuilder(
        PackInfo(
          id: srcId,
          title: 'Greek Treatise $idx',
          author: 'Author ${idx % 8}',
          language: 'grc',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'ARI-05 synthetic benchmark',
          source: 'benchmark',
        ),
      );
      final tgtBuilder = PackBuilder(
        PackInfo(
          id: tgtId,
          title: 'English Treatise $idx',
          author: 'Author ${idx % 8}',
          language: 'en',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'ARI-05 synthetic benchmark',
          source: 'benchmark',
        ),
      );
      final linkName = linkLayer(srcId);
      final hasMedium = idx % 5 == 0; // 20% of editions
      final hasRare = idx < 2; // 2 editions

      for (var p = 0; p < passagesPerPack; p++) {
        final ref = '${(p ~/ 20) + 1}.${(p % 20) + 1}';
        srcBuilder.passage(ref);
        tgtBuilder.passage(ref);
        for (var w = 0; w < tokensPerPassage; w++) {
          String gWord;
          String eWord;
          if (w == 0 && p % 10 == 0) {
            gWord = 'λόγος';
            eWord = idx.isEven ? 'reason' : 'account';
          } else if (hasMedium && w == 1 && p % 25 == 0) {
            gWord = 'οὐσία';
            eWord = 'substance';
          } else if (hasRare && w == 2 && p % 50 == 0) {
            gWord = 'ἐντελέχεια';
            eWord = 'actuality';
          } else {
            final k = (idx + p + w) % commonGreek.length;
            gWord = commonGreek[k];
            eWord = commonEnglish[k];
          }
          srcBuilder.token(gWord, after: ' ', layers: {'lemma': fold(gWord, 'grc')});
          tgtBuilder.token(eWord, after: ' ', layers: {'lemma': eWord, linkName: '${w + 1}'});
          totalTokens += 2;
        }
      }
      final srcBytes = srcBuilder.build();
      final tgtBytes = tgtBuilder.build();
      lib.save(srcId, srcBytes);
      lib.save(tgtId, tgtBytes);
      totalBytes += srcBytes.length + tgtBytes.length;
    }
    setupSw.stop();
    stdout.writeln(
      'ARI-05 Benchmark Corpus: $pairCount linked pairs (${pairCount * 2} packs, '
      '$totalTokens tokens, ${(totalBytes / (1024 * 1024)).toStringAsFixed(2)} MB on disk, '
      'built in ${setupSw.elapsedMilliseconds} ms, mmapSupported=$mmapSupported)',
    );

    final scriptPath = Platform.script.toFilePath();
    final isAot = Platform.resolvedExecutable == scriptPath;
    for (final mode in const ['baseline', 'opt-heap', 'opt-mmap']) {
      final res = await Process.run(Platform.resolvedExecutable, [
        if (!isAot) scriptPath,
        '--run-mode',
        mode,
        dir.path,
      ]);
      if (res.exitCode != 0) {
        stderr.write(res.stderr);
        throw StateError('Mode $mode failed with exit code ${res.exitCode}');
      }
      stdout.write(res.stdout);
    }
  } finally {
    dir.deleteSync(recursive: true);
  }
}

Future<void> _runMode(Directory dir, String mode) async {
  final useMmap = mode == 'opt-mmap';
  final lib = FolderLibrary(dir, useMmap: useMmap);
  final installed = lib.packs;
  const queries = <(String label, String query)>[
    ('common', 'λογος'),
    ('medium', 'ουσια'),
    ('rare', 'εντελεχεια'),
    ('absent', 'απαξλεγομενον'),
  ];
  final parts = <String>[];
  for (final (label, query) in queries) {
    var opens = 0;
    var probes = 0;
    final sw = Stopwatch()..start();
    final LibraryConcordanceResult result;
    if (mode == 'baseline') {
      result = await _baselineSearch(
        installed: installed,
        open: (id) {
          opens++;
          return lib.openTransient(id);
        },
        sourceLanguage: 'grc',
        targetLanguage: 'en',
        query: query,
      );
    } else {
      result = (await searchLibraryConcordance(
        installed: installed,
        open: (id) {
          opens++;
          return lib.openTransient(id);
        },
        inspectLayers: (id) {
          probes++;
          return lib.inspectLayerNames(id);
        },
        sourceLanguage: 'grc',
        targetLanguage: 'en',
        query: query,
      ))!;
    }
    sw.stop();
    final hits = result.rows.fold<int>(0, (s, r) => s + r.sure + r.doubtful);
    parts.add(
      '$label=${sw.elapsedMilliseconds}ms(opens=$opens'
      '${probes > 0 ? ',probes=$probes' : ''},pairs=${result.pairs},hits=$hits)',
    );
  }
  final maxRssMb = ProcessInfo.maxRss / (1024 * 1024);
  stdout.writeln(
    '  ${mode.padRight(9)} | peakMaxRss=${maxRssMb.toStringAsFixed(1)} MB | ${parts.join(' | ')}',
  );
}

/// Pre-ARI-05 baseline: opens every target in full during inventory and opens
/// every linked target again for every source edition regardless of matches.
Future<LibraryConcordanceResult> _baselineSearch({
  required Iterable<PackInfo> installed,
  required Future<Pack> Function(String) open,
  required String sourceLanguage,
  required String targetLanguage,
  required String query,
}) async {
  final sources = installed.where((i) => i.language == sourceLanguage).toList();
  final targets = installed.where((i) => i.language == targetLanguage).toList();
  final search = BilingualConcordance(query);
  final targetLayers = <String, Set<String>>{};
  for (final info in targets) {
    final pack = await open(info.id);
    targetLayers[info.id] = pack.layerNames.toSet();
  }
  for (final info in sources) {
    final source = await open(info.id);
    final layers = source.layerNames.toSet();
    for (final target in targets) {
      final theirs = targetLayers[target.id];
      if (theirs == null || !storedConcordancePair(info, layers, target, theirs)) continue;
      final pack = await open(target.id);
      search.add(source, pack);
    }
  }
  return (rows: search.results, pairs: search.pairsSearched, unreadable: <String>[]);
}
