/// Build optional, source-attributed reading packs offline. The pinned TSVs
/// under STAGE/sources can also be regenerated with arabic_tatoeba.py.
///
/// dart run tool/arabic_tatoeba.dart STAGE
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const revision = '2026-12-26';
const sources = {
  'de': ('German', 2730, '4e2d7fcc4d148fb7a2c0a4a3dfaf9c037ebaaf8b745f0b107723a8fd1dceb7a8'),
  'en': ('English', 20000, '1d6171a2571e9fd4a506850a17ec63a63aaccb2ab9d4a6d63fcf0194e5b4aab8'),
};

void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Expected a staging directory');
  final stage = args.single;
  Directory('$stage/packs').createSync(recursive: true);
  for (final language in sources.keys) {
    final (name, count, digest) = sources[language]!;
    final id = 'tatoeba-ar-$language';
    final source = File('$stage/sources/tatoeba-$revision/$id.tsv.gz');
    final bytes = gzip.decode(source.readAsBytesSync());
    if (sha256.convert(bytes).toString() != digest) throw FormatException('Unexpected TSV for $id');
    final arabic = StringBuffer(), translations = StringBuffer(), links = StringBuffer();
    final rows = <List<String>>[];
    for (final line in const LineSplitter().convert(utf8.decode(bytes))) {
      final fields = line.split('\t');
      if (fields.length != 14 ||
          fields[1] != 'ara' ||
          fields[8] != (language == 'de' ? 'deu' : 'eng')) {
        throw FormatException('Unexpected pair in $id');
      }
      arabic.writeln(fields.take(7).join('\t'));
      translations.writeln(fields.skip(7).join('\t'));
      links.writeln('${fields[0]}\t${fields[7]}');
      rows.add(fields);
    }
    final result = importTatoeba(
      PackInfo(
        id: id,
        title: 'Tatoeba Arabic and $name',
        edition: 'Tatoeba linked Arabic and $name sentences',
        language: 'ar',
        licence: Licence.parse('CC-BY-2.0-FR'),
        attribution:
            'Tatoeba contributors, CC BY 2.0 FR or CC0 1.0 per sentence, https://tatoeba.org',
        source: 'https://tatoeba.org/en/downloads',
        revision: revision,
        notes: [
          '$count direct links, one $name translation per Arabic sentence. Text unchanged.',
          'Community contributions. Sentences and links may contain errors.',
          'Individual credits and terms are in the Tatoeba annotations.',
          'https://creativecommons.org/licenses/by/2.0/fr/',
          'https://creativecommons.org/publicdomain/zero/1.0/',
        ],
      ),
      source: arabic.toString(),
      translation: translations.toString(),
      links: links.toString(),
      sourceLanguage: 'ar',
      translationLanguage: language,
      allowedLicences: const {'CC-BY-2.0-FR', 'CC0-1.0'},
      defaultLicence: '',
      requireAttribution: true,
    );
    final builder = result.pack;
    if (result.warnings.isNotEmpty ||
        rows.length != count ||
        builder.annotations.length != count * 2) {
      throw FormatException('$id lost pairs: ${result.warnings}');
    }
    // A private lookup column on the first token of each sentence. This keeps
    // the reader from decoding the entire pack's JSON annotations per lookup.
    final credits = List.filled(builder.tokenCount, '');
    for (final note in builder.annotations) {
      if (note.start == note.end) throw FormatException('Missing text for ${note.data}');
      credits[note.start] = jsonEncode(note.data);
    }
    builder.layer('tatoeba-credit~', credits);
    final raw = builder.build();
    final compressed = gzip.encode(raw);
    final pack = Pack.open(Uint8List.fromList(gzip.decode(compressed)));
    final index = pack.layer('tatoeba-credit~')!;
    for (var p = 0; p < pack.passageCount; p++) {
      final row = rows[p ~/ 2], offset = p.isOdd ? 7 : 0;
      final data = pack.annotations[p].data;
      if (row[offset] != data['id'] ||
          row[offset + 1] != data['source_language'] ||
          row[offset + 2].trimRight() != pack.passageText(p) ||
          row[offset + 3] != data['author'] ||
          row[offset + 6] != data['licence'] ||
          (p.isOdd ? data['source_id'] != row[0] : data['links'] != row[7]) ||
          index.value(pack.start(p)) != jsonEncode(data)) {
        throw FormatException('$id passage $p failed round trip');
      }
    }
    final target = File('$stage/packs/$id.folio.gz')..writeAsBytesSync(compressed);
    print(
      '${sha256.convert(compressed)}  ${target.path} (${compressed.length} bytes, $count pairs)',
    );
  }
}
