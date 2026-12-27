/// Offline review of two editions without shared passage numbering.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'division_alignment.dart';

Pack readEdition(String path, String language, Uint8List bytes) {
  final ext = path.split('.').last.toLowerCase();
  if (ext == 'pack' || ext == 'folio') {
    final pack = Pack.open(bytes);
    if (pack.info.language != language) throw FormatException('Expected $language in $path');
    return pack;
  }
  final info = PackInfo(
    id: 'local-$language',
    title: 'Local input',
    language: language,
    licence: Licence.parse('LicenseRef-Unknown'),
    attribution: '',
    source: 'local',
  );
  final text = utf8.decode(bytes);
  final input = switch (ext) {
    'txt' => importPlain(text, info),
    'xml' || 'tei' => importTei(text, info, paragraphs: true),
    _ => throw FormatException('Expected plain text (.txt), TEI (.xml/.tei) or pack in $path'),
  };
  if (input.pack.tokenCount == 0) throw FormatException('No tokens in $path');
  return Pack.open(input.pack.build());
}

// Match only the selected passages. Keep the parent packs for reporting.
(Pack, int) _select(Pack p, (String, String)? range) {
  if (range == null) return (p, 0);
  int resolve(String ref) {
    final hits = [
      for (var i = 0; i < p.passageCount; i++)
        if (p.refs[i] == ref) i,
    ];
    if (hits.length != 1) throw FormatException('Missing or ambiguous reference: $ref');
    return hits.single;
  }

  final first = resolve(range.$1), last = resolve(range.$2);
  if (first > last) throw FormatException('Reversed range: $range');
  final builder = PackBuilder(p.info);
  final text = p.layer('text')!, after = p.layer('after')!;
  for (var i = first; i <= last; i++) {
    builder.passage(p.refs[i]);
    for (var j = p.start(i); j < p.end(i); j++) {
      builder.token(text.value(j), after: after.value(j));
    }
  }
  if (builder.tokenCount == 0) throw FormatException('Empty range: $range');
  return (Pack.open(builder.build()), p.start(first));
}

Map<String, Object> alignPassages(
  Pack source,
  Pack target, {
  bool structure = false,
  (String, String)? sourceRange,
  (String, String)? targetRange,
}) {
  if (source.tokenCount == 0 || target.tokenCount == 0) {
    throw const FormatException('Both texts need tokens');
  }
  final (left, x) = _select(source, sourceRange);
  final (right, y) = _select(target, targetRange);
  final rows = <Map<String, Object>>[];
  // Keep the original token coordinates, even for many-to-one matches.
  List<int> span(Pack p, int start, int end) => [
    start,
    end,
    p.passageOf(start),
    p.passageOf(end - 1),
  ];
  Map<String, Object> describe(Pack p, double? coverage) => {
    'language': p.info.language,
    'tokens': p.tokenCount,
    'refs': [for (var i = 0; i < p.passageCount; i++) p.refs[i]],
    'pieceCoverage': ?coverage,
  };
  final plan = structure ? divisionPlan(passageSizes(left), passageSizes(right)) : null;
  if (plan != null) {
    final points = landmarks(left, right, plan);
    for (final (index, p) in plan.blocks.indexed) {
      rows.add({
        'source': span(source, x + left.start(p.a), x + left.end(p.b - 1)),
        'target': span(target, y + right.start(p.c), y + right.end(p.d - 1)),
        'kind': 'division',
        'landmarks': [
          for (final (i, j) in points[index]) [x + i, y + j],
        ],
      });
    }
    return {
      'status': 'candidates-only',
      'method': plan.method,
      'distance': plan.distance,
      'sourceWindow': [x, x + left.tokenCount],
      'targetWindow': [y, y + right.tokenCount],
      'trust': 'unverified',
      'source': describe(source, null),
      'target': describe(target, null),
      'rows': rows,
    };
  }
  final matcher = TextMatcher(left, right);
  for (final _ in matcher.run()) {}
  var a = 0, b = 0;
  void gaps(int nextA, int nextB) {
    if (nextA > a) rows.add({'source': span(source, x + a, x + nextA), 'kind': 'gap'});
    if (nextB > b) rows.add({'target': span(target, y + b, y + nextB), 'kind': 'gap'});
  }

  for (final s in matcher.sentences) {
    gaps(s.from, s.start);
    rows.add({
      'source': span(source, x + s.from, x + s.to),
      'target': span(target, y + s.start, y + s.end),
      'kind': matcher.doubtful.any((d) => d.from < s.to && d.to > s.from)
          ? 'doubtful'
          : 'candidate',
    });
    a = s.to;
    b = s.end;
  }
  gaps(left.tokenCount, right.tokenCount);
  return {
    'status': 'candidates-only',
    'method': 'sentences',
    'sourceWindow': [x, x + left.tokenCount],
    'targetWindow': [y, y + right.tokenCount],
    'trust': matcher.trust.name,
    'proof': matcher.proof,
    'source': describe(source, matcher.covered),
    'target': describe(target, matcher.matched),
    'rows': rows,
  };
}

void main(List<String> args) {
  final structure = args.lastOrNull == '--structure';
  if (structure) args = args.sublist(0, args.length - 1);
  if (args.length != 4 && !(args.length == 9 && args[4] == '--within')) {
    stderr.writeln(
      'Usage: dart run packages/folio_tools/tool/align_passages.dart LANG FILE LANG FILE '
      '[--within FROM TO FROM TO] [--structure]',
    );
    exitCode = 64;
    return;
  }
  try {
    final a = File(args[1]).readAsBytesSync(), b = File(args[3]).readAsBytesSync();
    final result = alignPassages(
      readEdition(args[1], args[0], a),
      readEdition(args[3], args[2], b),
      structure: structure,
      sourceRange: args.length == 9 ? (args[5], args[6]) : null,
      targetRange: args.length == 9 ? (args[7], args[8]) : null,
    );
    stdout.writeln(
      jsonEncode({
        'sourceSha256': sha256.convert(a).toString(),
        'targetSha256': sha256.convert(b).toString(),
        ...result,
      }),
    );
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    exitCode = 65;
  } on FileSystemException catch (e) {
    stderr.writeln(e);
    exitCode = 66;
  }
}
