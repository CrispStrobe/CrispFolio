/// The names of Universal Dependencies in words.
library;

const _featuresCacheLimit = 1024;
final _featuresCache = <String, String>{};

/// Explains features such as `Case=Nom|Number=Sing`. What has no name here is
/// shown as it is.
String explainFeatures(String features) {
  final cached = _featuresCache[features];
  if (cached != null) return cached;
  final result = _explainFeatures(features);
  if (_featuresCache.length >= _featuresCacheLimit) _featuresCache.clear();
  return _featuresCache[features] = result;
}

String _explainFeatures(String features) {
  // Such as `Person[suffix]=3`, for a pronoun at the end of a Hebrew word.
  if (features.contains('[suffix]')) {
    final (own, suffix) = (<String>[], <String>[]);
    for (final f in features.split('|')) {
      f.contains('[suffix]') ? suffix.add(f.replaceFirst('[suffix]', '')) : own.add(f);
    }
    return [
      if (own.isNotEmpty) explainFeatures(own.join('|')),
      'with suffix: ${explainFeatures(suffix.join('|'))}',
    ].join(', ');
  }
  final values = {
    for (final f in features.split('|'))
      if (f.indexOf('=') case final at when at > 0) f.substring(0, at): f.substring(at + 1),
  };
  final out = <String>[];
  for (final name in _order) {
    final value = values.remove(name);
    if (value == null) continue;
    out.add(
      value
          .split(',')
          .map((v) => name == 'Person' ? _persons[v] ?? v : _values['$name=$v'] ?? _values[v] ?? v)
          .join(' or '),
    );
  }
  for (final MapEntry(key: name, value: value) in values.entries) {
    if (_values['$name=$value'] case final known?) out.add(known);
  }
  return out.join(', ');
}

const _order = [
  'Degree', 'Tense', 'Aspect', 'Mood', 'VerbForm', 'Voice', 'Person', //
  'Case', 'Number', 'Gender',
];
const _persons = {'1': '1st person', '2': '2nd person', '3': '3rd person'};
const _values = {
  'Nom': 'nominative', 'Gen': 'genitive', 'Dat': 'dative', 'Acc': 'accusative', //
  'Voc': 'vocative', 'Abl': 'ablative', 'Loc': 'locative',
  'Sing': 'singular', 'Plur': 'plural', 'Dual': 'dual',
  'Masc': 'masculine', 'Fem': 'feminine', 'Neut': 'neuter', 'Com': 'common',
  'Pres': 'present', 'Past': 'past', 'Fut': 'future', 'Imp': 'imperfect', 'Pqp': 'pluperfect',
  'FutPerf': 'future perfect', 'Aor': 'aorist', 'Perf': 'perfect',
  'Aspect=Imp': 'imperfective', 'Aspect=Perf': 'perfective', 'Aspect=Prog': 'progressive',
  'Mood=Ind': 'indicative', 'Mood=Sub': 'subjunctive', 'Mood=Opt': 'optative',
  'Mood=Imp': 'imperative', 'Mood=Cnd': 'conditional', 'Mood=Jus': 'jussive',
  'VerbForm=Fin': 'finite', 'VerbForm=Inf': 'infinitive', 'VerbForm=Part': 'participle',
  'VerbForm=Ger': 'gerund', 'VerbForm=Gdv': 'gerundive', 'VerbForm=Sup': 'supine',
  'VerbForm=Conv': 'converb',
  'Voice=Act': 'active', 'Voice=Pass': 'passive', 'Voice=Mid': 'middle',
  'Voice=Mid,Pass': 'middle or passive',
  'Degree=Pos': 'positive', 'Degree=Cmp': 'comparative', 'Degree=Sup': 'superlative',
  'Degree=Abs': 'absolute superlative',
  'PronType=Prs': 'personal', 'PronType=Dem': 'demonstrative', 'PronType=Rel': 'relative',
  'PronType=Int': 'interrogative', 'PronType=Ind': 'indefinite', 'PronType=Art': 'article',
  'PronType=Rcp': 'reciprocal', 'PronType=Tot': 'total', 'PronType=Neg': 'negative',
  'Definite=Def': 'definite', 'Definite=Ind': 'indefinite', 'Definite=Cons': 'construct',
  'Poss=Yes': 'possessive', 'Reflex=Yes': 'reflexive', 'Polarity=Neg': 'negation',
  'NumType=Card': 'cardinal', 'NumType=Ord': 'ordinal', 'Foreign=Yes': 'foreign word',
  'HebBinyan=PAAL': 'paal', 'HebBinyan=NIFAL': 'nifal', 'HebBinyan=PIEL': 'piel',
  'HebBinyan=PUAL': 'pual', 'HebBinyan=HIFIL': 'hifil', 'HebBinyan=HUFAL': 'hufal',
  'HebBinyan=HITPAEL': 'hitpael',
};

