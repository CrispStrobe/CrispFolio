import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

/// Compare word–root pairs at the corpus's own written word boundaries.
/// A wrong prediction both misses the supplied root and adds a spurious one.
/// Missing annotations are reported separately from conflicting annotations.
class _Counts {
  int words = 0, expected = 0, correct = 0, missing = 0, conflict = 0, unannotated = 0;

  void add(Set<String> supplied, String? guess) {
    words++;
    expected += supplied.length;
    final hit = supplied.contains(guess);
    if (hit) correct++;
    missing += supplied.length - (hit ? 1 : 0);
    if (guess != null && !hit) {
      if (supplied.isEmpty) {
        unannotated++;
      } else {
        conflict++;
      }
    }
  }

  Map<String, int> toJson() => {
    'words': words,
    'supplied': expected,
    'correct': correct,
    'missed': missing,
    'conflicting': conflict,
    'withoutRootAnnotation': unannotated,
  };
}

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'Supply the local Quranic Arabic Corpus 0.4 morphology file and simple Quran JSON.',
    );
    exitCode = 64;
    return;
  }
  final result = importQuranMorphology(
    File(args.first).readAsStringSync(),
    PackInfo(
      id: 'quran-evaluation',
      title: 'Evaluation',
      language: 'ar',
      licence: Licence.parse('LicenseRef-Unknown'),
      attribution: 'Local file',
      source: args.first,
    ),
  );
  final pack = Pack.open(result.pack.build());
  final totals = <String, _Counts>{};
  final root = pack.layer('root')!, segment = pack.layer('segment')!, tag = pack.layer('tag')!;
  final weak = RegExp('[وي]');
  for (var p = 0; p < pack.passageCount; p++) {
    final s = suraOf(pack, p);

    for (var t = pack.start(p); t < pack.end(p);) {
      final (_, end) = pack.writtenWord(t);
      final form = pack.text(t, end);
      final supplied = <String>{};
      var attached = false;
      for (var i = t; i < end; i++) {
        if (root.value(i).isNotEmpty) supplied.add(normalizeArabic(root.value(i)));
        if (segment.value(i) == 'PREFIX' && tag.value(i) != 'DET') attached = true;
      }
      final guess = ArabicKey.possibleRoot.keyOf(form);
      final opening = s.number == 1 && p == 0;
      for (final key in [
        'all',
        if (supplied.any(weak.hasMatch)) 'weak',
        if (attached) 'attached',
        if (opening) 'opening',
        if (normalizeArabic(form) == 'قل') 'say',
      ]) {
        (totals[key] ??= _Counts()).add(supplied, guess == null ? null : normalizeArabic(guess));
      }
      t = end;
    }
  }
  final simple = Pack.open(
    importQuran(
      File(args[1]).readAsStringSync(),
      catalogue.firstWhere((e) => e.info().id == 'quran').info(),
    ).pack.build(),
  );
  final opening = <String>[], gold = <Set<String>>[];
  for (var t = 0; t < pack.end(0);) {
    final (_, end) = pack.writtenWord(t);
    opening.add(normalizeArabic(pack.text(t, end)));
    gold.add({
      for (var i = t; i < end; i++)
        if (root.value(i).isNotEmpty) normalizeArabic(root.value(i)),
    });
    t = end;
  }
  for (final s in suras) {
    final p = simple.find('${s.number}.1').single, start = simple.start(p);
    if (simple.end(p) - start < opening.length) continue;
    final forms = [for (var i = 0; i < opening.length; i++) simple.layer('text')!.value(start + i)];
    if (!forms.indexed.every((item) => normalizeArabic(item.$2) == opening[item.$1])) continue;
    for (final (i, form) in forms.indexed) {
      final guess = ArabicKey.possibleRoot.keyOf(form);
      (totals['simpleOpenings'] ??= _Counts()).add(
        gold[i],
        guess == null ? null : normalizeArabic(guess),
      );
    }
  }
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(totals));
}
