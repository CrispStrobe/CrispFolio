/// Build optional Tier B packs from pinned FreeDict TEI dictionaries.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

class _Spec {
  const _Spec({
    required this.id,
    required this.title,
    required this.author,
    required this.edition,
    required this.language,
    required this.licence,
    required this.attribution,
    required this.pair,
    required this.version,
    required this.sha256,
    required this.articles,
    this.notes = const [],
  });

  final String id, title, author, edition, language, licence, attribution;
  final String pair, version, sha256;
  final int articles;
  final List<String> notes;
}

const _specs = <String, _Spec>{
  'ara-eng': _Spec(
    id: 'freedict-ara-eng',
    title: 'Arabic–English FreeDict Dictionary',
    author: 'Arabeyes.org',
    edition: 'FreeDict 0.6.3 · 52,996 headwords',
    language: 'ar',
    licence: 'GPL-2.0-or-later',
    attribution:
        'Arabeyes.org Wordlist, converted to FreeDict TEI by FreeDict contributors, '
        'GPL-2.0-or-later. Copyright (C) 1999–2017 by the authors listed in AUTHORS; '
        'source and licence files mirrored with the raw archive.',
    pair: 'ara-eng',
    version: '0.6.3',
    sha256: '83215918918264ccbe550ad170f8832dcc11a11a3c80010b1d7e2968f770f44b',
    articles: 52996,
    notes: [
      'Tier B GPL-2.0-or-later: download-only, omitted from store builds.',
      'Modern Standard Arabic wordlist; basic English glosses, not a historical or '
          'vocalized edition. Raw FreeDict .src.tar.xz and TEI are mirrored.',
    ],
  ),
  'tur-deu': _Spec(
    id: 'freedict-tur-deu',
    title: 'Turkish–German FreeDict Dictionary',
    author: 'FreeDict / Ergane project',
    edition: 'FreeDict 0.2.3 · 941 headwords',
    language: 'tr',
    licence: 'GPL-2.0-or-later',
    attribution:
        'Turkish–German FreeDict Dictionary, derived from the Ergane project and maintained '
        'by FreeDict contributors, GPL-2.0-or-later. Copyright (C) 1999–2019 authors in '
        'AUTHORS/ChangeLog; source and licence files mirrored.',
    pair: 'tur-deu',
    version: '0.2.3',
    sha256: 'a3f0d376563b9880d5fc942a0b55eda1348028dd79fe08fede3c28af85280e7f',
    articles: 941,
    notes: [
      'Tier B GPL-2.0-or-later: download-only, omitted from store builds.',
      'Small legacy Ergane/FreeDict wordlist (941 headwords); not a full historical '
          'Turkish–German dictionary.',
    ],
  ),
  'tur-eng': _Spec(
    id: 'freedict-tur-eng',
    title: 'Turkish–English FreeDict Dictionary',
    author: 'FreeDict / Ergane project',
    edition: 'FreeDict 0.3 · 1,026 headwords',
    language: 'tr',
    licence: 'GPL-2.0-or-later',
    attribution:
        'Turkish–English FreeDict Dictionary, derived from the Ergane project and maintained '
        'by FreeDict contributors, GPL-2.0-or-later. Copyright (C) 1999–2017 authors in '
        'AUTHORS/ChangeLog; source and licence files mirrored.',
    pair: 'tur-eng',
    version: '0.3',
    sha256: 'a9cc5988fe83bdb25721696cd321b1fe70d72b7cfa472318419608050338e6f1',
    articles: 1026,
    notes: [
      'Tier B GPL-2.0-or-later: download-only, omitted from store builds.',
      'Small legacy Ergane/FreeDict wordlist (1,026 headwords); not a substitute for '
          'Redhouse or Meninski.',
    ],
  ),
  'ell-lat': _Spec(
    id: 'freedict-ell-lat',
    title: 'Greek–Latin FreeDict+WikDict Dictionary',
    author: 'Wiktionary contributors; Karl Bartel (WikDict)',
    edition: 'FreeDict+WikDict 2026.12.07 · 10,783 headwords',
    language: 'el',
    licence: 'CC-BY-SA-4.0',
    attribution:
        'Modern Greek–Latin FreeDict+WikDict Dictionary. Automatic creation by Karl Bartel '
        '(WikDict), base data from Wiktionary via DBnary; Wiktionary contributors, '
        'CC BY-SA 4.0. Copyright (C) 2002–2026 Wiktionary contributors and '
        '2014–2026 Karl Bartel.',
    pair: 'ell-lat',
    version: '2026.12.07',
    sha256: 'd7add652b1e308ddbfa16929b633564b602f1ec024ac8a1f1875c0da46629d2e',
    articles: 10783,
    notes: [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'This is Modern Greek (el) → Latin, generated from Wiktionary via DBnary; it is '
          'not an Ancient Greek (grc) dictionary. Keep separate from classical Greek aids.',
    ],
  ),
  'lat-deu': _Spec(
    id: 'freedict-lat-deu',
    title: 'Latin–German FreeDict Dictionary',
    author: 'Sebastian Humenda',
    edition: 'FreeDict 1.0.3 · 5,500 headwords',
    language: 'la',
    licence: 'GPL-3.0-or-later',
    attribution:
        'Sebastian Humenda, Lateinisch-Deutsch FreeDict-Wörterbuch, FreeDict 1.0.3, '
        '© 2009–2017 Sebastian Humenda, GPL-3.0-or-later. Created from Humenda’s notes '
        'and checked against some reference sources; source and licence mirrored.',
    pair: 'lat-deu',
    version: '1.0.3',
    sha256: '90aa478f4ae8abc7fe37ecdc7e41fae2704ce04bebd6c40ab323e19cc2174184',
    articles: 5500,
    notes: [
      'Tier B GPL-3.0-or-later: download-only, omitted from store builds.',
      'Condensed modern learner-oriented FreeDict dictionary; not a historical edition. '
          'Regular a-conjugation verbs appear only in infinitive and first-person form; '
          'some translations give only the masculine form. See README.',
    ],
  ),
  'lat-eng': _Spec(
    id: 'freedict-lat-eng',
    title: 'Latin–English FreeDict Dictionary',
    author: 'FreeDict / Ergane project',
    edition: 'FreeDict 0.1.2 · 2,305 headwords',
    language: 'la',
    licence: 'GPL-2.0-or-later',
    attribution:
        'Latin–English FreeDict Dictionary, converted from the Ergane dictionaries and '
        'maintained by FreeDict contributors, GPL-2.0-or-later. Copyright (C) 1999–2017 '
        'authors in AUTHORS/ChangeLog; source and licence files mirrored.',
    pair: 'lat-eng',
    version: '0.1.2',
    sha256: 'ba4fa341cc1d4da05fe54389da73065ee6424f71cba15167c09089a0abefa18a',
    articles: 2305,
    notes: [
      'Tier B GPL-2.0-or-later: download-only, omitted from store builds.',
      'Small legacy Ergane/FreeDict Latin–English wordlist (2,305 headwords); '
          'Lewis & Short and Elementary Lewis remain the main Latin–English dictionaries.',
    ],
  ),
  'ell-deu': _Spec(
    id: 'freedict-ell-deu',
    title: 'Greek–German FreeDict+WikDict Dictionary',
    author: 'Wiktionary contributors; Karl Bartel (WikDict)',
    edition: 'FreeDict+WikDict 2026.12.07 · 18,605 headwords',
    language: 'el',
    licence: 'CC-BY-SA-4.0',
    attribution:
        'Modern Greek–German FreeDict+WikDict Dictionary. Automatic creation by Karl Bartel '
        '(WikDict), base data from Wiktionary via DBnary; Wiktionary contributors, '
        'CC BY-SA 4.0. Copyright (C) 2002–2026 Wiktionary contributors and '
        '2014–2026 Karl Bartel.',
    pair: 'ell-deu',
    version: '2026.12.07',
    sha256: '829a2a59c32757e08101b5903335f57b70ac13ca6062d070f3ea64791a28749d',
    articles: 18605,
    notes: [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Modern Greek (el) → German, generated from Wiktionary via DBnary; '
          'not Ancient Greek (grc). Keep separate from classical Greek aids.',
    ],
  ),
  'ell-eng': _Spec(
    id: 'freedict-ell-eng',
    title: 'Greek–English FreeDict+WikDict Dictionary',
    author: 'Wiktionary contributors; Karl Bartel (WikDict)',
    edition: 'FreeDict+WikDict 2026.12.07 · 43,252 headwords',
    language: 'el',
    licence: 'CC-BY-SA-4.0',
    attribution:
        'Modern Greek–English FreeDict+WikDict Dictionary. Automatic creation by Karl Bartel '
        '(WikDict), base data from Wiktionary via DBnary; Wiktionary contributors, '
        'CC BY-SA 4.0. Copyright (C) 2002–2026 Wiktionary contributors and '
        '2014–2026 Karl Bartel.',
    pair: 'ell-eng',
    version: '2026.12.07',
    sha256: '692317b811560a5b96cb4598bf9d136ba95f697159272c8d6ffd1c27fc5fb80d',
    articles: 43252,
    notes: [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Modern Greek (el) → English, generated from Wiktionary via DBnary; '
          'not Ancient Greek (grc).',
    ],
  ),
  'deu-lat': _Spec(
    id: 'freedict-deu-lat',
    title: 'German–Latin FreeDict+WikDict Dictionary',
    author: 'Wiktionary contributors; Karl Bartel (WikDict)',
    edition: 'FreeDict+WikDict 2026.12.07 · 11,906 headwords',
    language: 'de',
    licence: 'CC-BY-SA-4.0',
    attribution:
        'German–Latin FreeDict+WikDict Dictionary. Automatic creation by Karl Bartel '
        '(WikDict), base data from Wiktionary via DBnary; Wiktionary contributors, '
        'CC BY-SA 4.0. Copyright (C) 2002–2026 Wiktionary contributors and '
        '2014–2026 Karl Bartel.',
    pair: 'deu-lat',
    version: '2026.12.07',
    sha256: 'b7cd56460cebd37af4fc511f1f474aaa76679650efaa5981378de652acdcc073',
    articles: 11906,
    notes: [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'German (de) → Latin, generated from Wiktionary via DBnary; reverse direction '
          'from the Latin→German target matrix.',
    ],
  ),
  'eng-lat': _Spec(
    id: 'freedict-eng-lat',
    title: 'English–Latin FreeDict Dictionary',
    author: 'FreeDict / Ergane project',
    edition: 'FreeDict 0.1.2 · 3,026 headwords',
    language: 'en',
    licence: 'GPL-2.0-or-later',
    attribution:
        'English–Latin FreeDict Dictionary converted from the Ergane dictionaries and '
        'maintained by FreeDict contributors, GPL-2.0-or-later. Copyright (C) 1999–2017 '
        'authors in AUTHORS/ChangeLog; source and licence files mirrored.',
    pair: 'eng-lat',
    version: '0.1.2',
    sha256: '7d702736a2d79fecf2d135e4b604979173420dffe2c25b6bcc1182b74821cc94',
    articles: 3026,
    notes: [
      'Tier B GPL-2.0-or-later: download-only, omitted from store builds.',
      'Small legacy Ergane/FreeDict English–Latin wordlist (3,026 headwords); '
          'reverse direction from the Latin→English target matrix.',
    ],
  ),
};

