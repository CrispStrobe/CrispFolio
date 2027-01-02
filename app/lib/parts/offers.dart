import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'package:file_selector/file_selector.dart' show XFile, openFile;
import 'package:url_launcher/url_launcher.dart' show launchUrl;
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/catalogue_cache.dart';
import '../data/notices.dart';
import '../data/shelf.dart';
import '../pages/corpus_graph_page.dart' deferred as corpus_graph_page;
import '../pages/meaning_page.dart' if (dart.library.js_interop) '../pages/meaning_web.dart';
import '../pages/names_page.dart' if (dart.library.js_interop) '../pages/names_web.dart';
import '../pages/reader_page.dart';
import '../words/words.dart';
import 'catalogue_facets.dart';
import 'catalogue_chronology.dart';
import 'common.dart';
import 'deferred_page.dart';
import 'model_offer.dart';
import 'paderborn_reading.dart';
import 'study_sections.dart';

Future<void> getScriptureEdition(BuildContext context, Shelf shelf, CatalogueEntry entry) {
  final info = cachedEntryInfo(entry);
  final local = localQuranSource(info.id);
  if (local != null) return _openQuranFile(context, shelf, info, local);
  return getEntry(shelf, entry);
}

const _quranLimit = 8 * 1024 * 1024;

/// Keep the private copy on the reader's device. The importer requires
/// the exact pinned file, including the publisher's notice.
Future<void> _readQuranSource(Shelf shelf, PackInfo info, Uri source) async {
  final client = http.Client();
  try {
    if (shelf.offlineOnly) throw UserError(tr('Offline-only mode is enabled'));
    final response = await client
        .send(http.Request('GET', source))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', source);
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.stream.timeout(const Duration(seconds: 20))) {
      if (shelf.offlineOnly) throw UserError(tr('Offline-only mode is enabled'));
      if (bytes.length + chunk.length > _quranLimit) {
        throw FormatException('The text differs from the verified copy of ${info.title}');
      }
      bytes.add(chunk);
    }
    if (!shelf.has(info.id)) {
      await shelf.add(importLocalQuran(info.id, bytes.takeBytes()).pack.build());
    }
  } finally {
    client.close();
  }
}

Future<void> _openQuranFile(
  BuildContext context,
  Shelf shelf,
  PackInfo info,
  Uri source, {
  Future<XFile?> Function()? pickArchive,
}) async {
  final choose = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(info.shownTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Choose an unchanged quran.json file from this source for private reading.')),
            ModelSource(source.toString()),
            Credit('${info.licence.name} · ${info.attribution}'),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
        TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Choose file'))),
        if (!shelf.offlineOnly)
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Import from source')),
          ),
      ],
    ),
  );
  if (choose == null || !context.mounted) return;
  if (!choose) {
    await _tell(
      shelf,
      tr('Downloading {0}', [info.shownTitle]),
      _readQuranSource(shelf, info, source),
      done: tr('{0} is ready', [info.shownTitle]),
    );
    return;
  }
  try {
    final file = await (pickArchive?.call() ?? openFile());
    if (file == null || !context.mounted) return;
    if (await file.length() > _quranLimit) {
      throw FormatException('The text differs from the verified copy of ${info.title}');
    }
    final bytes = await file.readAsBytes();
    if (!context.mounted || shelf.has(info.id)) return;
    await _tell(
      shelf,
      tr('Preparing for reading and search'),
      Future<void>(() => shelf.add(importLocalQuran(info.id, bytes).pack.build())),
      done: tr('{0} is ready', [info.shownTitle]),
    );
  } catch (e) {
    shelf.notices.say(explain(e), kind: NoticeKind.error);
  }
}

/// Downloads [entry] and says how it went. The user can go on meanwhile.
Future<void> getEntry(Shelf shelf, CatalogueEntry entry) async {
  final info = cachedEntryInfo(entry);
  await _tell(
    shelf,
    tr('Downloading {0}', [info.shownTitle]),
    shelf.install(entry),
    done: tr('{0} is ready', [info.shownTitle]),
    failed: tr('{0} could not be downloaded.', [info.shownTitle]),
    progress: () => _share(shelf, entry),
    onCancel: () => shelf.cancelDownload(info.id),
  );
}

/// Downloads the books of an edition one after another. What is here stays if somebody
/// stops it or one fails, and what is missing can be fetched later.
Future<void> getBooks(Shelf shelf, String title, List<CatalogueEntry> books) {
  final cancel = CancellationToken();
  var done = 0;
  return _tell(
    shelf,
    tr('Downloading {0}', [title]),
    () async {
      for (final book in books) {
        cancel.throwIfCancelled();
        if (!shelf.has(cachedEntryInfo(book).id)) await shelf.install(book, cancel: cancel);
        done++;
      }
    }(),
    done: tr('{0} is ready', [title]),
    failed: tr('{0} could not be downloaded.', [title]),
    progress: () => done / books.length,
    onCancel: cancel.cancel,
  );
}

/// The size is approximate, so the end of it is left open.
double? _share(Shelf shelf, CatalogueEntry entry) {
  final share = (shelf.downloads[cachedEntryInfo(entry).id] ?? 0) / 1e6 / entry.megabytes;
  return share < 0.98 ? share : null;
}

