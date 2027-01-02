// Repeatable benchmark comparing eager heap loading (`File.readAsBytes`) vs
// zero-copy OS `mmap` loading (`GRAPH-03`) on a multi-layer annotated corpus
// with overlapping hierarchies, discontinuous spans, and directed edges.
//
// Run from repo root:
//   dart run tool/graph_benchmark.dart [slotCount]
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/src/folder.dart';
import 'package:folio_tools/src/mmap.dart';

int _readRssKb() {
  if (!Platform.isLinux) return -1;
  try {
    final status = File('/proc/self/status').readAsStringSync();
    final m = RegExp(r'^VmRSS:\s+(\d+)\s+kB', multiLine: true).firstMatch(status);
    return m == null ? -1 : int.parse(m[1]!);
  } on Object {
    return -1;
  }
}

void main(List<String> args) async {
  final slots = args.isNotEmpty ? int.parse(args.first) : 200000;
  final dir = Directory.systemTemp.createTempSync('folio_graph_bench_');
  try {
    final buildSw = Stopwatch()..start();
    final info = PackInfo(
      id: 'bench-graph',
      title: 'Synthetic BHSA-Scale Graph',
      language: 'hbo',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Benchmark',
      source: 'local',
    );
    final pb = PackBuilder(info);
    const words = ['בראשית', 'ברא', 'אלהים', 'את', 'השמים', 'ואת', 'הארץ', 'והארץ', 'היתה', 'תהו'];
    const pos = ['subs', 'verb', 'subs', 'prep', 'subs', 'conj', 'subs', 'subs', 'verb', 'subs'];
    for (var s = 0; s < slots; s++) {
      if (s % 20 == 0) pb.passage('GEN.1.${(s ~/ 20) + 1}');
      pb.token(
        words[s % words.length],
        after: ' ',
        layers: {
          'lemma': words[s % words.length],
          'pos': pos[s % pos.length],
          'morph': s.isEven ? 'qal.perf.3ms' : 'abs.sg.m',
        },
      );
    }
    final gb = CorpusGraphBuilder(slotCount: slots, slotType: 'word');
    var prevClause = -1;
    for (var s = 0; s < slots; s += 20) {
      final end = (s + 20) <= slots ? s + 20 : slots;
      final v = gb.addContiguousNode('verse', s, end);
      gb.setIntNodeFeature('verse_no', v, (s ~/ 20) + 1);
    }
    for (var s = 0; s + 7 < slots; s += 7) {
      final c = s % 35 == 0
          ? gb.addNode('clause', [s, s + 1, s + 4, s + 5, s + 6]) // discontinuous
          : gb.addContiguousNode('clause', s, s + 7);
      gb.setNodeFeature('typ', c, s % 14 == 0 ? 'WayX' : 'NmCl');
      if (prevClause >= 0 && s % 21 == 0) {
        gb.addEdge('mother', c, prevClause);
      }
      prevClause = c;
    }
    for (var s = 0; s + 3 < slots; s += 3) {
      final p = gb.addContiguousNode('phrase', s, s + 3);
      gb.setNodeFeature('function', p, s % 6 == 0 ? 'Pred' : 'Subj');
    }
    gb.writeTo(pb);
    final bytes = pb.build();
    final packFile = File('${dir.path}/bench-graph.folio')..writeAsBytesSync(bytes);
    buildSw.stop();

    stdout.writeln(
      'Built synthetic graph pack: $slots slots, '
      '${(bytes.length / (1024 * 1024)).toStringAsFixed(2)} MB '
      'in ${buildSw.elapsedMilliseconds} ms (mmapSupported=$mmapSupported)',
    );

    // Measure eager heap open vs zero-copy mmap open.
    final rssBeforeHeap = _readRssKb();
    final swHeap = Stopwatch()..start();
    final heapLib = FolderLibrary(dir, useMmap: false);
    final pHeap = await heapLib.open('bench-graph');
    final gHeap = CorpusGraph.of(pHeap);
    final wayxHeap = gHeap.nodesWithFeature('typ', 'WayX', type: 'clause');
    swHeap.stop();
    final rssAfterHeap = _readRssKb();

    final rssBeforeMmap = _readRssKb();
    final swMmap = Stopwatch()..start();
    final mmapLib = FolderLibrary(dir, useMmap: true);
    final pMmap = await mmapLib.open('bench-graph');
    final gMmap = CorpusGraph.of(pMmap);
    final wayxMmap = gMmap.nodesWithFeature('typ', 'WayX', type: 'clause');
    swMmap.stop();
    final rssAfterMmap = _readRssKb();

    // Warm indexed feature lookup timing (25 runs).
    final warmTimesUs = <int>[];
    for (var i = 0; i < 25; i++) {
      final w = Stopwatch()..start();
      final hits = gMmap.nodesWithFeature('typ', 'WayX', type: 'clause');
      w.stop();
      if (hits.length != wayxMmap.length) throw StateError('Mismatch');
      warmTimesUs.add(w.elapsedMicroseconds);
    }
    warmTimesUs.sort();
    final p50Us = warmTimesUs[warmTimesUs.length ~/ 2];
    final p95Us = warmTimesUs[(warmTimesUs.length * 0.95).floor()];

    stdout.writeln(
      'Nodes: ${gMmap.nodeCount} (clauses=${gMmap.nodeCountOfType('clause')}, '
      'phrases=${gMmap.nodeCountOfType('phrase')}, verses=${gMmap.nodeCountOfType('verse')})',
    );
    stdout.writeln(
      'Heap open + query: ${swHeap.elapsedMilliseconds} ms '
      '(WayX=${wayxHeap.length}, RSS delta=${rssAfterHeap - rssBeforeHeap} kB)',
    );
    stdout.writeln(
      'Mmap open + query: ${swMmap.elapsedMilliseconds} ms '
      '(WayX=${wayxMmap.length}, RSS delta=${rssAfterMmap - rssBeforeMmap} kB)',
    );
    stdout.writeln(
      'Warm feature query: p50=${(p50Us / 1000).toStringAsFixed(2)} ms, p95=${(p95Us / 1000).toStringAsFixed(2)} ms',
    );
    stdout.writeln('Pack file size: ${packFile.lengthSync()} bytes');
  } finally {
    dir.deleteSync(recursive: true);
  }
}
