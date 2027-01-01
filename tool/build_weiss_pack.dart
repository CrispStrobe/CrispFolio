/// Build a local reading pack from the audited Weiss TEI draft.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

void main(List<String> args) {
  if (args.length != 3 && args.length != 4) {
    throw ArgumentError('Usage: TEI AUDIT OUTPUT_DIRECTORY [--sample]');
  }
  final sample = args.length == 4 && args.last == '--sample';
  if (!sample && args.length == 4) throw ArgumentError(args.last);
  final tei = File(args[0]).readAsBytesSync();
  final audit = (jsonDecode(File(args[1]).readAsStringSync()) as Map<String, Object?>);
  final volumes = (audit['volumes']! as List).cast<Map<String, Object?>>();
  const expected = [76, 48, 54];
  if (!sample && volumes.length != expected.length) {
    throw const FormatException('Expected three Weiss volumes');
  }
  for (final (i, volume) in volumes.indexed) {
    if (!sample && (volume['chapter_starts']! as List).length != expected[i]) {
      throw FormatException('Missing chapter bookmarks in volume ${i + 1}');
    }
    if ((volume['empty_chapters']! as List).isNotEmpty) {
      throw FormatException('Empty reading chapters in volume ${i + 1}');
    }
  }
  final id = sample ? 'maimonides-guide-weiss-i33-sample' : 'maimonides-guide-weiss';
  final info = PackInfo(
    id: id,
    title: 'Führer der Unschlüssigen',
    author: 'Moses Maimonides',
    language: 'de',
    translator: 'Adolf Weiss',
    edition: sample ? 'Weiss, I.33 sample' : 'Adolf Weiss, Leipzig 1923–24, three books',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution: audit['credit']! as String,
    source: 'https://sammlungen.ub.uni-frankfurt.de/freimann/content/titleinfo/4228387',
    revision: 'sha256:${sha256.convert(tei)}',
    notes: [
      'Machine transcription draft of the original Weiss edition.',
      'Chapter starts use Frankfurt’s outline and OCR headings. The release audit identifies page-only starts.',
    ],
  );
  final bytes = importTei(
    utf8.decode(tei),
    info,
    paragraphs: true,
    headingsAbove: true,
  ).pack.build();
  final pack = Pack.open(bytes);
  final pages = <String>{};
  for (final mark in pack.annotations.where((a) => a.type == 'page')) {
    if (mark.data['image']?.endsWith('.pdf') == true ||
        (mark.data['image']?.contains('.pdf#') ?? false)) {
      throw const FormatException('PDF locators must not be used as reader images');
    }
    if (mark.data['canvas'] case final String canvas) pages.add(canvas);
  }
  if (!sample) {
    if (pages.length < 1072 || pages.length > 1075) {
      throw FormatException('Unexpected number of indexed Weiss pages: ${pages.length}');
    }
    for (final (book, count) in expected.indexed) {
      for (var chapter = 1; chapter <= count; chapter++) {
        final ref = '${book + 1}.$chapter';
        final passages = pack.resolve(ref);
        final tokens = passages.fold(0, (n, p) => n + pack.end(p) - pack.start(p));
        if (tokens == 0) throw FormatException('No readable pack text at $ref');
      }
    }
  }
  final directory = Directory(args[2])..createSync(recursive: true);
  File('${directory.path}/$id.folio').writeAsBytesSync(bytes);
  final compressed = GZipCodec(level: 9).encode(bytes);
  File('${directory.path}/$id.folio.gz').writeAsBytesSync(compressed);
  final test = pack.resolve('1.33');
  final text = test.take(math.min(12, test.length)).map(pack.passageText).join(' ');
  if (!text.contains('Metaphysik') || !text.contains('Weizenbrot')) {
    throw const FormatException('Weiss I.33 does not contain its verified sample reading');
  }
  stdout.writeln(
    jsonEncode({
      'id': id,
      'passages': pack.passageCount,
      'tokens': pack.tokenCount,
      'compressed_bytes': compressed.length,
      'compressed_sha256': sha256.convert(compressed).toString(),
      'indexed_pages': pages.length,
      'i33_passages': test.length,
      'info': info.toJson(),
    }),
  );
}