Future<void> _tell(
  Shelf shelf,
  String doing,
  Future<void> work, {
  required String done,
  String failed = '',
  double? Function()? progress,
  VoidCallback? onCancel,
}) async {
  try {
    await shelf.notices.during(doing, work, progress: progress, onCancel: onCancel);
    shelf.notices.say(done);
  } on CancelledException {
    return;
  } catch (e) {
    shelf.notices.say('$failed ${explain(e)}'.trim(), kind: NoticeKind.error);
  }
}

String describe(PackInfo i) => [?i.author, ?i.shownEdition].join(' · ');

/// Compact measured text/OCR quality summary, used in browsers and metadata dialogs.
String qualityScoreText(OcrQualityScore q) => [
  if (q.bpc != null) '${q.bpc!.toStringAsFixed(2)} ${tr('bits/char')}',
  if (q.junkPercent != null) '${q.junkPercent!.toStringAsFixed(2)}% ${tr('junk tokens')}',
  if (q.vowellessPercent != null)
    '${q.vowellessPercent!.toStringAsFixed(2)}% ${tr('vowelless tokens')}',
  if (q.weirdPermille != null) '${q.weirdPermille!.toStringAsFixed(2)}‰ ${tr('odd characters')}',
  if (q.chars != null) tr('sample {0} chars', [grouped(q.chars!)]),
].join(' · ');

class _MeasuredQualityLine extends StatelessWidget {
  const _MeasuredQualityLine({required this.id, required this.initial, required this.builder});

  final String id;
  final OcrQualityScore? initial;
  final Widget Function(OcrQualityScore score) builder;

  @override
  Widget build(BuildContext context) {
    if (initial case final score?) {
      return score.hasMetrics ? builder(score) : const SizedBox.shrink();
    }
    return FutureBuilder<OcrQualityScore?>(
      future: loadOcrQualityScoreFor(id),
      builder: (context, snapshot) {
        if (snapshot.data case final score? when score.hasMetrics) {
          return builder(score);
        }
        return const SizedBox.shrink();
      },
    );
  }
}

/// The credit for something quoted from the text or dictionary [info].
class SourceCredit extends StatelessWidget {
  const SourceCredit(this.info, {super.key, this.name});

  final PackInfo info;

  /// What stands in place of its title.
  final String? name;

  @override
  Widget build(BuildContext context) => ShortCredit(
    '${name ?? info.shownTitle} · ${info.licence.name}',
    onMore: () => showAbout(context, info),
  );
}

/// A text to download, with its size and terms.
class OfferTile extends StatelessWidget {
  const OfferTile(
    this.entry, {
    super.key,
    this.language = false,
    this.from,
    this.note,
    this.inWork,
    this.onRead,
    this.onGet,
    this.pickArchive,
  });

  final CatalogueEntry entry;

  /// Whether to name the language, among texts of many.
  final bool language;

  /// The collection it belongs to, among works of many.
  final String? from;

  /// A short description of the work, for a curated shelf.
  final String? note;

  /// The title of the work if that and the author stand above it already, so
  /// that the edition tells it from the others.
  final String? inWork;

  /// Opens the text, if not in a reader of its own.
  final VoidCallback? onRead;

  /// Downloads it, if more is to be done than that.
  final VoidCallback? onGet;

