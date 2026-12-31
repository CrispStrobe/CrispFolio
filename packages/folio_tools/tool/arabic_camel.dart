/// Prepares Arabic reading candidates using the same CrispEmbed analyzer and
/// context model as CrispOffice. Uses caller-supplied, local verified bundles.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

const _fields = ['lex', 'diac', 'root', 'pos', 'gen', 'num', 'cas', 'vox', 'mod', 'per', 'asp'];
const _clitics = ['prc0', 'prc1', 'prc1.5', 'prc2', 'prc3', 'enc0', 'enc1', 'enc2', 'stt'];
const _credit =
    'Arabic analyses: Camel Morph MSA v1.0, NYU Abu Dhabi, CC BY 4.0. '
    'Context ranking: CrispEmbed model trained on Arabic Wikipedia, CC BY-SA 4.0. '
    'Candidates were generated automatically and have not been checked in this edition.';

Future<void> main(List<String> args) async {
  final flags = args.skip(5).toSet();
  final includeResearchFields = flags.contains('--all-candidates');
  final classical = flags.contains('--classical');
  if (args.length < 5 || flags.difference({'--all-candidates', '--classical'}).isNotEmpty) {
    stderr.writeln(
      'Usage: dart run tool/arabic_camel.dart '
      '<crispembed-ar-morph> <database manifest> <model manifest> <input.folio> <output.folio> '
      '[--all-candidates] [--classical]',
    );
    exitCode = 64;
    return;
  }
  final [executable, database, model, input, output] = args.take(5).toList();
  if (File(output).existsSync()) throw FileSystemException('Choose a new output file', output);
  final bytes = await File(input).readAsBytes();
  final compressed = bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b;
  final pack = Pack.open(compressed ? Uint8List.fromList(gzip.decode(bytes)) : bytes);
  if (!const {'ar', 'ara'}.contains(pack.info.language.split('-').first)) {
    throw const FormatException('Expected an Arabic edition');
  }

  final temporary = await Directory.systemTemp.createTemp('folio-arabic-');
  try {
    final sentences = <List<(int?, String)>>[];
    final text = pack.layer('text')!, after = pack.layer('after')!;
    final stops = RegExp(r'[.!?؟؛۔]');
    for (var p = 0; p < pack.passageCount; p++) {
      var sentence = <(int?, String)>[];
      for (var t = pack.start(p); t < pack.end(p); t++) {
        final word = text.value(t).trim();
        if (word.isEmpty || RegExp(r'\s').hasMatch(word)) continue;
        sentence.add((t, word));
        final punctuation = stops.firstMatch(after.value(t));
        if (punctuation != null) {
          sentence.add((null, punctuation[0]!));
          sentences.add(sentence);
          sentence = [];
        }
      }
      if (sentence.isNotEmpty) sentences.add(sentence);
    }
    final inputSentences = File('${temporary.path}/sentences.tsv');
    await inputSentences.writeAsString(
      [for (final sentence in sentences) sentence.map((t) => t.$2).join('\t')].join('\n'),
    );
    final resultPath = '${temporary.path}/analyses.jsonl';
    String digest(String path) => sha256.convert(File(path).readAsBytesSync()).toString();
    final run = await Process.run(executable, [
      '--manifest',
      database,
      '--sha256',
      digest(database),
      '--model-manifest',
      model,
      '--model-sha256',
      digest(model),
      if (classical) ...['--ranking', 'classical'],
      '--sentences',
      inputSentences.path,
      '--out',
      resultPath,
    ]);
    if (run.exitCode != 0) throw StateError('CrispEmbed exited ${run.exitCode}: ${run.stderr}');
    final rows = await File(resultPath).readAsLines();
    if (rows.length != sentences.length) throw const FormatException('Missing sentence analyses');

    final layer = List.filled(pack.tokenCount, '');
    for (final (s, sentence) in sentences.indexed) {
      final row = jsonDecode(rows[s]) as Map<String, Object?>;
      final results = (row['tokens'] as List<Object?>).cast<Map<String, Object?>>();
      if (row['s'] != s || results.length != sentence.length) {
        throw const FormatException('Morphology output does not match the edition');
      }
      for (final (i, (token, _)) in sentence.indexed) {
        if (token == null) continue;
        final row = results[i];
        final analyses = (row['analyses'] as List<Object?>).cast<List<Object?>>();
        final ranks = (row['rank'] as List<Object?>).cast<int>();
        final scores = (row['score'] as List<Object?>).cast<num>();
        final preferred = classical ? (row['classicalRank'] as List<Object?>?)?.cast<int>() : ranks;
        if (analyses.length != ranks.length ||
            analyses.length != scores.length ||
            preferred == null ||
            preferred.length != analyses.length) {
          throw const FormatException('Incomplete morphology ranking');
        }
        final order = List.generate(analyses.length, (index) => index)
          ..sort((a, b) {
            final rank = preferred[a].compareTo(preferred[b]);
            return rank == 0 ? a.compareTo(b) : rank;
          });
        final candidates = <String, Map<String, Object?>>{};
        for (final a in order) {
          final features = Map<String, String>.fromEntries([
            for (final pair in analyses[a].cast<List<Object?>>())
              if (pair[1] is String && pair[1] != 'na')
                MapEntry(pair[0] as String, pair[1] as String),
          ]);
          final reading = {
            for (final key in _fields)
              if (features.containsKey(key)) key: features[key],
          };
          // Keep the existing identity and ordering of displayed readings.
          // The research export also needs the analyzer's tied rank groups
          // and clitic features, which are different from display-list position.
          candidates.putIfAbsent(
            jsonEncode(reading),
            () => {
              ...reading,
              if (classical) 'modernOrder': a,
              if (classical || includeResearchFields) 'nativeRank': ranks[a],
              if (includeResearchFields) ...{
                'contextScore': scores[a],
                for (final key in _clitics)
                  if (features.containsKey(key)) key: features[key],
              },
            },
          );
        }
        if (candidates.isNotEmpty) layer[token] = jsonEncode(candidates.values.toList());
      }
    }
    final notes = {
      ...pack.info.notes,
      _credit,
      if (classical) 'Classical Arabic reading order uses spelling and case cues from CrispEmbed.',
    };
    final annotated = PackBuilder.from(pack, info: pack.info.withNotes(notes.toList()))
      ..layer('camelCandidates', layer);
    await File(output).writeAsBytes(annotated.build());
    stdout.writeln(
      'Prepared ${layer.where((word) => word.isNotEmpty).length} of ${pack.tokenCount} tokens.',
    );
  } finally {
    await temporary.delete(recursive: true);
  }
}
