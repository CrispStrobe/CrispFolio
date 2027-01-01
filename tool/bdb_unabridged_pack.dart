/// Build the Tier A unabridged BDB Hebrew–English pack.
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
      '6dc179297591eb2bc0afb96aa3d887f4f5335b763cff09c0f2991542d0626ea1') {
    throw const FormatException('Unexpected unabridged BDB TEI SHA-256');
  }
  final info = PackInfo(
    id: 'bdb-unabridged',
    title: 'Brown-Driver-Briggs Hebrew and English Lexicon (unabridged)',
    author: 'Francis Brown; S. R. Driver; Charles A. Briggs',
    edition: 'Oxford 1906 · unabridged transcription, 10,022 entries',
    language: 'hbo',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Francis Brown, S. R. Driver and Charles A. Briggs, A Hebrew and English '
        'Lexicon of the Old Testament (Oxford: Clarendon Press, 1906), public domain. '
        'Unabridged transcription provided by Tim Morton (Bible Analyzer), revised and '
        'formatted by Eliran Wong (eliranwong/unabridged-BDB-Hebrew-lexicon), '
        'public-domain document. CrispFolio stripped HTML to plain Unicode text; not '
        'independently collated against print.',
    source: 'https://github.com/eliranwong/unabridged-BDB-Hebrew-lexicon',
    revision: '6e8326c6884f8ef1399c7a365d660da9bb9e2d01',
    references: 'lexicon',
    notes: const [
      'Unabridged BDB, separate from and fuller than the existing OpenScriptures '
          '`bdb` catalogue entry; 10,022 entries with Strong numbers where supplied. '
          'No modern editorial changes to the BDB text beyond formatting/refs in the source.',
      'HTML markup and navigation boxes stripped; scripture references remain text '
          'and unresolved placeholders may remain. Raw CSV zip, README and TEI are '
          'mirrored at lexicons/a/bdb-unabridged/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != 10022 || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete unabridged BDB conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) throw FormatException('Empty article $p');
  }
  File(args.last)
    ..createSync(exclusive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
