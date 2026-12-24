import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'library.dart';
import 'models.dart';

/// Below this share a reading is doubtful. On works like those learnt from,
/// more than 96 of 100 words above it were right.
const sureShare = 0.9;

/// The most words to learn from. More hardly helps, and takes time and memory.
const _enough = 3000000;

/// Models that add marks. Measured in CrispEmbed: docs/diacritics.md there.
const markModels = [
  MarkModel(
    id: 'marks-arabic',
    title: 'Vowel signs for Arabic',
    megabytes: 8,
    language: 'ar',
    licence: 'MIT',
    credit: 'Ichkil 0.3.0 by Maaouia BenHamed, MIT, converted by cstr',
    address:
        'https://huggingface.co/cstr/ichkil-GGUF/resolve/e34a516ccb4105939ac611bb1b665117f8563358/ichkil-q8_0.gguf',
  ),
  MarkModel(
    id: 'marks-hebrew',
    title: 'Vowel points for modern Hebrew',
    megabytes: 16,
    language: 'he',
    licence: 'MIT',
    credit: 'Nakdimon 2.0.0 by Elazar Gershuni and Yuval Pinter, MIT, converted by cstr',
    address:
        'https://huggingface.co/cstr/nakdimon-GGUF/resolve/0d2ec27da3e5bf3d6d089677f47b925c7dcab85e/nakdimon-f16.gguf',
  ),
  MarkModel(
    id: 'marks-older-hebrew',
    title: 'Vowel points for the Bible and the Mishnah',
    megabytes: 12,
    language: 'hbo',
    licence: 'MIT',
    credit:
        'Older Hebrew points by CrispStrobe, MIT, trained on the Leningrad Codex and the '
        'Mishnah after the Kaufmann manuscript',
    address:
        'https://huggingface.co/cstr/older-hebrew-points-GGUF/resolve/main/'
        'older-hebrew-points-q8_0.gguf',
    surer: true,
  ),
];

/// A library that can ask a [MarkModel].
abstract interface class MarkingLibrary implements Library {
  Set<String> get installedModels;

  /// For each text the reading of each of its words.
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts);
}

/// The models for [language], the likeliest first. That for modern Hebrew is not
/// used for the Bible, where it makes more mistakes than the texts alone. The
/// texts in `he` that folio offers are rabbinic, so that for older Hebrew comes
/// first for them.
Iterable<MarkModel> markModelsFor(String language) {
  final wanted = switch (language.split('-').first) {
    'ara' => 'ar',
    'heb' => 'he',
    final other => other,
  };
  return [
    if (wanted == 'he')
      for (final m in markModels)
        if (m.language == 'hbo') m,
    for (final m in markModels)
      if (m.language == wanted) m,
  ];
}

/// The installed model for [language], if there is one.
MarkModel? markModelFor(Library library, String language) => library is! MarkingLibrary
    ? null
    : markModelsFor(language).where((m) => library.installedModels.contains(m.id)).firstOrNull;

/// What a model reads in each passage of a text, word by word.
typedef ModelReadings = ({String credit, bool surer, List<List<Reading>> passages});

/// Asks [model] about every passage of [pack], in parts so that [onProgress]
/// can tell how far it is.
Future<ModelReadings> readByModel(
  MarkingLibrary library,
  MarkModel model,
  Pack pack, {
  void Function(double done)? onProgress,
}) async {
  final passages = <List<Reading>>[];
  final part = <String>[];
  var letters = 0;
  for (var p = 0; p < pack.passageCount; p++) {
    part.add(pack.text(pack.start(p), pack.end(p)));
    letters += part.last.length;
    if (letters < 10000 && p + 1 < pack.passageCount) continue;
    passages.addAll(await library.mark(model, part));
    onProgress?.call(passages.length / pack.passageCount);
    part.clear();
    letters = 0;
  }
  return (credit: model.credit, surer: model.surer, passages: passages);
}

/// Whether a program added the marks of [text] without the help of [model].
bool isMarkedWithout(PackInfo text, MarkModel model) =>
    text.notes.any((n) => n.startsWith(marksNote) && !n.contains(model.credit));

