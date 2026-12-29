// Exercise the generated catalogue, importer and both directions of the
// reader with locally mirrored files. No downloads or text output.
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/src/parallel_navigation.dart';

typedef _Row = Map<String, dynamic>;

_Row _read(String name) => jsonDecode(File('tool/$name.json').readAsStringSync()) as _Row;

Future<void> main(List<String> roots) async {
  final commentaryOnly = roots.contains('--commentary-only');
  roots = roots.where((x) => x != '--commentary-only').toList();
  if (roots.isEmpty) throw ArgumentError('Supply one or more local payload roots.');
  final entries = <String, CatalogueEntry>{};
  for (final c in collections.where(
    (c) => const {'otzar-dicta', 'judaica-etext-a', 'judaica-etext-b'}.contains(c.id),
  )) {
    for (final w in await worksOf(c)) {
      final id = w.id.substring(c.id.length + 1);
      if (entries.containsKey(id)) throw StateError('Duplicate ID: $id');
      entries[id] = c.entry(w);
    }
  }
  final withheld = <String>{
    for (final hold in ['judaica_rights_holds', 'judaica_upstream_rights_holds'])
      for (final item in (_read(hold)['items'] as List).cast<_Row>())
        if (item['kind'] == 'pinned' && (item['reader_id'] as String).startsWith('judaica-etext-'))
          (item['reader_id'] as String).split('.').skip(1).join('.'),
  };
  if (withheld.any(entries.containsKey)) throw StateError('A held work is still in the catalogue');
  final rows = <String, _Row>{};
  final revisions = <String, String>{};
  final batches = <String, List<String>>{};
  for (final (name, pin) in const [
    ('torahcloud_editions', 'torahcloud_revision'),
    ('judaica_witnesses', 'judaica_witnesses_revision'),
    ('chabadtext_witnesses', 'chabadtext_witnesses_revision'),
    ('tc_dicta_ocr_editions', 'tc_dicta_ocr_revision'),
    ('tc_supplement', 'tc_supplement_revision'),
  ]) {
    if (name == 'tc_supplement' && !File('tool/$pin.json').existsSync()) {
      if ((_read(name)['works'] as List).any((r) => entries.containsKey(r['id']))) {
        throw StateError('Unverified supplement activated');
      }
      print('Supplement pending. Checking only published editions.');
      continue;
    }
    final receipt = _read(pin);
    if (sha256.convert(File('tool/$name.json').readAsBytesSync()).toString() !=
        receipt['registry_sha256']) {
      throw StateError('Stale receipt: $name');
    }
    for (final row in (_read(name)['works'] as List).cast<_Row>()) {
      final id = row['id'] as String;
      if (withheld.contains(id)) continue;
      if (rows.containsKey(id) || !entries.containsKey(id)) {
        throw StateError('Invalid registry ID: $id');
      }
      rows[id] = row;
      revisions[id] = receipt['revision'] as String;
      (batches[name] ??= []).add(id);
    }
  }
  final packs = <String, Pack>{};
  Future<Pack> load(String id) async {
    if (packs[id] case final pack?) return pack;
    final row = rows[id]!;
    final entry = entries[id]!;
    final path = row['path'] as String;
    if (entry.info().licence.storeSafe != (row['tier'] == 'A')) throw StateError('Wrong tier: $id');
    final file = roots
        .map((root) => File('$root/$path'))
        .firstWhere((f) => f.existsSync(), orElse: () => throw StateError('Missing $path'));
    final bytes = file.readAsBytesSync();
    if (sha256.convert(bytes).toString() != row['sha256']) throw StateError('Changed bytes: $id');
    final result = await entry.build((uri, {range}) async {
      if (uri.host != 'huggingface.co' ||
          uri.path != '/datasets/cstr/crispfolio-sources/resolve/${revisions[id]}/$path') {
        throw StateError('Unexpected URL: $uri');
      }
      return bytes;
    });
    final pack = Pack.open(result.pack.build());
    if (pack.passageCount < 1 || pack.info.id != entry.info().id) {
      throw StateError('Invalid pack: $id');
    }
    return packs[id] = pack;
  }

  for (final (baseId, notesId, count, paragraphs) in const [
    ('sefaria-tc-f2cf82c8728e-he', 'sefaria-tc-7c85740e436b-he', 10144, 3141),
    ('sefaria-tc-7ae771c3e65b-he', 'sefaria-tc-f0a0186c470e-he', 3732, 1607),
  ]) {
    final base = await load(baseId), notes = await load(notesId);
    final forward = ParallelIndex(base, notes), reverse = ParallelIndex(notes, base);
    final seen = <int, int>{};
    for (var i = 0; i < base.passageCount; i++) {
      final suggestions = forward.at(i);
      if (suggestions.choices.isNotEmpty && suggestions.method != 'commentary-quote') {
        throw StateError('Unexpected commentary fallback');
      }
      for (final hit in suggestions.choices) {
        if (seen.containsKey(hit.passage)) throw StateError('Duplicate target');
        seen[hit.passage] = i;
      }
    }
    for (var i = 0; i < notes.passageCount; i++) {
      final matches = reverse.at(i).choices;
      if (seen.containsKey(i)
          ? matches.length != 1 || matches.single.passage != seen[i]
          : matches.isNotEmpty) {
        throw StateError('Asymmetric commentary link at ${notes.refs[i]}');
      }
    }
    print('$baseId: ${seen.length} reversible notes on ${seen.values.toSet().length} paragraphs');
    if (seen.length != count || seen.values.toSet().length != paragraphs) {
      throw StateError('Commentary coverage changed');
    }
  }
  final wlc = roots.where((s) => s.endsWith('.tsv')).firstOrNull;
  if (wlc != null) {
    final raw = File(wlc).readAsBytesSync();
    if (sha256.convert(raw).toString() !=
        '965cb0599beed2fe31283b615bcc369178141c0e718a66d97518d94309cfc124') {
      throw StateError('Unexpected MACULA Hebrew snapshot');
    }
    final result = importMacula(
      const LineSplitter().convert(utf8.decode(raw)),
      PackInfo(
        id: 'wlc',
        title: 'WLC',
        language: 'hbo',
        references: 'bible',
        licence: Licence.parse('CC-BY-4.0'),
        source: 'https://github.com/Clear-Bible/macula-hebrew',
        attribution: 'WLC, MACULA Hebrew',
      ),
    );
    final bible = Pack.open(result.pack.build());
    print('WLC: ${bible.passageCount} passages');
    final expected = <String, Set<(int, int)>>{};
    final generated = <String>[
      '// Generated by tool/verify_judaica_navigation.dart --write-citations.',
      '// dart format off',
      "part of 'parallel_navigation.dart';",
      'const _noteVerses = <String, String>{',
    ];
    for (final (baseId, notesId) in const [
      ('sefaria-tc-f2cf82c8728e-he', 'sefaria-tc-7c85740e436b-he'),
      ('sefaria-tc-7ae771c3e65b-he', 'sefaria-tc-f0a0186c470e-he'),
    ]) {
      final base = await load(baseId), notes = await load(notesId);
      final parent = ParallelIndex(notes, base), refs = ParallelIndex(notes, bible);
      final rows = <String>[];
      final projected = expected[baseId] = <(int, int)>{};
      for (var i = 0; i < notes.passageCount; i++) {
        if (parent.at(i).choices.length != 1) continue;
        final label = notes.refs[i];
        if (label.contains("'''") || label.contains(RegExp(r"[|\r\n]"))) {
          throw StateError('unsafe label: $label');
        }
        for (final v in refs.at(i).choices) {
          final address = bible.refs[v.passage];
          if (verseCode(address) == null) throw StateError('invalid verse');
          projected.add((parent.at(i).choices.single.passage, v.passage));
          rows.add('$label|$address');
        }
      }
      generated.add("  '${base.info.id}': r'''${rows.join('\n')}''',");
    }
    final generatedText = [...generated, '};', ''].join('\n');
    final output = File('packages/folio_tools/lib/src/note_verses.g.dart');
    if (roots.contains('--write-citations')) {
      output.writeAsStringSync(generatedText);
    } else if (output.readAsStringSync() != generatedText) {
      throw StateError('Stale Bible citation map');
    }
    final all = <int>{};
    for (final id in batches['chabadtext_witnesses']!) {
      if (rows[id]!['language'] != 'he') continue;
      final pack = await load(id);
      final direct = ParallelIndex(pack, bible), back = ParallelIndex(bible, pack);
      final links = <(int, int)>{}, verses = <int>{}, citing = <int>{};
      for (var i = 0; i < pack.passageCount; i++) {
        final hit = direct.at(i);
        for (final v in hit.choices) {
          if (hit.method != (expected.containsKey(id) ? 'verse-via-note' : 'verse-citation')) {
            throw StateError('Unverified verse fallback');
          }
          links.add((i, v.passage));
          verses.add(v.passage);
          citing.add(i);
        }
      }
      final projected = expected[id];
      if (!roots.contains('--write-citations') &&
          projected != null &&
          (projected.length != links.length || !links.containsAll(projected))) {
        throw StateError('Wrong indirect links for $id');
      }
      final n = links.length;
      for (var i = 0; i < bible.passageCount; i++) {
        for (final hit in back.at(i).choices) {
          if (!links.remove((hit.passage, i))) throw StateError('Spurious reverse link');
        }
      }
      if (links.isNotEmpty) throw StateError('Missing backlinks');
      all.addAll(verses);
      print('$id: $n links, ${citing.length} citing passages, ${verses.length} verses');
    }
    print('${all.length} distinct verses');
  }
  if (commentaryOnly) return;

  for (final name in ['tc_supplement', 'chabadtext_witnesses', 'tc_dicta_ocr_editions']) {
    if (!batches.containsKey(name)) continue;
    var count = 0;
    for (final id in batches[name]!) {
      final pack = await load(id);
      count += pack.passageCount;
      if (id == 'wiki-he-yalkut-reuveni') {
        final addresses = [
          for (var i = 0; i < pack.passageCount; i++)
            if (judaicaVerse(pack.info, pack.refs[i]) == 'LEV.1.1') i,
        ];
        if (addresses.length != 4) throw StateError('Yalkut commentary anchors changed');
      }
    }
    const expected = {
      'tc_supplement': 20093,
      'chabadtext_witnesses': 43251,
      'tc_dicta_ocr_editions': 1992,
    };
    if (count != expected[name]) throw StateError('Changed passage count for $name: $count');
    print('$name: ${batches[name]!.length} editions, $count passages');
  }

  Future<void> check(String a, String b, int expected, {bool grouped = false}) async {
    final left = await load(a), right = await load(b);
    final forward = ParallelIndex(left, right), reverse = ParallelIndex(right, left);
    Set<(int, int)> edges(ParallelIndex index, bool back) => {
      for (var i = 0; i < index.source.passageCount; i++)
        for (final choice in index.at(i).choices) back ? (choice.passage, i) : (i, choice.passage),
    };
    final x = edges(forward, false), y = edges(reverse, true);
    if (x.length != expected ||
        y.length != expected ||
        !x.containsAll(y) ||
        !grouped && x.any((e) => left.refs[e.$1] != right.refs[e.$2])) {
      throw StateError('$a / $b: expected $expected, found ${x.length} / ${y.length}');
    }
  }

  if (batches.containsKey('tc_supplement')) {
    var candidates = 0;
    for (final p in (_read('tc_supplement_paths')['pairs'] as List).cast<_Row>()) {
      if (withheld.contains(p['left']) || withheld.contains(p['right'])) continue;
      candidates += p['candidate_paths'] as int;
      await check(p['left'] as String, p['right'] as String, p['candidate_paths'] as int);
    }
    if (candidates != 6550) throw StateError('Review changed supplement coverage');
  }
  for (final p in (_read('judaica_passage_review')['pairs'] as List).cast<_Row>()) {
    await check(
      p['editions']['he']['id'] as String,
      p['editions']['en']['id'] as String,
      (p['passages'] as List).where((r) => r['decision'] == 'candidate').length,
    );
  }
  for (final id in batches['tc_dicta_ocr_editions']!) {
    final r = rows[id]!;
    if (r['pointed'] == false) {
      await check(id, 'dicta-${r["provider_id"]}-pointed', r['source_pages'] as int);
    }
  }
  await check('sefaria-tc-703190ba1df2-he', 'sefaria-tc-5cd57512ac01-en', 1623);
  await check('sefaria-tc-703190ba1df2-he', 'sefaria-tc-6feec47b9393-en', 40);
  await check('sefaria-tc-544f70072486-he', 'sefaria-tc-ff64123df486-en', 6);
  await check('sefaria-tc-f2cf82c8728e-he', 'sefaria-tc-c5ba1dec6a3e-en', 3);
  await check('sefaria-tc-7ae771c3e65b-he', 'sefaria-tc-d9780abbe707-en', 46);
  await check('sefaria-tc-544f70072486-he', 'wiki-he-derech-mitzvotecha', 101, grouped: true);
  print('All audited pairs round-trip with the expected number of links.');
}
