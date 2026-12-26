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

  test('texts with a wrong number or title stand with their work', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    WorkGroup<CorpusText> work(String id) => corpus.authors
        .expand((a) => a.works)
        .singleWhere((w) => w.variants.any((t) => t.id == id), orElse: () => fail('No text $id'));
    for (final MapEntry(key: id, value: title) in textTitles.entries) {
      expect(plainName(work(id).title), isNot(''), reason: title);
    }
    expect(work('stoa0040.stoa041.opp-lat2'), same(work('scta.augustineenchiridion')));
    expect(
      work('stoa0040.stoa041.opp-lat2'),
      isNot(same(work('migne-latin.augustinus-de-fide-et-operibus'))),
    );
    // Prosper wrote one of the two letters, Hilary the other.
    expect(work('tmp754.tmp754.opp-lat1'), same(work('stoa0237.stoa001.opp-lat1')));
    expect(work('tmp755.tmp755.opp-lat1'), isNot(same(work('stoa0237.stoa001.opp-lat1'))));
    // The third book on farming is not that on the Latin language.
    expect(work('lacus-curtius.varro'), same(work('lacus-curtius.varro-de-re-rustica')));
    expect(work('latin-library.sen-sen-hercules').title, 'Hercules Oetaeus');
    // GLAUx has letters where the Thesaurus has one number, or two.
    expect(work('glaux.0007-084a'), same(work('tlg0007.tlg084a.perseus-grc3')));
    expect(work('glaux.0007-084b'), same(work('tlg0007.tlg084b.perseus-grc3')));
    expect(work('glaux.0007-052b'), same(work('tlg0007.tlg052.perseus-grc1')));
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
        if (work.isEmpty &&
            !const {'De Imitatione Christi', 'De lingua Latina', 'Periochae'}.contains(title)) {
          problems.add('$author: no work is called "$title"');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}

String _bare(String title) => title.replaceFirst(RegExp(r'\s*\([^)]*\)\s*$'), '');
