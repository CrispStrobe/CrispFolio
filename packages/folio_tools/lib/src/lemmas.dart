import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry, catalogue;

import 'analysis.dart';
import 'library.dart';

/// Stands in the notes of a text whose dictionary forms nobody has checked.
const lemmaNote = 'A program assigned the dictionary forms. Expect one word in ten to be wrong.';

bool _sameLanguage(PackInfo a, PackInfo b) =>
    a.language.split('-').first == b.language.split('-').first;

final Map<String, CatalogueEntry> _formsByLanguage = () {
  final out = <String, CatalogueEntry>{};
  for (final e in catalogue) {
    final i = e.info();
    if (Lemmatizer.isFormList(i)) out.putIfAbsent(i.language.split('-').first, () => e);
  }
  return out;
}();

final Map<String, CatalogueEntry> _inflectionById = () {
  final out = <String, CatalogueEntry>{};
  for (final e in catalogue) {
    final id = e.info().id;
    if (id.startsWith('inflection-')) out.putIfAbsent(id, () => e);
  }
  return out;
}();

/// The list of word forms that can be downloaded for the language of [text].
CatalogueEntry? formsFor(PackInfo text) => _formsByLanguage[text.language.split('-').first];

/// The inflection tables for the language of [text], which know many more
/// forms. They are of use together with what [formsFor] gives.
CatalogueEntry? inflectionFor(PackInfo text) =>
    _inflectionById['inflection-${text.language.split('-').first}'];

/// What is installed to learn dictionary forms from: lists of word forms, and
/// texts that people have analysed. Lists come first.
Future<List<String>> lemmaSources(Library library, PackInfo text) async => [
  for (final lists in [true, false])
    for (final p in library.packs)
      if (p.id != text.id &&
          _sameLanguage(p, text) &&
          Lemmatizer.isFormList(p) == lists &&
          (lists ||
              const {'bible', 'plain'}.contains(p.references) &&
                  !isGuessed(p) &&
                  (await library.open(p.id)).layerNames.contains('lemma')))
        p.id,
];

/// [pack] with a dictionary form for each word, learnt from [sources].
Uint8List addLemmas(Pack pack, Iterable<Pack> sources) {
  final info = pack.info;
  final lemmas = Lemmatizer(info.language, sources, text: pack).run(pack);
  final notes = [...info.notes, if (!info.notes.contains(lemmaNote)) lemmaNote];
  return (PackBuilder.from(pack, info: info.withNotes(notes))..layer('lemma', lemmas)).build();
}

/// [text] with a dictionary form for each word, learnt from [sources].
Uint8List withLemmas(Uint8List text, List<Uint8List> sources) =>
    addLemmas(Pack.open(text), sources.map(Pack.open));
