import 'fold.dart';
import 'latin_tables_vm.dart' if (dart.library.js_interop) 'latin_tables_web.dart' as latin_tables;

typedef LatinNameReading = ({String lemma, String form, String features, String pos});

/// Editorial metadata for a lexical name. A lemma identifies a word or
/// spelling in the lexicon. It does not identify a historical person or place.
class LatinNameEntry {
  const LatinNameEntry(
    this.lemma,
    this.source, {
    this.entityClass,
    this.glosses = const {},
    this.articles = const {},
    this.aliases = const [],
    this.paradigms = const [],
    this.genders = const [],
  });

  final String lemma;
  final String? entityClass;
  final Map<String, String> glosses;
  final Map<String, String> articles;
  final List<String> aliases;
  final List<String> paradigms;
  final List<String> genders;
  final String source;
}

typedef LatinNameSource = ({String title, String licence});

const latinNameSources = <String, LatinNameSource>{
  'biblical-review': (
    title: 'Reviewed CrispFolio Vulgate name readings and original glosses',
    licence: 'AGPL-3.0-only',
  ),
  'classical-review': (
    title: 'Reviewed CrispFolio classical name readings and original glosses',
    licence: 'AGPL-3.0-only',
  ),
  'georges': (
    title: 'Georges Latin–German dictionary (1913/1918), article identifiers only',
    licence: 'Public domain',
  ),
};

Map<String, List<LatinNameReading>>? _nameFormsCache;
Map<String, List<LatinNameEntry>>? _nameLemmasCache;

Map<String, List<LatinNameReading>> get _nameForms {
  if (!latin_tables.latinMorphologyLoaded) return const {};
  return _nameFormsCache ??= _indexForms();
}

Map<String, List<LatinNameEntry>> get _nameLemmas {
  if (!latin_tables.latinMorphologyLoaded) return const {};
  return _nameLemmasCache ??= _indexLemmas();
}

Map<String, List<LatinNameReading>> _indexForms() {
  final index = <String, List<LatinNameReading>>{};
  for (final (form, lemma, features) in latin_tables.latinNameFormsData) {
    (index[fold(form, 'la')] ??= []).add((
      form: form,
      lemma: lemma,
      features: features,
      pos: 'name',
    ));
  }
  return index.map((key, readings) => MapEntry(key, List<LatinNameReading>.unmodifiable(readings)));
}

Map<String, List<LatinNameEntry>> _indexLemmas() {
  final entriesData = latin_tables.latinNameEntriesData;
  final index = <String, List<LatinNameEntry>>{};
  for (final entry in entriesData) {
    (index[fold(entry.lemma, 'la')] ??= []).add(entry);
  }
  for (final entry in entriesData) {
    for (final alias in entry.aliases) {
      final entries = index[fold(alias, 'la')] ??= [];
      if (!entries.contains(entry)) entries.add(entry);
    }
  }
  return index.map((key, entries) => MapEntry(key, List<LatinNameEntry>.unmodifiable(entries)));
}

/// Inflection uses case features only where a spelling supports them.
List<LatinNameReading> latinNames(String folded) => _nameForms[folded] ?? const [];

/// Resolve a name lemma or spelling variant. Several lexical records can
/// share the same folded spelling.
List<LatinNameEntry> latinNameEntries(String lemma) => _nameLemmas[fold(lemma, 'la')] ?? const [];

/// Lookup keys for dictionaries using different spellings of a name.
Iterable<String> latinNameDictionaryLemmas(String lemma) sync* {
  final seen = {fold(lemma, 'la')};
  for (final entry in latinNameEntries(lemma)) {
    for (final spelling in [entry.lemma, ...entry.aliases]) {
      if (seen.add(fold(spelling, 'la'))) yield spelling;
    }
  }
}
