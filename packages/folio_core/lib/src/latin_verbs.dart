import 'fold.dart';
import 'latin_names.dart';
import 'latin_person.g.dart';
import 'latin_tables_vm.dart' if (dart.library.js_interop) 'latin_tables_web.dart' as latin_tables;

/// Candidate readings, never saved as supplied annotation. Quantity marks
/// cover some inflections only. An unmarked vowel may still be long.
typedef LatinReading = ({String lemma, String form, String features, String pos});
typedef LatinVerbReading = ({String lemma, String form, String features});

typedef _Stem = ({String stem, String lemma, int frequency, int table});

// Each stem occurs once per compatible inflection table. Load only the
// initial letters read, including the empty stem of sum (est, eram, ...).
class _Bucket {
  _Bucket(this.rows);
  final String rows;
  // German dictionaries often cite verbs by the infinitive. Only build
  // this reverse index on a dictionary request, never during tokenization.
  late final byLemma = _groupByLemma();

  Map<String, List<_Stem>> _groupByLemma() {
    final groups = <String, List<_Stem>>{};
    for (final entries in index.values) {
      for (final entry in entries) {
        (groups[fold(entry.lemma, 'la')] ??= []).add(entry);
      }
    }
    return groups;
  }

  late final index = _expand();

  Map<String, List<_Stem>> _expand() {
    final out = <String, List<_Stem>>{};
    for (final row in rows.split('\n')) {
      final space = row.indexOf(' ');
      final stem = row.substring(0, space);
      var at = space + 2;
      while (at < row.length && row.codeUnitAt(at) >= 48 && row.codeUnitAt(at) <= 57) {
        at++;
      }
      final tail = row.substring(at);
      (out[fold(stem, 'la')] ??= []).add((
        stem: stem,
        lemma: tail.startsWith('=') ? tail.substring(1) : stem + tail,
        frequency: row.codeUnitAt(space + 1),
        table: int.parse(row.substring(space + 2, at)),
      ));
    }
    // WORDS supplies only the noun Assyrius. Add the regular adjective
    // after it, using the same inflections as Aegyptiacus.
    final assyrian = out['assyri'];
    if (assyrian != null) {
      final model = out['aegyptiac']!.firstWhere((e) => e.lemma == 'aegyptiacus');
      assyrian.add((
        stem: 'assyri',
        lemma: 'assyrius',
        frequency: model.frequency,
        table: model.table,
      ));
    }
    return out;
  }
}

Map<String, _Bucket>? _bucketsCache;
Map<String, _Bucket>? _rareBucketsCache;
List<({String pos, String features})>? _labelsCache;
List<Map<String, List<(String, int)>>>? _tablesCache;

Map<String, _Bucket> get _buckets {
  if (!latin_tables.latinMorphologyLoaded) return const {};
  return _bucketsCache ??= {
    for (final rows in latin_tables.latinStemRowsData.split('\n\n'))
      if (rows.isNotEmpty) fold(rows[0], 'la'): _Bucket(rows),
  };
}

Map<String, _Bucket> get _rareBuckets {
  if (!latin_tables.latinMorphologyLoaded) return const {};
  return _rareBucketsCache ??= {
    for (final rows in latin_tables.latinRareRowsData.split('\n\n'))
      if (rows.isNotEmpty) fold(rows[0], 'la'): _Bucket(rows),
  };
}

List<({String pos, String features})> get _labels {
  if (!latin_tables.latinMorphologyLoaded) return const [];
  return _labelsCache ??= [
    for (final row in latin_tables.latinLabelsData.trim().split('\n'))
      (pos: row.split(':').first, features: row.split(':').last),
  ];
}

Map<String, List<(String, int)>> _table(String row) {
  final endings = <String, List<(String, int)>>{};
  for (final pair in row.split(' ')) {
    final parts = pair.split(':');
    (endings[fold(parts.first, 'la')] ??= []).add((parts.first, int.parse(parts.last)));
  }
  return endings;
}

List<Map<String, List<(String, int)>>> get _tables {
  if (!latin_tables.latinMorphologyLoaded) return const [];
  return _tablesCache ??= latin_tables.latinEndingsData.trim().split('\n').map(_table).toList();
}

