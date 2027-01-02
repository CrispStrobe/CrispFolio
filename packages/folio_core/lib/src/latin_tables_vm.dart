import 'package:crisp_language/classical.dart' as shared;

import 'latin_analogy.g.dart';
import 'latin_names.dart' show LatinNameEntry, LatinNameSource;
import 'latin_names.g.dart';
import 'latin_rare.g.dart';
import 'latin_verbs.g.dart';

typedef SharedLatinReading = ({String lemma, String form, String features, String pos});

bool get latinMorphologyLoaded => true;

Future<void> ensureLatinMorphologyLoaded() => Future<void>.value();

String get latinStemRowsData => latinStemRows;
String get latinRareRowsData => latinRareRows;
String get latinLabelsData => latinLabels;
String get latinEndingsData => latinEndings;
String get latinVerbCitationsData => latinVerbCitations;
String get latinAnalogyRowsData => latinAnalogyRows;
Map<String, LatinNameSource> get latinNameSourcesData => latinNameSourcesTable;
List<LatinNameEntry> get latinNameEntriesData => latinNameEntriesTable;
List<(String, String, String)> get latinNameFormsData => latinNameFormsTable;

shared.Reading _toShared(SharedLatinReading r) =>
    shared.Reading(lemma: r.lemma, form: r.form, features: r.features, pos: r.pos);

List<SharedLatinReading> sharedLookupLatin(String word) => [
  for (final r in shared.lookupLatin(word))
    (lemma: r.lemma, form: r.form, features: r.features, pos: r.pos),
];

String? sharedAgreementGender(SharedLatinReading reading, Iterable<SharedLatinReading> matching) =>
    shared.agreementGender(_toShared(reading), matching.map(_toShared));

int? sharedLatinModifierAgreement(
  List<SharedLatinReading> readings,
  List<Iterable<SharedLatinReading>> neighbours,
) => shared.latinModifierAgreement(
  [for (final r in readings) _toShared(r)],
  [for (final group in neighbours) group.map(_toShared)],
);

String? sharedGovernedLatinCase(String word) => shared.governedLatinCase(word);

List<String> sharedLatinGenderOptions(SharedLatinReading reading, List<SharedLatinReading> forms) =>
    shared.latinGenderOptions(_toShared(reading), [for (final f in forms) _toShared(f)]);

Iterable<String> sharedLatinSpellingVariants(String word) => shared.latinSpellingVariants(word);

Map<String, Object?> sharedAnalyzeLatinJson(String text) => shared.analyzeLatin(text).toJson();

typedef LatinLink = ({int? head, String relation, String evidence});

List<LatinLink?> latinDependencies(List<SharedLatinReading?> readings, List<String> after) {
  return shared.latinDependencies([
    for (final r in readings)
      if (r == null)
        null
      else
        shared.Reading(lemma: r.lemma, form: r.form, features: r.features, pos: r.pos),
  ], after);
}

int? sharedCoordinatedObject(
  List<SharedLatinReading> readings,
  String conjunction,
  List<SharedLatinReading> partner,
) {
  return shared.latinCoordinatedObject(
    [
      for (final r in readings)
        shared.Reading(lemma: r.lemma, form: r.form, features: r.features, pos: r.pos),
    ],
    conjunction,
    [
      for (final r in partner)
        shared.Reading(lemma: r.lemma, form: r.form, features: r.features, pos: r.pos),
    ],
  );
}
