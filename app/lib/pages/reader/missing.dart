part of '../reader_page.dart';

/// In place of a text that a link or the address names and that is not on this
/// device: what it is, the way to get it, and the other languages of the work.
class _MissingText extends StatefulWidget {
  const _MissingText(this.id, {this.ref, required this.compared});

  final List<String> compared;

  final String id;
  final String? ref;

  @override
  State<_MissingText> createState() => _MissingTextState();
}

class _MissingTextState extends State<_MissingText> {
  Future<(CorpusWork, CorpusText?)?>? _known;

  CorpusText? _direct;
  (String, bool)? _lookup;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(_MissingText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id != oldWidget.id) _resolve();
  }

  void _resolve() {
    final shelf = ShelfScope.of(context);
    final lookup = (widget.id, shelf.forStore);
    if (_lookup == lookup) return;
    _lookup = lookup;
    _direct = standaloneReading(shelf, widget.id);
    if (!storeBuild && !shelf.forStore && localQuranSource(widget.id) != null) return;
    _known = _direct == null ? knownText(shelf, widget.id) : null;
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context), theme = Theme.of(context).textTheme;
    if (!storeBuild && !shelf.forStore && localQuranSource(widget.id) != null) {
      final entry = quranEditions.singleWhere((e) => e.info().id == widget.id);
      return PageFrame(
        title: entry.info().shownTitle,
        children: [
          Text(describe(entry.info())),
          Credit(entry.info().attribution),
          FilledButton.icon(
            icon: const Icon(Icons.file_open_outlined),
            label: Text(tr('Import')),
            onPressed: () => getScriptureEdition(context, shelf, entry),
          ),
        ],
      );
    }
    return FutureBuilder(
      key: ValueKey(_lookup),
      future: _known,
      builder: (context, found) {
        if (_direct == null && found.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        void loadEditions() {
          final lookup = knownText(shelf, widget.id);
          setState(() {
            _known = lookup;
          });
        }

        final retry = TextButton.icon(
          icon: const Icon(Icons.refresh),
          label: Text(tr('Retry')),
          onPressed: loadEditions,
        );
        if (_direct == null && found.hasError) {
          return PageFrame(
            title: tr('Text'),
            children: [
              Message(explain(found.error!), icon: Icons.error_outline),
              retry,
            ],
          );
        }
        final work = found.data?.$1;
        final text = _direct ?? found.data?.$2;
        final author = work?.author ?? text?.info.author ?? '';
        final title = work?.title ?? text?.info.title;
        final entry = text?.entry;
        // A shared comparison should be ready when the primary edition
        // opens. Only offer known, permitted editions of the same work.
        final additional = <CatalogueEntry>[
          if (entry != null)
            for (final id in widget.compared.toSet())
              if (id != widget.id && !shelf.has(id))
                if (standaloneReading(shelf, id)?.entry case final other?
                    when isSameWork(entry.info(), other.info()))
                  other,
        ];
        final groupBusy = additional.any((e) => shelf.downloads.containsKey(e.info().id));
        final loading = shelf.downloads.containsKey(widget.id);
        final others = work == null
            ? null
            : WorkTexts(work, reading: entry?.info(), without: {widget.id});
        return PageFrame(
          title: work?.shownTitle ?? text?.info.shownTitle ?? tr('Text'),
          actions: const [LanguageMenu(), SizedBox(width: 8)],
          children: [
            if (author != title && author.isNotEmpty)
              Text(shownAuthor(author), style: theme.titleMedium),
            if (entry == null)
              Message(tr('The text "{0}" is not installed', [widget.id]))
            else ...[
              Message(
                [
                  tr('This text is not on this device yet.'),
                  if (widget.ref case final ref? when ref.isNotEmpty)
                    tr('Once it is downloaded, it opens at {0}.', [
                      shownRef(ref, entry.info().references),
                    ]),
                ].join(' '),
                icon: Icons.download_outlined,
              ),
              OfferTile(entry, language: true, from: text!.shownSource),
              if (additional.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(tr('Compare with'), style: theme.titleSmall),
                for (final other in additional) OfferTile(other, language: true),
                if (!loading)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.view_column_outlined),
                      label: Text(tr('Download and compare')),
                      onPressed: groupBusy || shelf.offlineOnly
                          ? null
                          : () => unawaited(
                              getBooks(
                                shelf,
                                [entry, ...additional].map((e) => e.info().shownTitle).join(' · '),
                                [...additional, entry],
                              ),
                            ),
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              if (!loading)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.download),
                    label: Text(tr('Download and read')),
                    // The page looks again when the text is there.
                    onPressed: groupBusy || shelf.offlineOnly
                        ? null
                        : () => unawaited(getEntry(shelf, entry)),
                  ),
                ),
            ],
            if (_direct != null && _known == null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.library_books_outlined),
                  label: Text(tr('Translations and other editions')),
                  onPressed: loadEditions,
                ),
              )
            else if (found.connectionState == ConnectionState.waiting)
              const LinearProgressIndicator()
            else if (found.hasError) ...[
              Message(explain(found.error!), icon: Icons.error_outline),
              retry,
            ] else if (others != null) ...[
              if (others.work.variants.any(others.shows))
                Padding(
                  padding: const EdgeInsets.only(top: 28),
                  child: Text(
                    tr('Translations and other editions'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              others,
            ] else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false),
                  child: Text(tr('Library')),
                ),
              ),
          ],
        );
      },
    );
  }
}
