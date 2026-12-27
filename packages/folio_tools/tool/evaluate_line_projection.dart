/// Independent anchor review: the review TSV is prepared before predictions
/// are examined. Run on the exact editions named in the review documentation.
/// A blank anchor means the human did not identify one defensible boundary;
/// it is reported separately, never counted as a zero-distance hit.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

int anchorToken(Pack pack, int passage, String phrase) {
  final text = pack.passageText(passage);
  final offset = text.indexOf(phrase);
  if (offset < 0 || text.indexOf(phrase, offset + 1) >= 0) {
    throw FormatException('Anchor absent or ambiguous in ${pack.refs[passage]}: $phrase');
  }
  var at = pack.lead(passage).length;
  final words = pack.layer('text')!, after = pack.layer('after')!;
  for (var t = pack.start(passage); t < pack.end(passage); t++) {
    final end = at + words.value(t).length;
    if (offset < end) return t;
    at = end + after.value(t).length;
  }
  throw FormatException('Anchor lies outside tokens: $phrase');
}

class _Score {
  int covered = 0, exact = 0, within5 = 0, within10 = 0, absolute = 0;
  void add(int? predicted, int expected) {
    if (predicted == null) return;
    covered++;
    final distance = (predicted - expected).abs();
    if (distance == 0) exact++;
    if (distance <= 5) within5++;
    if (distance <= 10) within10++;
    absolute += distance;
  }

  Map<String, Object?> report(int eligible) => {
    'covered': covered,
    'abstained': eligible - covered,
    'exact': exact,
    'within5': within5,
    'within10': within10,
    'meanAbsoluteTokenError': covered == 0 ? null : absolute / covered,
  };
}

void main(List<String> args) {
  if (args.length != 3) {
    stderr.writeln('Usage: evaluate_line_projection.dart Greek.folio English.folio review.tsv');
    exitCode = 64;
    return;
  }
  Pack open(String path) => Pack.open(File(path).readAsBytesSync());
  final source = open(args[0]), original = open(args[1]);
  final aligner = TextAligner(source, original);
  aligner.learn().forEach((_) {});
  aligner.link();
  final target = Pack.open(
    (PackBuilder.from(original)..layer(linkLayer(source.info.id), aligner.links)).build(),
  );
  final predictions = <String, LineProjection>{};
  for (var p = 0; p < source.passageCount; p++) {
    for (final m in projectLineMarkers(source, p, target)) {
      predictions[m.ref] = m;
    }
  }
  final score = _Score(), proportional = _Score(), stored = _Score();
  final rows = <Map<String, Object?>>[];
  var eligible = 0, unclear = 0, proposedUnclear = 0;
  for (final line in File(args[2]).readAsLinesSync().skip(1)) {
    if (line.isEmpty) continue;
    final [ref, anchor, review] = line.split('\t');
    final column = RegExp(r'^\d+[ab]').stringMatch(ref)!;
    final prediction = predictions[ref];
    if (anchor.isEmpty) {
      unclear++;
      if (prediction != null) proposedUnclear++;
      rows.add({'ref': ref, 'review': review, 'proposed': prediction != null});
      continue;
    }
    eligible++;
    final p = source.find(column).single, q = target.find(column).single;
    final s = source
        .annotationsOf(p)
        .singleWhere((a) => a.type == 'milestone' && a.data['unit'] == 'line' && a.data['n'] == ref)
        .start;
    final x = target.start(q), y = target.end(q);
    final expected = anchorToken(target, q, anchor);
    final linear = (x + (s - source.start(p)) * (y - x) / (source.end(p) - source.start(p)))
        .round()
        .clamp(x, y - 1);
    final existing = original
        .annotationsOf(q)
        .where((a) => a.type == 'milestone' && a.data['unit'] == 'line' && a.data['n'] == ref)
        .firstOrNull
        ?.start;
    score.add(prediction?.targetToken, expected);
    proportional.add(linear, expected);
    stored.add(existing, expected);
    rows.add({
      'ref': ref,
      'review': review,
      'expectedToken': expected - x,
      'projectedToken': prediction == null ? null : prediction.targetToken - x,
      'proportionalToken': linear - x,
      'storedToken': existing == null ? null : existing - x,
      'crossingWeight': prediction?.crossingWeight,
    });
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'eligibleAnchors': eligible,
      'unclearOrMissing': unclear,
      'proposalsOnUnclearOrMissing': proposedUnclear,
      'projected': score.report(eligible),
      'proportionalBaseline': proportional.report(eligible),
      'storedUnreviewedMarkers': stored.report(eligible),
      'rows': rows,
    }),
  );
}
