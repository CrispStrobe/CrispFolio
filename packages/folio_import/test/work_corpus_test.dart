@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  late final Uri root;
  setUpAll(() async {
    final here = await Isolate.resolvePackageUri(
      Uri.parse('package:folio_import/folio_import.dart'),
    );
    root = here!.resolve('../../../');
  });

  test('the books of an edition, in order', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    List<String> books(String id) => [
      for (final a in corpus.authors)
        for (final w in a.works) ...w.booksWith(id).map((t) => t.id),
    ];
    expect(books('latin-library.varro-ll9'), [
      for (var n = 5; n <= 10; n++) 'latin-library.varro-ll$n',
    ]);
    // Neither the fragments nor the edition that is one text.
    expect(books('latin-library.varro-frag'), isEmpty);
    expect(books('lacus-curtius.varro'), isEmpty);
    expect(books('pg57.hom-in-matthaeum-01'), hasLength(90));
  });

  test('every title of the list leads texts to their work', () async {
    final scans = File.fromUri(root.resolve('app/assets/medieval_sources.json'));
    final corpus = Corpus.of([
      for (final t in await corpusTexts(collections)) t.facts,
      // Facsimiles have works, too.
      for (final w in (jsonDecode(scans.readAsStringSync()) as Map)['witnesses']! as List)
        for (final r in (w as Map)['readings'] as List? ?? const [])
          (
            id: 'facsimile.${w['id']}.${(r as Map)['title']}',
            author: (r['author'] ?? w['author']) as String?,
            title: r['title']! as String,
            language: r['language']! as String,
            references: 'plain',
            book: null,
          ),
    ], (facts) => facts);
    final authors = {for (final a in corpus.authors) a.author: a};
    final problems = <String>[];
    for (final MapEntry(key: author, value: titles) in workTitles.entries) {
      final group = authors[author];
      if (group == null) {
        problems.add('No author $author');
        continue;
      }
      for (final MapEntry(key: title, value: others) in titles.entries) {
        final work = group.works
            .where((w) => w.variants.any((t) => plainName(_bare(t.title)) == plainName(title)))
            .toList();
        for (final other in others) {
          final found = [
            for (final w in group.works)
              for (final t in w.variants)
                if (plainName(_bare(t.title)) == plainName(other) ||
                    w.partOf(t.id) != null &&
                        plainName(workPartOf(_bare(t.title))!.whole) == plainName(other))
                  (w, t),
          ];
          if (found.isEmpty) problems.add('$author: nobody has "$other"');
          for (final (w, t) in found) {
            if (w.variants.length < 2) problems.add('$author: "$other" (${t.id}) stays alone');
          }
        }
        if (work.isEmpty && !const {'De Imitatione Christi', 'Periochae'}.contains(title)) {
          problems.add('$author: no work is called "$title"');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}

String _bare(String title) => title.replaceFirst(RegExp(r'\s*\([^)]*\)\s*$'), '');
