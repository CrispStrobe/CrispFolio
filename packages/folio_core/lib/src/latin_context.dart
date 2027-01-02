import 'fold.dart';
import 'latin_acrostic.dart';
import 'latin_case_model.g.dart';
import 'latin_tables_vm.dart' if (dart.library.js_interop) 'latin_tables_web.dart' as latin_tables;
import 'latin_verbs.dart';
import 'pack.dart';
import 'universal.dart';

// Look up sorted terms once, without scanning the text of the edition. A
// single sea reference is weak evidence in biblical or biographical prose.
final _seaVocabulary = Expando<bool>();

bool _hasSeaVocabulary(Layer words) => _seaVocabulary[words] ??= () {
  final terms = words.terms;
  bool has(String word) {
    final i = terms.lowerBound(word);
    return i < terms.length && terms[i] == word;
  }

  if (!has('mare') || !has('maris')) return false;
  if (const ['Mariam', 'mariam', 'Mariæ', 'mariæ', 'Mariae', 'mariae'].any(has)) return false;
  const nautical = ['pelagus', 'fretum', 'puppis', 'litora', 'portus', 'fluctus'];
  return nautical.where(has).take(2).length == 2;
}();

/// A possible agreement for one reading, kept separate from lexical features.
/// With a syntax prediction, [head] is the aligned noun token in the pack.
/// Pass -1 to abstain when the model gives no usable modifier attachment.
({String gender, int noun})? latinGenderHint(
  Pack pack,
  int token,
  LatinReading reading, {
  int? head,
}) {
  final tags = reading.features.split('|');
  if (reading.pos != 'adj' && !tags.contains('VerbForm=Part')) return null;
  final gender = tags.where((t) => t.startsWith('Gender=')).firstOrNull;
  if (gender != null && gender != 'Gender=Com') return null;
  final grammaticalCase = tags.where((t) => t.startsWith('Case=')).firstOrNull;
  final number = tags.where((t) => t.startsWith('Number=')).firstOrNull;
  if (grammaticalCase == null || number == null) return null;
  final passage = pack.passageOf(token);
  final words = pack.layer('text')!, after = pack.layer('after')!;
  ({String gender, int noun})? hint;
  for (final n in [token - 1, token + 1]) {
    if (head != null && head != n) continue;
    if (n < pack.start(passage) || n >= pack.end(passage)) continue;
    if (after.value(n < token ? n : token).trim().isNotEmpty) continue;
    final candidates = latinReadings(words.value(n));
    // Offline, require a noun even before considering the adjective.
    if (head == null && candidates.firstOrNull?.pos != 'noun') continue;
    final matching = candidates.where((noun) {
      final features = noun.features.split('|');
      return noun.pos == 'noun' && features.contains(grammaticalCase) && features.contains(number);
    });
    if (matching.isEmpty) continue;
    final value = latin_tables.sharedAgreementGender(reading, matching);
    if (value == null || hint != null) return null;
    hint = (gender: 'Gender=$value', noun: n);
  }
  return hint;
}

