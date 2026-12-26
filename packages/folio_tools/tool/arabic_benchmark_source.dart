/// Imports only the source passages used in the classical morphology benchmark.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const _sources = {
  'munqidh': (
    title: 'al-Munqidh min al-ḍalāl',
    author: 'Abū Ḥāmid al-Ghazālī',
    edition: 'OpenITI 0505Ghazali.Munqidh.Shamela0009246-ara1',
    source:
        'https://raw.githubusercontent.com/OpenITI/0525AH/54df944932a726b19c9fc93da4d68ce044a70bb6/data/0505Ghazali/0505Ghazali.Munqidh/0505Ghazali.Munqidh.Shamela0009246-ara1',
    sha256: 'a9d2ea465cb311b05d0a263035ea51b877f0bd7dc0a53e247531481377b0695a',
    refs: ['1.1', '1.2', '1.3', '2.1', '2.2', '2.3'],
  ),
  'hayy': (
    title: 'Ḥayy ibn Yaqẓān',
    author: 'Ibn Ṭufayl',
    edition: 'OpenITI 0581IbnTufayl.HayyIbnYaqzan.Shamela0009734-ara1',
    source:
        'https://raw.githubusercontent.com/OpenITI/0600AH/b9d1ba7f5ebe8250b4a3df6f4e54d51eb2806b1f/data/0581IbnTufayl/0581IbnTufayl.HayyIbnYaqzan/0581IbnTufayl.HayyIbnYaqzan.Shamela0009734-ara1',
    sha256: 'e91fbf65205f2e6af3407817e5a53f16a8519e039d0ff039a15be800283e94ab',
    refs: ['1.1', '1.2', '1.3'],
  ),
};

void main(List<String> args) {
  if (args.length != 3 || !_sources.containsKey(args.first)) {
    stderr.writeln(
      'Usage: dart run packages/folio_tools/tool/arabic_benchmark_source.dart (munqidh|hayy) SOURCE.txt OUTPUT.folio',
    );
    exitCode = 64;
    return;
  }
  final [id, input, output] = args;
  if (File(output).existsSync()) throw FileSystemException('Choose a new output file', output);
  final source = _sources[id]!;
  final bytes = File(input).readAsBytesSync();
  if (sha256.convert(bytes).toString() != source.sha256) {
    throw const FormatException('Source does not match the pinned OpenITI edition');
  }
  final info = PackInfo(
    id: '$id-arabic-benchmark',
    title: source.title,
    author: source.author,
    edition: source.edition,
    language: 'ar',
    licence: Licence.parse('CC-BY-NC-SA-4.0'),
    source: source.source,
    attribution: 'Open Islamicate Texts Initiative. Selected passages for this benchmark.',
    revision: 'sha256:${source.sha256}',
  );
  final imported = Pack.open(importOpenIti(utf8.decode(bytes), info).pack.build());
  final sample = PackBuilder(info);
  final text = imported.layer('text')!, after = imported.layer('after')!;
  for (var p = 0; p < imported.passageCount; p++) {
    final ref = imported.refs[p];
    if (!source.refs.contains(ref)) continue;
    sample.passage(ref, lead: imported.lead(p));
    for (var i = imported.start(p); i < imported.end(p); i++) {
      sample.token(text.value(i), after: after.value(i));
    }
  }
  if (sample.passageCount != source.refs.length) {
    throw const FormatException('The source is missing benchmark passages');
  }
  File(output).writeAsBytesSync(sample.build());
}
