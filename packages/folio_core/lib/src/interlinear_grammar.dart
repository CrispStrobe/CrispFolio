import 'fold.dart';
import 'latin_context.dart';
import 'latin_hints.dart';
import 'latin_tables_vm.dart' if (dart.library.js_interop) 'latin_tables_web.dart' as nlp;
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

bool hasInlineSyntax(Pack pack) =>
    pack.hasLayer('relation') || familyOf(pack.info.language) == 'latin';

final _syntaxCache = Expando<Map<int, List<nlp.LatinLink?>>>();

nlp.LatinLink? _syntaxHint(Pack pack, int token) {
  // Don't mix trees or fill intentional gaps in annotated editions.
  if (!nlp.latinMorphologyLoaded ||
      pack.hasLayer('relation') ||
      familyOf(pack.info.language) != 'latin' ||
      token < 0 ||
      token >= pack.tokenCount) {
    return null;
  }
  final p = pack.passageOf(token);
  final start = pack.start(p), end = pack.end(p);
  final cache = _syntaxCache[pack] ??= {};
  if (!cache.containsKey(p) && cache.length >= 32) cache.remove(cache.keys.first);
  final hints = cache.putIfAbsent(p, () {
    final words = pack.layer('text')!, after = pack.layer('after')!;
    nlp.SharedLatinReading? reading(int i) {
      final pos = wordClassOf(pack.layer('pos')?.value(i) ?? '');
      final morph = pack.layer('morph')?.value(i) ?? '';
      final lemma = pack.layer('lemma')?.value(i) ?? '';
      if (pos.isNotEmpty && morph.contains('=')) {
        return (lemma: lemma, form: words.value(i), pos: pos, features: morph);
      }
      for (final r in latinStudyReadingsAt(pack, i)) {
        if (pos.isNotEmpty && pos != r.pos) continue;
        if (lemma.isNotEmpty && lemma != '_' && fold(lemma, 'la') != fold(r.lemma, 'la')) continue;
        return (lemma: r.lemma, form: r.form, pos: r.pos, features: r.features);
      }
      return null;
    }

    return nlp.latinDependencies(
      [for (var i = start; i < end; i++) reading(i)],
      [for (var i = start; i < end; i++) after.value(i)],
    );
  });
  return hints[token - start];
}

String inlineSyntax(Pack pack, int token, {bool estimated = false}) {
  final hint = _syntaxHint(pack, token);
  final relation = hint?.relation ?? pack.layer('relation')?.value(token) ?? '';
  if (relation.isEmpty || relation == '_') return '';
  final head = inlineHead(pack, token);
  final label = hint != null || estimated || (pack.layer('guess')?.value(token) ?? '').isNotEmpty
      ? '~$relation'
      : relation;
  if (head == null) return label;
  return '$label → ${pack.layer('text')!.value(head)}';
}

/// Resolve a dependency once for inline labels, highlighting and navigation.
/// Head indices are absolute pack offsets, including a valid token zero.
int? inlineHead(Pack pack, int token) {
  if (token < 0 || token >= pack.tokenCount) return null;
  if (_syntaxHint(pack, token)?.head case final head?) {
    return pack.start(pack.passageOf(token)) + head;
  }
  final relation = pack.layer('relation')?.value(token) ?? '';
  if (relation.isEmpty || relation == '_' || relation.toLowerCase() == 'root') return null;
  final head = int.tryParse(pack.layer('head')?.value(token) ?? '');
  if (head == null || head == token || head < 0 || head >= pack.tokenCount) return null;
  return head;
}

/// Edition lemmas take precedence. Show a contextual candidate with the same
/// estimate marker used by the morphology row.
String inlineLemma(Pack pack, int token, {bool estimated = false}) {
  final saved = pack.layer('lemma')?.value(token) ?? '';
  if (saved.isNotEmpty && saved != '_') {
    final guess = estimated || (pack.layer('guess')?.value(token) ?? '').isNotEmpty;
    return guess ? '~$saved' : saved;
  }
  if (familyOf(pack.info.language) != 'latin') return '';
  final pos = pack.layer('pos')?.value(token) ?? '';
  for (final r in latinStudyReadingsAt(pack, token)) {
    if (pos.isEmpty || estimated || wordClassOf(pos) == r.pos) return '~${r.lemma}';
  }
  return '';
}

/// Offer a compact hint only when one sense fits the contextual reading.
/// Preserve ambiguities and full-length entries for the word inspector.
String inlineLatinGloss(Pack pack, int token, String language) {
  if (familyOf(pack.info.language) != 'latin') return '';
  final word = pack.layer('text')!.value(token);
  final lemma = inlineLemma(pack, token).replaceFirst(RegExp('^~'), '');
  if (lemma.isEmpty) return '';
  final forms = latinStudyReadingsAt(pack, token);
  final hints = latinWordHints(word, language, forms, lemma: lemma);
  final hint = hints.where((h) => fold(h.lemma, 'la') == fold(lemma, 'la')).singleOrNull;
  if (hint == null || hint.gloss.isEmpty || hint.gloss.length > 48) return '';
  return '~${hint.gloss}';
}
