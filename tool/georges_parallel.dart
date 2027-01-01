import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const sources = {
  'vulgata': ('latVUC', '9be91c7f2adb3e3d82ded5aaf4d2b6f3f410645f743ea26610c71f531a476606'),
  'luther': ('deu1912', '290ed6d012f7ea2ec7c76a4aa9b178c804cd27e06db386c7d3196363730f80dc'),
  'elberfelder': ('deuelo', '7de20fddff68d6508558001586c8d062a7f33c3ef20079cb3b4d7504b341cc20'),
};

Future<Pack> loadEdition(String directory, String id) async {
  final (file, digest) = sources[id]!;
  final bytes = await File('$directory/$file.zip').readAsBytes();
  if (sha256.convert(bytes).toString() != digest) throw FormatException('Unexpected $file archive');
  return Pack.open((await entryOf(id).build((uri, {range}) async => bytes)).pack.build());
}

/// Require reciprocal one-to-one links. Leave missing or merged verses unpaired.
Map<String, String>? parallelVerse(Pack source, String ref, Pack translation) {
  final p = source.findExact(ref);
  if (p == null) return null;
  final q = alongside(source, p, translation).singleOrNull;
  if (q == null || alongside(translation, q, source).singleOrNull != p) return null;
  final text = translation.text(translation.start(q), translation.end(q)).trim();
  if (text.isEmpty) return null;
  return {'ref': translation.refs[q], 'text': text};
}

Future<void> main(List<String> args) async {
  if (args.length != 2) throw ArgumentError('ARCHIVE_DIRECTORY CRISPEMBED_NLP_DIRECTORY');
  final refs = <String>{};
  for (final suite in ['passages', 'challenge', 'affection', 'parallel_trial']) {
    for (final line in await File('${args[1]}/georges_$suite.tsv').readAsLines()) {
      final ref = line.split('\t').first;
      if (RegExp(r'^[A-Z0-9]{3}\.\d+\.\d+$').hasMatch(ref)) refs.add(ref);
    }
  }
  final source = await loadEdition(args.first, 'vulgata');
  final output = {for (final ref in refs) ref: <String, Object?>{}};
  for (final id in ['luther', 'elberfelder']) {
    final translation = await loadEdition(args.first, id);
    for (final ref in refs) {
      output[ref]![id] = parallelVerse(source, ref, translation);
    }
  }
  stdout.writeln(jsonEncode(output));
}
