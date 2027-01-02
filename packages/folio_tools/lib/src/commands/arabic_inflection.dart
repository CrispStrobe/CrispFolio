part of '../commands.dart';

/// A hit is an occurrence of the written form, not a count of the parses
/// attached to it. Keep case ambiguity in the candidate rows.
typedef ArabicFormMatch = ({StudySample sample, List<Json> readings});

/// Search a stored CAMeL layer without substituting a stem or an estimated
/// root. A saved vocalization takes precedence over the unmarked spelling.
Future<List<ArabicFormMatch>> arabicFormMatches(
  Pack pack, {
  required String root,
  String? lemma,
  String? pos,
}) async {
  final layer = pack.layer('camelCandidates');
  if (layer == null || root.isEmpty) return const [];
  final words = pack.layer('text')!;
  final matches = <ArabicFormMatch>[];
  final cache = <int, List<Json>>{};
  for (var t = 0; t < pack.tokenCount; t++) {
    if (t > 0 && t % 256 == 0) await Future<void>.delayed(Duration.zero);
    final id = layer.id(t);
    final candidates = cache.putIfAbsent(
      id,
      () => [
        for (final c in decodeArabicCandidates(layer.terms[id]))
          if (camelRoot(c['root']) == root &&
              (lemma == null || c['lex'] == lemma) &&
              (pos == null || c['pos'] == pos))
            c,
      ],
    );
    if (candidates.isEmpty) continue;
    final form = words.value(t);
    final chosen = AddedMarks.of(pack, t)?.chosen == true ? shownWholeWord(pack, t) : null;
    final readings = [
      for (final c in candidates)
        if (c['diac'] case final String diac
            when chosen == null
                ? compatibleArabicReading(form, diac)
                : sameArabicReading(diac, chosen))
          c,
    ];
    if (readings.isEmpty) continue;
    matches.add((
      sample: (
        token: t,
        form: form,
        ref: pack.refs[pack.passageOf(t)],
        pos: pack.layer('pos')?.value(t) ?? '',
        morph: pack.layer('morph')?.value(t) ?? '',
      ),
      readings: readings,
    ));
  }
  return matches;
}

/// Preserve vowels and word class. A homograph may enter several branches,
/// but syncretic cases of one headword count once per token in that branch.
typedef ArabicHeadword = ({String lemma, String pos});

ArabicHeadword? arabicHeadword(Json reading) {
  final lemma = reading['lex'], pos = reading['pos'];
  if (lemma is! String || lemma.isEmpty || pos is! String || pos.isEmpty) return null;
  return (lemma: compose(lemma), pos: pos);
}

Map<ArabicHeadword, Set<int>> arabicFamilyBranches(Map<int, List<Json>> matches) {
  final members = <ArabicHeadword, Set<int>>{};
  for (final hit in matches.entries) {
    for (final row in hit.value) {
      final key = arabicHeadword(row);
      if (key != null) (members[key] ??= {}).add(hit.key);
    }
  }
  final keys = members.keys.toList()
    ..sort((a, b) {
      final count = members[b]!.length.compareTo(members[a]!.length);
      if (count != 0) return count;
      final lemma = a.lemma.compareTo(b.lemma);
      return lemma == 0 ? a.pos.compareTo(b.pos) : lemma;
    });
  return {for (final key in keys) key: members[key]!};
}

/// Conditional on the root and optional headword. Only count a feature when
/// every surviving parse of this token supplies the same value. Thus a noun
/// with three possible cases can still contribute its unambiguous number.
Map<String, int> arabicFamilyGrammar(Iterable<List<Json>> matches, {ArabicHeadword? headword}) {
  const values = {
    'cas': {'n': 'nominative', 'a': 'accusative', 'g': 'genitive'},
    'num': {'s': 'singular', 'd': 'dual', 'p': 'plural'},
    'asp': {'i': 'imperfective', 'p': 'perfective', 'c': 'imperative'},
    'vox': {'a': 'active', 'p': 'passive'},
    'mod': {'i': 'indicative', 's': 'subjunctive', 'j': 'jussive'},
  };
  final counts = <String, int>{};
  for (final match in matches) {
    final rows = headword == null
        ? match
        : match.where((r) => arabicHeadword(r) == headword).toList();
    if (rows.isEmpty) continue;
    for (final field in values.entries) {
      if (field.key != 'num' && field.key != 'cas' && rows.any((r) => r['pos'] != 'verb')) continue;
      final code = rows.first[field.key];
      // Older CAMeL packs also use mod=i on perfect verbs.
      if (field.key == 'mod' && code == 'i' && rows.any((r) => r['asp'] != 'i')) continue;
      final label = field.value[code];
      if (label != null && rows.every((r) => r[field.key] == code)) {
        counts.update(label, (n) => n + 1, ifAbsent: () => 1);
      }
    }
  }
  return {
    for (final field in values.values)
      for (final label in field.values) label: ?counts[label],
  };
}

