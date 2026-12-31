import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  final info = PackInfo(
    id: 'wlc',
    title: 'Fixture',
    language: 'he',
    licence: Licence.parse('CC-BY-4.0'),
    attribution: 'Fixture editor',
    source: 'https://example.test/fixture',
    references: 'bible',
  );
  final pack = Pack.open(
    (PackBuilder(info)
          ..passage('GEN.1.1')
          ..token('fixture')
          ..passage('GEN.2.1')
          ..token('fixture'))
        .build(),
  );
  final library = MemoryLibrary([pack]);
  Command command(String name) => commands.singleWhere((c) => c.name == name);
  test('usage metadata does not return passages and names its MCP tool', () async {
    final usage = await command('usage')(library, {'text': 'wlc'});
    expect(usage['attribution'], 'Fixture editor');
    expect(usage, isNot(contains('passages')));
    expect(command('usage').tool, 'edition_usage');
    await expectLater(command('usage')(library, {'text': 'bad'}), throwsA(isA<UserError>()));
  });
  test('plan emits native anchors and a stable actual-pack fingerprint', () async {
    final result = await command('plan')(library, {'text': 'wlc', 'days': 30});
    expect(result['edition'], 'wlc');
    expect(result['fingerprint'], matches(r'^[0-9a-f]{64}$'));
    final days = result['days'] as List<Object?>;
    expect(days.length, 2);
    expect((days.first as Json)['first'], 'GEN.1.1');
    await expectLater(
      command('plan')(library, {'text': 'wlc', 'days': 0}),
      throwsA(isA<UserError>()),
    );
  });
  test('themes expose installed flag without fetching text', () async {
    final result = await command('themes')(library, {'topic': 'creation'});
    final topic = (result['topics'] as List<Object?>).single as Json;
    final anchors = topic['anchors'] as List<Object?>;
    expect((anchors.first as Json)['installed'], isTrue);
    expect((anchors.last as Json)['installed'], isFalse);
  });
}