/// Phrase cues stay inside a passage. For lowercase maria only, the
/// edition vocabulary can break a tie. Standalone lookup stays unchanged.
List<LatinReading> latinReadingsAt(
  Pack pack,
  int token, {
  bool contextModel = true,
  bool learned = true,
}) {
  final prior = _localReadings(pack, token);
  if (!contextModel || prior.length < 2) return prior;
  final first = prior.first;
  if ((!const {'noun', 'name', 'adj', 'pron'}.contains(first.pos) &&
          !first.features.contains('VerbForm=Part')) ||
      !first.features.contains('Case=')) {
    return prior;
  }
  final p = pack.passageOf(token);
  final words = pack.layer('text')!, after = pack.layer('after')!;
  String previous(int n, {bool comma = false}) {
    if (token - n < pack.start(p)) return '';
    final gap = after.value(token - n).trim();
    if (gap.isNotEmpty && !(comma && gap == ',')) return '';
    return fold(words.value(token - n), 'la');
  }

  final before = previous(1);
  final address = previous(1, comma: true);
  String? target;
  if (first.pos == 'name' && prior.any((r) => r.features.contains('Case=Voc'))) {
    // A second-person imperative or a greeting can address any name.
    final command = address == 'me' && const {'post', 'retro'}.contains(previous(2))
        ? previous(3)
        : address;
    if (const {'o', 'aue', 'salue', 'uade'}.contains(command) ||
        (command.isNotEmpty &&
            latinReadings(
              command,
            ).any((r) => r.features.contains('Mood=Imp|') && r.features.contains('Person=2')))) {
      target = 'Voc';
    }
  }
  target ??= latinGovernedCase(before);
  if (target == null &&
      first.pos == 'noun' &&
      first.features.contains('Gender=Neut') &&
      token + 2 < pack.end(p) &&
      after.value(token).trim().isEmpty &&
      after.value(token + 1).trim().isEmpty &&
      !pack.hasLayer('relation') &&
      !pack.hasLayer('morph')) {
    final match = latin_tables.sharedCoordinatedObject(
      prior,
      fold(words.value(token + 1), 'la'),
      latinStudyReadings(words.value(token + 2)),
    );
    if (match != null) {
      return [prior[match], ...prior.take(match), ...prior.skip(match + 1)];
    }
  }
  if (target == null && (first.pos == 'adj' || first.features.contains('VerbForm=Part'))) {
    final match = latin_tables.sharedLatinModifierAgreement(prior, [
      for (final n in [token - 1, token + 1])
        if (n >= pack.start(p) &&
            n < pack.end(p) &&
            after.value(n < token ? n : token).trim().isEmpty)
          latinStudyReadings(words.value(n)),
    ]);
    if (match != null && match > 0) {
      return [prior[match], ...prior.take(match), ...prior.skip(match + 1)];
    }
  }
  // Only rank within the first lexical entry. A learned association must
  // never select a different sense, invent a reading or erase an alternative.
  final evidence = latinCaseModel[before];
  if (learned &&
      target == null &&
      evidence != null &&
      evidence.$3 >= 20 &&
      evidence.$2 * 10 >= 9 * evidence.$3 &&
      first.pos == 'noun') {
    target = evidence.$1;
  }
  if (target == null || first.features.startsWith('Case=$target|')) return prior;
  bool matches(LatinReading r) =>
      r.lemma == first.lemma && r.pos == first.pos && r.features.startsWith('Case=$target|');
  if (!prior.any(matches)) return prior;
  return [...prior.where(matches), ...prior.where((r) => !matches(r))];
}

String? latinGovernedCase(String word) => latin_tables.sharedGovernedLatinCase(word);

/// Preserve established edition ranking until there is corpus parity.
List<LatinReading> latinStudyReadingsAt(Pack pack, int token) {
  final prior = latinReadingsAt(pack, token);
  return prior.isEmpty ? _sharedForms(pack.layer('text')!.value(token)) : prior;
}

List<LatinReading> latinStudyReadings(String word) {
  final prior = latinReadings(word);
  return prior.isEmpty ? _sharedForms(word) : prior;
}

/// Additional possibilities for word study. Do not feed gender alternatives
/// back into ranking, dictionary lookup, or a user's saved choice.
Map<LatinReading, List<String>> latinStudyGenders(String word, List<LatinReading> readings) {
  late final forms = latin_tables.sharedLookupLatin(word);
  final result = <LatinReading, List<String>>{};
  for (final r in readings) {
    if (!r.features.contains('Case=') ||
        (r.features.contains('Gender=') && !r.features.contains('Gender=Com'))) {
      continue;
    }
    final options = latin_tables.sharedLatinGenderOptions(r, forms);
    if (options.length > 1) result[r] = options;
  }
  return result;
}

