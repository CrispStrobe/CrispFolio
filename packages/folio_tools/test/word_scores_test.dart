import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

class _Engine implements Translator {
  @override
  Stream<Rendering> translate(List<String> sentences, {String? source, String? target}) async* {
    yield (
      text: 'One two.',
      links: ScoredLinks(
        [(source: 0, weight: .1), (source: 1, weight: .8)],
        [.85, .22],
        alternatives: ['Single · MT 9.0%', ''],
      ),
    );
  }
}

void main() {
  test('reuse binds source, target, helpers, model and matching strategy', () {
    final a = Uint8List.fromList([1]), b = Uint8List.fromList([2]);
    final model = linkModels.first;
    final key = alignmentFingerprint(a, b, [], model, null);
    expect(key, hasLength(64));
    expect(alignmentFingerprint(a, b, [], model, null), key);
    expect(alignmentFingerprint(b, a, [], model, null), isNot(key));
    expect(alignmentFingerprint(a, b, [(a, b)], model, null), isNot(key));
    expect(alignmentFingerprint(a, b, [], null, null), isNot(key));
    expect(
      alignmentFingerprint(a, b, [], model.withMatching(WordMatching.values.last), null),
      isNot(key),
    );
  });
  test('decoder scores survive pack and resume independently of doubtful links', () async {
    final info = PackInfo(
      id: 'score-source',
      title: 'Test',
      language: 'la',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Test',
      source: 'none',
      references: 'plain',
    );
    final source = Pack.open(importPlain('Unus duo.', info).pack.build());
    final p = await translatePassages(_Engine(), models.last, source, [0], 'en').single;
    expect(p.links, ['1?', '2']);
    Pack make(MachinePassage answer) => Pack.open(machinePack(source, 'test', 'en', [answer]));
    final translated = make(p);
    for (final pack in [translated, make(machinePassages(source, translated).single)]) {
      expect(pack.layer('alignment-score:score-source')!.value(0), '0.100000');
      expect(pack.layer('mt-score')!.value(0), '0.850000');
      expect(pack.layer('mt-score')!.value(1), '0.220000');
      expect(pack.searchLayers, isNot(contains('mt-score')));
      expect(pack.layer('mt-alternative')!.value(0), 'Single · MT 9.0%');
      expect(pack.searchLayers, isNot(contains('mt-alternative')));
    }
    expect(make((passage: 0, text: 'One two.', links: const [])).layer('mt-score'), isNull);
  });
}
