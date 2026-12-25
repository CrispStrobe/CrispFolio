import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

class _Embeddings extends MemoryLibrary implements MeaningLibrary, Encoder {
  _Embeddings() : super(const []);

  final installed = {'meaning'};

  @override
  Set<String> get installedModels => installed;

  @override
  Future<Encoder> encoder(MeaningSearchModel model) async => this;

  @override
  Future<Uint8List?> readDirections(String text, String model) async => null;

  @override
  Future<Uint8List?> finishedDirections(Uri address) async => null;

  @override
  Future<void> writeDirections(String text, String model, Uint8List bytes) async {}

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final t in texts) {
      final light = RegExp('lux|Licht').hasMatch(t);
      yield toLength1(Float32List.fromList([light ? 1 : 0, light ? 0 : 1, 0.2]));
    }
  }
}

void main() {
  test('alignmentSemantics gives a cached similarity callback for pieces', () async {
    final semantics = await alignmentSemantics(
      _Embeddings(),
      ['lux', 'nox'],
      ['Licht', 'Nacht'],
      model: 'meaning',
      sourceLanguage: 'la',
      translationLanguage: 'de',
    );
    expect(semantics, isNotNull);
    expect(semantics!.model, 'meaning');
    expect(semantics.similarity(0, 0), greaterThan(semantics.similarity(0, 1)));
    expect(semantics.similarity(1, 1), greaterThan(semantics.similarity(1, 0)));
  });

  test('alignmentSemantics refuses a model that is not installed', () async {
    await expectLater(
      alignmentSemantics(_Embeddings()..installed.clear(), ['a'], ['b'], model: 'meaning'),
      throwsA(isA<UserError>()),
    );
  });
}
