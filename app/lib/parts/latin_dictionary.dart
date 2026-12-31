import 'package:flutter/services.dart' show rootBundle;
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry, catalogue, importTeiDictionary;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/catalogue_cache.dart';
import '../data/notices.dart' show NoticeKind;
import '../data/shelf.dart';
import '../words/words.dart';
import 'offers.dart';

const _sampleId = 'georges-1843-sample';
Future<void> _installSample(Shelf shelf) async {
  final xml = await rootBundle.loadString('assets/georges-1843-sample.xml');
  final dictionary = importTeiDictionary(
    xml,
    PackInfo(
      id: _sampleId,
      title: 'Georges 1843 · Lateinisch-deutsches Handwörterbuch (Auszüge)',
      author: 'Karl Ernst Georges',
      edition: 'Leipzig 1843',
      language: 'la',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'Karl Ernst Georges, Leipzig 1843 · ETH-Bibliothek Zürich, Rar 45845 · PDM 1.0',
      source: 'https://doi.org/10.3931/e-rara-102286',
    ),
  );
  if (!shelf.has(_sampleId)) await shelf.add(dictionary.pack.build());
}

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
    if (choices.isEmpty && shelf.has(_sampleId)) return const SizedBox.shrink();
    final title = trTitle('Latin dictionary');
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: PopupMenuButton<String>(
        tooltip: tr('Download {0}', [title]),
        onSelected: (id) async {
          if (id == _sampleId) {
            try {
              await _installSample(shelf);
            } catch (error) {
              shelf.notices.say(error.toString(), kind: NoticeKind.error);
              return;
            }
          } else {
            await getEntry(shelf, choices.firstWhere((e) => cachedEntryInfo(e).id == id));
          }
          if (context.mounted && shelf.has(id)) onInstalled?.call();
        },
        itemBuilder: (_) => [
          if (!shelf.has(_sampleId))
            PopupMenuItem(
              value: _sampleId,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr('Georges 1843 · Latin–German (selected entries)')),
                subtitle: const Text('ETH-Bibliothek Zürich · PDM 1.0'),
                trailing: const Icon(Icons.add, size: 18),
              ),
            ),
          for (final entry in choices)
            PopupMenuItem(
              value: cachedEntryInfo(entry).id,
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

Uri georgesArticle(String id) => Uri.https(
  'poliorcetes.github.io',
  '/Georges-Lateinisch-Deutsch/',
).replace(fragment: 'georges_$id');

/// Opening the external dictionary is always an explicit action.
/// Only the numeric article fragment is added to the fixed site address.
class LatinHintLine extends StatelessWidget {
  const LatinHintLine(this.hint, {super.key, this.standalone = false});

  final LatinHint hint;
  final bool standalone;

  @override
  Widget build(BuildContext context) {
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
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Georges (de)'),
            onPressed: () async {
              final address = georgesArticle(id);
              if (!await launchUrl(address, mode: LaunchMode.externalApplication) &&
                  context.mounted) {
                ShelfScope.of(context).notices.say(address.toString(), kind: NoticeKind.error);
              }
            },
          ),
      ],
    );
  }
}
