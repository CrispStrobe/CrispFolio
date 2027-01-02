import 'package:crisp_language/classical.dart' deferred as shared_latin;

import 'latin_analogy.g.dart' deferred as latin_analogy_lib;
import 'latin_names.dart' show LatinNameEntry;
import 'latin_names.g.dart' deferred as latin_names_lib;
import 'latin_rare.g.dart' deferred as latin_rare_lib;
import 'latin_verbs.g.dart' deferred as latin_verbs_lib;

typedef SharedLatinReading = ({String lemma, String form, String features, String pos});

bool _loaded = false;
Future<void>? _loading;

bool get latinMorphologyLoaded => _loaded;

/// Loads the deferred Latin morphology, name, analogy, and Whitaker WORDS
/// tables on web builds. Safe to call repeatedly; concurrent callers share one
/// load future.
Future<void> ensureLatinMorphologyLoaded() {
  if (_loaded) return Future<void>.value();
  return _loading ??=
      Future.wait([
        shared_latin.loadLibrary(),
        latin_analogy_lib.loadLibrary(),
        latin_names_lib.loadLibrary(),
        latin_rare_lib.loadLibrary(),
        latin_verbs_lib.loadLibrary(),
      ]).then(
        (_) {
          _loaded = true;
        },
        onError: (Object error, StackTrace stack) {
          _loading = null;
          Error.throwWithStackTrace(error, stack);
        },
      );
}

String get latinStemRowsData => _loaded ? latin_verbs_lib.latinStemRows : '';
String get latinRareRowsData => _loaded ? latin_rare_lib.latinRareRows : '';
String get latinLabelsData => _loaded ? latin_verbs_lib.latinLabels : '';
String get latinEndingsData => _loaded ? latin_verbs_lib.latinEndings : '';
String get latinAnalogyRowsData => _loaded ? latin_analogy_lib.latinAnalogyRows : '';
List<LatinNameEntry> get latinNameEntriesData =>
    _loaded ? latin_names_lib.latinNameEntriesTable : const [];
List<(String, String, String)> get latinNameFormsData =>
    _loaded ? latin_names_lib.latinNameFormsTable : const [];

List<SharedLatinReading> sharedLookupLatin(String word) {
  if (!_loaded) return const [];
  return [
    for (final r in shared_latin.lookupLatin(word))
      (lemma: r.lemma, form: r.form, features: r.features, pos: r.pos),
  ];
}

String? sharedAgreementGender(SharedLatinReading reading, Iterable<SharedLatinReading> matching) {
  if (!_loaded) return null;
  shared_latin.Reading adapt(SharedLatinReading r) =>
      shared_latin.Reading(lemma: r.lemma, form: r.form, features: r.features, pos: r.pos);
  return shared_latin.agreementGender(adapt(reading), matching.map(adapt));
}

int? sharedLatinModifierAgreement(
  List<SharedLatinReading> readings,
  List<Iterable<SharedLatinReading>> neighbours,
) {
  if (!_loaded) return null;
  shared_latin.Reading adapt(SharedLatinReading r) =>
      shared_latin.Reading(lemma: r.lemma, form: r.form, features: r.features, pos: r.pos);
  return shared_latin.latinModifierAgreement(
    [for (final r in readings) adapt(r)],
    [for (final group in neighbours) group.map(adapt)],
  );
}

String? sharedGovernedLatinCase(String word) =>
    _loaded ? shared_latin.governedLatinCase(word) : null;

List<String> sharedLatinGenderOptions(SharedLatinReading reading, List<SharedLatinReading> forms) {
  if (!_loaded) return const [];
  shared_latin.Reading adapt(SharedLatinReading r) =>
      shared_latin.Reading(lemma: r.lemma, form: r.form, features: r.features, pos: r.pos);
  return shared_latin.latinGenderOptions(adapt(reading), [for (final f in forms) adapt(f)]);
}

Iterable<String> sharedLatinSpellingVariants(String word) =>
    _loaded ? shared_latin.latinSpellingVariants(word) : const [];

Map<String, Object?> sharedAnalyzeLatinJson(String text) =>
    _loaded ? shared_latin.analyzeLatin(text).toJson() : const {};
