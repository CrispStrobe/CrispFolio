/// Benchmarks CrispFolio's deterministic Arabic root estimators
/// (`quranWeakRootGuess` + `arabicRootCandidates`) against the Quranic Arabic
/// Corpus v0.4 morphology dataset on held-out suras (default: suras 90–114).
///
/// Usage:
///   dart run tool/evaluate_quran_roots.dart [--min-sura=90] [--max-sura=114] [--file=path/to/qac.txt]
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

const _defaultQacUrl =
    'https://raw.githubusercontent.com/mustafa0x/quran-morphology/master/quran-morphology.txt';

String _buckwalterToArabic(String bw) {
  const map = <String, String>{
    "'": 'ء',
    '|': 'آ',
    '>': 'أ',
    '&': 'ؤ',
    '<': 'إ',
    '}': 'ئ',
    'A': 'ا',
    'b': 'ب',
    'p': 'ة',
    't': 'ت',
    'v': 'ث',
    'j': 'ج',
    'H': 'ح',
    'x': 'خ',
    'd': 'د',
    '*': 'ذ',
    'r': 'ر',
    'z': 'ز',
    's': 'س',
    r'$': 'ش',
    'S': 'ص',
    'D': 'ض',
    'T': 'ط',
    'Z': 'ظ',
    'E': 'ع',
    'g': 'غ',
    'f': 'ف',
    'q': 'ق',
    'k': 'ك',
    'l': 'ل',
    'm': 'م',
    'n': 'ن',
    'h': 'ه',
    'w': 'و',
    'Y': 'ى',
    'y': 'ي',
  };
  final buf = StringBuffer();
  for (var i = 0; i < bw.length; i++) {
    final mapped = map[bw[i]];
    if (mapped != null) buf.write(mapped);
  }
  return buf.toString();
}

String _normRoot(String r) =>
    r.replaceAll('ء', 'أ').replaceAll('ا', 'أ').replaceAll('إ', 'أ').replaceAll('آ', 'أ');

Future<void> main(List<String> args) async {
  var minSura = 90;
  var maxSura = 114;
  String? filePath;
  for (final a in args) {
    if (a.startsWith('--min-sura=')) minSura = int.parse(a.split('=')[1]);
    if (a.startsWith('--max-sura=')) maxSura = int.parse(a.split('=')[1]);
    if (a.startsWith('--file=')) filePath = a.split('=')[1];
  }

  final String raw;
  if (filePath != null) {
    raw = await File(filePath).readAsString();
  } else {
    final client = HttpClient()..userAgent = 'CrispFolio-RootEval/1.0';
    try {
      final req = await client.getUrl(Uri.parse(_defaultQacUrl));
      final res = await req.close();
      if (res.statusCode != 200) {
        stderr.writeln('Failed to fetch QAC morphology: HTTP ${res.statusCode}');
        exitCode = 1;
        return;
      }
      raw = await res.transform(utf8.decoder).join();
    } finally {
      client.close(force: true);
    }
  }

  var totalStemTokens = 0;
  var weakTableHits = 0;
  var weakTableExact = 0;
  var combinedTop1Exact = 0;
  var combinedAnyExact = 0;
  final misses = <String, int>{};

  for (final line in raw.split('\n')) {
    if (line.trim().isEmpty || line.startsWith('#')) continue;
    final parts = line.split('\t');
    if (parts.length < 4) continue;
    final loc = parts[0].split(':');
    if (loc.length < 4) continue;
    final sura = int.tryParse(loc[0]) ?? 0;
    if (sura < minSura || sura > maxSura) continue;

    final surface = parts[1].trim();
    final feats = parts[3];
    String? goldRoot;
    for (final f in feats.split('|')) {
      if (f.startsWith('ROOT:')) {
        goldRoot = f.substring(5).trim();
        break;
      }
    }
    if (goldRoot == null || goldRoot.isEmpty) continue;
    // QAC occasionally encodes roots in Buckwalter ASCII; convert if ASCII.
    final goldAr = RegExp(r'^[A-Za-z\x27|>&<}$*]+$').hasMatch(goldRoot)
        ? _buckwalterToArabic(goldRoot)
        : goldRoot;
    if (goldAr.isEmpty) continue;

    totalStemTokens++;
    final goldNorm = _normRoot(goldAr);

    final weak = quranWeakRootGuess(surface);
    if (weak != null) {
      weakTableHits++;
      if (_normRoot(weak) == goldNorm) weakTableExact++;
    }

    final ruleRoot = analyzeArabicWord(surface)?.root;
    final candidates = <String>[
      ?weak,
      if (ruleRoot != null && ruleRoot.isNotEmpty && ruleRoot != weak) ruleRoot,
    ];
    if (candidates.isNotEmpty && _normRoot(candidates.first) == goldNorm) {
      combinedTop1Exact++;
    }
    if (candidates.any((c) => _normRoot(c) == goldNorm)) {
      combinedAnyExact++;
    } else {
      final key = '${stripQuranicMarks(surface)} → $goldAr (pred=${candidates.take(2).join('/')})';
      misses[key] = (misses[key] ?? 0) + 1;
    }
  }

  final topMisses = misses.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final report = {
    'heldOutSuras': '$minSura-$maxSura',
    'totalRootBearingSegments': totalStemTokens,
    'weakTableHits': weakTableHits,
    'weakTablePrecision': weakTableHits == 0
        ? 0.0
        : double.parse((weakTableExact / weakTableHits).toStringAsFixed(4)),
    'combinedTop1Accuracy': totalStemTokens == 0
        ? 0.0
        : double.parse((combinedTop1Exact / totalStemTokens).toStringAsFixed(4)),
    'combinedRecallAnyCandidate': totalStemTokens == 0
        ? 0.0
        : double.parse((combinedAnyExact / totalStemTokens).toStringAsFixed(4)),
    'topMisses': [
      for (final e in topMisses.take(15)) {'pattern': e.key, 'count': e.value},
    ],
  };
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(report));
}
