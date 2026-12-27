import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'analysis.dart';
import 'lemmas.dart';
import 'marks.dart';
import 'meanings.dart';
import 'models.dart';

/// What helps with reading a text, in the order in which it is offered.
enum AidKind {
  points('Points and accents'),
  dictionary('Dictionaries'),
  edition('Analysis from another edition'),
  analysis('Word classes, forms and syntax'),
  words('Dictionary forms'),
  names('Persons, places and peoples'),
  meanings('Meanings at each place'),
  crossReferences('Cross-references'),
  commentary('Commentaries and apparatus'),
  translation('Printed translations'),
  machine('Machine translation'),
  search('Search by meaning');

  const AidKind(this.title);

  final String title;
}

/// Something to download or to use for a certain text: an [entry] of the
/// catalogue or a [model].
class Aid {
  Aid._(this.kind, {this.entry, this.model, this.targets = const [], this.more = false});

  final AidKind kind;
  final CatalogueEntry? entry;
  final LocalModel? model;

  /// The languages of the reader that a machine translates into.
  final List<String> targets;

  /// Whether the text only makes better what another adds.
  final bool more;

  late final PackInfo? _info = entry?.info();

  String get id => _info?.id ?? model!.id;
  String get title => kind == AidKind.commentary && detail.isNotEmpty
      ? '${_info!.title} · $detail'
      : _info?.title ?? model!.title;
  String get detail => _info?.edition ?? '';
  int get megabytes => (entry?.megabytes ?? model!.megabytes).ceil();
  String get licence =>
      _info?.licence.name ??
      model!.licence.replaceFirst('CC-BY-', 'CC BY ').replaceFirst('Apache-', 'Apache ');
}

/// Languages whose dictionaries serve each other.
const _related = [
  {'hbo', 'he', 'arc'},
  {'syc', 'syr'},
  {'grc', 'el'},
];

String _main(String language) => language.split('-').first;

/// Whether a dictionary of [dictionary] is of use for words of [text].
bool servesLanguage(String dictionary, String text) {
  final a = _main(dictionary), b = _main(text);
  return a == b || _related.any((group) => group.contains(a) && group.contains(b));
}

/// The edition of the same Greek work in GLAUx, whose words are analysed, for a
/// [text] of Perseus or First1KGreek. See [withAnalysisOf].
Future<CatalogueEntry?> analysedEdition(PackInfo text) async {
  final m = RegExp(r'^tlg(\d{4})\.tlg(\d{3})\..*-grc').firstMatch(text.id);
  return m == null ? null : await findEntry('glaux.${m[1]}-${m[2]}');
}