/// Additional dictionary analyses for explicit inspection only. Keep the
/// reader's ordered list, contextual ranking and macron choices unchanged.
/// Compare each full bundle separately, including the displayed gender options.
List<LatinReading> latinStudyAlternatives(
  String word,
  List<LatinReading> readings,
  Map<LatinReading, List<String>> genders,
) {
  if (readings.isEmpty) return const [];
  final existing = <(String, String), List<Set<String>>>{};
  void remember(LatinReading r, String features) {
    final key = (fold(r.lemma, 'la'), r.pos);
    (existing[key] ??= []).add(features.split('|').toSet());
  }

  for (final r in readings) {
    remember(r, r.features);
    for (final g in genders[r] ?? const <String>[]) {
      remember(r, latinWithGender(r, g));
    }
  }
  final extra = <LatinReading>[];
  for (final r in _sharedForms(word)) {
    if (r.features.isEmpty) continue;
    final key = (fold(r.lemma, 'la'), r.pos);
    // Do not duplicate readings solely to show optional subclass tags.
    final required = r.features
        .split('|')
        .where(
          (tag) => tag != 'VerbForm=Fin' && tag != 'Degree=Pos' && !tag.startsWith('PronType='),
        )
        .toSet();
    if (existing[key]?.any((tags) => tags.containsAll(required)) ?? false) continue;
    extra.add(r);
    remember(r, r.features);
  }
  return extra;
}

String latinWithGender(LatinReading r, String gender) => [
  for (final tag in r.features.split('|'))
    if (!tag.startsWith('Gender=')) tag,
  'Gender=$gender',
].join('|');

List<LatinReading> _sharedForms(String word) => latin_tables.sharedLookupLatin(word);

List<LatinReading> _localReadings(Pack pack, int token) {
  final readings = _phraseReadings(pack, token);
  if (readings.length < 2) return readings;
  final first = readings.first;
  if (first.pos != 'noun' || first.features != 'Case=Nom|Number=Plur|Gender=Neut') {
    return readings;
  }
  final acc = readings.indexWhere(
    (r) =>
        r.lemma == first.lemma &&
        r.pos == 'noun' &&
        r.features == 'Case=Acc|Number=Plur|Gender=Neut',
  );
  if (acc < 0 || !_pluralObject(pack, token)) return readings;
  return [readings[acc], ...readings.take(acc), ...readings.skip(acc + 1)];
}