  /// A host can supply a file picker instead of the platform default.
  final Future<XFile?> Function()? pickArchive;

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    final shelf = ShelfScope.read(context);
    final info = cachedEntryInfo(entry);
    final local = localQuranSource(info.id);
    final downloadProgress = shelf.progress.download(info.id);
    return ListenableBuilder(
      listenable: Listenable.merge([shelf.library, downloadProgress]),
      builder: (context, _) {
        final received = shelf.downloads[info.id];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => showAbout(context, info),
          title: Text(inWork == null ? info.shownTitle : info.shownEdition ?? info.shownTitle),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (note case final n? when n.isNotEmpty) Text(n),
              if (inWork == null) ...[
                if (describe(info).isNotEmpty) Text(describe(info)),
              ]
              // An edition may have the title in its own language.
              else if (info.shownEdition != null && info.shownTitle != inWork)
                Text(info.shownTitle),
              Text(
                [
                  if (language) trLanguage(info.language),
                  ?from,
                  info.licence.name,
                  if (local == null) decimal(entry.size) else tr('Open local file'),
                  if (isPoorOcrInfo(info)) tr('Poor OCR'),
                ].join(' · '),
              ),
              if (entry.verifiedArchive case final url?
                  when received == null && !shelf.has(info.id))
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () async {
                        if (!await launchUrl(url).catchError((_) => false)) {
                          shelf.notices.say(url.toString());
                        }
                      },
                      child: Text(tr('Publisher ZIP')),
                    ),
                    TextButton(
                      onPressed: () async {
                        try {
                          final file = await (pickArchive?.call() ?? openFile());
                          if (file == null || !context.mounted) return;
                          if (await file.length() > 64 * 1024 * 1024) {
                            throw FormatException(
                              'The text differs from the verified copy of ${info.title}',
                            );
                          }
                          final bytes = await file.readAsBytes();
                          if (!context.mounted || shelf.has(info.id)) return;
                          await _tell(
                            shelf,
                            tr('Preparing for reading and search'),
                            shelf.install(entry, archive: bytes),
                            done: tr('{0} is ready', [info.shownTitle]),
                          );
                        } catch (e) {
                          shelf.notices.say(explain(e), kind: NoticeKind.error);
                        }
                      },
                      child: Text(tr('Verify and install ZIP')),
                    ),
                  ],
                ),
              if (received != null)
                ValueListenableBuilder<int?>(
                  valueListenable: downloadProgress,
                  builder: (_, live, _) {
                    final bytes = live ?? received;
                    final raw = bytes / 1e6 / entry.megabytes;
                    final share = raw < 0.98 ? raw : null;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        // The size is approximate, so the end of it is left open.
                        LinearProgressIndicator(
                          value: share,
                          semanticsLabel: tr('Downloading {0}', [info.shownTitle]),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          share == null
                              ? tr('Preparing for reading and search')
                              : tr('{0} of {1}', [
                                  decimal(CatalogueEntry.sizeOf(bytes / 1e6)),
                                  decimal(entry.size),
                                ]),
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (MediaQuery.sizeOf(context).width >= 480)
                ListenableBuilder(
                  listenable: shelf.sessions,
                  builder: (context, _) {
                    final fav = shelf.sessions.isFavoriteAsset(info.id);
                    return IconButton(
                      tooltip: fav ? tr('Remove favorite') : tr('Mark as favorite'),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        fav ? Icons.star : Icons.star_border,
                        size: 20,
                        color: fav ? Theme.of(context).colorScheme.primary : null,
                      ),
                      onPressed: () => unawaited(shelf.sessions.toggleFavoriteAsset(info.id)),
                    );
                  },
                ),
              IconButton(
                tooltip: tr('Technical metadata'),
                icon: const Icon(Icons.info_outline, size: 20),
                onPressed: () => showAbout(context, info),
              ),
              if (received != null)
                IconButton(
                  tooltip: tr('Cancel'),
                  icon: const Icon(Icons.close),
                  onPressed: () => shelf.cancelDownload(info.id),
                )
              else if (shelf.has(info.id))
                IconButton(
                  tooltip: tr('Read {0}', [info.shownTitle]),
                  icon: const Icon(Icons.menu_book_outlined),
                  onPressed: onRead ?? () => openReader(context, info.id),
                )
              else if (local != null)
                IconButton.filledTonal(
                  tooltip: tr('Open local file'),
                  icon: const Icon(Icons.file_open_outlined),
                  onPressed: () =>
                      _openQuranFile(context, shelf, info, local, pickArchive: pickArchive),
                )
              else
                IconButton.filledTonal(
                  tooltip: tr('Download {0}', [info.shownTitle]),
                  icon: const Icon(Icons.download),
                  onPressed: onGet ?? () => getEntry(shelf, entry),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Everything known about a text: scholarly provenance, technical identifiers,
/// layers, annotations, and licence terms.
Future<void> showAbout(
  BuildContext context,
  PackInfo info, {
  int? words,
  Pack? pack,
  String? currentRef,
  void Function(String ref)? onOpenRef,
}) {
  final shelf = ShelfScope.maybeRead(context);
  final forStore = storeBuild || (shelf?.forStore ?? false);
  final claims = catalogueEvidenceFor([info], forStore: forStore);
  final chronology = CatalogueAuthorChronology(forStore: forStore);
  final dateClaims = chronology.claimsFor(chronology.authorIdFor(info));
  return showDialog<void>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context).textTheme;
      Widget line(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.bodySmall),
            SelectableText(value, style: theme.bodyMedium),
          ],
        ),
      );
      final layers = pack == null
          ? const <String>[]
          : [
              for (final name in pack.layerNames)
                if (name != 'after' && name != 'form' && name != 'word' && !name.endsWith('~'))
                  name,
            ];
      final annCounts = <String, int>{};
      if (pack != null) {
        for (final a in pack.annotations) {
          annCounts[a.type] = (annCounts[a.type] ?? 0) + 1;
        }
      }
      final annSummary = [
        for (final e in annCounts.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
          '${e.key} (${grouped(e.value)})',
      ].join(', ');
      return AlertDialog(
        title: Text(info.shownTitle),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                line(tr('Identifier'), info.id),
                line(tr('Language'), '${trLanguage(info.language)} (${info.language})'),
                if (info.author case final a?) line(tr('Author'), a),
                if (info.shownEdition case final e?) line(tr('Edition'), e),
                line(tr('Reference scheme'), _places(info)),
                CatalogueFacetEvidence(claims),
                CatalogueAuthorDateEvidence(dateClaims),
                if (pack != null)
                  line(
                    tr('Size'),
                    '${grouped(pack.passageCount)} · ${tr('{0} words', [grouped(pack.tokenCount)])}',
                  )
                else if (words != null)
                  line(tr('Words'), grouped(words)),
                if (layers.isNotEmpty) line(tr('Layers'), layers.join(', ')),
                if (annSummary.isNotEmpty) line(tr('Annotations'), annSummary),
                line(tr('Licence'), '${info.licence.name} (${info.licence.id})'),
                if (isPoorOcrInfo(info))
                  line(
                    tr('Text quality'),
                    tr(
                      'Poor OCR — raw machine transcription, not proofread. '
                      'Garbled words and headers may remain.',
                    ),
                  ),
                _MeasuredQualityLine(
                  id: info.id,
                  initial: info.ocrQuality,
                  builder: (quality) => line(tr('Measured text score'), qualityScoreText(quality)),
                ),
                line(tr('Credit'), info.attribution),
                for (final e in UsageReport(info).decisions.entries)
                  line(
                    tr(switch (e.key) {
                      UsagePurpose.commercial => 'Commercial use',
                      UsagePurpose.offline => 'Offline storage',
                      UsagePurpose.redistribution => 'Redistribution',
                      UsagePurpose.aiPrompt => 'AI prompts',
                      UsagePurpose.aiTraining => 'AI training',
                    }),
                    '${trMessage(e.value.status.name)} · ${trMessage(e.value.reason)}',
                  ),
                line(
                  tr('Provider access'),
                  pack != null
                      ? tr('Local edition · no remote provider grant required')
                      : tr('Remote providers require an active reviewed edition grant'),
                ),
                Text(
                  tr(
                    'Licence metadata only; check edition, territory and provider terms separately.',
                  ),
                ),
                if (noteSourceOf(info.id) case final notes?) line(tr('Notes in the text'), notes),
                line(tr('Source'), info.source),
                if (info.id.startsWith('christian-commentaries.') ||
                    info.id.startsWith('christian-sermons.'))
                  TextButton(
                    onPressed: () async {
                      final uri = Uri.tryParse(info.source);
                      if (uri != null && uri.scheme == 'https' && uri.host == 'huggingface.co') {
                        await launchUrl(uri);
                      }
                    },
                    child: Text(tr('Open original text and licence')),
                  ),
                if (paderbornReading[info.id] case final links?) ...[
                  Text(
                    'Paderborn · Encyclopedia of Concise Concepts by Women Philosophers',
                    style: theme.bodySmall,
                  ),
                  for (final link in links.entries)
                    TextButton(
                      onPressed: () async {
                        if (!await launchUrl(Uri.parse(link.value)).catchError((_) => false) &&
                            context.mounted) {
                          await showDialog<void>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(link.key),
                              content: SelectableText(link.value),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text(tr('Close')),
                                ),
                              ],
                            ),
                          );
                        }
                      },
                      child: Text(link.key),
                    ),
                ],
                if (info.revision case final rev? when rev.isNotEmpty) line(tr('Revision'), rev),
                for (final n in info.notes) line(tr('Please note'), n),
              ],
            ),
          ),
        ),
        actions: [
          if (pack != null)
            TextButton(
              onPressed: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                unawaited(
                  pushDeferredPage<void>(
                    context,
                    navigator: navigator,
                    load: corpus_graph_page.loadLibrary,
                    builder: (_) => corpus_graph_page.CorpusGraphPage(
                      forStore: forStore,
                      pack: pack,
                      library: shelf?.has(pack.info.id) == true ? shelf : null,
                      service: !(shelf?.offlineOnly ?? false) && shelf?.service?.missing == null
                          ? shelf?.service
                          : null,
                      initialRef: currentRef,
                      onOpenRef: onOpenRef == null
                          ? null
                          : (ref) {
                              navigator.pop();
                              onOpenRef(ref);
                            },
                    ),
                  ),
                );
              },
              child: Text(tr('Schema & graph')),
            ),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close'))),
        ],
      );
    },
  );
}

