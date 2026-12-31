import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show MemoryLibrary, commands;
import 'package:folio_tools/src/parallel_history.dart';
import 'package:folio_tools/src/parallel_navigation.dart';
import 'package:folio_tools/src/parallel_refinement.dart';
import 'package:folio_tools/src/parallel_scroll.dart';
import 'package:test/test.dart';

// Registry identities with synthetic content. No edition text is copied here.
typedef _Edition = (String, String, String);

const _menoratHe = (
  'judaica-etext-a.sefaria-tc-c232ae9fac71-he',
  'Menorat HaMaor, Alnakawa, H.G. Enelow ed. N.Y. 1929-1934',
  'he',
);
const _menoratEn = (
  'judaica-etext-a.sefaria-tc-198be0dfbaaf-en',
  'Sefaria Community Translation',
  'en',
);
const _parashatEn = (
  'judaica-etext-a.sefaria-tc-d21e0fd7cda5-en',
  'Sefaria Community Translation',
  'en',
);
const _romm = ('judaica-etext-a.sefaria-tc-0481ea9e60bb-he', 'Mishnah, ed. Romm, Vilna 1913', 'he');
const _kaufmann = (
  'judaica-etext-b.kaufmann-2017-mishnah-berakhot',
  "Dan Be'eri, Kaufmann manuscript (2017)",
  'he',
);
const _kulp = (
  'judaica-etext-a.sefaria-tc-06566e205ca8-en',
  'Mishnah Yomit by Dr. Joshua Kulp',
  'en',
);
const _first = 'i; On Charity.76';
const _second = 'i; On Charity.77';
const _third = 'vi; On the Commandments.Laws of mezuzah.2';

Pack _pack(
  _Edition edition,
  List<String> refs, {
  int? empty,
  int? blank,
  String source = 'fixture',
  String references = 'plain',
}) {
  final (id, version, language) = edition;
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      edition: version,
      licence: Licence.parse('CC0-1.0'),
      source: source,
      references: references,
      attribution: 'synthetic',
    ),
  );
  for (final (i, ref) in refs.indexed) {
    b.passage(ref);
    if (i == empty) continue;
    b.token(i == blank ? ' ' : 'start$i');
    b.token(i == blank ? '' : 'end$i', after: '. ');
  }
  return Pack.open(b.build());
}

// An otherwise valid positional cache from before the address policy.
Uint8List _positionMap(Pack a, Pack b) {
  final rows = Uint8List(a.passageCount * 13);
  final data = ByteData.sublistView(rows);
  for (var i = 0; i < a.passageCount; i++) {
    data.setUint8(i * 13, 1);
    data.setUint32(i * 13 + 9, b.passageCount);
  }
  final header = sha256.convert([
    1,
    ...sha256.convert(a.bytes).bytes,
    ...sha256.convert(b.bytes).bytes,
    ...sha256.convert(rows).bytes,
  ]);
  return Uint8List.fromList([...header.bytes, ...rows]);
}

// Version 2 refinement caches may cover an entire short work.
Uint8List _refinementMap(Pack a, Pack b, RefinementWindow w) {
  final identity = jsonEncode([
    2,
    sha256.convert(a.bytes).toString(),
    sha256.convert(b.bytes).toString(),
    [w.from, w.to, w.start, w.end],
    'statistical',
  ]);
  final data = jsonEncode([
    1.0,
    [w.from, w.to, w.start, w.end],
  ]);
  final hash = sha256.convert(utf8.encode('$identity\n$data'));
  return utf8.encode(jsonEncode([hash.toString(), data]));
}

