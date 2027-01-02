import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

Command _cmd(String name) => commands.firstWhere((c) => c.name == name);

Pack _makePack(String id, String title, String language, Map<String, String> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test fixture',
      source: 'test://fixture',
    ),
  );
  for (final e in passages.entries) {
    b.passage(e.key);
    final words = e.value.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  return Pack.open(b.build());
}

void main() {
  test('commentary-map imports & queries real docs/guide-chapters.json purely as data', () async {
    final cmd = _cmd('commentary-map');
    expect(cmd.tool, 'commentary_map');

    final guideJsonFile = File('docs/guide-chapters.json').existsSync()
        ? File('docs/guide-chapters.json')
        : File('../../docs/guide-chapters.json');
    expect(guideJsonFile.existsSync(), isTrue);
    final rawJson = guideJsonFile.readAsStringSync();

    final tmpDir = await Directory.systemTemp.createTemp('folio_cmap_test_');
    addTearDown(() => tmpDir.delete(recursive: true));
    final lib = FolderLibrary(tmpDir);

    // Import checked-in Maimonides Guide dataset file under a clean ID.
    final imp = await cmd.run(lib, {
      'action': 'import',
      'id': 'maimonides-guide-he',
      'map': rawJson,
    });
    expect(imp['id'], 'maimonides-guide-he');
    expect(imp['editions'], 6);
    expect(imp['units'], 178);
    expect(imp['total_candidate_links'], 726);
    expect(imp['total_gaps'], 164);

    // Reopen FolderLibrary to verify gzipped disk persistence across restarts.
    final lib2 = FolderLibrary(tmpDir);
    final listed = await cmd.run(lib2, {'action': 'list'});
    expect(listed['count'], 1);

    // Forward resolution from stored ID: Part 2.1.1 shows Abarbanel gap & 4 unreviewed candidates.
    final fwd = await cmd.run(lib2, {
      'map': 'maimonides-guide-he',
      'ref': 'Part 2.1.1',
      'format': 'text',
    });
    expect(fwd['mode'], 'resolve');
    expect(fwd['populated_count'], 4);
    expect(fwd['gap_count'], 1);
    expect(fwd['unreviewed_count'], 4);
    expect(cmd.show(fwd), contains('[GAP]'));
    expect(cmd.show(fwd), contains('Unreviewed candidate'));

    // Reverse resolution from Abarbanel at II.19 with human review overlay.
    final rev = await cmd.run(lib2, {
      'map': 'maimonides-guide-he',
      'from': 'abarbanel',
      'ref': 'II.19',
      'reviews': jsonEncode([
        {
          'unit_id': 'Part 2.19.1',
          'edition_key': 'abarbanel',
          'status': 'verified',
          'reviewer': 'ScholarA',
          'note': 'Confirmed opening lemma',
        },
      ]),
      'format': 'markdown',
    });
    expect(rev['reviewed_count'], 1);
    expect(cmd.show(rev), contains('commentary_to_base'));
    expect(cmd.show(rev), contains('Human-reviewed (verified)'));

    // Group-filtered gaps_only TSV coverage.
    final covTsv = await cmd.run(lib2, {
      'map': 'maimonides-guide-he',
      'group': '2',
      'gaps_only': 'yes',
      'format': 'tsv',
    });
    expect(cmd.show(covTsv), contains('(gap)'));

    // Remove cleans up disk file.
    final rem = await cmd.run(lib2, {'action': 'remove', 'map': 'maimonides-guide-he'});
    expect(rem['removed'], isTrue);
    expect((await cmd.run(lib2, {'action': 'list'}))['count'], 0);
  });

  test('commentary-map works identically for Greek Plato/Proclus with live attestation', () async {
    final cmd = _cmd('commentary-map');
    final plato = _makePack('grc.plato.timaeus', 'Timaeus', 'grc', {
      '27d': 'ἔστιν οὖν δὴ κατʼ ἐμὴν δόξαν πρῶτον διαιρετέον τάδε τί τὸ ὂν ἀεί',
    });
    final proclus = _makePack('grc.proclus.in-timaeum', 'In Timaeum', 'grc', {
      'I.227': 'πρῶτον διαιρετέον τάδε τί τὸ ὂν ἀεί γένεσιν δὲ οὐκ ἔχον',
    });
    final lib = MemoryLibrary([plato, proclus]);

    final mapJson = jsonEncode({
      'version': 1,
      'id': 'plato-timaeus-proclus',
      'title': 'Plato — Timaeus & Proclus Commentary',
      'base_key': 'plato',
      'base_work_id': 'work:plato/timaeus',
      'basis': 'Stephanus-to-Diehl lemma mapping.',
      'editions': [
        {
          'key': 'plato',
          'pack_id': 'grc.plato.timaeus',
          'author': 'Plato',
          'title': 'Timaeus',
          'language': 'grc',
          'role': 'base',
        },
        {
          'key': 'proclus',
          'pack_id': 'grc.proclus.in-timaeum',
          'author': 'Proclus',
          'title': 'In Platonis Timaeum Commentaria',
          'language': 'grc',
          'role': 'commentary',
        },
      ],
      'units': [
        {
          'id': 'Tim. 27d',
          'group': 'Book I',
          'label': 'Tim. 27d',
          'aliases': ['27d'],
          'refs': {'plato': '27d', 'proclus': 'I.227'},
        },
      ],
    });

    await cmd.run(lib, {'action': 'import', 'map': mapJson});
    final res = await cmd.run(lib, {
      'map': 'plato-timaeus-proclus',
      'ref': '27d',
      'format': 'text',
    });
    final out = cmd.show(res);
    expect(out, contains('Proclus'));
    expect(out, contains('Heuristic lexical overlap'));
    expect(out, contains('Unreviewed candidate'));
  });
}