/// Merge only *identical* surface forms with identical features. A syncretic
/// form still occupies separate cells when case, person or voice differs.
List<Json> distinctArabicForms(Iterable<Json> readings) {
  final seen = <String>{};
  const keys = [
    'diac',
    'lex',
    'root',
    'pos',
    'asp',
    'per',
    'gen',
    'num',
    'cas',
    'mod',
    'vox',
    'stt',
    'enc0',
  ];
  return [
    for (final c in readings)
      if (seen.add(jsonEncode([for (final k in keys) c[k]]))) c,
  ];
}

/// Independent of ChainBank. A single spelling can have several roots or
/// point to several paradigms. These are candidates, never a contextual parse.
typedef ArabicVerbCandidate = ({
  String root,
  String lemma,
  List<String> past,
  List<String> present,
  List<String> imperative,
  String evidence,
});

List<String> _singularForms(Map<String, String> cells, String slot) {
  final values = cells[slot]?.split('|').first;
  return values == null || values.isEmpty ? const [] : values.split('، ');
}

final _arabicWhitespace = RegExp(r'\s');

Future<void>? _arabicParadigmsLoad;
bool _arabicParadigmsLoaded = false;

/// Loads the deferred Arabic inflection reference table on first use.
Future<void> loadArabicParadigms() async {
  if (_arabicParadigmsLoaded) return;
  await (_arabicParadigmsLoad ??= arabic_paradigms_lib.loadLibrary());
  _arabicParadigmsLoaded = true;
}

/// Async counterpart to [arabicReference] that ensures the deferred paradigm
/// table is loaded before lookup.
Future<ArabicReference?> loadArabicReference(String root, String lemma, String? pos) async {
  if (pos != 'noun' && pos != 'verb') return null;
  if (pos == 'noun' && root == 'حول' && lemma == 'حِيلَة') {
    return arabicReference(root, lemma, pos);
  }
  await loadArabicParadigms();
  return arabicReference(root, lemma, pos);
}

// Lazily index just three principal cells per verb, retaining the original
// keys. Yield while building on web and share one build across lookups.
final _verbParents = _indexPrincipalVerbs();

Future<Map<String, Set<String>>> _indexPrincipalVerbs() async {
  await loadArabicParadigms();
  final result = <String, Set<String>>{};
  var count = 0;
  for (final entry in arabic_paradigms_lib.arabicParadigms.entries) {
    if (!entry.key.endsWith('|verb')) continue;
    for (final slot in const ['p3m', 'i3m', 'c2m']) {
      for (final form in _singularForms(entry.value, slot)) {
        (result[compactLexicalFold('ar', form)] ??= {}).add(entry.key);
      }
    }
    if (++count % 250 == 0) await Future<void>.delayed(Duration.zero);
  }
  return result;
}

Future<List<ArabicVerbCandidate>> arabicVerbCandidates(String word, {bool exact = false}) async {
  if (!isArabicWord(word) || _arabicWhitespace.hasMatch(word)) return const [];
  final query = compose(word);
  final keys = (await _verbParents)[compactLexicalFold('ar', query)];
  if (keys == null) return const [];
  final matches = <ArabicVerbCandidate>[], partial = <ArabicVerbCandidate>[];
  for (final key in keys) {
    final parts = key.split('|');
    final cells = arabic_paradigms_lib.arabicParadigms[key]!;
    final past = _singularForms(cells, 'p3m');
    final present = _singularForms(cells, 'i3m');
    final imperative = _singularForms(cells, 'c2m');
    final forms = [...past, ...present, ...imperative].map(compose).toList();
    final full = forms.contains(query);
    if (!full && (exact || !forms.any((f) => compatibleArabicReading(query, f)))) continue;
    final reference = arabicReference(parts[0], parts[1], 'verb')!;
    (full ? matches : partial).add((
      root: parts[0],
      lemma: parts[1],
      past: past,
      present: present,
      imperative: imperative,
      evidence: reference.evidence,
    ));
  }
  return [...matches, ...partial];
}

