import 'fold.dart';
import 'latin_context.dart';
import 'pack.dart';
import 'universal.dart';

/// Keep edition codes intact. For UD bundles use a stable grammatical order
/// and omit redundant category prefixes (Person=3|Number=Sing becomes 3sg).
String compactGrammar(String pos, String morph) {
  final part = wordClassOf(pos);
  if (!morph.contains('=')) {
    return [if (part.isNotEmpty) part, if (morph.isNotEmpty && morph != '_') morph].join(' ');
  }
  final features = <String, String>{};
  for (final item in morph.split('|')) {
    final at = item.indexOf('=');
    if (at > 0) features[item.substring(0, at)] = item.substring(at + 1);
  }
  const short = {
    'Sing': 'sg',
    'Plur': 'pl',
    'Dual': 'du',
    'Masc': 'm',
    'Fem': 'f',
    'Neut': 'n',
    'Pres': 'prs',
    'Past': 'pst',
    'Imp': 'imp',
    'Perf': 'pf',
    'Part': 'ptcp',
    'Pass': 'pass',
    'Act': 'act',
  };
  String value(String key) {
    final v = features[key];
    return v == null ? '' : short[v] ?? v.toLowerCase();
  }

  final tags = [
    if (value('VerbForm') != 'fin') value('VerbForm'),
    value('Tense'),
    value('Aspect'),
    value('Mood'),
    value('Voice'),
    value('Case'),
    value('Gender'),
    value('Person') + value('Number'),
    value('Degree'),
  ].where((v) => v.isNotEmpty).join('.');
  return [
    if (part.isNotEmpty) part,
    if (tags.isNotEmpty) tags else if (part.isEmpty) morph,
  ].join(' ');
}

/// Read without changing the saved analysis. A tilde marks model output or
/// a contextual Latin candidate, never a correction to an edition.
String inlineForm(Pack pack, int token, {bool estimated = false}) {
  String field(String key) => pack.layer(key)?.value(token) ?? '';
  final pos = field('pos'), morph = field('morph');
  final guess = estimated || field('guess').isNotEmpty;
  if (morph.isEmpty && familyOf(pack.info.language) == 'latin') {
    final lemma = field('lemma');
    for (final r in latinStudyReadingsAt(pack, token)) {
      if (!guess &&
          (pos.isNotEmpty && r.pos != wordClassOf(pos) ||
              lemma.isNotEmpty && fold(lemma, 'la') != fold(r.lemma, 'la'))) {
        continue;
      }
      final label = compactGrammar(r.pos, r.features);
      if (label.isNotEmpty) return '~$label';
    }
  }
  final label = compactGrammar(pos, morph);
  return guess && label.isNotEmpty ? '~$label' : label;
}

String inlineSyntax(Pack pack, int token, {bool estimated = false}) {
  final relation = pack.layer('relation')?.value(token) ?? '';
  if (relation.isEmpty || relation == '_') return '';
  final head = int.tryParse(pack.layer('head')?.value(token) ?? '');
  final label = estimated ? '~$relation' : relation;
  if (head == null ||
      head == token ||
      head < 0 ||
      head >= pack.tokenCount ||
      relation.toLowerCase() == 'root') {
    return label;
  }
  return '$label → ${pack.layer('text')!.value(head)}';
}