/// The class of a word as the texts name it, for one of Universal Dependencies.
String wordClassOf(String upos) =>
    const {
      'ADP': 'prep',
      'CCONJ': 'conj',
      'SCONJ': 'conj',
      'PROPN': 'name',
      'PART': 'ptcl',
      'PUNCT': '',
      'SPACE': '',
      'SYM': '',
      'X': '',
    }[upos] ??
    upos.toLowerCase();

/// A class of words as the texts name it, in words.
String explainWordClass(String pos) =>
    const {
      'adj': 'adjective',
      'adv': 'adverb',
      'aux': 'auxiliary verb',
      'conj': 'conjunction',
      'det': 'article or determiner',
      'intj': 'interjection',
      'name': 'proper noun',
      'num': 'numeral',
      'prep': 'preposition',
      'pron': 'pronoun',
      'ptcl': 'particle',
      'noun_prop': 'proper noun',
      'conj_sub': 'subordinating conjunction',
      'part_restrict': 'restrictive particle',
      'part_interrog': 'interrogative particle',
      'part_neg': 'negative particle',
      'pron_rel': 'relative pronoun',
    }[pos] ??
    pos;

/// What a word is to the one it depends on, such as `nsubj`.
String explainRelation(String relation) {
  final exact = _relations[relation];
  if (exact != null) return exact;
  final colon = relation.indexOf(':');
  if (colon >= 0) {
    final base = _relations[relation.substring(0, colon)];
    if (base != null) return base;
  }
  return relation;
}

const _relations = {
  'nsubj': 'subject',
  'nsubj:pass': 'subject of the passive',
  'csubj': 'clause as subject',
  'obj': 'object',
  'dobj': 'object',
  'iobj': 'indirect object',
  'dative': 'indirect object',
  'obl': 'adverbial noun',
  'obl:agent': 'agent',
  'obl:arg': 'complement',
  'agent': 'agent',
  'advmod': 'adverb',
  'advcl': 'adverbial clause',
  'advcl:abs': 'ablative or genitive absolute',
  'amod': 'attribute',
  'nmod': 'noun complement',
  'nummod': 'numeral',
  'appos': 'apposition',
  'acl': 'clause about the noun',
  'acl:relcl': 'relative clause',
  'relcl': 'relative clause',
  'det': 'determiner',
  'case': 'preposition',
  'prep': 'preposition',
  'pobj': 'object of the preposition',
  'mark': 'word that opens the clause',
  'cc': 'conjunction',
  'conj': 'joined to it',
  'cop': 'copula',
  'aux': 'auxiliary',
  'aux:pass': 'auxiliary of the passive',
  'auxpass': 'auxiliary of the passive',
  'xcomp': 'predicate or infinitive complement',
  'ccomp': 'clause as object',
  'discourse': 'particle',
  'vocative': 'address',
  'parataxis': 'inserted clause',
  'orphan': 'left without its verb',
  'fixed': 'part of an expression',
  'flat': 'part of a name',
  'compound': 'part of a compound',
  'dislocated': 'put in front',
  'expl': 'expletive or reflexive',
  // Treebanks in the way of Prague and the Perseus project (AGDT, GLAUx).
  'pred': 'predicate of the sentence',
  'sbj': 'subject',
  'atr': 'attribute',
  'adv': 'adverbial',
  'atv': 'predicative complement',
  'atvv': 'predicative complement',
  'pnom': 'predicate noun',
  'ocomp': 'complement of the object',
  'coord': 'joins words or clauses',
  'apos': 'apposition',
  'exd': 'its head is left out',
  'auxp': 'preposition',
  'auxc': 'conjunction',
  'auxv': 'auxiliary',
  'auxy': 'particle of the sentence',
  'auxz': 'emphasising particle',
  'auxg': 'sign',
  'voc': 'address',
  // Pipelines for German use the names of the TIGER corpus.
  'sb': 'subject',
  'sbp': 'agent of the passive',
  'oa': 'accusative object',
  'da': 'dative',
  'og': 'genitive object',
  'op': 'prepositional object',
  'oc': 'clause or infinitive as object',
  'pd': 'predicate',
  'mo': 'modifier',
  'mnr': 'modifier of the noun',
  'nk': 'part of the noun phrase',
  'ag': 'genitive attribute',
  'cj': 'joined to it',
  'cd': 'conjunction',
  'cp': 'word that opens the clause',
  'rc': 'relative clause',
  'ng': 'negation',
  'svp': 'separated prefix',
  'app': 'apposition',
  'pnc': 'part of a name',
};