void main(List<String> args) {
  if (args.length != 3) {
    throw ArgumentError('Expected ara-eng|... source.tei output.folio');
  }
  final spec = _specs[args[0]];
  if (spec == null) throw ArgumentError('Unknown FreeDict pair ${args[0]}');
  final input = File(args[1]).readAsBytesSync();
  if (sha256.convert(input).toString() != spec.sha256) {
    throw const FormatException('Unexpected FreeDict TEI SHA-256');
  }
  final info = PackInfo(
    id: spec.id,
    title: spec.title,
    author: spec.author,
    edition: spec.edition,
    language: spec.language,
    licence: Licence.parse(spec.licence),
    attribution: spec.attribution,
    source: 'https://download.freedict.org/dictionaries/${spec.pair}/${spec.version}/',
    revision: '${spec.version} · TEI SHA-256 ${spec.sha256}',
    references: 'lexicon',
    notes: spec.notes,
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) {
    stderr.writeln('${spec.id}: warnings: ${result.warnings}');
  }
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != spec.articles || pack.info.references != 'lexicon') {
    throw FormatException(
      'Incomplete FreeDict conversion: ${pack.passageCount} != ${spec.articles}',
    );
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) {
      throw FormatException('Empty article $p');
    }
  }
  final output = File(args[2])..createSync(exclusive: true);
  output.writeAsBytesSync(bytes);
  stdout.writeln('${spec.id}: ${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
