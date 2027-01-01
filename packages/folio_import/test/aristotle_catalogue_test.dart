import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('Aristotle exceptions have edition-specific rights and preserve other variants', () async {
    final collection = collections.firstWhere((c) => c.id == 'aristotle');
    final works = await worksOf(collection);
    expect(works, hasLength(97));
    final plant = works.singleWhere((w) => w.id == 'tlg0086.tlg039.reader-grc');
    expect(collection.entry(plant).info().licence.corpusTier, CorpusTier.b);
    expect(collection.entry(plant).info().licence.id, 'CC-BY-SA-4.0');
    expect(works.where((w) => w.id == 'tlg0547.tlg001.reader-grc'), isEmpty);
    expect(works.where((w) => w.id == 'tlg0547.tlg001.reader-eng'), hasLength(1));
    expect(works.where((w) => w.language == 'de'), hasLength(3));
  });
  test('Peters has a separate verified Tier A address, not the shared Aristotle pin', () async {
    final collection = collections.firstWhere((c) => c.id == 'aristotle');
    final works = await worksOf(collection);
    final peters = collection.entry(works.singleWhere((w) => w.id == 'tlg0086.tlg010.peters-eng'));
    final greek = collection.entry(works.singleWhere((w) => w.id == 'tlg0086.tlg010.reader-grc'));
    expect(peters.info().licence.corpusTier, CorpusTier.a);
    expect(isSameWork(peters.info(), greek.info()), isTrue);
    expect(
      peters.info().source,
      'https://dev.oll.libertyfund.org/titles/peters-the-nicomachean-ethics/read',
    );
    final visited = <Uri>[];
    Future<Never> refuse() async => throw StateError('unexpected');
    await expectLater(
      peters.build((uri, {range}) async {
        visited.add(uri);
        return utf8.encode('<TEI/>');
      }),
      throwsA(isA<FormatException>()),
    );
    expect(
      visited.single.toString(),
      'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
      '0282c8ffd368230fd484a3d506320cf0bf39681a/'
      'authors/aristotle/works/en/oll-peters-1893/en-tei.xml',
    );
    await expectLater(
      greek.build((uri, {range}) {
        visited.add(uri);
        return refuse();
      }),
      throwsStateError,
    );
    expect(visited.last.toString(), contains('/resolve/aabb2d4e5ef00da2888be1506d99a02be19cdc37/'));
  });

  final fixture = Platform.environment['PETERS_ETHICS_TEI'];
  test('reopen the actual pinned Peters text and preserve all edition-local addresses', () async {
    final collection = collections.firstWhere((c) => c.id == 'aristotle');
    final peters = collection.entry(
      (await worksOf(collection)).singleWhere((w) => w.id == 'tlg0086.tlg010.peters-eng'),
    );
    final result = await peters.build((uri, {range}) => File(fixture!).readAsBytes());
    final pack = Pack.open(result.pack.build());
    expect(pack.info.revision, '0282c8ffd368230fd484a3d506320cf0bf39681a');
    expect(pack.passageCount, 1205);
    expect({for (var i = 0; i < pack.passageCount; i++) pack.refs[i]}, hasLength(1205));
    expect(pack.tokenCount, 91676);
    expect(pack.annotations.where((a) => a.type == 'page'), hasLength(353));
    expect(hasBekkerColumns(pack), isFalse);
  }, skip: fixture == null ? 'Set PETERS_ETHICS_TEI to the verified immutable payload.' : false);
}
