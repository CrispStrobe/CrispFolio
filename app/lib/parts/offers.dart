import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/notices.dart';
import '../data/shelf.dart';
import '../pages/meaning_page.dart';
import 'common.dart';

/// Downloads [entry] and says how it went. The user can go on meanwhile.
Future<void> getEntry(Shelf shelf, CatalogueEntry entry) async {
  final info = entry.info();
  await _tell(
    shelf,
    'Downloading ${info.title}',
    shelf.install(entry),
    done: '${info.title} is ready',
    failed: '${info.title} could not be downloaded.',
    progress: () => _share(shelf, entry),
  );
}

/// The size is approximate, so the end of it is left open.
double? _share(Shelf shelf, CatalogueEntry entry) {
  final share = (shelf.downloads[entry.info().id] ?? 0) / 1e6 / entry.megabytes;
  return share < 0.98 ? share : null;
}

Future<void> _tell(
  Shelf shelf,
  String doing,
  Future<void> work, {
  required String done,
  String failed = '',
  double? Function()? progress,
}) async {
  try {
    await shelf.notices.during(doing, work, progress: progress);
    shelf.notices.say(done);
  } catch (e) {
    shelf.notices.say('$failed ${explain(e)}'.trim(), kind: NoticeKind.error);
  }
}

/// What helps with reading [pack], to download and to use.
class ReadingAids extends StatefulWidget {
  const ReadingAids(this.pack, {super.key, this.kinds, this.onBeside, this.onTranslate});

  final Pack pack;

  /// Only these. Without them, everything.
  final Set<AidKind>? kinds;

  /// Shows another text beside this one.
  final void Function(String id)? onBeside;
  final VoidCallback? onTranslate;

  @override
  State<ReadingAids> createState() => _ReadingAidsState();
}

class _ReadingAidsState extends State<ReadingAids> {
  final _all = <AidKind>{};
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    final shelf = ShelfScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => shelf.loadModels().ignore());
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context), info = widget.pack.info;
    // What people have done, no program does again.
    final checked = widget.pack.layerNames.contains('morph') && !isGuessed(info);
    final aids = [
      for (final a in aidsFor(info, readers: shelf.readers, canHold: shelf.canHold))
        if ((widget.kinds?.contains(a.kind) ?? true) && !(checked && a.kind == AidKind.analysis)) a,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final kind in AidKind.values)
          if ([
                for (final a in aids)
                  if (a.kind == kind) a,
              ]
              case final some when some.isNotEmpty) ...[
            SectionTitle(kind.title),
            for (final a in _all.contains(kind) ? some : some.take(4))
              _AidTile(a, widget.pack, onBeside: widget.onBeside, onTranslate: widget.onTranslate),
            if (some.length > 4 && !_all.contains(kind))
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => setState(() => _all.add(kind)),
                  child: Text('${some.length - 4} more'),
                ),
              ),
          ],
      ],
    );
  }
}

class _AidTile extends StatelessWidget {
  const _AidTile(this.aid, this.pack, {this.onBeside, this.onTranslate});

  final Aid aid;
  final Pack pack;
  final void Function(String id)? onBeside;
  final VoidCallback? onTranslate;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context), theme = Theme.of(context).textTheme;
    final id = pack.info.id, entry = aid.entry, model = aid.model;
    final here = entry != null ? shelf.has(aid.id) : shelf.installedModels.contains(aid.id);
    final loading = shelf.downloads.containsKey(aid.id) || shelf.modelDownloads.containsKey(aid.id);
    final adding = shelf.adding.containsKey((id, aid.kind));

    void add(Future<void> work, String doing, String done) => _tell(
      shelf,
      doing,
      work,
      done: '${pack.info.title}: $done',
      progress: () => shelf.adding[(id, aid.kind)],
    );

    final (String title, String? action, VoidCallback? act) = switch (aid.kind) {
      AidKind.analysis when isAnalysedBy(pack.info, model!) => (
        'Analysed by a program: ${aid.title}',
        null,
        null,
      ),
      AidKind.analysis => (
        'Find class, form and dictionary form of every word, and what it depends on. ${aid.title}',
        'Analyse',
        () => add(
          shelf.addAnalysis(id, model as AnalysisModel),
          'Analysing the words of ${pack.info.title}',
          'each word is analysed now',
        ),
      ),
      AidKind.words when pack.layerNames.contains('lemma') => (
        'Every word has its dictionary form',
        null,
        null,
      ),
      AidKind.words => (
        'Find the dictionary form of every word',
        'Find',
        () => add(
          shelf.findLemmas(id),
          'Finding the dictionary forms of ${pack.info.title}',
          'can now be searched by dictionary form',
        ),
      ),
      AidKind.meanings when pack.layerNames.contains('sense') => (
        'Every word has its meaning at its place',
        null,
        null,
      ),
      AidKind.meanings => (
        'What each word means at its place, with its semantic domain. ${aid.title}',
        'Add',
        () => add(
          shelf.addMeanings(id),
          'Adding meanings to ${pack.info.title}',
          'each word shows its meaning now',
        ),
      ),
      AidKind.translation when here && onBeside != null => (
        aid.title,
        'Show',
        () => onBeside!(aid.id),
      ),
      AidKind.machine when here && onTranslate != null => (aid.title, 'Translate', onTranslate),
      AidKind.search when here => (
        aid.title,
        'Search',
        () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MeaningPage(pack: pack, model: _special(aid.model)),
          ),
        ),
      ),
      _ => (aid.title, null, null),
    };
    final done = action == null && (here || act == null && _isAddition);
    void get() => entry != null
        ? getEntry(shelf, entry)
        : _tell(
            shelf,
            'Downloading: ${aid.title}',
            shelf.getModel(model!),
            done: 'Ready: ${aid.title}',
            failed: 'The model could not be downloaded.',
            progress: () => shelf.modelDownloads[aid.id],
          );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.bodyMedium),
                if (!done)
                  Text(
                    [if (!here) '${aid.megabytes} MB', aid.licence].join(' · '),
                    style: theme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (loading || adding)
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  value: adding
                      ? shelf.adding[(id, aid.kind)]
                      : entry != null
                      ? _share(shelf, entry)
                      : shelf.modelDownloads[aid.id],
                  semanticsLabel: 'Working on ${aid.title}',
                ),
              ),
            )
          else if (done)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(Icons.check, size: 20, semanticLabel: 'Installed'),
            )
          else if (action != null)
            FilledButton.tonal(onPressed: act, child: Text(action))
          else
            IconButton.filledTonal(
              tooltip: 'Download ${aid.title}',
              icon: const Icon(Icons.download),
              onPressed: get,
            ),
        ],
      ),
    );
  }

  bool get _isAddition =>
      const {AidKind.words, AidKind.meanings, AidKind.analysis}.contains(aid.kind);
}

/// A model that only works for certain languages has to be chosen.
String? _special(LocalModel? model) =>
    model is MeaningSearchModel && model.languages.isNotEmpty ? model.id : null;