// Determine the dictionary pronoun from an attested compound pattern.
// Restrict -que especially: e.g. quoque has an independent adverb reading.
(String, String)? _pronounCompound(String text) {
  if (!text.startsWith('qu') && !text.startsWith('cu')) return null;
  switch (text) {
    case 'quidquid' || 'quicquid':
      return ('quid', 'quisquis');
    case 'quisquis':
      return ('quis', 'quisquis');
    case 'quicquam':
      return ('quid', 'quisquam');
    case 'quippiam':
      return ('quid', 'quispiam');
  }
  for (final (ending, lemma) in const [
    ('cumque', 'quicumque'),
    ('cunque', 'quicumque'),
    ('quam', 'quisquam'),
    ('dam', 'quidam'),
    ('libet', 'quilibet'),
    ('piam', 'quispiam'),
    ('que', 'quisque'),
  ]) {
    if (!text.endsWith(ending)) continue;
    var base = text.substring(0, text.length - ending.length);
    if (ending == 'dam' && base.endsWith('n')) {
      base = '${base.substring(0, base.length - 1)}m';
    }
    if (ending == 'quam' && !const {'quis', 'quid', 'cuius', 'cui', 'quem', 'quo'}.contains(base)) {
      return null;
    }
    if (ending == 'que' &&
        !const {
          'quis',
          'quid',
          'quod',
          'cuius',
          'cui',
          'quem',
          'quam',
          'qua',
          'quae',
        }.contains(base)) {
      return null;
    }
    if (lemma == 'quicumque' && (base == 'quis' || base == 'quid')) return null;
    return (base, lemma);
  }
  return null;
}

const _perfectTenses = {'Tense=Perf', 'Tense=Pqp', 'Tense=FutPerf'};

/// Restore only contractions licensed by a real perfect stem and one of
/// its recorded active endings. The shorter spelling remains visible.
void _contractedPerfect(
  String text,
  Map<LatinReading, int> readings, [
  void Function(LatinReading, _Stem)? onMatch,
]) {
  final bucket = _buckets[text[0]];
  if (bucket == null) return;
  for (var split = text.length - 1; split >= 2; split--) {
    final vowel = text[split - 1];
    if (!'aeio'.contains(vowel)) continue;
    final rest = text.substring(split);
    // audīverunt → audierunt, audīvit → audiit, audīvisset → audisset,
    // amāvērunt → amārunt, amāvisse → amāsse.
    final ending = switch (rest) {
      _ when rest.startsWith('ss') || rest.startsWith('st') => 'i$rest',
      _ when vowel != 'i' && rest.startsWith('r') => 'e$rest',
      _ when vowel == 'i' && (rest.startsWith('er') || rest == 'it' || rest == 'i') => rest,
      _ => null,
    };
    if (ending == null) continue;
    final key = '${text.substring(0, split)}u';
    for (final entry in bucket.index[key] ?? const <_Stem>[]) {
      if (!entry.stem.endsWith('v')) continue;
      for (final (_, index) in _tables[entry.table][ending] ?? const <(String, int)>[]) {
        final label = _labels[index];
        if (label.pos != 'verb' || !_perfectTenses.contains(label.features.split('|').first)) {
          continue;
        }
        final form = entry.stem.substring(0, entry.stem.length - 2) + text.substring(split - 1);
        final reading = (form: form, lemma: entry.lemma, features: label.features, pos: 'verb');
        readings[reading] = entry.frequency;
        onMatch?.call(reading, entry);
      }
    }
  }
}

// The lemma keys used by the WORDS importer end in -et.
const _impersonalStems = {
  'dec',
  'lib',
  'lic',
  'oport',
  'pig',
  'pud',
  'paenit',
  'poenit',
  'taed',
  'miser',
};

Map<String, Set<LatinReading>>? _irregularVerbsCache;

Map<String, Set<LatinReading>> get _irregularVerbs {
  if (!latin_tables.latinMorphologyLoaded) return const {};
  return _irregularVerbsCache ??= _irregularIndex();
}