/// How places in a text are named.
String _places(PackInfo info) => switch (info.references) {
  'bible' => [
    tr('Book, chapter and verse'),
    switch (info.numbering) {
      null => tr('counted as in the Hebrew and Greek texts'),
      'eng' => tr('counted as in English Bibles'),
      'lxx' => tr('counted as in the Septuagint'),
      'vul' => tr('counted as in the Vulgate'),
      _ => tr('counted differently from book to book'),
    },
  ].join(', '),
  'lexicon' => tr('One entry for each word'),
  'commentary' || crossReferences => tr('The passages it explains'),
  'forms' => tr('One entry for the forms of each word'),
  _ => tr('The numbers of the edition'),
};

/// What helps with reading [pack], to download and to use.
class ReadingAids extends StatefulWidget {
  /// The same model choice and download guard from the library, exposed
  /// inline in word and passage study without listing other aids again.
  const ReadingAids.analysis(this.pack, {super.key})
    : kinds = const {AidKind.analysis},
      analysisOnly = true,
      missing = false,
      onBeside = null,
      onTranslate = null,
      chapterNotes = null,
      header = null;

  final bool analysisOnly;

  const ReadingAids(
    this.pack, {
    super.key,
    this.kinds,
    this.missing = false,
    this.onBeside,
    this.onTranslate,
    this.chapterNotes,
    this.header,
  }) : analysisOnly = false;

  final Pack pack;

  /// Installed and embedded notes belong with the commentary sources.
  final Widget? chapterNotes;
  final Widget? header;

  /// Only these. Without them, everything.
  final Set<AidKind>? kinds;

  /// Only what is not in the library yet.
  final bool missing;

  /// Shows another text beside this one.
  final void Function(String id)? onBeside;
  final VoidCallback? onTranslate;

  @override
  State<ReadingAids> createState() => _ReadingAidsState();
}

/// Per-shelf bounded cache of [aidsFor] results so switching between packs
/// (e.g. Greek ↔ German in side-by-side mode) or remounting [ReadingAids]
/// avoids recomputing catalogue filters.
final _shelfAidsCache = Expando<Map<Object, List<Aid>>>();
const _shelfAidsCacheMax = 64;

class _ReadingAidsState extends State<ReadingAids> {
  final _all = <AidKind>{};

  /// The program chosen among several that analyse the words.
  String? _analyser;
  bool _asked = false;
  CatalogueEntry? _edition;
  String? _editionForId;
  List<CatalogueEntry>? _commentaries;
  String? _commentariesForId;

