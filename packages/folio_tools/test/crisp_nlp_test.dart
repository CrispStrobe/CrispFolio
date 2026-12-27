import 'dart:convert';
import 'dart:io';

import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('passage models use the five compact pinned assets only', () {
    expect(crispNlpModels.map((m) => m.language).toSet(), {'ar', 'grc', 'he', 'fa', 'la'});
    expect(crispNlpFor('la-x-medieval')?.language, 'la');
    expect(crispNlpFor('hbo')?.language, 'he');
    expect(crispNlpFor('pes')?.language, 'fa');
    expect(crispNlpFor('el'), isNull);
    for (final m in crispNlpModels) {
      expect(allModels.singleWhere((other) => m.id == other.id), same(m));
      final suffix = switch (Platform.environment['CRISPNLP_REFINED']) {
        '0' => null,
        '1' => const {'grc': 'expanded', 'he': 'components'}[m.language],
        '2' => const {'grc': 'expanded', 'he': 'distilled', 'fa': 'distilled', 'la': 'distilled', 'ar': 'distilled'}[m.language],
        _ => const {
          'grc': 'expanded',
          'he': 'distilled',
          'fa': 'distilled',
          'la': 'distilled',
          'ar': 'continued',
        }[m.language],
      };
      expect(m.address, endsWith('/${m.language}_v3_${suffix ?? "md"}-q8_0.gguf'));
      expect(m.id, 'nlp-${m.language}-v3${suffix == null ? "" : "-$suffix"}');
      expect(m.address, contains(RegExp(r'/resolve/[0-9a-f]{40}/')));
      expect(m.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
    }
  });

  test('UTF-8 offsets and dependency indices must belong to this passage', () {
    const source = 'وكتب علي';
    final first = <String, Object?>{
      'start': 0,
      'end': 8,
      'text': 'وكتب',
      'pos': 'VERB',
      'dep': 'root',
      'head': 0,
      'segments': ['و', 'كتب'],
    };
    final second = <String, Object?>{
      'start': 9,
      'end': 15,
      'text': 'علي',
      'pos': 'PROPN',
      'dep': 'nsubj',
      'head': 0,
      'segments': <String>[],
    };
    String output() => jsonEncode({
      'text': source,
      'tokens': [first, second],
    });
    expect(parseCrispNlp(source, output())['tokens'], [first, second]);
    expect(() => parseCrispNlp('كتب', output()), throwsA(isA<UserError>()));
    second['head'] = 2;
    expect(() => parseCrispNlp(source, output()), throwsA(isA<UserError>()));
    second['head'] = 0;
    first['end'] = 4;
    expect(() => parseCrispNlp(source, output()), throwsA(isA<UserError>()));
  });

  test('unverified bytes never replace the installed model', () async {
    final folder = await Directory.systemTemp.createTemp('folio-crisp-nlp');
    addTearDown(() => folder.delete(recursive: true));
    final library = FolderLibrary(folder);
    final target = library.modelFile('nlp-la-v3');
    await target.parent.create(recursive: true);
    await target.writeAsString('previous');
    final client = MockClient((_) async => http.Response('wrong', 200));
    addTearDown(client.close);
    await expectLater(
      library.getModel(crispNlpFor('la')!, client, pause: Duration.zero),
      throwsA(isA<UserError>()),
    );
    expect(await target.readAsString(), 'previous');
  });
}
