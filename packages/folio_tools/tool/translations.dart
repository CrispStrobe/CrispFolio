import 'dart:convert';
import 'dart:io';

import 'package:folio_import/folio_import.dart';

/// Writes who translated what, for the dataset (`catalog/translations.jsonl`): a line for each
/// text in the corpus that is a translation, with its author, work, language, translator and
/// source, in this order. A volume has a line for every work in it.
///
///     dart run packages/folio_tools/tool/translations.dart catalog/translations.jsonl
Future<void> main(List<String> arguments) async {
  if (arguments.length != 1) {
    stderr.writeln('Usage: translations.dart <file>');
    exitCode = 64;
    return;
  }
  final corpus = corpusOf(await corpusTexts(collections));
  final lines = <String>[];
  for (final author in corpus.authors) {
    for (final work in author.works) {
      for (final language in work.languages) {
        for (final by in language.translators) {
          if (language.original && by.translator == null) continue;
          for (final text in by.variants) {
            if (text.isScan) continue;
            lines.add(
              jsonEncode({
                'author': author.author,
                'work': work.title,
                'language': language.language,
                // Null: the source does not say. `Anonymous`: nobody knows.
                'translator': by.translator,
                'source': text.collection?.title ?? text.info.source,
                'id': text.id,
                'edition': ?text.info.edition,
                'begins_at': ?work.placeIn(text.id),
                'licence': text.licence.id,
              }),
            );
          }
        }
      }
    }
  }
  File(arguments.single).writeAsStringSync('${lines.join('\n')}\n');
  stdout.writeln('${lines.length} translations');
}
