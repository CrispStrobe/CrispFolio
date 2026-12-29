// Private helper for chabadtext_local.py. Never registers downloadable entries.
import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  final dir = Directory(args.single);
  for (final id in ['torat-chaim', 'shaarei-orah', 'derech-mitzvotecha']) {
    final row = jsonDecode(File('${dir.path}/$id.json').readAsStringSync()) as Map;
    if (row['id'] != id) throw FormatException('Unexpected work');
    final pages = row['pages'] as List;
    final info = PackInfo(
      id: 'local-chabadtext-$id',
      title: row['title'] as String,
      author: row['author'] as String,
      language: 'he',
      licence: Licence.parse('LicenseRef-Unknown'),
      edition: 'ChabadText · 2026-03-07 · selected articles',
      source: row['source'] as String,
      attribution: [
        'Private reading only. ChabadText contributors. Archive footer GFDL 1.3 or later. Live contributions CC BY-NC-SA 4.0. Imported material may have other terms. Text extracted with formatting and tables omitted.',
        for (final page in pages) "${page['title']} ${page['source']} ${page['history']}",
      ].join('\n'),
    );
    final builder = PackBuilder(info);
    for (final page in pages) {
      for (final (i, paragraph) in (page['paragraphs'] as List).indexed) {
        builder.passage("${page['title']}.${i + 1}");
        final tokens = (paragraph as String).split(' ');
        for (final (j, word) in tokens.indexed) {
          builder.token(word, after: j == tokens.length - 1 ? '' : ' ');
        }
      }
    }
    final bytes = builder.build();
    final pack = Pack.open(bytes);
    if (pack.info.licence.openCorpus ||
        pack.passageCount == 0 ||
        pack.passageCount != builder.passageCount ||
        {for (var i = 0; i < pack.passageCount; i++) pack.refs[i]}.length != pack.passageCount) {
      throw StateError('Invalid private pack');
    }
    File('${dir.path}/${info.id}.folio').writeAsBytesSync(bytes);
    print('$id: ${pages.length} articles, ${pack.passageCount} passages');
  }
}
