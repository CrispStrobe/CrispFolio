import 'fold.dart';
import 'latin_verbs.dart';
import 'pack.dart';
import 'universal.dart';

/// Use only the immediate phrase, without crossing punctuation or a
/// passage boundary. A standalone lookup retains both meanings of Setim.
List<LatinReading> latinReadingsAt(Pack pack, int token) {
  final words = pack.layer('text')!;
  final word = words.value(token);
  final readings = latinReadings(word);
  final key = fold(word, 'la');
  if ((key != 'setim' && key != 'magdalene') ||
      token == pack.start(pack.passageOf(token)) ||
      pack.layer('after')!.value(token - 1).trim().isNotEmpty) {
    return readings;
  }
  final previous = fold(words.value(token - 1), 'la');
  if (key == 'magdalene') {
    // Prefer agreement with the adjacent name, keeping alternatives
    // available for other constructions and for the syntax model.
    final preferred = switch (previous) {
      'mariae' => 'Dat',
      'maria' => 'Nom',
      _ => null,
    };
    if (preferred == null) return readings;
    bool agrees(LatinReading r) => r.features.startsWith('Case=$preferred|');
    return [...readings.where(agrees), ...readings.where((r) => !agrees(r))];
  }
  final pos = switch (previous) {
    'ligna' || 'lignaque' || 'lignis' || 'lignorum' || 'lignum' || 'ligno' => 'noun',
    'de' => 'name',
    _ => null,
  };
  return pos == null ? readings : readings.where((r) => r.pos == pos).toList();
}

typedef _Token = Map<String, Object?>;

String _relation(_Token t) => (t['dep'] as String? ?? '').split(':').first;

bool _compatible(LatinReading r, String pos) => switch (pos) {
  'AUX' => r.pos == 'verb',
  'DET' => r.pos == 'pron' || r.pos == 'adj',
  'ADJ' => r.pos == 'adj' || r.features.contains('VerbForm=Part'),
  _ => r.pos == wordClassOf(pos),
};

String? _case(List<_Token> tokens, int i) {
  for (final child in tokens) {
    if (child['head'] != i || _relation(child) != 'case') continue;
    return switch (fold(child['text'] as String, 'la')) {
      'ad' || 'per' || 'post' || 'ante' || 'apud' || 'contra' || 'propter' || 'inter' => 'Acc',
      'a' || 'ab' || 'de' || 'e' || 'ex' || 'cum' || 'sine' || 'pro' => 'Abl',
      _ => null,
    };
  }
  return switch (_relation(tokens[i])) {
    'nsubj' => 'Nom',
    'obj' => 'Acc',
    'iobj' => 'Dat',
    'vocative' => 'Voc',
    _ => null,
  };
}

// A dependent adjective can also disambiguate its noun. Match a complete
// bundle from one reading, never a case and gender from different readings.
// Ignore conflicting attachments instead of eliminating lexical alternatives.
Set<LatinReading> _modifierAgreement(List<LatinReading> readings, List<_Token> tokens, int index) {
  if (tokens[index]['pos'] != 'NOUN') return const {};
  final nouns = readings.where((r) => r.pos == 'noun').toSet();
  if (nouns.length < 2) return const {};
  final supported = {...nouns};
  for (final child in tokens) {
    if (child['head'] != index || child['pos'] != 'ADJ' || _relation(child) != 'amod') continue;
    final modifiers = latinReadings(
      child['text'] as String? ?? '',
    ).where((r) => _compatible(r, 'ADJ'));
    final bundles = <Set<String>>[];
    for (final r in modifiers) {
      final bundle = r.features
          .split('|')
          .where(
            (feature) =>
                feature.startsWith('Case=') ||
                feature.startsWith('Number=') ||
                const {'Gender=Masc', 'Gender=Fem', 'Gender=Neut'}.contains(feature),
          )
          .toSet();
      if (bundle.length != 3) {
        bundles.clear();
        break;
      }
      bundles.add(bundle);
    }
    if (bundles.isEmpty) continue;
    supported.retainWhere((r) => bundles.any(r.features.split('|').toSet().containsAll));
  }
  return supported.length == nouns.length ? const {} : supported;
}

