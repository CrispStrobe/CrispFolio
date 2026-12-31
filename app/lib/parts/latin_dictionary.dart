import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry, catalogue;
import 'package:material_ui/material_ui.dart';

import '../data/catalogue_cache.dart';
import '../data/shelf.dart';
import '../words/words.dart';
import 'offers.dart';

final _lexica = [
  for (final entry in catalogue)
    if (cachedEntryInfo(entry) case final info
        when info.references == 'lexicon' && familyOf(info.language) == 'latin')
      entry,
];

/// Keep the current word open while downloading. Shelf changes refresh the
/// reader automatically. The standalone search also reruns its current query.
class LatinDictionaryDownloads extends StatelessWidget {
  const LatinDictionaryDownloads({super.key, this.onInstalled});

  final VoidCallback? onInstalled;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    bool outdated(PackInfo info) {
      final installed = shelf.packById(info.id);
      return info.id == 'whitaker-la' &&
          installed != null &&
          installed.source == info.source &&
          installed.revision == info.source.split('/').last &&
          installed.revision != info.revision;
    }

    final choices = [
      for (final entry in _lexica)
        if (cachedEntryInfo(entry) case final info
            when (!shelf.has(info.id) || outdated(info)) &&
                info.licence.availableInCorpus(forStore: shelf.forStore || storeBuild))
          entry,
    ];
    if (choices.isEmpty) return const SizedBox.shrink();
    final title = trTitle('Latin dictionary');
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: PopupMenuButton<CatalogueEntry>(
        tooltip: tr('Download {0}', [title]),
        onSelected: (entry) async {
          await getEntry(shelf, entry);
          if (context.mounted && shelf.has(cachedEntryInfo(entry).id)) onInstalled?.call();
        },
        itemBuilder: (_) => [
          for (final entry in choices)
            PopupMenuItem(
              value: entry,
              enabled: !shelf.downloads.containsKey(cachedEntryInfo(entry).id),
              child: Builder(
                builder: (context) {
                  final info = cachedEntryInfo(entry);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      outdated(info)
                          ? tr('Update {0}', [info.shownEdition!])
                          : info.id == 'whitaker-la'
                          ? info.shownEdition!
                          : info.shownTitle,
                    ),
                    subtitle: Text('${info.licence.name} · ${decimal(entry.size)}'),
                    trailing: Icon(
                      outdated(info) ? Icons.refresh : Icons.download_outlined,
                      size: 18,
                    ),
                  );
                },
              ),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.download_outlined, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(title, style: TextStyle(color: Theme.of(context).colorScheme.primary)),
              ),
              const Icon(Icons.arrow_drop_down, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/// Only for words with no dictionary or editorial reading. Never use a
/// hypothetical lemma as a dictionary key or as a source of vowel lengths.
String? latinGuessText(String word) {
  final guesses = latinHypotheses(word);
  if (guesses.isEmpty) return null;
  final lines = <String>{};
  for (final g in guesses) {
    final r = g.reading;
    lines.add(
      [
        if (g.variant != null) g.variant!,
        r.lemma,
        trGrammar(explainWordClass(r.pos)),
        if (r.features.isNotEmpty) trGrammar(explainFeatures(r.features)),
      ].join(' · '),
    );
  }
  return [tr('Possible analysis from spelling'), ...lines].join('\n');
}

final _georges = _lexica.firstWhere((e) => cachedEntryInfo(e).id == 'georges');

/// Keep the reader on the selected word, including during first installation.
class LatinHintLine extends StatelessWidget {
  const LatinHintLine(this.hint, {super.key, this.standalone = false, this.onInstalled});

  final LatinHint hint;
  final bool standalone;
  final VoidCallback? onInstalled;

  Future<void> _article(BuildContext context, Shelf shelf, String id) async {
    if (!shelf.has('georges')) {
      await getEntry(shelf, _georges);
      if (!context.mounted || !shelf.has('georges')) return;
      onInstalled?.call();
    }
    final pack = await shelf.open('georges');
    if (!context.mounted) return;
    final passage = pack.findExact('georges_$id');
    if (passage == null) return;
    final text = pack.text(pack.start(passage) + 1, pack.end(passage));
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Georges · ${pack.layer('text')!.value(pack.start(passage))}'),
        scrollable: true,
        content: SizedBox(width: 580, child: SelectableText(text, semanticsLabel: text)),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final ready = shelf.has('georges');
    final prefix = standalone ? "${trLanguage('la')} · " : '';
    final text = hint.gloss.startsWith('${hint.lemma}, ')
        ? hint.gloss
        : '${hint.lemma} · ${hint.gloss}';
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('$prefix$text', style: Theme.of(context).textTheme.titleMedium),
        if (hint.article case final id?)
          TextButton.icon(
            icon: Icon(ready ? Icons.menu_book_outlined : Icons.download_outlined, size: 16),
            label: Text(ready ? 'Georges (de)' : 'Georges (de) · ${decimal(_georges.size)}'),
            onPressed: shelf.downloads.containsKey('georges')
                ? null
                : () => _article(context, shelf, id),
          ),
      ],
    );
  }
}
