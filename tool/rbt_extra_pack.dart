/// Build Tier A RBT Fürst 1867 and Gesenius–Tregelles 1857 packs.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const _base =
    'Real Bible Translation Project, https://www.realbible.tech, CC BY 4.0 '
    'https://creativecommons.org/licenses/by/4.0/. Printed work public domain. '
    'CrispFolio TEI/pack conversion from the RBT release v2.0.0.';

void main(List<String> args) {
  if (args.length != 3) throw ArgumentError('Expected fuerst|tregelles source.xml out.folio');
  final key = args[0], input = File(args[1]).readAsBytesSync();
  final digest = sha256.convert(input).toString();
  final PackInfo info;
  if (key == 'fuerst') {
    if (digest != '2f4fea74d1705e14eca9c10f3ae3aed8632db8a0f0b82cdc8a7a924062b3c190') {
      throw const FormatException('Unexpected Fürst TEI SHA-256');
    }
    info = PackInfo(
      id: 'fuerst-1867-en',
      title: 'Fürst Hebrew and Chaldee Lexicon (1867) · English',
      author: 'Julius Fürst; translated by Samuel Davidson',
      edition: 'London 1867 · RBT full-text transcription, 12,293 entries',
      language: 'hbo',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'Julius Fürst, A Hebrew & Chaldee Lexicon to the Old Testament, translated by '
          'Samuel Davidson (1867). $_base Includes Aramaic entries and cross-references.',
      source: 'https://github.com/matt1260/rbt-hebrew-lexicons',
      revision: 'v2.0.0',
      references: 'lexicon',
      notes: const [
        'RBT transcription is AI-assisted; check the named page scan before quoting. '
            'Full articles include etymologies, cognates, citations and cross-references.',
        'Raw fuerst.jsonl.gz and generated TEI are mirrored at lexicons/a/fuerst-1867/.',
      ],
    );
  } else if (key == 'tregelles') {
    if (digest != '2a35b4438d6f21b59c1945ff1c2e5507e4604d6cadafb59cec5080e8ee0c7a26') {
      throw const FormatException('Unexpected Gesenius–Tregelles TEI SHA-256');
    }
    info = PackInfo(
      id: 'gesenius-tregelles-en',
      title: 'Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857, extracts)',
      author: 'Wilhelm Gesenius; translated by S. P. Tregelles',
      edition: '1857 · RBT short extracts, needs_review, 7,506 entries',
      language: 'hbo',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'Wilhelm Gesenius, Hebrew and Chaldee Lexicon to the Old Testament Scriptures, '
          'translated by S. P. Tregelles (1857). $_base',
      source: 'https://github.com/matt1260/rbt-hebrew-lexicons',
      revision: 'v2.0.0',
      references: 'lexicon',
      notes: const [
        'Short extracts, not full articles; RBT marks every row unchecked/needs_review. '
            'Use the named page scans for the full printed articles.',
        'Raw gesenius_tregelles.jsonl.gz and generated TEI are mirrored at '
            'lexicons/a/gesenius-tregelles-1857/.',
      ],
    );
  } else {
    throw ArgumentError('Unknown key $key');
  }
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('$key warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  final expected = key == 'fuerst' ? 12293 : 7506;
  if (pack.passageCount != expected || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete $key conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) throw FormatException('Empty article $p');
  }
  File(args[2])
    ..createSync(exclusive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