/// Everything there is for [text], installed or not. The definitions and
/// translations in one of the [readers] languages come first; translations
/// into others are left out. [edition] comes from [analysedEdition].
List<Aid> aidsFor(
  PackInfo text, {
  List<String> readers = const ['de', 'en'],
  bool Function(LocalModel model)? canHold,
  CatalogueEntry? edition,
}) {
  final language = _main(text.language);
  // It is offered for the meanings, and is a dictionary as well.
  final places = meaningsFor(text)?.info().id;
  final dictionaries = [
    for (final e in catalogue)
      if (e.info() case final i
          when i.references == 'lexicon' &&
              servesLanguage(i.language, language) &&
              (places == null || !i.id.startsWith(places)) &&
              (text.references == 'bible' || !i.id.startsWith('ubs-things')) &&
              (text.references == 'bible' || !i.id.startsWith('bible-')) &&
              (explainsIn(i) == language ||
                  const {'de', 'en'}.contains(explainsIn(i)) ||
                  readers.contains(explainsIn(i))))
        (entry: e, info: i),
  ];
  // Lexicons of the Bible lack most words of other texts. For the Bible they are
  // enough: what they have of Liddell, Scott and Jones are the full articles.
  bool fitsLess(PackInfo d) => text.references == 'bible'
      ? d.id == 'lsj-full'
      : const {'tbesg', 'lsj'}.contains(d.id) || d.id.startsWith('ubs-greek');
  int rank(PackInfo d) =>
      (readers.first == 'en' || explainsIn(d) == readers.first ? 0 : 2) + (fitsLess(d) ? 1 : 0);
  // The rest keeps the order of the catalogue, with the best first.
  dictionaries.setAll(0, [
    for (var r = 0; r < 4; r++) ...dictionaries.where((d) => rank(d.info) == r),
  ]);
  bool fitsHere(LocalModel m) => canHold?.call(m) ?? true;
  final machines = [
    for (final m in models)
      if (fitsHere(m))
        if ([
              for (final r in readers)
                if (m.fits(text, r)) r,
            ]
            case final targets when targets.isNotEmpty)
          (m, targets),
  ];
  final points = [
    for (final entry in moreMarksFor(text)) Aid._(AidKind.points, entry: entry, more: true),
  ];
  final pointModels = [
    for (final m in markModelsFor(text.language))
      if (!m.outdated && fitsHere(m)) Aid._(AidKind.points, model: m),
  ];
  return [
    if (marksFor(text) case final entry? when entry.info().id != text.id)
      Aid._(AidKind.points, entry: entry),
    // What helps most comes first, as the app shows four at once.
    ...points.take(1),
    ...pointModels.take(2),
    ...points.skip(1),
    ...pointModels.skip(2),
    for (final d in dictionaries) Aid._(AidKind.dictionary, entry: d.entry),
    if (edition != null) Aid._(AidKind.edition, entry: edition),
    for (final m in analysisFor(text))
      if (fitsHere(m)) Aid._(AidKind.analysis, model: m),
    if (formsFor(text) case final forms?) Aid._(AidKind.words, entry: forms),
    if (nameModelFor(text) case final m? when fitsHere(m)) Aid._(AidKind.names, model: m),
    if (meaningsFor(text, readers: readers) case final entry?)
      Aid._(AidKind.meanings, entry: entry),
    // The Quran is counted like a Bible, too.
    if (text.references == 'bible' && !_quran(text))
      for (final e in catalogue)
        if (e.info().references == crossReferences) Aid._(AidKind.crossReferences, entry: e),
    if (text.references == 'bible' && !_quran(text))
      for (final entry in catalogue)
        if (entry.info() case final i
            when i.references == 'commentary' &&
                i.licence.availableInCorpus(forStore: storeBuild) &&
                (readers.contains(_main(i.language)) ||
                    i.language == language ||
                    i.id == 'tagnt-notes'))
          Aid._(AidKind.commentary, entry: entry),
    if (authorGroupOf(text) == quranAuthor)
      for (final e in catalogue)
        if (e.info() case final i
            when authorGroupOf(i) == quranAuthor &&
                i.id != basePackId(text.id) &&
                (i.language == 'ar' || readers.contains(_main(i.language))))
          Aid._(AidKind.translation, entry: e),
    for (final entry in commentariesOn(text))
      if (entry.info().licence.availableInCorpus(forStore: storeBuild))
        Aid._(AidKind.commentary, entry: entry),
    if (text.references == 'bible')
      for (final reader in readers)
        if (reader != language)
          for (final e in catalogue)
            if (e.info() case final i
                when i.references == 'bible' && _main(i.language) == reader && _alike(i, text))
              Aid._(AidKind.translation, entry: e),
    for (final reader in readers)
      for (final m in machines)
        if (m.$2.first == reader) Aid._(AidKind.machine, model: m.$1, targets: m.$2),
    for (final m in meaningModels)
      if (m.fits(language) && fitsHere(m)) Aid._(AidKind.search, model: m),
  ];
}

/// Whether [aid] can add something to [text] in the state it is in, or has done
/// so.
bool isOffered(Aid aid, Pack text) => switch (aid.kind) {
  // What people have done, no program does again.
  AidKind.analysis => !text.layerNames.contains('morph') || isGuessed(text.info),
  AidKind.edition =>
    !text.layerNames.contains('morph') || isGuessed(text.info) || isAnalysisTakenOver(text.info),
  // While the words have not been analysed, the same model finds the names with
  // everything else.
  AidKind.names =>
    nameModels.contains(aid.model) || text.layerNames.any((l) => l == 'morph' || l == nameLayer),
  AidKind.points => lacksMarks(text),
  _ => true,
};

/// The Quran is counted like a Bible with one book, so the ids tell them apart.
bool _alike(PackInfo a, PackInfo b) => _quran(a) == _quran(b);
bool _quran(PackInfo i) => i.source.contains('quran') || i.source.contains('tanzil');
