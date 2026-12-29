import 'fold.dart';
import 'latin_verbs.dart';
import 'universal.dart';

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
  int score(LatinReading r) {
    final features = r.features.split('|');
    return (_compatible(r, pos) ? 16 : 0) +
        (expected != null && features.contains('Case=$expected') ? 8 : 0) +
        (pos == 'AUX' && r.lemma == 'sum' ? 4 : 0) +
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
