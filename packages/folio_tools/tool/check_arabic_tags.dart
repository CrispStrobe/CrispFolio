/// An explicit, local evaluation. No source text is printed or uploaded.
/// Usage: dart packages/folio_tools/tool/check_arabic_tags.dart morphology.txt
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';

const _classes = {
  'V': 'VERB',
  'N': 'NOUN',
  'PN': 'PROPN',
  'PRON': 'PRON',
  'P': 'ADP',
  'ADJ': 'ADJ',
  'CONJ': 'CCONJ',
};

Future<void> main(List<String> args) async {
  final info = PackInfo(
    id: 'qac-check',
    title: 'Local evaluation',
    language: 'ar',
    source: 'local',
    licence: Licence.parse('LicenseRef-Unknown'),
    attribution: 'QAC',
  );
  final pack = Pack.open(
    importQuranMorphology(await File(args.single).readAsString(), info).pack.build(),
  );
  final library = FolderLibrary.standard();
  final refs = {'1.1', for (var s = 2; s <= 114; s += 5) '$s.1', '2.255', '114.1'};
  final tag = pack.layer('tag')!;
  try {
    for (final model in crispNlpOptions('ar')) {
      for (final bare in [false, true]) {
        var words = 0, matched = 0, unknown = 0, eligible = 0, agree = 0;
        for (final ref in refs) {
          final p = pack.find(ref).single;
          final source = pack.passageText(p);
          final input = bare ? ArabicNlpInput(source) : null;
          final result = await predictCrispNlp(
            model,
            library.modelFile(model.id),
            input?.input ?? source,
          );
          final analysis = input?.restore(result) ?? result;
          final tokens = (analysis['tokens']! as List<Object?>).cast<Json>();
          final pos = {for (final t in tokens) (t['start'], t['end']): t['pos']};
          for (final word in editionWordSpans(pack, p)) {
            words++;
            final label = pos[(word.start, word.end)];
            if (label == null) continue;
            matched++;
            if (label == 'X') unknown++;
            if (word.to != word.from + 1) continue;
            final reference = _classes[tag.value(word.from)];
            if (reference == null) continue;
            eligible++;
            if (label == reference) agree++;
          }
        }
        stdout.writeln(
          jsonEncode({
            'model': model.id,
            'withoutVowels': bare,
            'verses': refs.length,
            'words': words,
            'exactSpans': matched,
            'unclassified': unknown,
            'singleSegmentComparable': eligible,
            'sameClass': agree,
          }),
        );
      }
    }
  } finally {
    await library.close();
  }
}
