/// Stream the shipped order and the actual reader preview for compare_classical.py.
/// No labels enter the reader. A missing analysis counts as an empty prediction.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Supply one .folio.gz reading pack');
  final bytes = Uint8List.fromList(gzip.decode(File(args.single).readAsBytesSync()));
  final book = Pack.open(bytes);
  final layer = book.layer('camelCandidates');
  if (layer == null || book.info.language != 'ar') {
    throw const FormatException('Expected an Arabic pack with CAMeL readings');
  }
  final text = book.layer('text')!;
  for (var i = 0; i < book.tokenCount; i++) {
    final passage = book.passageOf(i);
    final raw = layer.value(i);
    final forms = raw.isEmpty ? const <Json>[] : decodeArabicCandidates(raw);
    final first = forms.firstOrNull?['diac'];
    final preview = forms.isEmpty ? null : arabicReadingPreview(book, i, forms).form;
    stdout.writeln(
      jsonEncode([
        book.refs[passage],
        i - book.start(passage),
        text.value(i),
        first ?? '',
        preview ?? '',
      ]),
    );
  }
}
