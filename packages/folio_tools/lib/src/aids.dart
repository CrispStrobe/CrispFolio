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
  Aid._(
    this.kind, {
    this.entry,
    PackInfo? info,
    this.model,
    this.targets = const [],
    this.more = false,
  }) : _givenInfo = info;

  final AidKind kind;
  final CatalogueEntry? entry;
  final PackInfo? _givenInfo;
  final LocalModel? model;

  /// The languages of the reader that a machine translates into.
  final List<String> targets;

  /// Whether the text only makes better what another adds.
  final bool more;

  late final PackInfo? _info = _givenInfo ?? entry?.info();

  String get id => _info?.id ?? model!.id;
  String get title => kind == AidKind.commentary && detail.isNotEmpty
      ? '${_info!.title} · $detail'
      : _info?.title ?? model!.title;
  String get detail => _info?.edition ?? '';
  int get megabytes => (entry?.megabytes ?? model!.megabytes).ceil();
  String get licence =>
      _info?.licence.name ??
      model!.licence.replaceFirst('CC-BY-', 'CC BY ').replaceFirst('Apache-', 'Apache ');

  /// Whether this aid's licence is permitted in store builds.
  bool get storeSafe => _info?.licence.storeSafe ?? model?.storeSafe ?? true;
}

/// Languages whose dictionaries serve each other.
const _related = [
  {'hbo', 'he', 'arc'},
  {'syc', 'syr'},
  {'grc', 'el'},
  {'la', 'lat'},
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

typedef _Catalogued = ({CatalogueEntry entry, PackInfo info});

/// Pre-indexed read-only view of [catalogue] so [aidsFor] does not call
/// `entry.info()` across every catalogue entry on every word tap or pane build.
final ({
  List<_Catalogued> lexicons,
  List<_Catalogued> crossRefs,
  List<_Catalogued> commentaries,
  List<_Catalogued> bibles,
  List<_Catalogued> quran,
})
_catalogueIndex = () {
  final lexicons = <_Catalogued>[];
  final crossRefs = <_Catalogued>[];
  final commentaries = <_Catalogued>[];
  final bibles = <_Catalogued>[];
  final quran = <_Catalogued>[];
  for (final e in catalogue) {
    final i = e.info();
    final item = (entry: e, info: i);
    if (i.references == 'lexicon') lexicons.add(item);
    if (i.references == crossReferences) crossRefs.add(item);
    if (i.references == 'commentary' && i.licence.availableInCorpus(forStore: storeBuild)) {
      commentaries.add(item);
    }
    if (i.references == 'bible') bibles.add(item);
    if (authorGroupOf(i) == quranAuthor) quran.add(item);
  }
  return (
    lexicons: lexicons,
    crossRefs: crossRefs,
    commentaries: commentaries,
    bibles: bibles,
    quran: quran,
  );
}();

/// Everything there is for [text], installed or not. The definitions and
/// translations in one of the [readers] languages come first; translations
/// into others are left out. [edition] comes from [analysedEdition].
/// When [kinds] is given, only aids in those categories are computed.
List<Aid> aidsFor(
  PackInfo text, {
  List<String> readers = const ['de', 'en'],
  bool Function(LocalModel model)? canHold,
  CatalogueEntry? edition,
  List<CatalogueEntry>? commentaries,
  Set<AidKind>? kinds,
}) {
  bool want(AidKind kind) => kinds == null || kinds.contains(kind);
  final language = _main(text.language);
  bool fitsHere(LocalModel m) => canHold?.call(m) ?? true;
  final wantDict = want(AidKind.dictionary);
  final wantMeanings = want(AidKind.meanings);
  final index = _catalogueIndex;
  final out = <Aid>[];

  if (want(AidKind.points)) {
    final points = [
      for (final entry in moreMarksFor(text)) Aid._(AidKind.points, entry: entry, more: true),
    ];
    final pointModels = [
      for (final m in markModelsFor(text.language))
        if (!m.outdated && fitsHere(m)) Aid._(AidKind.points, model: m),
    ];
    if (marksFor(text) case final entry?) {
      final info = entry.info();
      if (info.id != text.id) out.add(Aid._(AidKind.points, entry: entry, info: info));
    }
    // What helps most comes first, as the app shows four at once.
    out
      ..addAll(points.take(1))
      ..addAll(pointModels.take(2))
      ..addAll(points.skip(1))
      ..addAll(pointModels.skip(2));
  }

  // It is offered for the meanings, and is a dictionary as well.
  final meaningsDefault = wantDict ? meaningsFor(text) : null;
  final meaningsDefaultInfo = meaningsDefault?.info();
  if (wantDict) {
    final places = meaningsDefaultInfo?.id;
    // Lexicons of the Bible lack most words of other texts. For the Bible they are
    // enough: what they have of Liddell, Scott and Jones are the full articles.
    bool fitsLess(PackInfo d) => text.references == 'bible'
        ? d.id == 'lsj-full'
        : const {'tbesg', 'lsj', 'dodson-greek-lexicon', 'abbott-smith'}.contains(d.id) ||
              d.id.startsWith('ubs-greek');
    final buckets = List.generate(4, (_) => <Aid>[]);
    final primary = readers.firstOrNull;
    final primaryEn = primary == 'en';
    for (final item in index.lexicons) {
      final i = item.info;
      if (!servesLanguage(i.language, language)) continue;
      if (places != null && i.id.startsWith(places)) continue;
      if (text.references != 'bible' &&
          (i.id.startsWith('ubs-things') || i.id.startsWith('bible-'))) {
        continue;
      }
      final lang = explainsIn(i);
      if (lang != language && !const {'de', 'en'}.contains(lang) && !readers.contains(lang)) {
        continue;
      }
      final r = (primaryEn || lang == primary ? 0 : 2) + (fitsLess(i) ? 1 : 0);
      buckets[r].add(Aid._(AidKind.dictionary, entry: item.entry, info: i));
    }
    // The rest keeps the order of the catalogue, with the best first.
    for (final bucket in buckets) {
      out.addAll(bucket);
    }
  }

  if (want(AidKind.edition) && edition != null) {
    out.add(Aid._(AidKind.edition, entry: edition));
  }
  if (want(AidKind.analysis)) {
    for (final m in analysisFor(text)) {
      if (fitsHere(m)) out.add(Aid._(AidKind.analysis, model: m));
    }
  }
  if (want(AidKind.words)) {
    if (formsFor(text) case final forms?) out.add(Aid._(AidKind.words, entry: forms));
  }
  if (want(AidKind.names)) {
    if (nameModelFor(text) case final m? when fitsHere(m)) out.add(Aid._(AidKind.names, model: m));
  }
  if (wantMeanings) {
    if (meaningsFor(text, readers: readers) case final entry?) {
      final info = identical(entry, meaningsDefault) ? meaningsDefaultInfo : null;
      out.add(Aid._(AidKind.meanings, entry: entry, info: info));
    }
  }
  // The Quran is counted like a Bible, too.
  if (want(AidKind.crossReferences) && text.references == 'bible' && !_quran(text)) {
    for (final item in index.crossRefs) {
      out.add(Aid._(AidKind.crossReferences, entry: item.entry, info: item.info));
    }
  }
  if (want(AidKind.commentary)) {
    if (text.references == 'bible' && !_quran(text)) {
      for (final item in index.commentaries) {
        final i = item.info;
        if (readers.contains(_main(i.language)) ||
            i.language == language ||
            i.id == 'tagnt-notes') {
          out.add(Aid._(AidKind.commentary, entry: item.entry, info: i));
        }
      }
    }
    for (final entry in commentaries ?? commentariesOn(text)) {
      final i = entry.info();
      if (i.licence.availableInCorpus(forStore: storeBuild)) {
        out.add(Aid._(AidKind.commentary, entry: entry, info: i));
      }
    }
  }
  if (want(AidKind.translation)) {
    if (authorGroupOf(text) == quranAuthor) {
      final baseId = basePackId(text.id);
      for (final item in index.quran) {
        final i = item.info;
        if (i.id != baseId && (i.language == 'ar' || readers.contains(_main(i.language)))) {
          out.add(Aid._(AidKind.translation, entry: item.entry, info: i));
        }
      }
    }
    if (text.references == 'bible') {
      for (final reader in readers) {
        if (reader != language) {
          for (final item in index.bibles) {
            final i = item.info;
            if (_main(i.language) == reader && _alike(i, text)) {
              out.add(Aid._(AidKind.translation, entry: item.entry, info: i));
            }
          }
        }
      }
    }
  }
  if (want(AidKind.machine)) {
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
    for (final reader in readers) {
      for (final m in machines) {
        if (m.$2.first == reader) out.add(Aid._(AidKind.machine, model: m.$1, targets: m.$2));
      }
    }
  }
  if (want(AidKind.search)) {
    for (final m in meaningModels) {
      if (m.fits(language) && fitsHere(m)) out.add(Aid._(AidKind.search, model: m));
    }
  }
  return out;
}

/// Whether [aid] can add something to [text] in the state it is in, or has done
/// so.
bool isOffered(Aid aid, Pack text) => switch (aid.kind) {
  // What people have done, no program does again.
  AidKind.analysis => !text.hasLayer('morph') || isGuessed(text.info),
  AidKind.edition =>
    !text.hasLayer('morph') || isGuessed(text.info) || isAnalysisTakenOver(text.info),
  // While the words have not been analysed, the same model finds the names with
  // everything else.
  AidKind.names =>
    nameModels.contains(aid.model) || text.hasLayer('morph') || text.hasLayer(nameLayer),
  AidKind.points => lacksMarks(text),
  _ => true,
};

/// The Quran is counted like a Bible with one book, so the ids tell them apart.
bool _alike(PackInfo a, PackInfo b) => _quran(a) == _quran(b);
bool _quran(PackInfo i) => i.source.contains('quran') || i.source.contains('tanzil');