  Pack? _aidsPack;
  List<String>? _aidsReaders;
  bool? _aidsForStore;
  CatalogueEntry? _aidsEdition;
  List<CatalogueEntry>? _aidsCommentaries;
  Set<AidKind>? _aidsKinds;
  List<Aid> _cachedAids = const [];

  static bool _sameList(List<String>? a, List<String> b) {
    if (identical(a, b)) return true;
    if (a == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameKinds(Set<AidKind>? a, Set<AidKind>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (final k in a) {
      if (!b.contains(k)) return false;
    }
    return true;
  }

  static int _kindsMask(Set<AidKind>? kinds) {
    if (kinds == null) return -1;
    var mask = 0;
    for (final k in kinds) {
      mask |= 1 << k.index;
    }
    return mask;
  }

  List<Aid> _aidsFor(Shelf shelf) {
    final pack = widget.pack;
    final readers = shelf.readers;
    final forStore = shelf.forStore;
    final edition = _edition;
    final commentaries = _commentaries;
    final kinds = widget.kinds;
    if (identical(_aidsPack, pack) &&
        _sameList(_aidsReaders, readers) &&
        _aidsForStore == forStore &&
        identical(_aidsEdition, edition) &&
        identical(_aidsCommentaries, commentaries) &&
        _sameKinds(_aidsKinds, kinds)) {
      return _cachedAids;
    }
    final info = pack.info;
    final shelfCache = _shelfAidsCache[shelf] ??= <Object, List<Aid>>{};
    final key = (
      info.id,
      info.language,
      info.references,
      info.edition,
      readers.join('\x00'),
      forStore,
      edition,
      commentaries?.length ?? -1,
      _kindsMask(kinds),
    );
    var resolved = shelfCache[key];
    if (resolved == null) {
      resolved = aidsFor(
        info,
        readers: readers,
        canHold: shelf.canHold,
        edition: edition,
        commentaries: commentaries,
        kinds: kinds,
      );
      if (shelfCache.length >= _shelfAidsCacheMax) {
        shelfCache.remove(shelfCache.keys.first);
      }
      shelfCache[key] = resolved;
    }
    _aidsPack = pack;
    _aidsReaders = List<String>.of(readers);
    _aidsForStore = forStore;
    _aidsEdition = edition;
    _aidsCommentaries = commentaries;
    _aidsKinds = kinds == null ? null : Set<AidKind>.of(kinds);
    return _cachedAids = resolved;
  }

  static const _modelKinds = {
    AidKind.points,
    AidKind.analysis,
    AidKind.names,
    AidKind.machine,
    AidKind.search,
  };

  void _checkAnalysedEdition() {
    final kinds = widget.kinds;
    final id = widget.pack.info.id;
    if (kinds != null && !kinds.contains(AidKind.edition)) return;
    if (_editionForId == id) return;
    _editionForId = id;
    _edition = null;
    analysedEdition(widget.pack.info).then((found) {
      if (mounted && _editionForId == id && found != null) {
        setState(() => _edition = found);
      }
    }).ignore();
  }

  void _checkCommentaries() {
    final kinds = widget.kinds;
    final info = widget.pack.info;
    if (kinds != null && !kinds.contains(AidKind.commentary)) return;
    if (_commentariesForId == info.id) return;
    _commentariesForId = info.id;
    _commentaries = null;
    if (!hasDeferredCommentaries(info)) return;
    final cached = commentariesOn(info);
    if (cached.isNotEmpty) {
      _commentaries = cached;
      return;
    }
    commentariesFor(info).then((found) {
      if (mounted && _commentariesForId == info.id && found.isNotEmpty) {
        setState(() => _commentaries = found);
      }
    }).ignore();
  }

  @override
  void didUpdateWidget(ReadingAids oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack) || !_sameKinds(oldWidget.kinds, widget.kinds)) {
      _all.clear();
      _analyser = null;
      _checkAnalysedEdition();
      _checkCommentaries();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    _checkAnalysedEdition();
    _checkCommentaries();
    final kinds = widget.kinds;
    if (kinds == null || kinds.any(_modelKinds.contains)) {
      final shelf = ShelfScope.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) => shelf.ensureModelsLoaded().ignore());
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context), info = widget.pack.info;
    final byKind = <AidKind, List<Aid>>{};
    for (final a in _aidsFor(shelf)) {
      if ((!shelf.forStore || a.storeSafe) &&
          !(widget.missing && shelf.has(a.id)) &&
          isOffered(a, widget.pack)) {
        (byKind[a.kind] ??= []).add(a);
      }
    }
    List<Aid> choices(AidKind kind) {
      final rows = byKind[kind] ?? const <Aid>[];
      if (rows.isEmpty || (kind != AidKind.translation && kind != AidKind.commentary)) {
        return rows;
      }
      // Preserve catalogue relevance among sources of equal priority.
      final preferred = <Aid>[], installed = <Aid>[], rest = <Aid>[];
      for (final a in rows) {
        if (shelf.preferredSources.contains(a.id)) {
          preferred.add(a);
        } else if (shelf.has(a.id)) {
          installed.add(a);
        } else {
          rest.add(a);
        }
      }
      return [...preferred, ...installed, ...rest];
    }