// A neuter plural has the same spelling in the nominative and accusative.
// Use agreement only to break that tie, never to change the lemma or POS.
bool _pluralObject(Pack pack, int token) {
  final passage = pack.passageOf(token);
  final words = pack.layer('text')!, after = pack.layer('after')!;
  bool joined(int left) =>
      left >= pack.start(passage) &&
      left + 1 < pack.end(passage) &&
      after.value(left).trim().isEmpty;
  String at(int i) => fold(words.value(i), 'la');
  final before = joined(token - 1) ? at(token - 1) : '';
  final next = joined(token) ? at(token + 1) : '';
  const prepositions = {
    'ad',
    'ante',
    'apud',
    'circa',
    'contra',
    'extra',
    'inter',
    'intra',
    'ob',
    'per',
    'post',
    'praeter',
    'propter',
    'trans',
    'ultra',
  };
  // Ultra also means “any further”, as in non essent ultra remedia.
  // A plural copula immediately before it leaves the subject reading open.
  if (before == 'ultra' &&
      joined(token - 2) &&
      latinReadings(
        at(token - 2),
      ).any((r) => r.lemma == 'sum' && r.features.contains('Person=3|Number=Plur'))) {
    return false;
  }
  if (prepositions.contains(before)) return true;

  // Allow one agreeing modifier between a preposition and its noun.
  final left = before.isEmpty ? const <LatinReading>[] : latinReadings(before);
  if (joined(token - 2) &&
      prepositions.contains(at(token - 2)) &&
      left.any(
        (r) =>
            (r.pos == 'adj' || r.pos == 'pron') &&
            r.features.contains('Case=Acc|Number=Plur|Gender=Neut'),
      )) {
    return true;
  }

  // A finite first or second person verb, or a singular verb, cannot
  // normally take this noun as its subject. Abstain on ambiguous verbs,
  // copulas, passive forms and competing plural predicates.
  final right = next.isEmpty ? const <LatinReading>[] : latinReadings(next);
  bool finite(LatinReading r) => r.pos == 'verb' && r.features.contains('Person=');
  bool predicate(LatinReading r) => finite(r) && r.features.contains('Person=3|Number=Plur');
  bool active(List<LatinReading> forms) {
    // An infinitive in -re can coincide with a second-person passive.
    // Neither reading takes a third-person plural subject.
    final infinitive = forms.any((r) => r.features.contains('VerbForm=Inf|Voice=Act'));
    return forms.isNotEmpty &&
        forms.every((r) {
          if (r.pos != 'verb' ||
              const {'sum', 'possum', 'fio', 'adsum', 'absum'}.contains(r.lemma)) {
            return false;
          }
          if (!r.features.contains('Voice=Act')) {
            return infinitive && r.features.contains('Voice=Pass|Person=2|Number=Sing');
          }
          // A singular present participle can also govern an object,
          // but cannot itself modify the plural noun. A genitive can
          // instead introduce a possessor (signa resurgentis Imperii).
          return finite(r) ||
              r.features.contains('VerbForm=Inf') ||
              (r.features.contains('VerbForm=Part|Tense=Pres') &&
                  !r.features.startsWith('Case=Gen|') &&
                  r.features.contains('Number=Sing'));
        });
  }

  // Verse can put the subject at the boundary between two clauses.
  // Check both sides. A plural modal can follow the infinitive in
  // phrases like fata subire volunt.
  bool competing(int step) {
    var agreement = false;
    for (var distance = 1; distance <= (step > 0 ? 5 : 3); distance++) {
      final i = token + step * distance;
      if (!joined(step > 0 ? i - 1 : i)) break;
      final neighbour = at(i);
      if (const {'.', ',', ';', ':', '!', '?', '—'}.contains(neighbour)) break;
      if (distance > 3 && !agreement) break;
      final forms = distance == 1 ? (step > 0 ? right : left) : latinReadings(neighbour);
      if (distance <= 3) {
        if (forms.any(predicate)) return true;
        // An agreeing adjective can introduce an extended predicate,
        // as in podia ... alta ... fabricentur.
        if (step > 0 &&
            forms.any(
              (r) => r.pos == 'adj' && r.features.startsWith('Case=Nom|Number=Plur|Gender=Neut'),
            )) {
          agreement = true;
        }
      } else {
        if (forms.any(
          (r) =>
              predicate(r) &&
              (r.features.contains('Voice=Pass') ||
                  (at(i - 1) == 'esse' && const {'debeo', 'possum'}.contains(r.lemma))),
        )) {
          return true;
        }
      }
    }
    return false;
  }

  return (active(left) || active(right)) && !competing(-1) && !competing(1);
}