/// Rows contain singular, dual and plural in order. An empty string represents
/// a cell for which the source provides no matching form (e.g. first dual).
typedef ArabicReferenceTable = ({String title, Map<String, List<String>> rows});

typedef ArabicReference = ({String evidence, List<ArabicReferenceTable> tables});

const _cases = {'n': 'nominative', 'a': 'accusative', 'g': 'genitive'};
const _persons = {
  '1': '1st person',
  '2m': '2nd person, masculine',
  '2f': '2nd person, feminine',
  '3m': '3rd person, masculine',
  '3f': '3rd person, feminine',
};

/// Exact keys only. Neither an unvocalized spelling nor a shared root is
/// sufficient to choose a weak verb, a broken plural or a case ending.
ArabicReference? arabicReference(String root, String lemma, String? pos) {
  if (pos != 'noun' && pos != 'verb') return null;
  if (pos == 'noun' && root == 'حول' && lemma == 'حِيلَة') {
    // Preserve the independently documented historical plural for this noun.
    return (
      evidence:
          'Lane · حول · حِيلَة · حِيَل\nhttps://www.laneslexicon.com/word/حيلة/n9590\n'
          'حِيلَة + ٌ / ً / ٍ\nحِيلَت + َانِ / َيْنِ\nحِيَل + ٌ / ًا / ٍ',
      tables: const [
        (
          title: 'feminine',
          rows: {
            'nominative': ['حِيلَةٌ', 'حِيلَتَانِ', 'حِيَلٌ'],
            'accusative': ['حِيلَةً', 'حِيلَتَيْنِ', 'حِيَلًا'],
            'genitive': ['حِيلَةٍ', 'حِيلَتَيْنِ', 'حِيَلٍ'],
          },
        ),
      ],
    );
  }
  if (!_arabicParadigmsLoaded) return null;
  final index = arabic_paradigms_lib.arabicParadigms['$root|$lemma|$pos'];
  if (index == null) return null;
  final tables = <ArabicReferenceTable>[];
  void section(String prefix, String label, Map<String, String> labels) {
    final rows = <String, List<String>>{
      for (final entry in labels.entries)
        if (index['$prefix${entry.key}'] case final values?) entry.value: values.split('|'),
    };
    if (rows.isNotEmpty) tables.add((title: label, rows: rows));
  }

  if (pos == 'noun') {
    section('m', 'masculine', _cases);
    section('f', 'feminine', _cases);
    section('', 'noun', _cases);
  } else {
    section('p', 'perfective', _persons);
    section('i', 'imperfective, indicative', _persons);
    section('c', 'imperative', _persons);
  }
  if (tables.isEmpty) return null;
  return (
    evidence:
        'CAMeL Morph MSA 1.0 © 2024 New York University Abu Dhabi · CC BY 4.0\n'
        'https://creativecommons.org/licenses/by/4.0/\n'
        'https://github.com/CAMeL-Lab/camel_morph\n'
        'CrispEmbed · generate → analyze · backoff=0\n'
        'https://github.com/crispstrobe/CrispEmbed/tree/f0173394c52fe3aaac7a300f7ad9f0e0c7c03214\n'
        'lex=$lemma · root=$root · pos=$pos · prc*=0 · enc*=0\n'
        '${pos == 'noun' ? 'stt=i · cas=n,a,g' : 'vox=a · asp=p,i,c · i,c: mod=i'} · num=s,d,p\n'
        'https://huggingface.co/cstr/camel-morph-msa-v1.0/tree/${arabic_paradigms_lib.arabicMorphRevision}/proofing-bin\n'
        'SHA-256 ${arabic_paradigms_lib.arabicMorphDigest}',
    tables: tables,
  );
}

/// Return only a single unambiguous table. Use [arabicReference] to choose
/// among separately inflected genders of a shared headword.
List<List<String>> arabicReferenceNoun(String root, String lemma, String? pos, {String? gender}) {
  if (pos != 'noun') return const [];
  final tables = arabicReference(root, lemma, pos)?.tables;
  if (tables == null) return const [];
  final matching = tables.where((t) => gender == null || gender == t.title);
  if (matching.length != 1) return const [];
  return matching.single.rows.values.toList();
}
