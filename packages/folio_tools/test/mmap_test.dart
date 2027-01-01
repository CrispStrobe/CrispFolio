import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_tools/src/mmap.dart';
import 'package:test/test.dart';

PackInfo _info(String id) => PackInfo(
  id: id,
  title: 'Mmap Fixture',
  language: 'la',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test',
  source: 'https://example.org',
);

void main() {
  group('Zero-copy mmap & LazyPackReader (GRAPH-03)', () {
    test('FolderLibrary opens native graph pack via mmap with identical content', () async {
      final dir = Directory.systemTemp.createTempSync('folio_mmap_test_');
      addTearDown(() => dir.deleteSync(recursive: true));

      final pb = PackBuilder(_info('mmap-sample'));
      pb.passage('1.1');
      for (var i = 0; i < 120; i++) {
        pb.token(
          'verbum$i',
          after: ' ',
          layers: {'lemma': 'verbum', 'pos': i.isEven ? 'NOUN' : 'VERB'},
        );
      }
      final gb = CorpusGraphBuilder(slotCount: pb.tokenCount, slotType: 'word');
      for (var c = 0; c < 12; c++) {
        final node = gb.addContiguousNode('clause', c * 10, (c + 1) * 10);
        gb.setNodeFeature('typ', node, c.isEven ? 'main' : 'sub');
      }
      gb.writeTo(pb);
      final bytes = pb.build();

      final libMmap = FolderLibrary(dir, useMmap: true);
      final libHeap = FolderLibrary(dir, useMmap: false);
      libMmap.save('mmap-sample', bytes);

      expect(mmapSupported, isTrue);
      final pMmap = await libMmap.open('mmap-sample');
      final pHeap = await libHeap.open('mmap-sample');

      expect(pMmap.tokenCount, pHeap.tokenCount);
      expect(pMmap.hasGraph, isTrue);
      final gMmap = CorpusGraph.of(pMmap);
      final gHeap = CorpusGraph.of(pHeap);
      expect(gMmap.nodeCount, gHeap.nodeCount);
      expect(
        gMmap.nodesWithFeature('typ', 'main', type: 'clause'),
        gHeap.nodesWithFeature('typ', 'main', type: 'clause'),
      );
      expect(pMmap.passageText(0), pHeap.passageText(0));

      // LazyPackReader reads only header + requested section ranges.
      var bytesRead = 0;
      final lazy = await LazyPackReader.open((offset, length) async {
        bytesRead += length;
        return Uint8List.sublistView(bytes, offset, offset + length);
      });
      expect(lazy.hasGraph, isTrue);
      expect(lazy.tokenCount, 120);
      final afterHeader = bytesRead;
      expect(afterHeader, lessThan(bytes.length));
      final meta = await lazy.readGraphMeta();
      expect(meta?['slotType'], 'word');
      expect(lazy.cachedSectionCount, 1);
      expect(bytesRead, lessThan(bytes.length));
    });

    test('mmap-backed Pack survives aggressive GC pressure without premature munmap', () async {
      final dir = Directory.systemTemp.createTempSync('folio_mmap_gc_test_');
      addTearDown(() => dir.deleteSync(recursive: true));

      final pb = PackBuilder(_info('mmap-gc'));
      pb.passage('1.1');
      for (var i = 0; i < 64; i++) {
        pb.token('word$i', after: ' ', layers: {'lemma': 'w$i'});
      }
      final lib = FolderLibrary(dir, useMmap: true);
      lib.save('mmap-gc', pb.build());
      final pack = await lib.open('mmap-gc');

      // Force repeated young + old generation GCs while exercising typed views.
      var sink = 0;
      for (var round = 0; round < 40; round++) {
        final garbage = Uint8List(2 * 1024 * 1024);
        sink ^= garbage.length;
        await Future<void>.delayed(Duration.zero);
        expect(pack.start(0), 0);
        expect(pack.end(0), 64);
        expect(pack.layer('text')!.value(round % 64), 'word${round % 64}');
      }
      expect(sink, isA<int>());
    });

    test('FolderLibrary persists and loads mmap-backed stand-off GraphOverlays', () async {
      final dir = Directory.systemTemp.createTempSync('folio_overlay_mmap_test_');
      addTearDown(() => dir.deleteSync(recursive: true));

      final pb = PackBuilder(_info('ov-base'));
      pb.passage('1.1');
      pb.token('alpha', after: ' ');
      pb.token('beta', after: ' ');
      final lib = FolderLibrary(dir, useMmap: true);
      lib.save('ov-base', pb.build());

      final ob = GraphOverlayBuilder(
        info: PackInfo(
          id: 'ov-layer',
          title: 'External Layer',
          language: 'grc',
          licence: Licence.parse('CC-BY-SA-4.0'),
          attribution: 'Overlay Author',
          source: 'local',
        ),
        baseId: 'ov-base',
        tokenCount: 2,
      );
      ob.graph.setNodeFeature('topic', 0, 'opening');
      await expectLater(
        attachGraphOverlay(lib, ob.build(), forStore: true),
        throwsA(isA<UserError>()),
      );
      expect(await lib.overlaysOf('ov-base'), isEmpty);
      final file = File('${dir.path}/notes.folio-layer')..writeAsBytesSync(ob.build());
      expect(await runCli(['import', file.path], library: lib), 0);
      await expectLater(attachGraphOverlay(lib, ob.build()), throwsA(isA<UserError>()));
      final other = GraphOverlayBuilder(
        info: _info('wrong'),
        baseId: 'ov-base',
        tokenCount: 2,
        baseSha256: '0' * 64,
      );
      await expectLater(attachGraphOverlay(lib, other.build()), throwsA(isA<UserError>()));
      await expectLater(
        attachGraphOverlay(lib, ob.build(), expectedText: 'other'),
        throwsA(isA<UserError>()),
      );

      final loaded = await lib.overlaysOf('ov-base');
      expect(loaded, hasLength(1));
      expect(loaded.single.info.id, 'ov-layer');
      expect(loaded.single.info.licence.id, 'CC-BY-SA-4.0');

      final pack = await lib.open('ov-base');
      final g = CorpusGraph.of(pack, overlays: loaded);
      expect(g.featureValue('topic', 0), 'opening');

      expect(await lib.deleteOverlay('ov-base', 'ov-layer'), isTrue);
      expect(await lib.overlaysOf('ov-base'), isEmpty);
    });

    test(
      'ARI-05: FolderLibrary.inspectLayerNames reads header layers without opening pack',
      () async {
        final dir = Directory.systemTemp.createTempSync('ari05_layers_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final lib = FolderLibrary(dir, useMmap: true);
        final target = Pack.open(
          (PackBuilder(_info('tgt-en'))
                ..passage('1.1')
                ..token('word', layers: {linkLayer('src-grc'): '1'}))
              .build(),
        );
        lib.save('tgt-en', target.bytes);

        final layers = await lib.inspectLayerNames('tgt-en');
        expect(layers, equals(target.layerNames.toSet()));
        expect(layers, contains(linkLayer('src-grc')));
      },
    );
  });
}