List<LatinReading> _phraseReadings(Pack pack, int token) {
  final words = pack.layer('text')!;
  final word = words.value(token);
  final readings = latinReadings(word);
  final key = fold(word, 'la');
  if (isLatinAcrostic(pack, token, key)) {
    return [(form: word, lemma: word, pos: 'letter', features: '')];
  }
  if (key.startsWith('creatur') && readings.any((r) => r.lemma == 'creatura')) {
    // All 378 ambiguous tokens in the five surveyed Latin UD treebanks
    // are nouns. Keep the participle available, including for model ranking.
    final previous =
        token > pack.start(pack.passageOf(token)) &&
            pack.layer('after')!.value(token - 1).trim().isEmpty
        ? fold(words.value(token - 1), 'la')
        : '';
    final preferredCase = switch (key) {
      'creatura'
          when const {'a', 'ab', 'de', 'ex', 'e', 'cum', 'sine', 'in', 'pro'}.contains(previous) =>
        'Abl',
      'creaturae' when const {'omnes', 'aliae', 'ipsae', 'hae', 'uniuersae'}.contains(previous) =>
        'Nom',
      'creaturae' when const {'omni', 'nulli', 'alicui', 'rationali'}.contains(previous) => 'Dat',
      'creaturae' => 'Gen',
      _ => null,
    };
    bool preferred(LatinReading r) =>
        r.lemma == 'creatura' &&
        (preferredCase == null || r.features.startsWith('Case=$preferredCase|'));
    return [
      ...readings.where(preferred),
      ...readings.where((r) => r.lemma == 'creatura' && !preferred(r)),
      ...readings.where((r) => r.lemma != 'creatura'),
    ];
  }
  if (key == 'libanus') {
    // Sirach 24:21 and 39:18 capitalize the incense as well as the mountain.
    final passage = pack.passageOf(token);
    final after = pack.layer('after')!;
    bool joined(int i) => after.value(i).trim().isEmpty;
    if (token > pack.start(passage) &&
        token + 2 < pack.end(passage) &&
        joined(token - 1) &&
        joined(token) &&
        joined(token + 1) &&
        fold(words.value(token - 1), 'la') == 'quasi') {
      final next = fold(words.value(token + 1), 'la');
      final last = fold(words.value(token + 2), 'la');
      if ((next == 'non' && last == 'incisus') || (next == 'odorem' && last == 'suauitatis')) {
        return [
          ...readings.where((r) => r.pos == 'noun'),
          ...readings.where((r) => r.pos != 'noun'),
        ];
      }
    }
    return readings;
  }
  if (key == 'leui' ||
      key.startsWith('aegypti') ||
      key.startsWith('assyri') ||
      key.startsWith('chaldae') ||
      key.startsWith('iudae')) {
    final passage = pack.passageOf(token);
    final after = pack.layer('after')!;
    final before = token > pack.start(passage) && after.value(token - 1).trim().isEmpty
        ? fold(words.value(token - 1), 'la')
        : '';
    bool preferred(LatinReading r) {
      if (key == 'leui') {
        if (const {'tribu', 'filii', 'filios', 'filiorum'}.contains(before)) return r.pos == 'name';
        return token + 1 < pack.end(passage) &&
            after.value(token).trim().isEmpty &&
            fold(words.value(token + 1), 'la') == 'motu' &&
            r.pos == 'adj' &&
            r.features.contains('Case=Abl');
      }
      // Exodus 2:11 virum ægyptium, beside Ægyptium alone in 2:12.
      final grammar = switch (before) {
        'uir' => 'Case=Nom|Number=Sing',
        'uirum' => 'Case=Acc|Number=Sing',
        'uiros' => 'Case=Acc|Number=Plur',
        _ => null,
      };
      return grammar != null &&
          r.pos == 'adj' &&
          r.features.contains(grammar) &&
          r.features.contains('Gender=Masc');
    }

    if (readings.any(preferred)) {
      return [...readings.where(preferred), ...readings.where((r) => !preferred(r))];
    }
    return readings;
  }
  if (key == 'satana' || key == 'antiochia' || key == 'antiochiae') {
    final passage = pack.passageOf(token);
    final after = pack.layer('after')!;
    String at(int offset, {bool comma = false}) {
      final i = token + offset;
      if (i < pack.start(passage) || i >= pack.end(passage)) return '';
      final separator = after.value(offset < 0 ? i : i - 1).trim();
      if (separator.isNotEmpty && !(comma && separator == ',')) return '';
      return fold(words.value(i), 'la');
    }

    final before = at(-1);
    // Vade, Satana and Satana, ... es both address the listener.
    // A preposition instead keeps the default ablative in a Satana.
    final address = at(-1, comma: true);
    final preferred = switch (key) {
      'satana'
          when address == 'uade' ||
              (address == 'me' && const {'post', 'retro'}.contains(at(-2)) && at(-3) == 'uade') ||
              (token == pack.start(passage) && at(1, comma: true).isNotEmpty && at(2) == 'es') =>
        'Voc',
      'antiochia'
          when const {'a', 'ab', 'de', 'ex', 'e', 'in'}.contains(before) ||
              (const {'oppido', 'urbe', 'ciuitate'}.contains(before) &&
                  const {'a', 'ab', 'de', 'ex', 'e', 'in'}.contains(at(-2))) =>
        'Abl',
      'antiochiae' when const {'erat', 'sunt', 'demorabantur', 'continens'}.contains(before) =>
        'Loc',
      _ => null,
    };
    if (preferred != null) {
      bool matches(LatinReading r) => r.pos == 'name' && r.features.startsWith('Case=$preferred|');
      return [...readings.where(matches), ...readings.where((r) => !matches(r))];
    }
  }
  if (key == 'maria') {
    // Genesis 1:10 capitalizes Maria (seas). Require local evidence
    // for the neuter plural, even when the edition uses lower case.
    final passage = pack.passageOf(token);
    final after = pack.layer('after')!;
    bool adjacent(int i) =>
        i >= pack.start(passage) && i + 1 < pack.end(passage) && after.value(i).trim().isEmpty;
    String at(int i) => fold(words.value(i), 'la');
    final before = adjacent(token - 1) ? at(token - 1) : '';
    final next = adjacent(token) ? at(token + 1) : '';
    final prior = before.isNotEmpty && adjacent(token - 2) ? at(token - 2) : '';
    final address =
        token >= pack.start(passage) + 2 &&
        const {'', ','}.contains(after.value(token - 1).trim()) &&
        at(token - 1) == 'timeas' &&
        adjacent(token - 2) &&
        at(token - 2) == 'ne';
    final nameCase = switch (before) {
      'o' || 'aue' || 'salue' => 'Voc',
      _ when address => 'Voc',
      'a' || 'ab' || 'de' || 'ex' || 'e' || 'cum' || 'sine' || 'pro' => 'Abl',
      'uirgine' when const {'a', 'ab', 'de', 'ex', 'e', 'cum'}.contains(prior) => 'Abl',
      _ when next == 'matre' => 'Abl',
      _ => null,
    };
    if (nameCase != null) {
      bool matches(LatinReading r) =>
          r.lemma == 'Maria' && r.features.startsWith('Case=$nameCase|');
      return [...readings.where(matches), ...readings.where((r) => !matches(r))];
    }

    // A plural subject can sail the seas. In "Maria navigat" the
    // singular verb can instead describe what Mary is doing.
    final sailing =
        !const {'et', 'atque', 'ac'}.contains(before) &&
        next.startsWith('nauig') &&
        latinReadings(next).any(
          (r) =>
              r.lemma == 'navigo' &&
              r.features.contains('Person=') &&
              r.features.contains('Number=Plur'),
        );
    final sailors =
        before == 'qui' &&
        next == 'operantur' &&
        (prior == 'nautae' || (prior == 'et' && adjacent(token - 3) && at(token - 3) == 'nautae'));
    final accusative =
        sailing ||
        sailors ||
        const {'inter', 'super', 'transite', 'per'}.contains(before) ||
        (before == 'appellauit' && prior == 'aquarum');
    // A list can resume a plural antecedent with "in them", as in
    // Neh 9:6. A comma and et alone also occur with the personal name.
    bool coordinatedPlural() {
      if (token + 2 >= pack.end(passage) ||
          !const {'', ','}.contains(after.value(token).trim()) ||
          !const {'et', 'atque'}.contains(at(token + 1)) ||
          !adjacent(token + 1)) {
        return false;
      }
      if (at(token + 2) == 'flumina') return true;
      return const {'omnia', 'uniuersa', 'cuncta'}.contains(at(token + 2)) &&
          adjacent(token + 2) &&
          at(token + 3) == 'quae' &&
          adjacent(token + 3) &&
          at(token + 4) == 'in' &&
          adjacent(token + 4) &&
          const {'eis', 'iis', 'illis', 'ipsis'}.contains(at(token + 5));
    }

    final nominative =
        adjacent(token) &&
        at(token + 1) == 'congregata' &&
        adjacent(token + 1) &&
        at(token + 2) == 'sunt';
    // Inflected forms of mare and nautical vocabulary elsewhere in a
    // poem can support the lemma, never a case. Protect coordinated names
    // and nearby personal titles even in editions printed in lower case.
    bool seaVocabulary() {
      if (word != 'maria' || !_hasSeaVocabulary(words)) return false;
      const personal = {
        'magdalene',
        'magdalena',
        'uirgo',
        'mater',
        'soror',
        'sancta',
        'beata',
        'domina',
        'frater',
        'fratres',
        'filia',
        'uxor',
        'martha',
        'ioseph',
      };
      if (personal.contains(before) ||
          personal.contains(next) ||
          next.startsWith('nauig') ||
          const {'dixit', 'ait', 'inquit', 'respondit'}.contains(next)) {
        return false;
      }
      const links = {'et', 'atque', 'ac'};
      bool name(String form) => latinReadings(form).any((r) => r.pos == 'name');
      if (links.contains(before) && (prior.isEmpty || name(prior))) return false;
      if (adjacent(token + 1) &&
          const {'', ','}.contains(after.value(token).trim()) &&
          links.contains(at(token + 1))) {
        final other = at(token + 2);
        if (personal.contains(other) || name(other)) return false;
      }
      return true;
    }

    if (!accusative &&
        !nominative &&
        !const {'uasta', 'tot'}.contains(before) &&
        !coordinatedPlural() &&
        !seaVocabulary()) {
      return readings;
    }
    // Coordination alone identifies the plural, without settling its case.
    bool preferred(LatinReading r) =>
        r.lemma == 'mare' &&
        (accusative
            ? r.features.startsWith('Case=Acc')
            : !nominative || r.features.startsWith('Case=Nom'));
    return [
      ...readings.where(preferred),
      ...readings.where((r) => r.lemma == 'mare' && !preferred(r)),
      ...readings.where((r) => r.lemma != 'mare'),
    ];
  }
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
    return latinGovernedCase(fold(child['text'] as String, 'la'));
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

// Restrict the comparison to competing finite readings. Cum and si can
// also introduce indicatives, so only use them to break the specific
// imperfect-subjunctive / future-indicative tie.
Set<LatinReading> _clauseMood(List<LatinReading> readings, List<_Token> tokens, int index) {
  if (tokens[index]['pos'] != 'VERB') return const {};
  final finite = readings.where((r) => r.pos == 'verb' && r.features.contains('Mood=')).toList();
  if (!finite.any((r) => r.features.contains('Mood=Sub')) ||
      !finite.any((r) => r.features.contains('Mood=Ind'))) {
    return const {};
  }
  final markers = [
    for (final (i, t) in tokens.indexed)
      if (i < index &&
          t['head'] == index &&
          t['pos'] == 'SCONJ' &&
          const {'mark', 'other'}.contains(_relation(t)))
        i,
  ];
  if (markers.length != 1) return const {};
  final at = markers.single;
  final marker = fold(tokens[at]['text'] as String? ?? '', 'la');
  if (marker == 'ne') {
    // UD can split nec and neque into ne + c or ne + que. Neither
    // conjunction is evidence for the subjunctive.
    final next = fold(tokens[at + 1]['text'] as String? ?? '', 'la');
    if (next == 'c' || next == 'que') return const {};
    return finite.where((r) => r.features.contains('Mood=Sub')).toSet();
  }
  if (!const {'cum', 'si', 'nisi'}.contains(marker) ||
      !finite.any((r) => r.features.contains('Tense=Fut|Mood=Ind'))) {
    return const {};
  }
  return finite.where((r) => r.features.contains('Tense=Imp|Mood=Sub')).toSet();
}

// The compact model sometimes reverses the modal and its infinitive,
// treating vis (you want) as the subject noun vis (force). Avoid demoting
// the lexical verb if the governor cannot agree with a third-person noun.
// Forms like procurare also admit second-person passive readings.
bool _modalVis(List<LatinReading> readings, List<_Token> tokens, int index) {
  final token = tokens[index];
  final head = token['head'];
  if (token['pos'] != 'NOUN' ||
      _relation(token) != 'nsubj' ||
      fold(token['text'] as String? ?? '', 'la') != 'uis' ||
      head is! int ||
      head < 0 ||
      head >= tokens.length ||
      head == index ||
      tokens[head]['pos'] != 'VERB' ||
      !readings.any((r) => r.pos == 'verb' && r.lemma == 'volo')) {
    return false;
  }
  if (tokens.any(
    (t) => t['head'] == index && const {'amod', 'det', 'nmod'}.contains(_relation(t)),
  )) {
    return false;
  }
  final governor = latinReadings(tokens[head]['text'] as String? ?? '');
  return governor.any((r) => r.features.contains('VerbForm=Inf')) &&
      !governor.any((r) => r.features.contains('Mood=') && !r.features.contains('Person=2'));
}

// In an initial question like Legesne ...?, the enclitic can attach to
// either a noun or a verb. Only favor a second-person predicate when the
// parser takes it as the root with no nominal dependents.
Set<LatinReading> _questionVerbs(List<LatinReading> readings, List<_Token> tokens, int index) {
  if (index != 0 ||
      tokens.first['pos'] != 'NOUN' ||
      _relation(tokens.first) != 'root' ||
      !tokens.any((t) => t['text'] == '?') ||
      tokens.any(
        (t) => t['head'] == index && const {'case', 'amod', 'det', 'nmod'}.contains(_relation(t)),
      )) {
    return const {};
  }
  final word = fold(tokens.first['text'] as String? ?? '', 'la');
  if (!word.endsWith('ne') || word.length <= 2) return const {};
  final stem = latinReadings(word.substring(0, word.length - 2));
  return readings
      .where(
        (r) =>
            r.pos == 'verb' &&
            r.features.contains('Person=2') &&
            stem.any((s) => s.lemma == r.lemma && s.features == r.features),
      )
      .toSet();
}

/// Soft evidence only. Keep all candidates, preserving lexical order on ties.
/// Returns the original list when syntax is skipped.
/// The caller matches the occurrence to a complete model token by byte range.
List<LatinReading> rankLatinReadings(
  List<LatinReading> readings,
  List<Map<String, Object?>> tokens,
  int index,
) {
  if (readings.length < 2 || index < 0 || index >= tokens.length) return readings;
  final token = tokens[index];
  // The distilled model tags even the seas in Gen 1:10 as PROPN.
  // Only a local phrase cue puts mare ahead of the default name.
  if (token['pos'] == 'PROPN' &&
      readings.first.lemma == 'mare' &&
      fold(token['text'] as String? ?? '', 'la') == 'maria') {
    return readings;
  }
  final questions = _questionVerbs(readings, tokens, index);
  final pos = _modalVis(readings, tokens, index) ? 'VERB' : token['pos'] as String? ?? '';
  final modalInfinitive =
      pos == 'VERB' &&
      readings.any((r) => r.features.contains('VerbForm=Inf')) &&
      tokens.indexed.any(
        (e) =>
            e.$2['head'] == index &&
            e.$2['pos'] == 'NOUN' &&
            fold(e.$2['text'] as String? ?? '', 'la') == 'uis' &&
            _modalVis(latinReadings('vis'), tokens, e.$1),
      );
  final relation = _relation(token);
  final expected = _case(tokens, index);
  // The model usually labels Lebanon NOUN and calls the incense ADJ
  // in Sirach. Keep the sense order and only refine case (de Libano).
  // Likewise a bare NOUN cannot identify Baal as a deity.
  if (readings.first.lemma == 'Baal') return readings;
  if (const {'Libanus', 'libanus'}.contains(readings.first.lemma)) {
    if (expected == null || !readings.any((r) => r.features.startsWith('Case=$expected|'))) {
      return readings;
    }
    final preferred = readings.first.pos;
    bool matches(LatinReading r) => r.pos == preferred && r.features.startsWith('Case=$expected|');
    if (matches(readings.first)) return readings;
    return [...readings.where(matches), ...readings.where((r) => !matches(r))];
  }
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
  final mood = _clauseMood(readings, tokens, index);
  int score(LatinReading r) {
    final features = r.features.split('|');
    return (questions.contains(r) ? 32 : 0) +
        (_compatible(r, pos) ? 16 : 0) +
        (expected != null && features.contains('Case=$expected') ? 8 : 0) +
        (pos == 'AUX' && r.lemma == 'sum' ? 4 : 0) +
        (modified.contains(r) ? 2 : 0) +
        (mood.contains(r) ? 2 : 0) +
        (modalInfinitive && features.contains('VerbForm=Inf') ? 2 : 0) +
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
