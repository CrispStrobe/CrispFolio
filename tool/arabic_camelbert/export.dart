/// Exports the current candidate lists for selected passages without changing the pack.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  final wordsOnly = args.isNotEmpty && args.last == '--words-only';
  final positional = wordsOnly ? args.take(args.length - 1).toList() : args;
  if (positional.length < 2) {
    stderr.writeln(
      'Usage: dart run tool/arabic_camelbert/export.dart PACK (--all | REF [REF ...]) [--words-only]',
    );
    exitCode = 64;
    return;
  }
  final pack = Pack.open(File(positional.first).readAsBytesSync());
  stdout.writeln(exportJson(pack, positional.skip(1).toList(), wordsOnly: wordsOnly));
}

String exportJson(Pack pack, List<String> refs, {bool wordsOnly = false}) {
  final words = pack.layer('text')!, after = pack.layer('after')!;
  final candidates = pack.layer('camelCandidates');
  if (!wordsOnly && candidates == null) {
    throw const FormatException('Expected a pack with CAMeL Morph candidates');
  }
  final all = refs.length == 1 && refs.last == '--all';
  final requested = all ? {for (var p = 0; p < pack.passageCount; p++) pack.refs[p]} : refs.toSet();
  if (!all && requested.length != refs.length) {
    throw const FormatException('Passage references must be unique');
  }
  final passages = [
    for (var p = 0; p < pack.passageCount; p++)
      if (requested.contains(pack.refs[p]))
        {
          'ref': pack.refs[p],
          'tokens': [
            for (var i = pack.start(p); i < pack.end(p); i++)
              {
                'word': words.value(i),
                'after': after.value(i),
                'candidates': wordsOnly || candidates!.value(i).isEmpty
                    ? const <Object?>[]
                    : jsonDecode(candidates.value(i)),
              },
          ],
        },
  ];
  if (passages.length != requested.length ||
      !requested.containsAll(passages.map((passage) => passage['ref']))) {
    throw const FormatException('At least one requested passage is missing from this edition');
  }
  return jsonEncode(passages);
}
