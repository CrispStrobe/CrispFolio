import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry, catalogue;

import 'analysis.dart';
import 'library.dart';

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
  final packs = <Pack>[];
  for (final id in wanted) {
    packs.add(await library.open(id));
  }
  final learnt = _learn(language, packs);
  known.clear(); // One is enough to keep: they are large.
  return known[key] = learnt;
}

(Marker, List<PackInfo>, int) _learn(String language, List<Pack> sources) {
  final marker = Marker(language), used = <PackInfo>[];
  var left = 0;
  for (final pack in sources) {
    if (marker.words >= _enough) {
      left++;
      continue;
    }
    final before = marker.words;
    for (var p = 0; p < pack.passageCount; p++) {
      marker.learn(pack.text(pack.start(p), pack.end(p)));
    }
    if (marker.words > before) used.add(pack.info);
  }
  if (used.isEmpty) {
    final advice = _advice[_group(language)];
    throw UserError(
      'There is no text with marks to learn from'
      '${sources.isEmpty ? '' : ' among ${sources.map((s) => s.info.id).join(', ')}'}.'
      '${advice == null ? '' : ' Try: folio get $advice'}',
    );
  }
  return (marker, used, left);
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

const _marksBy = 'A program added the vowel points or accents: ';

/// Whether a program added marks to [text], which are in layers of their own.
bool hasAddedMarks(PackInfo text) => marksNotes(text).isNotEmpty;

/// What a text says of the marks that a program added to it.
Iterable<String> marksNotes(PackInfo text) => text.notes.where((n) => n.startsWith(_marksBy));

/// What can be downloaded to learn the marks for [text] from.
CatalogueEntry? marksFor(PackInfo text) {
  final id = hasOptionalMarks(text.language) ? _advice[_group(text.language)] : null;
  return id == null ? null : catalogue.where((e) => e.info().id == id).firstOrNull;
}

/// [text] with the marks that its writing leaves out, in layers of their own,
/// learnt from [sources].
Uint8List withMarks(Uint8List text, List<Uint8List> sources) =>
    addMarks(Pack.open(text), sources.map(Pack.open).toList());

/// [pack] with the marks that its writing leaves out, in layers of their own,
/// learnt from [sources]. What stands there with the same words gives its marks.
Uint8List addMarks(Pack pack, List<Pack> sources) {
  final info = pack.info, language = info.language;
  final (marker, used, _) = _learn(language, sources);
  final quoted = <Pack>{};
  final found = markWords(pack, marker, sources, onQuoted: quoted.add);
  // To learn how words are marked copies nothing. To take whole stretches does.
  var licence = info.licence, attribution = info.attribution;
  for (final q in quoted) {
    licence = stricterLicence(licence, q.info.licence);
    if (!attribution.contains(q.info.attribution)) {
      attribution = '$attribution; marks: ${q.info.attribution}';
    }
  }
  final titles = [for (final u in used) u.edition == null ? u.title : '${u.title}, ${u.edition}'];
  return (PackBuilder.from(
          pack,
          info: PackInfo.fromJson({
            ...info.toJson(),
            'licence': licence.id,
            'attribution': attribution,
            'notes': [
              for (final n in info.notes)
                if (!n.startsWith(_marksBy)) n,
              '${_marksBy}learnt from ${titles.take(8).join('; ')}'
                  '${titles.length > 8 ? ' and ${titles.length - 8} more' : ''}. Expect errors.',
            ],
          }),
        )
        ..layer(markedLayer, found.marked)
        ..layer(marksLayer, found.marks))
      .build();
}