final _markers = Expando<Map<String, (Marker, List<PackInfo>, int)>>();

/// Biblical and modern Hebrew help each other.
String _group(String language) => switch (language.split('-').first) {
  'hbo' || 'he' || 'heb' => 'hbo',
  'ar' || 'ara' => 'ar',
  final other => other,
};

/// What to download for each language if nothing with marks is installed. The
/// Mishnah spells and marks more like later Hebrew than the Bible does.
const _advice = {'hbo': 'wlc', 'he': 'mishnah', 'ar': 'vandyck', 'grc': 'sblgnt'};

String? _advised(String language) =>
    _advice[language.split('-').first] ?? _advice[_group(language)];

/// The text to download first that has the marks which [text] may lack.
CatalogueEntry? marksFrom(PackInfo text) {
  final id = hasOptionalMarks(text.language) ? _advised(text.language) : null;
  return id == null || id == text.id ? null : catalogue.firstWhere((e) => e.info().id == id);
}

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
/// many texts were left out because there were enough. There may be nothing to
/// learn from if a model does the work, which [optional] tells.
Future<(Marker, List<PackInfo>, int)> markerFor(
  Library library,
  String language,
  List<String> wanted, {
  bool optional = false,
}) async {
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
    if (optional) return (marker, used, left);
    // Of words that were typed, only the script is known.
    final advice = language == 'he' ? 'wlc mishnah' : _advised(language);
    throw UserError(
      'There is no text with marks to learn from'
      '${wanted.isEmpty ? '' : ' among ${wanted.join(', ')}'}.'
      '${advice == null ? '' : ' Try: folio get $advice'}',
    );
  }
  known.clear(); // One is enough to keep: they are large.
  return known[key] = (marker, used, left);
}

/// Begins the note of a text with marks that a program added.
const marksNote = 'A program added marks to a copy of the words. It learnt from ';

/// Whether [pack] is in a language that leaves marks out, and has them on fewer
/// than half of its words.
bool lacksMarks(Pack pack) {
  final language = pack.info.language;
  if (!hasOptionalMarks(language)) return false;
  final text = pack.layer('text')!;
  final some = [for (var t = 0; t < pack.tokenCount && t < 500; t++) text.value(t)];
  final bare = some.where((w) => withoutMarks(w, language) == w).length;
  return some.isNotEmpty && bare > some.length / 2;
}

/// Gives [text] with its words as they are with marks, learnt from [sources].
/// The printed words stay: those with marks are the layer `marked`, empty where
/// nothing was added, and `marking` tells at the first token of each word where
/// the marks come from. See [howMarked]. Words that the sources leave in doubt
/// are read as [model] has them.
Uint8List withMarks(Uint8List text, List<Uint8List> sources, {ModelReadings? model}) {
  final pack = Pack.open(text), language = pack.info.language;
  final marker = Marker(language), editions = <Pack>[];
  for (final bytes in sources) {
    if (marker.words >= _enough) break;
    final source = Pack.open(bytes), before = marker.words;
    for (var p = 0; p < source.passageCount; p++) {
      marker.learn(source.text(source.start(p), source.end(p)));
    }
    if (marker.words > before) editions.add(source);
  }
  if (editions.isEmpty) throw UserError('There is no text with marks to learn from');
  final words = pack.layer('text')!, after = pack.layer('after')!;
  final marked = List.filled(pack.tokenCount, ''), marking = List.filled(pack.tokenCount, '');
  for (var p = 0; p < pack.passageCount; p++) {
    final passage = pack.text(pack.start(p), pack.end(p));
    var token = pack.start(p), start = 0, at = 0;
    final parts = marker.restore(
      passage,
      quoted: quotedIn(editions, passage),
      model: model?.passages[p] ?? const [],
      sure: sureShare,
      surer: model?.surer ?? false,
    );
    for (final w in parts) {
      final end = at + w.original.length;
      var first = true;
      // A written word may be several tokens.
      while (token < pack.end(p) && start < end) {
        final length = words.value(token).length;
        if (w.marking != null && start >= at) {
          final now = w.part(start - at, start - at + length);
          if (now != words.value(token)) marked[token] = now;
          if (first) marking[token] = _describe(w);
          first = false;
        }
        start += length + after.value(token).length;
        token++;
      }
      at = end;
    }
  }
  final info = pack.info.withNotes([
    for (final n in pack.info.notes)
      if (!n.startsWith(marksNote)) n,
    '$marksNote${[for (final e in editions) '${e.info.title} (${e.info.licence.id})'].join(', ')}. '
        '${model == null ? '' : 'Words that they leave in doubt are read by ${model.credit}. '}'
        'Expect errors.',
  ]);
  return (PackBuilder.from(pack, info: info)
        ..layer('marked', marked)
        ..layer('marking', marking))
      .build();
}