    if (widget.analysisOnly) {
      final models = choices(AidKind.analysis);
      if (models.length == 1 && isAnalysedBy(info, models.single.model! as AnalysisModel)) {
        return const SizedBox.shrink();
      }
      if (models.isEmpty) return const SizedBox.shrink();
      return ExpansionTile(
        dense: true,
        tilePadding: EdgeInsets.zero,
        title: Text(tr('Analysis model'), style: Theme.of(context).textTheme.labelLarge),
        children: [
          models.length == 1 ? _AidTile(models.single, widget.pack) : _analysis(shelf, models),
        ],
      );
    }
    return StudySections(
      'aids',
      [
        for (final kind in <AidKind>{
          // For a text missing its marks, restoration directly affects the
          // displayed words. Keep it ahead of optional external resources.
          AidKind.points,
          if (info.references == 'bible' || isQuran(widget.pack)) ...[
            AidKind.translation,
            AidKind.crossReferences,
            AidKind.commentary,
            AidKind.dictionary,
            AidKind.edition,
            AidKind.analysis,
          ],
          ...AidKind.values,
        })
          if (choices(kind) case final some
              when some.isNotEmpty || (kind == AidKind.commentary && widget.chapterNotes != null))
            StudySection(kind.name, trMessage(kind.title), [
              SectionTitle(trMessage(kind.title)),
              if (kind == AidKind.commentary) ?widget.chapterNotes,
              if (kind == AidKind.analysis && some.length > 1)
                _analysis(shelf, some)
              else
                for (final a in _all.contains(kind) ? some : some.take(4))
                  _AidTile(
                    a,
                    widget.pack,
                    onBeside: widget.onBeside,
                    onTranslate: widget.onTranslate,
                  ),
              if (some.length > 4 && !_all.contains(kind) && kind != AidKind.analysis)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    key: ValueKey(kind),
                    onPressed: () => setState(() => _all.add(kind)),
                    child: Text(tr('{0} more', [some.length - 4])),
                  ),
                ),
            ]),
      ],
      focused: widget.kinds != null,
      header: widget.header,
    );
  }

  /// Several programs do the same for a language, some of them larger.
  Widget _analysis(Shelf shelf, List<Aid> aids) {
    Aid? first(bool Function(Aid a) test) => aids.where(test).firstOrNull;
    final chosen =
        first((a) => a.id == _analyser) ??
        first((a) => isAnalysedBy(widget.pack.info, a.model! as AnalysisModel)) ??
        first((a) => shelf.installedModels.contains(a.id)) ??
        aids.first;
    return _AidTile(
      chosen,
      widget.pack,
      choice: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: ChoiceMenu<String>(
          label: tr('Model'),
          options: [for (final a in aids) (a.id, '${trMessage(a.title)} · ${a.megabytes} MB')],
          value: chosen.id,
          onChanged: shelf.adding.containsKey((widget.pack.info.id, AidKind.analysis))
              ? null
              : (id) => setState(() => _analyser = id),
        ),
      ),
    );
  }
}

/// Use the saved record even when the user has since changed the default model.
class VowelProvenance {
  VowelProvenance(this.info, this.shelf, {bool applied = true})
    : recorded = applied ? marksNotes(info).join('\n') : '';

  final PackInfo info;
  final Shelf shelf;
  final String recorded;
  late final usedModels = [
    if (recorded.isNotEmpty)
      for (final m in markModelsFor(info.language))
        if (recorded.contains('read by ${m.credit}') || recorded.contains(', and ${m.credit}')) m,
  ];
  late final sources = [
    if (recorded.isNotEmpty)
      for (final p in shelf.packs)
        if (p.id != info.id &&
            (recorded.contains('learnt from ${p.title}') || recorded.contains('; ${p.title}')))
          p,
  ];

  String get label => tr('Vowel marks via {0}', [
    usedModels.isNotEmpty
        ? usedModels.map((m) => trMessage(m.title).split(' (').first).join(' + ')
        : sources.isNotEmpty
        ? sources.first.shownTitle
        : 'CrispFolio',
  ]);

  void show(
    BuildContext context, {
    required String title,
    String? details,
    PackInfo? offered,
    List<(String, double)> scores = const [],
  }) {
    final theme = Theme.of(context).textTheme;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (details != null) Text(details),
              if (scores.isNotEmpty) ...[
                Text(tr('Model scores for added marks, grouped by letter'), style: theme.bodySmall),
                Wrap(
                  textDirection: TextDirection.rtl,
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    for (final (letter, score) in scores)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            letter,
                            style: theme.titleLarge?.copyWith(
                              color: shelf.scoreColors
                                  ? Color.lerp(
                                      Theme.of(context).colorScheme.error,
                                      Theme.of(context).colorScheme.primary,
                                      score,
                                    )
                                  : null,
                            ),
                          ),
                          Text(score.toStringAsFixed(3), style: theme.labelSmall),
                        ],
                      ),
                  ],
                ),
              ],
              if (recorded.isNotEmpty) SelectableText(recorded),
              for (final m in usedModels) ...[
                Credit('${trMessage(m.title)} · ${m.id} · ${m.licence} · ${m.credit}'),
                ModelSource(m.address),
                if (m.sha256 case final sha?) SelectableText('SHA-256 · $sha'),
              ],
              for (final p in [if (offered != null && recorded.isEmpty) offered, ...sources]) ...[
                Credit('${p.id} · ${p.licence.name} · ${p.attribution}'),
                ModelSource(p.source),
              ],
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
      ),
    );
  }
}

