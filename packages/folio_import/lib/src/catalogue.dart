import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'biblical.dart';
import 'islamicate.dart';
import 'lexicon.dart';
import 'report.dart';

/// Loads the text at an address. The caller decides how: network, cache, file.
typedef Fetch = Future<String> Function(Uri address);

/// A text the tools can download and turn into a pack.
class CatalogueEntry {
  CatalogueEntry(this.info, this._build);

  /// Creates a fresh description, because each build records its own revision.
  final PackInfo Function() info;
  final Future<ImportResult> Function(PackInfo info, Fetch fetch) _build;

  Future<ImportResult> build(Fetch fetch) => _build(info(), fetch);
}

Uri _raw(String path) => Uri.parse('https://raw.githubusercontent.com/$path');

/// Runs [load] on [items], a few at a time, and keeps their order.
Future<List<String>> _all(Iterable<Uri> items, Fetch load) async {
  final list = items.toList();
  final out = List.filled(list.length, '');
  var next = 0;
  await Future.wait([
    for (var worker = 0; worker < 8; worker++)
      () async {
        while (next < list.length) {
          final i = next++;
          out[i] = await load(list[i]);
        }
      }(),
  ]);
  return out;
}

String _two(int n) => '$n'.padLeft(2, '0');

const _cherith = 'Glosses © Cherith Analytics, by Andi Wu, CC BY 4.0';
const _step =
    'Data created by www.STEPBible.org based on work at Tyndale House Cambridge, CC BY 4.0';