Map<String, Set<LatinReading>> _irregularIndex() {
  final index = <String, Set<LatinReading>>{};
  void add(String form, String lemma, String features) {
    (index[fold(form, 'la')] ??= {}).add((
      form: form,
      lemma: lemma,
      pos: 'verb',
      features: features,
    ));
  }

  void finite(
    String form,
    String lemma,
    int person, {
    String tense = 'Pres',
    String mood = 'Ind',
    bool plural = false,
  }) {
    add(
      form,
      lemma,
      'Tense=$tense|Mood=$mood|Voice=Act|Person=$person|Number=${plural ? 'Plur' : 'Sing'}',
    );
  }

  for (final (prefix, lemma) in const [('', 'volo'), ('ma', 'malo')]) {
    finite('${prefix}vis', lemma, 2);
    for (final stem in ['vult', 'volt']) {
      finite('$prefix$stem', lemma, 3);
      finite('$prefix${stem}is', lemma, 2, plural: true);
    }
  }
  finite('memento', 'memini', 2, tense: 'Fut', mood: 'Imp');
  finite('mementote', 'memini', 2, tense: 'Fut', mood: 'Imp', plural: true);

  // The generated table indices vary as vocabulary is added. Reuse the
  // shared endings without depending on a particular generated index.
  final perfect = _tables.firstWhere(
    (t) => t.containsKey('erunt') && t.containsKey('isti') && t.containsKey('issem'),
  );
  // WORDS supplies no ordinary present stem for PERFDEF entries. Apply
  // the common perfect-system endings only, keeping morphological tense
  // distinct from the present meaning of memini and odi.
  for (final stem in ['memin', 'commemin', 'conmemin', 'od', 'perod', 'coep']) {
    for (final variants in perfect.values) {
      for (final (ending, id) in variants) {
        final label = _labels[id];
        if (label.pos == 'verb' && _perfectTenses.contains(label.features.split('|').first)) {
          add('$stem$ending', '${stem}i', label.features);
        }
      }
    }
  }

  // Common impersonal second-conjugation verbs take a third-person
  // singular citation form. Keep any personal or nonverbal homographs.
  for (final stem in _impersonalStems) {
    final lemma = '${stem}et';
    finite(lemma, lemma, 3);
    finite('${stem}ebat', lemma, 3, tense: 'Imp');
    finite('${stem}ebit', lemma, 3, tense: 'Fut');
    finite('${stem}eat', lemma, 3, mood: 'Sub');
    finite('${stem}eret', lemma, 3, mood: 'Sub', tense: 'Imp');
    add('${stem}ere', lemma, 'Tense=Pres|VerbForm=Inf|Voice=Act');
    // WORDS lacks perfect stems for piget and pudet, but Georges
    // 038320 and 041434 record the active perfect in -ui for both.
    for (final variants in perfect.values) {
      for (final (ending, id) in variants) {
        final label = _labels[id];
        final tags = label.features.split('|');
        if (label.pos == 'verb' &&
            _perfectTenses.contains(tags.first) &&
            tags.contains('Voice=Act') &&
            (tags.contains('VerbForm=Inf') ||
                (tags.contains('Person=3') && tags.contains('Number=Sing')))) {
          add('${stem}u$ending', lemma, label.features);
        }
      }
    }
  }
  // The plural subject in Titus 2:1 (quae decent) requires a plural verb.
  finite('decent', 'decet', 3, plural: true);
  return index;
}

// Borrow complete paradigms by dictionary key rather than depending on
// generated table numbers. Both genders of byssus/byssum occur in WORDS.
Map<String, Set<LatinReading>>? _additionalNominalsCache;

Map<String, Set<LatinReading>> get _additionalNominals {
  if (!latin_tables.latinMorphologyLoaded) return const {};
  return _additionalNominalsCache ??= _nominalIndex();
}