/// Soft evidence only. Keep all candidates, preserving lexical order on ties.
/// The caller matches the occurrence to a complete model token by byte range.
List<LatinReading> rankLatinReadings(
  List<LatinReading> readings,
  List<Map<String, Object?>> tokens,
  int index,
) {
  if (readings.length < 2 || index < 0 || index >= tokens.length) return readings;
  final token = tokens[index];
  final pos = token['pos'] as String? ?? '';
  final relation = _relation(token);
  final expected = _case(tokens, index);
  final head = token['head'];
  final agreement = <String>{};
  if (head is int &&
      head >= 0 &&
      head < tokens.length &&
      head != index &&
      const {'amod', 'det', 'nsubj', 'conj'}.contains(relation)) {
    final governor = tokens[head];
    final govPos = governor['pos'] as String? ?? '';
    final candidates = latinReadings(
      governor['text'] as String,
    ).where((r) => _compatible(r, govPos)).toList();
    final govCase = _case(tokens, head);
    if (relation != 'nsubj' && govCase != null) agreement.add('Case=$govCase');
    if (candidates.isNotEmpty && relation != 'conj') {
      for (final key in relation == 'nsubj' ? ['Number'] : ['Number', 'Gender', 'Case']) {
        final shared = candidates.first.features.split('|').where((f) => f.startsWith('$key='));
        for (final f in shared) {
          if (candidates.every((r) => r.features.split('|').contains(f))) agreement.add(f);
        }
      }
    }
  }
  final modified = _modifierAgreement(readings, tokens, index);
  int score(LatinReading r) {
    final features = r.features.split('|');
    return (_compatible(r, pos) ? 16 : 0) +
        (expected != null && features.contains('Case=$expected') ? 8 : 0) +
        (pos == 'AUX' && r.lemma == 'sum' ? 4 : 0) +
        (modified.contains(r) ? 2 : 0) +
        features.where(agreement.contains).length;
  }

  final ranked = [for (final (i, r) in readings.indexed) (score(r), i, r)];
  ranked.sort((a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : b.$1.compareTo(a.$1));
  return [for (final item in ranked) item.$3];
}

/// Optional reading aid for the compact model's catch-all class. Never
/// replace a model label or write a guessed relation into edition data.
String? latinRelationHint(List<Map<String, Object?>> tokens, int index) {
  if (index < 0 || index >= tokens.length) return null;
  final token = tokens[index];
  final head = token['head'];
  if (token['dep'] != 'other' ||
      head is! int ||
      head < 0 ||
      head >= tokens.length ||
      head == index) {
    return null;
  }
  final governor = tokens[head]['pos'];
  final word = fold(token['text'] as String? ?? '', 'la');
  final nominal = governor == 'NOUN' || governor == 'PROPN';
  return switch (token['pos']) {
    'DET' when nominal => 'det',
    'NUM' when nominal => 'nummod',
    'AUX'
        when (nominal || governor == 'ADJ' || governor == 'PRON') &&
            latinReadings(word).any((r) => r.lemma == 'sum') =>
      'cop',
    'PART' when const {'autem', 'enim', 'ergo', 'igitur', 'quidem', 'uero', 'nam'}.contains(word) =>
      'discourse',
    'SCONJ'
        when (governor == 'VERB' || governor == 'AUX') &&
            const {
              'ut',
              'si',
              'nisi',
              'cum',
              'quia',
              'quoniam',
              'dum',
              'donec',
              'postquam',
              'antequam',
              'quamquam',
              'etsi',
              'quamuis',
            }.contains(word) =>
      'mark',
    _ => null,
  };
}