/// [pack] with added marks to read, learnt now if it does not have them yet.
/// Those at the ends of Arabic words only if [endings] is true.
Future<Pack> readWithMarks(Library library, Pack pack, {bool endings = true}) async {
  Pack show(Pack marked) => endings ? marked.withAddedMarks : marked.withoutAddedEndings;
  if (!hasOptionalMarks(pack.info.language)) {
    throw UserError('Marks can be added to Hebrew, Arabic and Ancient Greek only');
  }
  if (pack.layerNames.contains('marked')) return show(pack);
  final sources = <Uint8List>[];
  for (final id in markSources(library, pack.info.language, but: pack.info.id)) {
    final source = await library.open(id);
    if (!lacksMarks(source)) sources.add(PackBuilder.from(source).build());
  }
  if (sources.isEmpty) {
    final advice = marksFrom(pack.info)?.info().id;
    throw UserError(
      'There is no text with marks to learn from.${advice == null ? '' : ' Try: folio get $advice'}',
    );
  }
  final model = markModelFor(library, pack.info.language);
  final read = model == null ? null : await readByModel(library as MarkingLibrary, model, pack);
  return show(Pack.open(withMarks(PackBuilder.from(pack).build(), sources, model: read)));
}

String _describe(MarkedWord w) => switch (w.marking) {
  Marking.quoted => '=${w.quoted!.ref}|${w.quoted!.pack.info.title}',
  Marking.unknown => '?',
  Marking.added || Marking.modelled =>
    (w.marking == Marking.modelled ? '*' : '') +
        [
          for (final r in w.readings.take(5))
            if (r == w.readings.first || r.share >= 0.005) '${(r.share * 100).round()} ${r.text}',
        ].join('|'),
  _ => '',
};

/// Where the marks of a word come from: from the passage `ref` of `edition`, or
/// from what a program found likely, the best of the [readings] first. Null if
/// nothing was added.
typedef HowMarked = ({String? ref, String? edition, List<Reading> readings});

/// Reads the layer `marking` at the first token of a word. If [pack] hides the
/// endings, so do the readings, and those that are then the same count together.
HowMarked? howMarked(Pack pack, int token) {
  var told = pack.layer('marking')?.value(token) ?? '';
  if (told.isEmpty) return null;
  if (told == '?') return (ref: null, edition: null, readings: const []);
  if (told.startsWith('=')) {
    final cut = told.indexOf('|');
    return (ref: told.substring(1, cut), edition: told.substring(cut + 1), readings: const []);
  }
  // A star: a model chose the first reading, and the others are those of the texts.
  final byModel = told.startsWith('*');
  if (byModel) told = told.substring(1);
  var readings = [
    for (final r in told.split('|'))
      if (r.indexOf(' ') case final cut)
        Reading(r.substring(cut + 1), int.parse(r.substring(0, cut)) / 100),
  ];
  if (pack.hidesAddedEndings) {
    final words = pack.layer('text')!, after = pack.layer('after')!;
    final printed = StringBuffer(), end = pack.end(pack.passageOf(token));
    for (var t = token; t < end; t++) {
      printed.write(words.terms[words.id(t)]);
      if (after.value(t).isNotEmpty) break;
    }
    readings = withoutEndings(readings, '$printed', byModel: byModel);
  }
  return (ref: null, edition: null, readings: readings);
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
