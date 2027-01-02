import 'arabic_morph.dart';
import 'pack.dart';
import 'unicode.dart';
import 'word_study.dart';

/// Each concordance uses just one kind of evidence. A blank analysis in a
/// partially annotated edition must not silently become a rule-based guess.
enum ArabicKey {
  spelling('text'),
  lemma('lemma'),
  root('root'),
  headword('text'),
  lexiconRoot('text'),
  possibleRoot('text');

  const ArabicKey(this.layer);
  final String layer;

  String? keyOf(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return null;
    switch (this) {
      case spelling:
      case lemma:
      case root:
        // Vowels can distinguish Arabic lemmas with the same spelling.
        return compose(value);
      case headword:
        return arabicLexeme(value)?.headword;
      case lexiconRoot:
        // Only the curated entries. Do not mix in the edition's roots or
        // heuristics, which can use a different analysis of weak letters.
        return arabicLexeme(value)?.root;
      case possibleRoot:
        final analysis = analyzeArabicWord(value);
        if (analysis == null ||
            const {'ADP', 'PART', 'PRON', 'CCONJ', 'SCONJ'}.contains(analysis.pos) ||
            analysis.root.length < 3 ||
            analysis.root.length > 4) {
          return null;
        }
        return analysis.root;
    }
  }

  String? at(Pack pack, int token) {
    final source = pack.layer(layer);
    return source == null ? null : keyOf(source.value(token));
  }

  /// Process each spelling once and yield periodically on large editions.
  Future<List<StudySample>> occurrences(Pack pack, int anchor) async {
    final source = pack.layer(layer);
    final target = at(pack, anchor);
    if (source == null || target == null) return const [];
    final text = pack.layer('text')!, pos = pack.layer('pos'), morph = pack.layer('morph');
    final matches = <int, bool>{};
    final result = <StudySample>[];
    for (var t = 0; t < pack.tokenCount; t++) {
      if (t > 0 && t % 2048 == 0) await Future<void>.delayed(Duration.zero);
      final id = source.id(t);
      if (!matches.putIfAbsent(id, () => keyOf(source.terms[id]) == target)) continue;
      result.add((
        ref: pack.refs[pack.passageOf(t)],
        form: text.value(t),
        pos: pos?.value(t) ?? '',
        morph: morph?.value(t) ?? '',
        token: t,
      ));
    }
    return result;
  }
}