Map<String, Set<LatinReading>> _nominalIndex() {
  final out = <String, Set<LatinReading>>{};
  void add(String form, String lemma, String pos, String features) {
    (out[fold(form, 'la')] ??= {}).add((form: form, lemma: lemma, pos: pos, features: features));
  }

  for (final (base, model, stem, lemma) in const [
    ('vicesim', 'vicesimus', 'vigesim', 'vicesimus'),
    ('principi', 'principium', 'daemoni', 'daemonium'),
    ('verb', 'verbum', 'byss', 'byssum'),
    ('pharisae', 'pharisaeus', 'sadducae', 'sadducaeus'),
    ('hum', 'humus', 'byss', 'byssus'),
  ]) {
    final key = fold(base, 'la');
    for (final entry in _buckets[key[0]]?.index[key] ?? const <_Stem>[]) {
      if (entry.lemma != model) continue;
      for (final variants in _tables[entry.table].values) {
        for (final (suffix, id) in variants) {
          final label = _labels[id];
          add(stem + suffix, lemma, label.pos, label.features);
        }
      }
    }
  }
  // In joined ordinals both components can inflect, in either order
  // (tertiadecima, decimaquarta). The two adjectives share the same
  // paradigm. Reuse one ending twice to preserve agreement and quantity.
  for (final entry in _buckets['d']?.index['decim'] ?? const <_Stem>[]) {
    if (entry.lemma != 'decimus') continue;
    for (final variants in _tables[entry.table].values) {
      for (final (ending, id) in variants) {
        final label = _labels[id];
        if (!label.features.contains('NumType=Ord')) continue;
        final tenth = 'decim$ending';
        for (final unit in ['terti', 'quart', 'quint', 'sext', 'septim', 'octav', 'non']) {
          final first = '$unit$ending';
          final lemma = '${unit}usdecimus';
          add('$first$tenth', lemma, label.pos, label.features);
          add('$tenth$first', lemma, label.pos, label.features);
        }
      }
    }
  }
  // Georges distinguishes the singular mass noun libanus (incense)
  // from the mountain name. The Vulgate capitalizes both in Sirach.
  for (final (ending, c) in const [
    ('us', 'Nom'),
    ('ī', 'Gen'),
    ('ō', 'Dat'),
    ('um', 'Acc'),
    ('ō', 'Abl'),
    ('e', 'Voc'),
  ]) {
    add('liban$ending', 'libanus', 'noun', 'Case=$c|Number=Sing|Gender=Com');
  }
  // A loanword for the wood, alongside the place name Setim.
  add('setim', 'setim', 'noun', '');
  add('cuiuscemodi', 'cuiuscemodi', 'adv', '');
  add('boum', 'bos', 'noun', 'Case=Gen|Number=Plur|Gender=Com');
  for (final form in ['bobus', 'bubus']) {
    for (final c in ['Dat', 'Abl']) {
      add(form, 'bos', 'noun', 'Case=$c|Number=Plur|Gender=Com');
    }
  }
  void pron(String form, String lemma, String cases, [String? gender, String number = 'Sing']) {
    for (final c in cases.split(' ')) {
      add(
        form,
        lemma,
        'pron',
        ['Case=$c', 'Number=$number', if (gender != null) 'Gender=$gender'].join('|'),
      );
    }
  }

  pron('unusquisque', 'unusquisque', 'Nom', 'Masc');
  pron('unaquaeque', 'unusquisque', 'Nom', 'Fem');
  pron('unumquodque', 'unusquisque', 'Nom Acc', 'Neut');
  pron('uniuscuiusque', 'unusquisque', 'Gen');
  pron('unicuique', 'unusquisque', 'Dat');
  pron('unumquemque', 'unusquisque', 'Acc', 'Masc');
  pron('unamquamque', 'unusquisque', 'Acc', 'Fem');
  pron('unaquaque', 'unusquisque', 'Abl', 'Fem');
  for (final gender in ['Masc', 'Neut']) {
    pron('unoquoque', 'unusquisque', 'Abl', gender);
  }
  pron('idem', 'idem', 'Nom', 'Masc');
  pron('idem', 'idem', 'Nom Acc', 'Neut');
  // The personal pronoun and intensive must agree in case and number.
  for (final (base, dative, lemma) in const [('me', 'mihi', 'ego'), ('te', 'tibi', 'tu')]) {
    for (final link in ['', 'met']) {
      final stem = '$base${link}ips';
      pron('${stem}um', lemma, 'Acc', 'Masc');
      pron('${stem}am', lemma, 'Acc', 'Fem');
      pron('${stem}o', lemma, 'Abl', 'Masc');
      pron('${stem}a', lemma, 'Abl', 'Fem');
      pron('$dative${link}ipsi', lemma, 'Dat');
    }
  }
  for (final (base, oblique) in const [('nos', 'nobis'), ('vos', 'vobis')]) {
    for (final link in ['', 'met']) {
      for (final (ending, gender) in const [('i', 'Masc'), ('ae', 'Fem')]) {
        pron('$base${link}ips$ending', base, 'Nom', gender, 'Plur');
      }
      for (final (ending, gender) in const [('os', 'Masc'), ('as', 'Fem')]) {
        pron('$base${link}ips$ending', base, 'Acc', gender, 'Plur');
      }
      pron('$oblique${link}ipsis', base, 'Dat Abl', null, 'Plur');
    }
  }
  pron('sibimetipsis', 'se', 'Dat', null, 'Plur');
  return out;
}

