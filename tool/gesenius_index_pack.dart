/// Build the Tier A Gesenius–Buhl 1915 German–Hebrew/Aramaic index pack.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

void main(List<String> args) {
  if (args.length != 2) throw ArgumentError('Expected source.xml new-output.folio');
  final input = File(args.first).readAsBytesSync();
  if (sha256.convert(input).toString() !=
      'd75fb65c458c95f3042b3e2ded38996eaeefbf49d91e99003c31168a3b2fd951') {
    throw const FormatException('Unexpected Gesenius index TEI SHA-256');
  }
  final info = PackInfo(
    id: 'gesenius-buhl-index-de',
    title: 'Gesenius–Buhl 1915 German–Hebrew and Aramaic Index',
    author: 'Friedrich Oswald Kramer; reviewed by A. Walther',
    edition: 'Gesenius–Buhl 17th ed. 1915 · RBT reverse index, 7,071 entries',
    language: 'de',
    licence: Licence.parse('CC-BY-4.0'),
    attribution:
        'Gesenius–Buhl, Hebräisches und aramäisches Handwörterbuch über das Alte Testament '
        '(17th ed., Leipzig 1915); German–Hebrew/Aramaic index by Friedrich Oswald Kramer, '
        'reviewed by A. Walther. Digitized by the Real Bible Translation Project, '
        'https://www.realbible.tech, CC BY 4.0 '
        'https://creativecommons.org/licenses/by/4.0/. CrispFolio derived this reverse index.',
    source: 'https://github.com/matt1260/rbt-hebrew-lexicons',
    revision: 'v2.0.0 · index rows from gesenius_buhl.jsonl.gz',
    references: 'lexicon',
    notes: const [
      'Reverse index of German headwords to Hebrew/Aramaic forms in Gesenius–Buhl '
          '1915; not a German-to-Hebrew translation dictionary. Citation content is '
          'abbreviated as printed in the index.',
      'Derived from the mirrored RBT gesenius_buhl.jsonl.gz; page/scan references '
          'retained. Check the printed page scans before quoting. Raw parent table '
          'and this TEI are mirrored under lexicons/a/gesenius-buhl-index-de/ and '
          'lexicons/a/gesenius-buhl/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != 7071 || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Gesenius index conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) throw FormatException('Empty article $p');
  }
  File(args.last)
    ..createSync(exclusive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
