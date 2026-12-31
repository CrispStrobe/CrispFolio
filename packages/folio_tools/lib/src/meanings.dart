import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry, catalogue, ubsLanguages;

/// Dictionaries that say which meaning a word has at which place, by the
/// language of the texts. They come from the same place and work alike.
const _dictionaries = {'grc': 'ubs-greek', 'hbo': 'ubs-hebrew'};

final Map<String, CatalogueEntry> _meaningsById = () {
  final wanted = {
    for (final id in _dictionaries.values) ...[
      id,
      for (final lang in ubsLanguages.keys)
        if (lang != 'en') '$id-$lang',
    ],
  };
  final out = <String, CatalogueEntry>{};
  for (final e in catalogue) {
    final id = e.info().id;
    if (wanted.contains(id)) out.putIfAbsent(id, () => e);
  }
  return out;
}();

/// The dictionary that knows what the words of a biblical [text] mean at
/// their place, if there is one, in the first language of [readers] that has it.
CatalogueEntry? meaningsFor(PackInfo text, {List<String> readers = const ['en']}) {
  final id = text.references == 'bible' ? _dictionaries[text.language] : null;
  if (id == null) return null;
  final language = readers.where(ubsLanguages.containsKey).firstOrNull ?? 'en';
  return _meaningsById[language == 'en' ? id : '$id-$language']!;
}

/// The language in which a dictionary or commentary explains things.
String explainsIn(PackInfo info) {
  if (info.id == 'georges' || info.title.contains('with German')) return 'de';
  for (final MapEntry(key: code, value: name) in ubsLanguages.entries) {
    if (info.title.endsWith(', in $name')) return code;
  }
  return info.language == 'de' ? 'de' : 'en';
}

/// [pack] with the layers `sense` and `domain` from [from].
Uint8List addMeanings(Pack pack, Pack from) {
  final (:senses, :domains) = sensesIn(pack, from);
  if (senses.every((s) => s.isEmpty)) {
    throw FormatException('${from.info.title} covers no place in ${pack.info.title}');
  }
  final note = 'Meanings and semantic domains: ${from.info.attribution}';
  final notes = [...pack.info.notes, if (!pack.info.notes.contains(note)) note];
  return (PackBuilder.from(pack, info: pack.info.withNotes(notes))
        ..layer('sense', senses)
        ..layer('domain', domains))
      .build();
}

/// [text] with the layers `sense` and `domain` from [dictionary].
Uint8List withMeanings(Uint8List text, Uint8List dictionary) =>
    addMeanings(Pack.open(text), Pack.open(dictionary));
