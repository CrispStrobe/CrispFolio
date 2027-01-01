import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart';
import '../data/shelf.dart';
import '../pages/reader_page.dart';
import '../words/words.dart';
import 'common.dart';
import 'offers.dart';

/// The texts of [work] by language and source: editions of the original and
/// translations, to download and to read.
class WorkTexts extends StatefulWidget {
  const WorkTexts(
    this.work, {
    super.key,
    this.reading,
    this.without = const {},
    this.onRead,
    this.onGet,
  });

  final CorpusWork work;

  /// The text on the page. Its language comes last then, because who reads it
  /// asks for another one.
  final PackInfo? reading;

  /// Texts that are not to be shown.
  final Set<String> without;

  /// Opens one of them, if not in a reader of its own.
  final void Function(String id)? onRead;

  /// Downloads one of them, if more is to be done than that.
  final void Function(String id)? onGet;

  /// Whether [text] is offered. Neither a facsimile nor another volume can stand beside the
  /// text on the page.
  bool shows(CorpusText text) =>
      !without.contains(text.id) &&
      !(reading != null && (text.isScan || work.areApart(text.id, reading!.id)));

  @override
  State<WorkTexts> createState() => _WorkTextsState();

  Widget _editions(BuildContext context, List<LanguageGroup<CorpusText>> groups) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final language in groups)
          if (language.variants.any(shows)) ...[
            SectionTitle(trLanguage(language.language)),
            for (final by in language.translators)
              if ([
                    for (final t in by.variants)
                      if (shows(t)) t,
                  ]
                  case final texts when texts.isNotEmpty) ...[
                // Between the language and the sources, since several can have the same translation.
                if (by.translator != null || !language.original)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Icon(Icons.translate, size: 18, semanticLabel: tr('Translation')),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(shownTranslator(by.translator), style: theme.titleSmall),
                        ),
                      ],
                    ),
                  ),
                for (final MapEntry(key: source, value: some) in _bySource(texts).entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(source, style: theme.labelMedium),
                  ),
                  // Above the books: there can be ninety.
                  if (_missingBooks(shelf, some) case final books when books.length > 1)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        icon: const Icon(Icons.download),
                        label: Text(
                          tr('Download all {0} books ({1})', [
                            books.length,
                            decimal(CatalogueEntry.sizeOf(_megabytes(books))),
                          ]),
                        ),
                        onPressed: () => unawaited(
                          getBooks(shelf, work.shownTitle, [for (final t in books) t.entry]),
                        ),
                      ),
                    ),
                  for (final t in some)
                    if (t.isScan)
                      ?t.facsimile?.tile()
                    else
                      OfferTile(
                        t.entry,
                        key: ValueKey(t.id),
                        // Bibles have names, though, books of a work have numbers, and a
                        // volume with several works has another title. Some texts have another
                        // author in one of the two places where they stand.
                        inWork:
                            work.title == work.author ||
                                work.partOf(t.id) != null ||
                                work.holdsMore(t.id) ||
                                alsoWorks.containsKey(t.id)
                            ? null
                            : work.shownTitle,
                        note: work.holdsMore(t.id) ? tr('Holds other works, too') : null,
                        onRead: onRead != null
                            ? () => onRead!(t.id)
                            : work.placeIn(t.id) != null
                            ? () => unawaited(_readVolume(context, shelf, t.id))
                            : null,
                        onGet: onGet == null ? null : () => onGet!(t.id),
                      ),
                ],
              ],
          ],
      ],
    );
  }

  /// Opens a volume with several works where this one begins, or where the reader left it.
  Future<void> _readVolume(BuildContext context, Shelf shelf, String id) async {
    String? ref;
    try {
      ref = work.readingPlaceIn(await shelf.open(id), last: shelf.places[id]);
    } on Object {
      // The reader says what is wrong with it.
    }
    if (context.mounted) await openReader(context, id, ref: ref);
  }

  /// The books among [texts], all from one source, that are not here yet. Not the volumes of a
  /// series such as the Patrologia: together they are larger than most devices have room for.
  List<CorpusText> _missingBooks(Shelf shelf, List<CorpusText> texts) {
    final missing = [
      for (final t in texts)
        if (!t.isScan &&
            work.partOf(t.id) != null &&
            !shelf.has(t.id) &&
            !shelf.downloads.containsKey(t.id))
          t,
    ];
    return _megabytes(missing) > 300 ? const [] : missing;
  }

  static num _megabytes(List<CorpusText> texts) =>
      texts.fold<num>(0, (sum, t) => sum + t.entry.megabytes);

  Map<String, List<CorpusText>> _bySource(List<CorpusText> texts) {
    final sources = <String, List<CorpusText>>{};
    // What is from the same source as the text on the page is divided like it.
    final same = work.variants.where((t) => t.id == reading?.id).firstOrNull?.collection?.id;
    for (final t in [
      for (final t in texts)
        if (t.collection?.id == same) t,
      for (final t in texts)
        if (t.collection?.id != same) t,
    ]) {
      final source = t.facsimile?.witness.shelfmark ?? t.shownSource;
      (sources[source] ??= []).add(t);
    }
    return sources;
  }
}

class _WorkTextsState extends State<WorkTexts> {
  String? _language;

  @override
  void didUpdateWidget(WorkTexts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.work.key != oldWidget.work.key || widget.reading?.id != oldWidget.reading?.id) {
      _language = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final work = widget.work;
    final last = widget.reading?.language.split('-').first;
    final groups = last == null
        ? work.languages
        : work.languagesFor(ShelfScope.of(context), last: last);
    final counts = <String, int>{};
    for (final group in groups) {
      final count = group.variants.where(widget.shows).length;
      if (count > 0) counts[group.language] = count;
    }
    final filter = counts.containsKey(_language) ? _language : null;
    if (counts.length < 2) return widget._editions(context, groups);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final code in <String?>[null, ...counts.keys])
              ChoiceChip(
                key: ValueKey('edition-language-$code'),
                label: Text(
                  code == null ? tr('All languages') : '${trLanguage(code)} (${counts[code]})',
                ),
                selected: filter == code,
                onSelected: (active) => setState(() => _language = active ? code : null),
              ),
          ],
        ),
        widget._editions(context, [
          for (final group in groups)
            if (filter == null || filter == group.language) group,
        ]),
      ],
    );
  }
}