/// Texts and dictionaries whose terms have been reviewed for download.
final List<CatalogueEntry> catalogue = [
  CatalogueEntry(
    () => PackInfo(
      id: 'sblgnt',
      title: 'Novum Testamentum Graece',
      edition: 'SBL Greek New Testament, with MACULA Greek morphology and glosses',
      language: 'grc',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'SBLGNT © 2010 Society of Biblical Literature and Logos Bible Software, CC BY 4.0. '
          'MACULA Greek Linguistic Datasets © Biblica, Inc., available at https://github.com/Clear-Bible/macula-greek/, CC BY 4.0. '
          '$_cherith',
      source: 'https://github.com/Clear-Bible/macula-greek',
      references: 'bible',
      notes: const ['Semantic domains (UBS) are left out: they are not openly licensed.'],
    ),
    (info, fetch) async => importMacula(
      const LineSplitter().convert(
        await fetch(_raw('Clear-Bible/macula-greek/main/SBLGNT/tsv/macula-greek-SBLGNT.tsv')),
      ),
      info,
    ),
  ),
  CatalogueEntry(
    () => PackInfo(
      id: 'wlc',
      title: 'Biblia Hebraica',
      edition: 'Westminster Leningrad Codex, with Open Scriptures morphology from MACULA Hebrew',
      language: 'hbo',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'Westminster Leningrad Codex, tanach.us. Morphology: Open Scriptures Hebrew Bible Project, CC BY 4.0. '
          'MACULA Hebrew Linguistic Datasets © Biblica, Inc., available at https://github.com/Clear-Bible/macula-hebrew/, CC BY 4.0. '
          '$_cherith',
      source: 'https://github.com/Clear-Bible/macula-hebrew',
      references: 'bible',
      notes: const [
        'Semantic domains (UBS) are left out: they are not openly licensed.',
        'Articles that exist only as the vowel of a preposition are left out.',
      ],
    ),
    (info, fetch) async => importMacula(
      const LineSplitter().convert(
        await fetch(
          Uri.parse(
            'https://media.githubusercontent.com/media/'
            'Clear-Bible/macula-hebrew/main/WLC/tsv/macula-hebrew.tsv',
          ),
        ),
      ),
      info,
    ),
  ),
  CatalogueEntry(
    () => PackInfo(
      id: 'lxx-swete',
      title: 'Septuaginta',
      edition: 'H. B. Swete, The Old Testament in Greek, with Morpheus morphology',
      language: 'grc',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution:
          'Swete, transcribed by the First1KGreek Project, CC BY-SA 4.0. Morphology: QuantForgeSoftware/lxx with Morpheus, CC BY-SA 4.0',
      source: 'https://github.com/QuantForgeSoftware/lxx',
      references: 'bible',
      notes: const [
        'Morphology is automatic and not checked by hand; `guess:yes` finds words without a real analysis.',
        'The text has remaining recognition errors.',
        'Chapter and verse numbers follow Swete and can differ from the Hebrew, above all in Psalms and Jeremiah.',
      ],
    ),
    (info, fetch) async {
      const base = 'QuantForgeSoftware/lxx/main/data';
      final books = await fetch(_raw('$base/books.tsv'));
      final names = [
        for (final line in books.split('\n').skip(1))
          if (line.split('\t') case [final code, final abbr, ...])
            _raw('$base/morph-morpheus/${code.padLeft(3, '0')}-$abbr.txt'),
      ];
      return importLxx(books, await _all(names, fetch), info);
    },
  ),
  _stepLexicon(
    'tbesg',
    'Brief lexicon of biblical Greek',
    'Translators Brief lexicon of Extended Strongs for Greek, based on Abbott-Smith',
    'grc',
    'TBESG - Translators Brief lexicon of Extended Strongs for Greek - STEPBible.org CC BY.txt',
  ),
  // STEPBible's brief Hebrew lexicon (TBESH) is left out on purpose: its
  // definitions come from Online Bible, whose permission it says is needed.
  CatalogueEntry(
    () => PackInfo(
      id: 'bdb',
      title: 'Hebrew and English Lexicon (Brown, Driver, Briggs)',
      edition: 'Open Scriptures Hebrew Lexicon',
      language: 'hbo',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Open Scriptures Hebrew Bible Project, CC BY 4.0. Text in the public domain',
      source: 'https://github.com/openscriptures/HebrewLexicon',
      references: 'lexicon',
      notes: const [
        'Work in progress: some articles are only outlines, and words in Arabic, Syriac and '
            'other scripts are often missing.',
      ],
    ),
    (info, fetch) async {
      const base = 'openscriptures/HebrewLexicon/master';
      return importBdb(
        await fetch(_raw('$base/BrownDriverBriggs.xml')),
        await fetch(_raw('$base/LexicalIndex.xml')),
        await fetch(_raw('$base/AugIndex.xml')),
        info,
      );
    },
  ),
  _stepLexicon(
    'lsj',
    'Greek-English Lexicon (Liddell, Scott, Jones)',
    'Translators Formatted full LSJ Bible lexicon: the full articles for biblical words',
    'grc',
    'TFLSJ  0-5624 - Translators Formatted full LSJ Bible lexicon - STEPBible.org CC BY.txt',
  ),
  CatalogueEntry(
    () => PackInfo(
      id: 'aquifer-dictionary',
      title: 'Aquifer Open Bible Dictionary',
      language: 'en',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution:
          'Mission Mutual, adapted from Tyndale Open Bible Dictionary © 2023 Tyndale House Publishers, CC BY-SA 4.0',
      source: 'https://github.com/BibleAquifer/AquiferOpenBibleDictionary',
      references: 'lexicon',
    ),
    (info, fetch) => _aquifer(info, fetch, 'AquiferOpenBibleDictionary', [
      for (var i = 1; i <= 26; i++) '$i'.padLeft(3, '0'),
    ]),
  ),
  CatalogueEntry(
    () => PackInfo(
      id: 'aquifer-notes',
      title: 'Aquifer Open Study Notes',
      language: 'en',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution:
          'Mission Mutual, adapted from Tyndale Open Study Notes © 2023 Tyndale House Publishers, CC BY-SA 4.0',
      source: 'https://github.com/BibleAquifer/AquiferOpenStudyNotes',
      references: 'commentary',
    ),
    (info, fetch) =>
        _aquifer(info, fetch, 'AquiferOpenStudyNotes', [for (var i = 1; i <= 66; i++) _two(i)]),
  ),
  CatalogueEntry(
    () => PackInfo(
      id: 'masnavi-1',
      title: 'Masnavi-ye Maʿnavi, book 1',
      author: 'Jalāl al-Dīn Rūmī',
      edition: 'Ganjoor',
      language: 'fa',
      licence: Licence.parse('CC-BY-NC-SA-4.0'),
      attribution: 'Ganjoor, https://ganjoor.net, CC BY-NC-SA 4.0',
      source: 'https://github.com/ganjoor/ganjoor-data',
      notes: const ['Couplets are counted through the book and can differ from Nicholson.'],
    ),
    (info, fetch) async {
      const base = 'ganjoor/ganjoor-data/main/poets';
      final book = _object(await fetch(_raw('$base/moulavi/masnavi/daftar1/_cat.json')));
      final poems = (book['Poems'] as List<Object?>).cast<Map<String, Object?>>();
      final files = await _all([for (final p in poems) _raw('$base${p['FullUrl']}.json')], fetch);
      return importGanjoor(files.map(_object), info, book: '1');
    },
  ),
  CatalogueEntry(
    () => PackInfo(
      id: 'munqidh',
      title: 'al-Munqidh min al-ḍalāl',
      author: 'Abū Ḥāmid al-Ghazālī',
      edition: 'OpenITI 0505Ghazali.Munqidh.Shamela0009246',
      language: 'ar',
      licence: Licence.parse('CC-BY-NC-SA-4.0'),
      attribution: 'OpenITI corpus, CC BY-NC-SA 4.0',
      source: 'https://github.com/OpenITI/0525AH',
    ),
    (info, fetch) async => importOpenIti(
      await fetch(
        _raw(
          'OpenITI/0525AH/master/data/0505Ghazali/0505Ghazali.Munqidh/'
          '0505Ghazali.Munqidh.Shamela0009246-ara1',
        ),
      ),
      info,
    ),
  ),
];

CatalogueEntry _stepLexicon(
  String id,
  String title,
  String edition,
  String language,
  String file,
) => CatalogueEntry(
  () => PackInfo(
    id: id,
    title: title,
    edition: edition,
    language: language,
    licence: Licence.parse('CC-BY-4.0'),
    attribution: _step,
    source: 'https://github.com/STEPBible/STEPBible-Data',
    references: 'lexicon',
  ),
  (info, fetch) async => importStepLexicon(
    await fetch(_raw('STEPBible/STEPBible-Data/master/Lexicons/${Uri.encodeComponent(file)}')),
    info,
  ),
);

Map<String, Object?> _object(String json) => jsonDecode(json) as Map<String, Object?>;

Future<ImportResult> _aquifer(
  PackInfo info,
  Fetch fetch,
  String repository,
  List<String> files,
) async {
  final result = ImportResult(PackBuilder(info));
  final contents = await _all([
    for (final f in files) _raw('BibleAquifer/$repository/main/eng/json/$f.content.json'),
  ], fetch);
  for (final c in contents) {
    importAquifer(jsonDecode(c) as List<Object?>, result);
  }
  return result;
}
