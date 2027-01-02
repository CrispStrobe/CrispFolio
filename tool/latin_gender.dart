import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'latin_candidate_gaps.dart' show coverageReason;
import 'latin_diagnostic.dart' show alignedLatinTokens, latinComparisonFeatures;

void main(List<String> args) {
  final syntax = args.firstOrNull == '--syntax';
  final paths = syntax ? args.skip(1).toList() : args;
  if (paths.isEmpty) throw ArgumentError('Supply CoNLL-U paths');
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    final builder = PackBuilder(
      PackInfo(
        id: 'sample',
        title: 'Sample',
        language: 'la',
        licence: Licence.parse('LicenseRef-Unknown'),
        attribution: 'local evaluation',
        source: 'local',
      ),
    );
    final rows = <List<String>>[];
    var start = true;
    for (final line in const LineSplitter().convert(utf8.decode(bytes))) {
      if (line.isEmpty) {
        start = true;
        continue;
      }
      if (line.startsWith('#')) continue;
      final row = line.split('\t');
      if (row.length != 10) throw FormatException('Expected ten columns');
      if (int.tryParse(row[0]) == null) continue;
      if (start) {
        builder.passage('${rows.length}');
        start = false;
      }
      builder.token(row[1]);
      rows.add(row);
    }
    final pack = Pack.open(builder.build());
    final counts = <String, int>{};
    void hit(String key) => counts.update(key, (n) => n + 1, ifAbsent: () => 1);
    final predictions = syntax ? File('$path.jsonl').readAsLinesSync() : null;
    if (predictions != null && predictions.length != pack.passageCount) {
      throw FormatException('Prediction count mismatch');
    }
    for (var p = 0; p < pack.passageCount; p++) {
      final from = pack.start(p), to = pack.end(p);
      final tokens = predictions == null
          ? null
          : alignedLatinTokens([for (var t = from; t < to; t++) rows[t][1]], predictions[p]);
      if (syntax && tokens == null) {
        hit('unaligned');
        continue;
      }
      for (var t = from; t < to; t++) {
        final row = rows[t];
        final offline = latinReadingsAt(pack, t);
        final first =
            (tokens == null ? offline : rankLatinReadings(offline, tokens, t - from)).firstOrNull;
        int? head;
        if (tokens != null) {
          final model = tokens[t - from];
          final h = model['head'];
          head =
              model['dep'] == 'amod' &&
                  h is int &&
                  h >= 0 &&
                  h < tokens.length &&
                  tokens[h]['pos'] == 'NOUN'
              ? from + h
              : -1;
        }
        final hint = first == null ? null : latinGenderHint(pack, t, first, head: head);
        if (hint != null) hit('hints');
        if (row[2] == '_' || row[3] == 'PUNCT') continue;
        final strict = latinComparisonFeatures(row[5], harmonize: false);
        final gender = strict.where((f) => f.startsWith('Gender=')).firstOrNull;
        if (gender == null) continue;
        final lemma = fold(row[2], 'la');
        if (!syntax) {
          final readings = latinReadings(row[1]);
          final reason = coverageReason(readings, lemma, row[5]);
          if (reason == 'absent:Gender') hit('absent');
          if (reason == 'conflict:Gender') {
            final rest = latinComparisonFeatures(row[5], harmonize: true)..remove(gender);
            final common = readings.any(
              (r) =>
                  fold(r.lemma, 'la') == lemma &&
                  r.features.split('|').toSet().containsAll({...rest, 'Gender=Com'}),
            );
            hit(
              common && (gender == 'Gender=Masc' || gender == 'Gender=Fem') ? 'common' : 'conflict',
            );
          }
        }
        if (hint == null || !const {'Gender=Masc', 'Gender=Fem', 'Gender=Neut'}.contains(gender)) {
          continue;
        }
        hit('scored');
        if (hint.gender == gender) {
          hit('genderMatch');
          if (fold(first!.lemma, 'la') == lemma &&
              {...first.features.split('|'), hint.gender}.containsAll(strict)) {
            hit('wholeMatch');
          }
        }
        if (int.tryParse(row[6]) != null) {
          hit('withHead');
          if (row[6] == rows[hint.noun][0]) hit('headMatch');
        }
      }
    }
    stdout.writeln(
      jsonEncode({
        'file': File(path).uri.pathSegments.last,
        'sha256': sha256.convert(bytes).toString(),
        if (syntax) 'predictions': sha256.convert(File('$path.jsonl').readAsBytesSync()).toString(),
        'counts': counts,
      }),
    );
  }
}