/// Query only stem/ending splits licensed by Whitaker's WORDS. Keep
/// ambiguity, ordered by dictionary frequency, and prefer direct readings
/// over analyses obtained by splitting off an enclitic.
List<LatinReading> latinReadings(String word, {bool includeRare = true}) =>
    _readings(word, null, includeRare);

List<LatinReading> _readings(
  String word, [
  void Function(LatinReading, _Stem)? onMatch,
  bool includeRare = true,
]) {
  final surface = fold(word, 'la');
  if (surface.isEmpty || surface.length > 48) return const [];
  final readings = <LatinReading, int>{};
  void match(String text, Map<LatinReading, int> target, {bool rare = false}) {
    if (text.isEmpty) return;
    for (final reading in _additionalNominals[text] ?? const <LatinReading>{}) {
      // Preserve the usual geographical reading without phrase evidence.
      target[reading] = reading.lemma == 'libanus' ? 66 : 65;
    }
    for (final reading in _irregularVerbs[text] ?? const <LatinReading>{}) {
      target[reading] = 65;
    }
    final buckets = rare ? _rareBuckets : _buckets;
    final bucket = buckets[text[0]];
    for (var split = text.length; split >= 0; split--) {
      final stems = split == 0 ? buckets[' '] : bucket;
      final entries = stems?.index[text.substring(0, split)];
      if (entries == null) continue;
      final ending = text.substring(split);
      for (final entry in entries) {
        final labels = _tables[entry.table][ending];
        if (labels == null) continue;
        for (final (suffix, index) in labels) {
          final label = _labels[index];
          // Dō and its first-conjugation compounds have short a in
          // damus, dabam and dabō, unlike the usual first conjugation.
          final shortA =
              const {'do', 'circumdo', 'pessumdo', 'venumdo', 'satisdo'}.contains(entry.lemma) &&
              suffix.startsWith('ā') &&
              suffix != 'ās';
          // Only the inflection table distinguishes serv-ōrum from
          // nemor-um. The surface spelling alone cannot tell them apart.
          final endingForm = switch (suffix) {
            'orum' => 'ōrum',
            'arum' => 'ārum',
            _ => shortA ? 'a${suffix.substring(1)}' : suffix,
          };
          final reading = (
            form: entry.stem + endingForm,
            lemma: entry.lemma,
            pos: label.pos,
            features: label.features,
          );
          onMatch?.call(reading, entry);
          if ((target[reading] ?? 100) > entry.frequency) target[reading] = entry.frequency;
        }
      }
    }
  }

  match(surface, readings);
  for (final name in latinNames(surface)) {
    // Lowercase levi is often adjectival. Lowercase adama can be the
    // imperative of adamo. Preserve both readings in either spelling.
    readings[name] = switch (name.lemma) {
      'Satan' when word.startsWith('s') => 90,
      'Levi' when word.startsWith('l') => 66,
      'Adama' when surface == 'adama' && word.startsWith('a') => 90,
      _ => 65,
    };
  }
  if (surface.endsWith('cum')) {
    final pronoun = surface.substring(0, surface.length - 3);
    if (const {'me', 'te', 'se', 'nobis', 'uobis', 'quo', 'qua', 'quibus'}.contains(pronoun)) {
      // A direct homograph must not suppress a licensed postposition.
      // Filter the base separately so unrelated readings survive.
      final bases = <LatinReading, int>{};
      match(pronoun, bases);
      for (final entry in bases.entries) {
        final r = entry.key;
        if (r.pos != 'pron' || !r.features.contains('Case=Abl')) continue;
        readings[(form: '${r.form}cum', lemma: r.lemma, pos: r.pos, features: r.features)] =
            entry.value;
      }
    }
  }
  if (_pronounCompound(surface) case (final base, final lemma)) {
    final candidates = <LatinReading, int>{};
    match(base, candidates);
    for (final r in candidates.keys) {
      if (r.pos != 'pron' || (r.lemma != 'qui' && r.lemma != 'quis')) continue;
      if (base == 'quis' && !r.features.contains('Number=Sing')) continue;
      readings[(form: surface, lemma: lemma, pos: 'pron', features: r.features)] = 65;
    }
  }
  // The same cases as is/ea/id, with final m assimilated before -dem.
  if (surface.endsWith('dem') &&
      (surface.startsWith('e') || surface.startsWith('ii') || surface.startsWith('is'))) {
    final base = surface.substring(0, surface.length - 3).replaceFirst(RegExp(r'n$'), 'm');
    final candidates = <LatinReading, int>{};
    match(base, candidates);
    for (final r in candidates.keys) {
      if (r.pos != 'pron' || r.lemma != 'is') continue;
      readings[(form: surface, lemma: 'idem', pos: 'pron', features: r.features)] = 65;
    }
  }
  if (readings.isEmpty) _contractedPerfect(surface, readings, onMatch);
  if (readings.isEmpty) {
    for (final ending in ['que', 'ue', 'ne']) {
      if (surface.endsWith(ending) && surface.length > ending.length + 1) {
        final base = surface.substring(0, surface.length - ending.length);
        match(base, readings);
        if (readings.isEmpty) _contractedPerfect(base, readings, onMatch);
        break;
      }
    }
  }
  // Check rare records last so existing direct, contracted and enclitic
  // readings keep the same candidates and order.
  if (includeRare && readings.isEmpty) {
    match(surface, readings, rare: true);
    if (readings.isEmpty) {
      for (final suffix in const ['que', 'ue', 'ne']) {
        if (surface.endsWith(suffix) && surface.length > suffix.length + 1) {
          match(surface.substring(0, surface.length - suffix.length), readings, rare: true);
          break;
        }
      }
    }
  }
  // At equal frequency, prefer a direct adverb entry (prius) over
  // a neuter comparative (prior). Syntax can still promote the adjective.
  int priority(LatinReading r) {
    final f = r.features;
    // At equal frequency, a possible neuter nominative adjective
    // should not displace the personal noun (e.g. Ægyptium).
    final modifier = r.pos == 'adj' && (r.lemma == 'aegyptius' || r.lemma == 'assyrius');
    return readings[r]! * 10 +
        (modifier ? 5 : 0) +
        (r.pos == 'name' || (surface == 'prius' && r.pos == 'adv' && r.lemma == 'prius')
            ? 0
            : f.contains('Mood=Ind') || f.contains('Case=Nom')
            ? 1
            : f.contains('Case=Voc') || f.contains('Mood=Imp')
            ? 4
            : f.contains('Number=Plur')
            ? 3
            : 2);
  }

  final ordered = readings.keys.toList()..sort((a, b) => priority(a).compareTo(priority(b)));
  // Apply the paradigm after deriving compound lemmas. In particular,
  // idem uses endings from is without inheriting its grammatical person.
  for (var i = 0; i < ordered.length; i++) {
    final r = ordered[i];
    if (r.pos != 'pron') continue;
    final person = latinPronounPerson[r.lemma];
    if (person == null) continue;
    ordered[i] = (
      form: r.form,
      lemma: r.lemma,
      pos: r.pos,
      features: '${r.features}|Person=$person',
    );
  }
  return ordered;
}