class _AidTile extends StatelessWidget {
  const _AidTile(this.aid, this.pack, {this.onBeside, this.onTranslate, this.choice});

  final Aid aid;
  final Pack pack;
  final void Function(String id)? onBeside;
  final VoidCallback? onTranslate;

  /// Chooses another program for the same; it names the one chosen.
  final Widget? choice;

  /// Whether a model or a further text came after the points were added.
  bool _couldBeBetter(Shelf shelf) {
    for (final entry in moreMarksFor(pack.info)) {
      final more = cachedEntryInfo(entry);
      if (shelf.has(more.id) && isMarkedBefore(pack.info, more)) return true;
    }
    final model = markModelFor(shelf, pack.info.language);
    return model != null &&
        isMarkedWithout(pack.info, model, helper: helperOf(shelf, model, pack.info.language));
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context), theme = Theme.of(context).textTheme;
    final id = pack.info.id, entry = aid.entry, model = aid.model;
    final provenance = aid.kind == AidKind.points
        ? VowelProvenance(pack.info, shelf, applied: model == null && !aid.more)
        : null;
    final name = trMessage(aid.title);
    final here = entry != null ? shelf.has(aid.id) : shelf.installedModels.contains(aid.id);
    final loading = shelf.downloads.containsKey(aid.id) || shelf.modelDownloads.containsKey(aid.id);
    final adding = shelf.adding.containsKey((id, aid.kind));

    void add(Future<void> work, String doing, String done) => _tell(
      shelf,
      doing,
      work,
      done: done,
      progress: () => shelf.adding[(id, aid.kind)],
      onCancel: () => shelf.cancelAdding(id, aid.kind),
    );

