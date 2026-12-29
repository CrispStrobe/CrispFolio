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

/// Short, independently written reading hints for common vocabulary. These
/// are neither downloaded dictionary articles nor contextual translations.
const _glosses = <String, (String, String, String)>{
  'principium': ('beginning, origin', 'Anfang, Ursprung', 'début, origine'),
  'creo': ('create, bring into being', 'erschaffen, hervorbringen', 'créer, faire naître'),
  'deus': ('god, deity', 'Gott, Gottheit', 'dieu, divinité'),
  'caelum': ('sky, heaven', 'Himmel', 'ciel'),
  'coelum': ('sky, heaven', 'Himmel', 'ciel'),
  'terra': ('earth, land', 'Erde, Land', 'terre, sol'),
  'sum': ('be, exist', 'sein, existieren', 'être, exister'),
  'inanis': ('empty, vain', 'leer, nichtig', 'vide, vain'),
  'vacuus': ('empty, unoccupied', 'leer, unbesetzt', 'vide, inoccupé'),
  'tenebrae': ('darkness', 'Finsternis', 'ténèbres'),
  'facies': ('face, surface', 'Gesicht, Oberfläche', 'visage, surface'),
  'abyssus': ('depths, abyss', 'Tiefe, Abgrund', 'profondeurs, abîme'),
  'spiritus': ('breath, spirit', 'Atem, Geist', 'souffle, esprit'),
  'fero': ('carry, bear', 'tragen, bringen', 'porter, apporter'),
  'aqua': ('water', 'Wasser', 'eau'),
  'dico': ('say, speak', 'sagen, sprechen', 'dire, parler'),
  'fio': ('become, happen', 'werden, geschehen', 'devenir, arriver'),
  'lux': ('light', 'Licht', 'lumière'),
  'lumen': ('light, lamp', 'Licht, Leuchte', 'lumière, lampe'),
  'video': ('see, perceive', 'sehen, wahrnehmen', 'voir, apercevoir'),
  'bonus': ('good', 'gut', 'bon'),
  'divido': ('divide, separate', 'teilen, trennen', 'diviser, séparer'),
  'appello': ('call, name', 'nennen, anreden', 'appeler, nommer'),
  'dies': ('day', 'Tag', 'jour'),
  'nox': ('night', 'Nacht', 'nuit'),
  'facio': ('do, make', 'tun, machen', 'faire, réaliser'),
  'vesper': ('evening', 'Abend', 'soir'),
  'mane': ('in the morning', 'am Morgen', 'le matin'),
  'unus': ('one', 'eins, ein', 'un'),
  'firmamentum': ('support, firmament', 'Stütze, Himmelsgewölbe', 'appui, firmament'),
  'verbum': ('word', 'Wort', 'mot, parole'),
  'vita': ('life', 'Leben', 'vie'),
  'homo': ('human being', 'Mensch', 'être humain'),
  'mundus': ('world', 'Welt', 'monde'),
  'dominus': ('master, lord', 'Herr', 'maître, seigneur'),
  'pater': ('father', 'Vater', 'père'),
  'filius': ('son', 'Sohn', 'fils'),
  'amo': ('love', 'lieben', 'aimer'),
  'lego': ('read, gather', 'lesen, sammeln', 'lire, recueillir'),
  'scribo': ('write', 'schreiben', 'écrire'),
  'do': ('give', 'geben', 'donner'),
  'venio': ('come', 'kommen', 'venir'),
  'et': ('and, also', 'und, auch', 'et, aussi'),
  'in': ('in, into', 'in, hinein', 'dans, en'),
  'autem': ('but, however', 'aber, jedoch', 'mais, cependant'),
  'super': ('above, over', 'über, oberhalb', 'au-dessus de, sur'),
  'non': ('not', 'nicht', 'ne … pas'),
};

final _index = {for (final entry in _glosses.entries) fold(entry.key, 'la'): entry};

String? latinHint(Iterable<String> lemmas) {
  for (final lemma in lemmas) {
    final entry = _index[fold(lemma, 'la')];
    if (entry == null) continue;
    final (en, de, fr) = entry.value;
    final gloss = switch (appLanguage) {
      'de' => de,
      'fr' => fr,
      _ => en,
    };
    return '${entry.key} · $gloss';
  }
  return null;
}
