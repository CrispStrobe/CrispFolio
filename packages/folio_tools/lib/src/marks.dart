import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Below this share a reading is doubtful. On works like those learnt from,
/// more than 96 of 100 words above it were right.
const sureShare = 0.9;

/// The most words to learn from. More hardly helps, and takes time and memory.
const _enough = 3000000;

final _markers = Expando<Map<String, (Marker, List<PackInfo>, int)>>();

/// Biblical and modern Hebrew help each other.
String _group(String language) => switch (language.split('-').first) {
  'hbo' || 'he' || 'heb' => 'hbo',
  'ar' || 'ara' => 'ar',
  final other => other,
};

/// What to download for each language if nothing with marks is installed.
const _advice = {'hbo': 'wlc', 'ar': 'vandyck', 'grc': 'sblgnt'};

/// The installed texts that can have the marks for a text in [language]: those
/// named in [from], or all of the language except [but].
List<String> markSources(Library library, String language, {List<String>? from, String? but}) => [
  ...?from,
  if (from == null)
    for (final p in library.packs)
      if (p.id != but &&
          const {'bible', 'plain'}.contains(p.references) &&
          _group(p.language) == _group(language))
        p.id,
]..sort();

/// Learns from the texts [wanted]. Returns also what was learnt from, and how
/// many texts were left out because there were enough.
Future<(Marker, List<PackInfo>, int)> markerFor(
  Library library,
  String language,
  List<String> wanted,
) async {
  final known = _markers[library] ??= {};
  final key = '$language ${wanted.join(' ')}';
  if (known[key] case final found?) return found;
  final marker = Marker(language), used = <PackInfo>[];
  var left = 0;
  for (final id in wanted) {
    if (marker.words >= _enough) {
      left++;
      continue;
    }
    final pack = await library.open(id), before = marker.words;
    for (var p = 0; p < pack.passageCount; p++) {
      marker.learn(pack.text(pack.start(p), pack.end(p)));
    }
    if (marker.words > before) used.add(pack.info);
  }
  if (used.isEmpty) {
    final advice = _advice[_group(language)];
    throw UserError(
      'There is no text with marks to learn from'
      '${wanted.isEmpty ? '' : ' among ${wanted.join(', ')}'}.'
      '${advice == null ? '' : ' Try: folio get $advice'}',
    );
  }
  known.clear(); // One is enough to keep: they are large.
  return known[key] = (marker, used, left);
}

/// The language of [text] by its script, for text without marks.
String languageToMark(String text) {
  int count(String script) => RegExp('\\p{Script=$script}', unicode: true).allMatches(text).length;
  final found = {
    'he': count('Hebrew'),
    'ar': count('Arabic'),
    'grc': count('Greek'),
  }.entries.reduce((a, b) => b.value > a.value ? b : a);
  if (found.value == 0) {
    throw UserError('Marks can be added to Hebrew, Arabic and Ancient Greek only');
  }
  return found.key;
}