    final (String title, String? action, VoidCallback? act) = switch (aid.kind) {
      AidKind.analysis when isAnalysedBy(pack.info, model! as AnalysisModel) => (name, null, null),
      AidKind.analysis => (
        name,
        tr('Analyse'),
        () => add(
          shelf.addAnalysis(id, model as AnalysisModel),
          tr('Analysing the words of {0}', [pack.info.shownTitle]),
          tr('{0}: each word is analysed now', [pack.info.shownTitle]),
        ),
      ),
      AidKind.edition when isAnalysisTakenOver(pack.info) => (
        tr('The words have the analysis of {0}', [trTitle(aid.detail)]),
        null,
        null,
      ),
      AidKind.edition => (
        tr('Take over dictionary forms, forms and syntax from another edition: {0}', [
          trTitle(aid.detail),
        ]),
        tr('Take over'),
        () => add(
          shelf.addAnalysisOf(id, entry!),
          tr('Comparing the words of {0}', [pack.info.shownTitle]),
          tr('{0}: each word is analysed now', [pack.info.shownTitle]),
        ),
      ),
      AidKind.words when pack.layerNames.contains('lemma') => (
        tr('Every word has its dictionary form'),
        null,
        null,
      ),
      AidKind.words => (
        tr('Find the dictionary form of every word'),
        tr('Find'),
        () => add(
          shelf.findLemmas(id),
          tr('Finding the dictionary forms of {0}', [pack.info.shownTitle]),
          tr('{0} can now be searched by dictionary form', [pack.info.shownTitle]),
        ),
      ),
      AidKind.names when pack.layerNames.contains(nameLayer) => (
        tr('The names in this text are marked'),
        tr('Show'),
        () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => NamesPage(pack: pack))),
      ),
      AidKind.names => (
        tr('Find the names of persons, places and peoples'),
        tr('Find'),
        () => add(
          shelf.addAnalysis(id, model! as AnalysisModel),
          tr('Finding the names in {0}', [pack.info.shownTitle]),
          tr('{0}: the names are marked now', [pack.info.shownTitle]),
        ),
      ),
      AidKind.points when model != null => (name, null, null),
      AidKind.points when aid.more => (
        tr('Learn the points from this text, too: {0}', [trTitle(aid.title)]),
        null,
        null,
      ),
      AidKind.points when hasAddedMarks(pack.info) && !_couldBeBetter(shelf) => (
        provenance!.label,
        null,
        null,
      ),
      AidKind.points => (
        switch (familyOf(pack.info.language)) {
          'hebrew' => tr('Add the vowel points that this text leaves out'),
          'arabic' => tr('Add the vowel signs that this text leaves out'),
          _ => tr('Add the accents and breathings that this text leaves out'),
        },
        tr('Add'),
        () => add(
          shelf.addPoints(id),
          tr('Adding points and accents to {0}', [pack.info.shownTitle]),
          tr('{0} is shown with points and accents now. Doubtful words are grey.', [
            pack.info.shownTitle,
          ]),
        ),
      ),
      AidKind.meanings when pack.layerNames.contains('sense') => (
        pack.info.notes.contains('Meanings and semantic domains: ${entry!.info().attribution}')
            ? tr('Word senses · {0}', [name])
            : tr('Senses'),
        null,
        null,
      ),
      AidKind.meanings => (
        tr('Word senses · {0}', [name]),
        tr('Add'),
        () => add(
          shelf.addMeanings(id),
          tr('Adding meanings to {0}', [pack.info.shownTitle]),
          tr('Word senses · {0}', [name]),
        ),
      ),
      AidKind.translation when here && onBeside != null => (
        name,
        tr('Show'),
        () => onBeside!(aid.id),
      ),
      AidKind.machine when here && onTranslate != null => (name, tr('Translate'), onTranslate),
      AidKind.search when here => (
        name,
        tr('Search'),
        () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MeaningPage(pack: pack, model: _special(aid.model)),
          ),
        ),
      ),
      _ => (name, null, null),
    };
    final gain = aid.kind == AidKind.points && !here
        ? marksGain(pack.info, aid.id, (id) => shelf.has(id) || shelf.installedModels.contains(id))
        : null;
    final benchmark = gain == null
        ? null
        : tr('In a test, {0} of 100 words were right with it, {1} without', [
            '${gain.withIt}',
            '${gain.without}',
          ]);
    void about() {
      if (model != null) {
        showModelAbout(context, model, details: benchmark);
        return;
      }
      provenance!.show(
        context,
        title: title,
        details: benchmark,
        offered: entry == null ? null : cachedEntryInfo(entry),
      );
    }

    // Models and further texts for the points add nothing by themselves.
    final helps = aid.kind == AidKind.points && (model != null || aid.more);
    final done = action == null && (here || act == null && _isAddition && !helps);
    final marked = aid.kind == AidKind.names && pack.layerNames.contains(nameLayer);
    void get() => entry != null
        ? getEntry(shelf, entry)
        : _tell(
            shelf,
            tr('Downloading: {0}', [name]),
            shelf.getModel(model!),
            done: tr('Ready: {0}', [name]),
            failed: tr('The model could not be downloaded.'),
            progress: () => shelf.modelDownloads[aid.id],
            onCancel: () => shelf.cancelModelDownload(aid.id),
          );
    void cancel() {
      if (adding) {
        shelf.cancelAdding(id, aid.kind);
      } else if (entry != null) {
        shelf.cancelDownload(aid.id);
      } else {
        shelf.cancelModelDownload(aid.id);
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (choice == null) Text(title, style: theme.bodyMedium),
                ?choice,
                if (aid.kind == AidKind.points && here && model is MarkModel && model.experimental)
                  TextButton(
                    onPressed: adding || loading
                        ? null
                        : () => add(
                            shelf.addPoints(id, selected: model),
                            tr('Adding points and accents to {0}', [pack.info.shownTitle]),
                            tr('Experimental vowel signs added. Check each suggestion.'),
                          ),
                    child: Text(tr('Use this experimental model')),
                  ),
                if (aid.kind == AidKind.points && here && model?.id == mishnahRules.id)
                  TextButton(
                    onPressed: adding || loading
                        ? null
                        : () => add(
                            shelf.addPoints(id, mishnah: true),
                            tr('Adding points and accents to {0}', [pack.info.shownTitle]),
                            tr('Kaufmann Mishnah readings'),
                          ),
                    child: Text(tr('Kaufmann Mishnah readings')),
                  ),

                if (!done && !marked)
                  Text(
                    [if (!here) '${aid.megabytes} MB', trMessage(aid.licence)].join(' · '),
                    style: theme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (aid.kind == AidKind.analysis ||
              (aid.kind == AidKind.points &&
                  (model != null || entry != null || provenance!.recorded.isNotEmpty)))
            IconButton(
              tooltip: tr('Technical metadata'),
              icon: const Icon(Icons.info_outline, size: 18),
              onPressed: about,
            ),
          if (loading || adding)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: SizedBox.square(
                    dimension: 20,
                    child: adding
                        ? ValueListenableBuilder<double?>(
                            valueListenable: shelf.progress.adding(id, aid.kind),
                            builder: (_, done, _) => CircularProgressIndicator(
                              strokeWidth: 2.5,
                              value: done ?? shelf.adding[(id, aid.kind)],
                              semanticsLabel: tr('Working on {0}', [name]),
                            ),
                          )
                        : entry != null
                        ? ValueListenableBuilder<int?>(
                            valueListenable: shelf.progress.download(aid.id),
                            builder: (_, live, _) {
                              final bytes = live ?? shelf.downloads[aid.id] ?? 0;
                              final raw = bytes / 1e6 / entry.megabytes;
                              return CircularProgressIndicator(
                                strokeWidth: 2.5,
                                value: raw < 0.98 ? raw : null,
                                semanticsLabel: tr('Working on {0}', [name]),
                              );
                            },
                          )
                        : ValueListenableBuilder<double?>(
                            valueListenable: shelf.progress.model(aid.id),
                            builder: (_, done, _) => CircularProgressIndicator(
                              strokeWidth: 2.5,
                              value: done ?? shelf.modelDownloads[aid.id],
                              semanticsLabel: tr('Working on {0}', [name]),
                            ),
                          ),
                  ),
                ),
                IconButton(
                  tooltip: tr('Cancel'),
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: cancel,
                ),
              ],
            )
          else if (done)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(Icons.check, size: 20, semanticLabel: tr('Installed')),
            )
          else if (action != null)
            FilledButton.tonal(onPressed: act, child: Text(action))
          else
            IconButton.filledTonal(
              tooltip: tr('Download {0}', [name]),
              icon: const Icon(Icons.download),
              onPressed: get,
            ),
        ],
      ),
    );
  }

  bool get _isAddition => const {
    AidKind.words,
    AidKind.names,
    AidKind.points,
    AidKind.meanings,
    AidKind.analysis,
    AidKind.edition,
  }.contains(aid.kind);
}

/// A model that only works for certain languages has to be chosen.
String? _special(LocalModel? model) =>
    model is MeaningSearchModel && model.languages.isNotEmpty ? model.id : null;