// Only lemmas with multiple active infinitives need this secondary index.
// Preserve all possible links when two principal parts coincide.
Map<String, Map<(String, int), List<String>>>? _citationsCache;

Map<String, Map<(String, int), List<String>>> get _citations {
  if (!latin_tables.latinMorphologyLoaded) return const {};
  return _citationsCache ??= _parseCitations();
}

Map<String, Map<(String, int), List<String>>> _parseCitations() {
  final index = <String, Map<(String, int), List<String>>>{};
  for (final row in latin_tables.latinVerbCitationsData.trim().split('\n')) {
    if (row.isEmpty) continue;
    final parts = row.split(' ');
    (index[parts[0]] ??= {})[(parts[1], int.parse(parts[2]))] = parts.sublist(3);
  }
  return index;
}

/// Match an actual occurrence, including enclitics and contracted perfects.
/// An empty result means that the paradigm supplies no distinction.
Set<String> latinVerbAlternatives(String word, String lemma, {String? features}) {
  final index = _citations[lemma];
  final forms = <String>{};
  if (index == null) return forms;
  final constraints = features
      ?.split('|')
      .where(
        (f) =>
            const {
              'Tense',
              'Mood',
              'Person',
              'Voice',
              'Number',
              'Gender',
              'Case',
              'VerbForm',
            }.contains(f.split('=').first) &&
            f != 'VerbForm=Fin',
      )
      .toSet();
  final readings = _readings(word, (reading, stem) {
    if (reading.lemma != lemma ||
        reading.pos != 'verb' ||
        (constraints != null && !reading.features.split('|').toSet().containsAll(constraints))) {
      return;
    }
    final matches = index[(stem.stem, stem.table)];
    if (matches != null) forms.addAll(matches);
  });
  // The supplemental vis, vult and vultis forms have no generated stem
  // callback. They belong to velle, including when followed by -que.
  if (lemma == 'volo' && forms.isEmpty) {
    for (final r in readings) {
      if (r.lemma != lemma ||
          r.pos != 'verb' ||
          (constraints != null && !r.features.split('|').toSet().containsAll(constraints))) {
        continue;
      }
      if (_irregularVerbs[fold(r.form, 'la')]?.contains(r) == true) forms.add('velle');
    }
  }
  // Only an explicit quantity can break a remaining tie. Lēgī and
  // lēgimus belong to the perfect of legere, so restrict the long-e
  // contrast to the present citation form.
  if (forms.length > 1) {
    final marked = word.toLowerCase();
    if (lemma == 'dico') {
      if (marked.startsWith('dīc') || marked.startsWith('di\u0304c')) forms.remove('dicare');
      if (marked.startsWith('dĭc') || marked.startsWith('di\u0306c')) forms.remove('dicere');
    } else if (lemma == 'lego' && fold(word, 'la') == 'lego') {
      if (marked.startsWith('lēg') || marked.startsWith('le\u0304g')) forms.remove('legere');
      if (marked.startsWith('lĕg') || marked.startsWith('le\u0306g')) forms.remove('legare');
    }
  }
  return forms;
}