void main() {
  const baseId = 'judaica-etext-b.sefaria-tc-f2cf82c8728e-he';
  const notesId = 'judaica-etext-b.sefaria-tc-7c85740e436b-he';
  const baseEdition = (baseId, 'Kehot Publication Society', 'he');
  const notesEdition = (notesId, 'Kehot Publication Society', 'he');

  test('commentary quotations link notes in source order without sentence projection', () {
    final a = _pack(baseEdition, ['Beshalach.1.4', 'Beshalach.1.5']);
    final b = _pack(notesEdition, ['Beshalach.1.14', 'Beshalach.1.15', 'Beshalach.1.17']);
    final result = suggestParallel(a, 0, b);
    expect(result.method, 'commentary-quote');
    expect(result.choices.map((c) => c.passage), [0, 2]);
    expect(suggestParallel(b, 2, a).choices.single.passage, 0);
    expect(suggestParallel(b, 1, a).choices, isEmpty);
    expect(suggestParallel(a, 1, b).choices, isEmpty);
    expect(refinementWindow(b, 2, a), isNull);
  });

  test('commentary guards reject drift, duplicate labels, blanks and positional guesses', () {
    final a = _pack(baseEdition, ['Beshalach.1.4']);
    for (final b in [
      _pack((notesId, 'Other edition', 'he'), ['Beshalach.1.14']),
      _pack(notesEdition, ['Beshalach.1.14', 'Beshalach.1.14~2']),
      _pack(notesEdition, ['Beshalach.1.14'], blank: 0),
      _pack(notesEdition, ['Beshalach.1.4']),
    ]) {
      expect(suggestParallel(a, 0, b).choices, isEmpty);
      expect(suggestParallel(b, 0, a).choices, isEmpty);
    }
  });

  test('receipt-backed Otzar verse commentary maps both ways and abstains on anomalies', () {
    const radak = ('otzar-etext-a.sefaria-live-otz-d72ded703f28', 'Radak on Nach', 'he');
    const source =
        'https://www.sefaria.org/api/v3/texts/Radak_on_Isaiah?version=hebrew%7CRadak+on+Nach&fill_in_missing_segments=0&return_format=default';
    final bible = _pack(
      ('wlc-fixture', 'WLC', 'hbo'),
      ['ISA.36.1', 'ISA.36.2', 'ISA.36.30'],
      references: 'bible',
    );
    final notes = _pack(radak, ['36.1.1', '36.1.2', '36.2.1', '36.30.1'], source: source);
    expect(hasBibleNotes(notes.info), isTrue);
    expect(judaicaVerse(notes.info, '36.1.2'), 'ISA.36.1');
    expect(judaicaVerse(notes.info, '36.30.1'), isNull);
    expect(judaicaVerse(notes.info, '036.1.1'), isNull);
    expect(suggestParallel(bible, 0, notes).method, 'verse-commentary');
    expect(suggestParallel(bible, 0, notes).choices.map((x) => x.passage), [0, 1]);
    expect(suggestParallel(notes, 1, bible).choices.single.passage, 0);
    expect(suggestParallel(bible, 2, notes).choices, isEmpty);
    expect(suggestParallel(notes, 3, bible).choices, isEmpty);
    final drift = _pack(radak, ['36.1.1']);
    expect(hasBibleNotes(drift.info), isFalse);
    expect(suggestParallel(bible, 0, drift).choices, isEmpty);
    expect(suggestParallel(drift, 0, bible).choices, isEmpty);
  });

  test('receipt-backed Malbim lexical commentary maps explicit verse headings', () {
    const malbim = (
      'otzar-etext-b.malbim-beur-hamilot-on-amos-wikisource',
      'Hebrew Wikisource; Malbim Beur Hamilot, chapter verse selections',
      'he',
    );
    const source =
        'https://he.wikisource.org/w/index.php?title=%D7%9E%D7%9C%D7%91%D7%99%22%D7%9D+%D7%A2%D7%9C+%D7%A2%D7%9E%D7%95%D7%A1&oldid=761573';
    final bible = _pack(
      ('wlc-fixture', 'WLC', 'hbo'),
      ['AMO.1.1', 'AMO.1.2', 'AMO.1.4'],
      references: 'bible',
    );
    final notes = _pack(malbim, ['1.1.1', '1.2.1'], source: source);
    expect(hasBibleNotes(notes.info), isTrue);
    expect(judaicaVerse(notes.info, '1.1.1'), 'AMO.1.1');
    expect(suggestParallel(bible, 0, notes).method, 'verse-commentary');
    expect(suggestParallel(bible, 0, notes).choices.single.passage, 0);
    expect(suggestParallel(notes, 1, bible).choices.single.passage, 1);
    expect(suggestParallel(bible, 2, notes).choices, isEmpty);
    final drift = _pack(malbim, ['1.1.1']);
    expect(hasBibleNotes(drift.info), isFalse);
    expect(suggestParallel(bible, 0, drift).choices, isEmpty);
  });

  test('commentary index respects native labels, source filters and editorial notes', () async {
    const yalkut = (
      'judaica-etext-b.wiki-he-yalkut-reuveni',
      'Hebrew Wikisource, Leviticus 1:1 (fragment)',
      'he',
    );
    final fragment = _pack(yalkut, [for (var i = 1; i <= 4; i++) 'Leviticus.1.1.$i']);
    final wikicomment = _pack(
      (
        'judaica-etext-b.wiki-he-chomat-anakh',
        'Hebrew Wikisource, twelve verse-commentary excerpts (partial)',
        'he',
      ),
      [
        'I Samuel 21:5.I Samuel 21:5.1',
        'I Samuel 21:5.I Samuel 21:5 · Wikisource editorial notes.1',
        'Song of Songs 5:2.Song of Songs 5:2.1',
      ],
    );
    final translation = _pack(
      ('judaica-etext-a.sefaria-tc-8ca85931dc9e-en', 'Sefaria Community Translation', 'en'),
      ['Shemot.15', 'Shemot.16'],
    );
    final library = MemoryLibrary([fragment, wikicomment, translation]);
    final command = commands.singleWhere((c) => c.name == 'notes');
    Future<List<String>> query(String ref, [String? id]) async {
      final result = await command(library, {'ref': ref, 'sources': ?id});
      return [for (final row in result['notes'] as List) (row as Map)['ref'] as String];
    }

    expect(await query('LEV.1.1'), [for (var i = 1; i <= 4; i++) 'Leviticus.1.1.$i']);
    expect(await query('LEV.1.2'), isEmpty);
    expect(await query('LEV.1.1', translation.info.id), isEmpty);
    expect(await query('1SA.21.5'), ['I Samuel 21:5.I Samuel 21:5.1']);
    expect(await query('SNG.5.2'), ['Song of Songs 5:2.Song of Songs 5:2.1']);
    expect(await query('EXO.1.15'), ['Shemot.15']);
    expect(await query('EXO.1.16'), isEmpty);
    expect(hasBibleNotes(_pack((yalkut.$1, 'another', 'he'), ['Leviticus.1.1.1']).info), isFalse);
  });

  test('German split passages never get a positional fallback', () {
    final held = _pack(
      ('judaica-etext-b.sefaria-tc-82de9f9df26c-he', 'Midrash Rabbah -- TE', 'he'),
      ['48.19', '48.20'],
    );
    final en = _pack(
      ('judaica-etext-a.sefaria-tc-2334e65626ac-en', 'The Sefaria Midrash Rabbah, 2022', 'en'),
      ['48.19', '48.20'],
    );
    final de = _pack(
      (
        'judaica-etext-a.sefaria-tc-5eebbb6d482d-de',
        'Der Midrasch Bereschit Rabba. Zum ersten Male ins Deutsche übertragen von Dr. August Wünsche. Leipzig 1881 [de]',
        'de',
      ),
      ['48.19', '48.20', '48.21'],
    );
    for (final (x, y) in [(en, de), (de, en)]) {
      expect(suggestParallel(x, 0, y).method, 'source-ref');
      expect(suggestParallel(x, 1, y).choices, isEmpty);
      expect(refinementWindow(x, 1, y), isNull);
      final scroll = ParallelScrollIndex(x, y);
      expect(scroll.at(0, x.start(0))?.method, 'source-ref');
      expect(scroll.at(1, x.start(1), allowEstimated: true), isNull);
    }
    expect(suggestParallel(de, 2, en).choices, isEmpty);
    // Main quarantined the TE witness; its formerly reviewed route must not
    // survive or be recreated by opt-in structural scrolling.
    for (final (x, y) in [(held, de), (de, held)]) {
      expect(suggestParallel(x, 0, y).choices, isEmpty);
      expect(refinementWindow(x, 0, y), isNull);
      expect(ParallelScrollIndex(x, y).at(0, x.start(0), allowEstimated: true), isNull);
    }
  });

  test('different paragraph divisions require the entire reviewed group in order', () {
    const k = ('judaica-etext-b.sefaria-tc-544f70072486-he', 'Kehot Publication Society', 'he');
    const w = (
      'judaica-etext-b.wiki-he-derech-mitzvotecha',
      'Hebrew Wikisource, three mitzvah chapters (partial)',
      'he',
    );
    final source = _pack(k, [
      'The commandment of procreation.1',
      'The commandment of procreation.3',
    ]);
    final addresses = [for (var n = 1; n <= 7; n++) 'Procreation.Procreation.$n'];
    final wiki = _pack(w, [...addresses, 'Procreation.Procreation.17']);
    final group = suggestParallel(source, 0, wiki);
    expect(group.method, 'lexical-group');
    expect(group.choices.map((e) => e.passage), orderedEquals([0, 1, 2, 3, 4, 5, 6]));
    expect(suggestParallel(wiki, 4, source).choices.single.passage, 0);
    expect(refinementWindow(wiki, 4, source), isNull);
    expect(suggestParallel(source, 1, wiki).method, 'lexical-ref');
    for (final invalid in [
      _pack(w, addresses.skip(1).toList()),
      _pack(w, addresses.reversed.toList()),
      _pack(w, [...addresses, addresses.first]),
      _pack(w, addresses, empty: 2),
    ]) {
      expect(suggestParallel(source, 0, invalid).choices, isEmpty);
      expect(suggestParallel(invalid, 0, source).choices, isEmpty);
    }
  });

  final a = _pack(_menoratHe, [_first, _second, _third]);
  final b = _pack(_menoratEn, [_third, _second, _first]);

  test('sparse candidates preserve literal addresses in both directions', () {
    for (final (left, right) in [(a, b), (b, a)]) {
      final index = ParallelIndex(left, right);
      for (final i in [0, 2]) {
        final expected = 2 - i;
        final hit = index.at(i);
        expect(hit.method, 'review-candidate');
        expect(hit.choices.single, (
          passage: expected,
          token: right.start(expected),
          text: 'start$expected end$expected.',
        ));
        expect(index.atToken(left.end(i) - 1).choices, hit.choices);
      }
      expect(index.at(1).method, 'none');
      expect(index.atToken(left.start(1)).choices, isEmpty);
      expect(index.at(-1).choices, isEmpty);
      expect(index.atToken(left.tokenCount).choices, isEmpty);
      expect(index.editorialPosition(0), isNull);
    }
  });

  test('the supported method depends on both editions, even at the same address', () {
    final romm = _pack(_romm, ['1.1', '1.2']);
    final kaufmann = _pack(_kaufmann, ['1.1', '1.2']);
    final kulp = _pack(_kulp, ['1.2', '1.1']);
    for (final (left, right) in [(romm, kaufmann), (kaufmann, romm)]) {
      expect(suggestParallel(left, 0, right).method, 'lexical-ref');
      expect(suggestParallel(left, 1, right).choices, isEmpty);
      expect(refinementWindow(left, 1, right), isNull);
    }
    for (final (left, right) in [(romm, kulp), (kulp, romm)]) {
      final hit = suggestParallel(left, 0, right);
      expect(hit.method, 'source-ref');
      expect(hit.choices.single.passage, 1);
    }
    for (final (left, right) in [(kaufmann, kulp), (kulp, kaufmann)]) {
      expect(sharesJudaicaWork(left.info, right.info), isTrue);
      expect(suggestParallel(left, 0, right).choices, isEmpty);
      expect(compareWithMap(left, 1, right, null).replacement, isNull);
      expect(refinementWindow(left, 1, right), isNull);
    }
  });

  test('a known group abstains on changed metadata, missing or ambiguous text', () {
    final (id, version, language) = _menoratEn;
    for (final other in [
      _pack((id, 'other edition', language), [_first]),
      _pack((id, version, 'fr'), [_first]),
      _pack(_menoratEn, ['$_first.1']),
      _pack(_menoratEn, [_first, _first]),
      _pack(_menoratEn, [_first, _second], empty: 0),
      _pack(_menoratEn, [_first, _second], blank: 0),
    ]) {
      for (final (left, right) in [(a, other), (other, a)]) {
        expect(sharesJudaicaWork(left.info, right.info), isTrue);
        expect(suggestParallel(left, 0, right).choices, isEmpty);
        expect(refinementWindow(left, 0, right), isNull);
        expect(compareWithMap(left, 0, right, null).replacement, isNull);
      }
    }
  });

  test('neither a position map nor nearby saved links fill gaps', () {
    final cached = _positionMap(a, b);
    expect(compareWithMap(a, 0, b, cached).result.method, 'review-candidate');
    final gap = compareWithMap(a, 1, b, cached);
    expect(gap.result.choices, isEmpty);
    expect(gap.replacement, isNull);
    final history = ParallelHistory()
      ..setSaved(a, 0, b, 0, true)
      ..setSaved(a, 2, b, 2, true);
    expect(history.saved(a, 0, b), {0});
    expect(ParallelIndex(a, b).betweenLinks(1, (0, 0), (2, 2)), isNull);
    final stale = (method: 'position', choices: [(passage: 1, token: 2, text: 'old')]);
    expect(history.refine(a, 1, b, stale).choices, isEmpty);
  });

  test('refinement and cached spans stay inside a single permitted address', () async {
    const allowed = (from: 0, to: 2, start: 4, end: 6);
    expect(refinementWindow(a, 0, b), allowed);
    expect(refinementWindow(b, 2, a), (from: 4, to: 6, start: 0, end: 2));
    expect(refinementWindow(a, 1, b), isNull);
    ParallelRefinement? restore(RefinementWindow w) =>
        ParallelRefinement.decode(a, b, w, 'statistical', _refinementMap(a, b, w));
    final saved = restore(allowed)!;
    expect(saved.preview(b, 0)?.passage, 2);
    expect(saved.preview(a, 5, reverse: true)?.passage, 0);
    expect(saved.at(2), isNull);
    expect(saved.at(3, reverse: true), isNull);
    for (final w in [
      (from: 0, to: 6, start: 0, end: 6),
      (from: 2, to: 4, start: 2, end: 4),
      (from: 0, to: 2, start: 0, end: 2),
    ]) {
      expect(restore(w), isNull);
      await expectLater(ParallelRefinement.build(a, b, w), throwsArgumentError);
    }
  });

  test('different groups retain the usual suggestions and map cache', () {
    final other = _pack(_parashatEn, ['8.3', '17.13']);
    expect(sharesJudaicaWork(a.info, other.info), isFalse);
    final result = compareWithMap(a, 0, other, null);
    expect(result.result.method, 'position');
    expect(result.replacement, isNotNull);
    expect(refinementWindow(a, 0, other), (from: 0, to: 6, start: 0, end: 4));
  });
}
