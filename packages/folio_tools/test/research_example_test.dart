import 'dart:convert';
import 'dart:io';

import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

void main() {
  test('the sample runs through import, an @file recipe and CSV table selection', () async {
    final folder = await Directory.systemTemp.createTemp('folio-example-');
    final shelf = FolderLibrary(folder);
    addTearDown(() async {
      await shelf.close();
      await folder.delete(recursive: true);
    });
    final root = Directory('docs/research').existsSync() ? 'docs/research' : '../../docs/research';
    for (final id in ['target', 'reference']) {
      final code = await runCli([
        'import',
        'conllu',
        '$root/$id.conllu',
        '--id=lab-$id',
        '--language=la',
        '--title=Demo $id',
        '--attribution=CrispFolio example',
        '--licence=CC0-1.0',
      ], library: shelf);
      expect(code, 0);
    }

    final path = '$root/study.json';
    final args = ['research', '--recipe=@$path', '--table=pos'];
    expect(await runCli(args, library: shelf), 0);
    final run = await researchCommand(shelf, {'recipe': await File(path).readAsString()});
    final tables = run['tables'] as Map<String, List<Json>>;
    expect(tables['checks']!.where((row) => row['passed'] != true), isEmpty);
    expect(run['check_summary'], {'total': 12, 'passed': 12});
    final verify = ['research', '--recipe=@$path', '--format=verify'];
    expect(await runCli(verify, library: shelf), 0);
    expect(tables['kwic']!.single['node'], 'Amatur a');
    final passive = tables['keyness']!.singleWhere((r) => r['value'] == 'Pass');
    expect(passive['observed'], 3);
    expect(passive['count'], 1);
    expect(passive['reference_count'], 0);
    expect(tables['reuse']!.first['marking'], 'unknown');
    expect(tables['reuse']!.first['target_ref'], 'A.1');
    expect(tables['reuse']!.first['source_ref'], 'R.1');

    final methods = researchCommand.show({...run, 'format': 'methods'});
    expect(methods, contains('Pack SHA-256'));
    expect(methods, contains('Research checks passed · 12/12'));
    expect(methods, contains('Signed G²'));
    expect(methods, contains('"unknown":1'));
    expect(methods, isNot(contains('puer qui historias')));
    final pinned = researchCommand.show({...run, 'format': 'recipe'});
    final saved = jsonDecode(pinned) as Json;
    final steps = (saved['steps'] as List<Object?>).cast<Json>();
    expect(steps.last['limit'], 100);
    final checked = await researchCommand(shelf, {'recipe': pinned});
    expect(checked['tables'], tables);
  });
}