/// Possible citation forms for a dictionary that indexes Latin verbs
/// by present infinitive. Prefer the active, or passive for deponents.
/// Only use stems and endings from the same WORDS paradigm.
Iterable<String> latinInfinitives(String lemma, {String? word}) sync* {
  final alternatives = word == null ? null : latinVerbAlternatives(word, lemma);
  final key = fold(lemma, 'la');
  if (key.isEmpty || key.length > 48) return;
  if (key.endsWith('et')) {
    final stem = key.substring(0, key.length - 2);
    if (_impersonalStems.contains(stem)) yield '${stem}ere';
  }
  final candidates = <String, int>{};
  for (final initial in {key[0], if (key == 'sum') ' '}) {
    for (final entry
        in _buckets[initial]?.byLemma[key] ??
            _rareBuckets[initial]?.byLemma[key] ??
            const <_Stem>[]) {
      for (final forms in _tables[entry.table].values) {
        for (final (suffix, id) in forms) {
          final label = _labels[id];
          if (label.pos != 'verb' || !label.features.startsWith('Tense=Pres|VerbForm=Inf|')) {
            continue;
          }
          if (label.features.endsWith('Voice=Pass') && !key.endsWith('or')) continue;
          final form = entry.stem + suffix;
          if (alternatives != null && alternatives.isNotEmpty && !alternatives.contains(form)) {
            continue;
          }
          candidates.update(
            form,
            (n) => n < entry.frequency ? n : entry.frequency,
            ifAbsent: () => entry.frequency,
          );
        }
      }
    }
  }
  yield* candidates.keys.toList()..sort((a, b) => candidates[a]!.compareTo(candidates[b]!));
}

/// Preserve the original dictionary-backed active indicative query.
List<LatinVerbReading> latinVerbReadings(String word) => [
  for (final reading in latinReadings(word))
    if (reading.pos == 'verb' && reading.features.contains('Mood=Ind|Voice=Act'))
      (lemma: reading.lemma, form: reading.form, features: reading.features),
];
