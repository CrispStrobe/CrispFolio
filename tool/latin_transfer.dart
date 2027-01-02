// Compare first choices without loading reference labels into the reader.
import 'dart:convert';
import 'dart:io';
import 'package:crisp_language/classical.dart' as shared;
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'latin_candidate_gaps.dart';
import 'latin_diagnostic.dart';

typedef Target = (String, String, String, String);

Target targetOf(List<String> row) => (
  fold(row[1], 'la'),
  fold(row[2], 'la'),
  row[3],
  (latinComparisonFeatures(row[5], harmonize: false).toList()..sort()).join('|'),
);

/// Candidate policy only. The reader continues to use the established order.
LatinReading? modelAlternative(
  List<LatinReading> current,
  List<LatinReading> portable,
  String? pos,
) {
  if (pos == null || current.isEmpty) return null;
  bool fits(LatinReading r) => switch (pos) {
    'AUX' => r.pos == 'verb',
    'DET' => r.pos == 'pron' || r.pos == 'adj',
    'ADJ' => r.pos == 'adj' || r.features.contains('VerbForm=Part'),
    _ => r.pos == wordClassOf(pos),
  };
  if (current.any(fits)) return null;
  final matching = portable.where(fits);
  if (matching.map((r) => fold(r.lemma, 'la')).toSet().length != 1) return null;
  return matching.first;
}

class Results {
  int changes = 0, gains = 0, losses = 0, incorrect = 0;
  void add(LatinReading? before, LatinReading? after, bool Function(LatinReading?) matches) {
    if (before == after) return;
    if (before != null &&
        after != null &&
        before.lemma == after.lemma &&
        before.pos == after.pos &&
        (before.features.split('|')..sort()).join('|') ==
            (after.features.split('|')..sort()).join('|')) {
      return;
    }
    changes++;
    if (matches(before) && !matches(after)) losses++;
    if (!matches(before) && matches(after)) gains++;
    if (!matches(after)) incorrect++;
  }

  Map<String, int> toJson() => {
    'changes': changes,
    'gains': gains,
    'losses': losses,
    'incorrectAfterChange': incorrect,
  };
}

Map<String, Object> evaluate(String path, Map<Target, String> gaps, Set<Target> observed) {
  final (:bytes, :rows, :book, :aligned, :skipped) = loadLatinSample(path, syntax: true);
  final replacement = Results(), restricted = Results();
  int total = 0, first = 0, candidate = 0, gender = 0, extra = 0, onlyReader = 0;
  final recurring = <String, int>{};
  int surfaced = 0, expandedTokens = 0, proposed = 0, repeatVisible = 0;
  int repeatShared = 0, repeatBase = 0, repeatRestricted = 0;
  for (final (token, row) in rows.indexed) {
    if (row[2] == '_' ||
        row[3] == 'PUNCT' ||
        latinComparisonFeatures(row[5], harmonize: false).isEmpty) {
      continue;
    }
    total++;
    final base = latinStudyReadingsAt(book, token);
    final prediction = aligned[token];
    final ordered = prediction == null
        ? base
        : rankLatinReadings(base, prediction.$1, prediction.$2);
    final forms = [
      for (final r in shared.lookupLatin(row[1]))
        (lemma: r.lemma, form: r.form, features: r.features, pos: r.pos),
    ];
    final current = ordered.firstOrNull;
    final alternative = modelAlternative(
      ordered,
      forms,
      prediction == null ? null : prediction.$1[prediction.$2]['pos'] as String?,
    );
    final key = targetOf(row);
    final tags = key.$4.split('|').toSet();
    bool correct(LatinReading? r) =>
        r != null &&
        fold(r.lemma, 'la') == key.$2 &&
        r.features.split('|').toSet().containsAll(tags);
    if (correct(current)) first++;
    replacement.add(current, forms.firstOrNull ?? current, correct);
    restricted.add(current, alternative ?? current, correct);
    final available = ordered.any(correct);
    if (available) candidate++;
    final options = latinStudyGenders(row[1], base);
    final alternatives = latinStudyAlternatives(row[1], base, options);
    if (alternatives.isNotEmpty) expandedTokens++;
    proposed += alternatives.length;
    final viaGender =
        !available &&
        options.entries.any(
          (e) => e.value.any(
            (g) => correct((
              lemma: e.key.lemma,
              pos: e.key.pos,
              form: e.key.form,
              features: latinWithGender(e.key, g),
            )),
          ),
        );
    if (viaGender) gender++;
    final added = !available && !viaGender && alternatives.any(correct);
    if (added) surfaced++;
    final portable = forms.any(correct);
    if (available && !portable) onlyReader++;
    if (!available && !viaGender && portable) extra++;
    if (gaps[key] case final kind?) {
      observed.add(key);
      if (added) repeatVisible++;
      if (portable) repeatShared++;
      if (available || viaGender) repeatBase++;
      if (correct(alternative)) repeatRestricted++;
      recurring.update(kind, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return {
    'file': File(path).uri.pathSegments.last,
    'sha256': sha256.convert(bytes).toString(),
    'sentences': book.passageCount,
    'unaligned': skipped,
    'tokens': total,
    'first': first,
    'candidate': candidate,
    'additionalGender': gender,
    'additionalShared': extra,
    'viaMoreReadings': surfaced,
    'expandedTokens': expandedTokens,
    'addedReadings': proposed,
    'repeatVisible': repeatVisible,
    'readerOnly': onlyReader,
    'recurring': recurring,
    'repeatShared': repeatShared,
    'repeatBase': repeatBase,
    'repeatRestricted': repeatRestricted,
    'sharedFirst': replacement,
    'modelRestricted': restricted,
  };
}

void main(List<String> args) {
  final split = args.indexOf('--');
  if (split < 1 || split == args.length - 1) {
    throw ArgumentError('Supply development files -- evaluation files');
  }
  final gaps = <Target, String>{};
  final counts = <String, int>{};
  int covered = 0;
  final dev = <String, String>{};
  for (final path in args.take(split)) {
    final report = auditLatinFile(
      path,
      compare: true,
      onGap: (row, kind) {
        gaps[targetOf(row)] = kind;
        counts.update(kind, (n) => n + 1, ifAbsent: () => 1);
      },
    );
    covered += report['viaMoreReadings'] as int;
    dev[report['file'] as String] = report['sha256'] as String;
  }
  final observed = <Target>{};
  final results = [for (final path in args.skip(split + 1)) evaluate(path, gaps, observed)];
  print(
    const JsonEncoder.withIndent('  ').convert({
      'development': dev,
      'remaining': counts,
      'developmentViaMoreReadings': covered,
      'distinctTargets': gaps.length,
      'repeatedTargets': observed.length,
      'samples': results,
    }),
  );
}
