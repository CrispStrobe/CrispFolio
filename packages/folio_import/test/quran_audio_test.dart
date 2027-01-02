import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

const _shaA = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _shaB = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

void main() {
  test('imports OpenSLR SLR132 MIT ayah cues and verifies against Pack', () {
    final builder = PackBuilder(
      PackInfo(
        id: 'quran-test',
        title: 'Quran',
        language: 'ar',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test://quran',
        references: 'plain',
      ),
    );
    builder
      ..passage('1.1')
      ..token('بسم')
      ..token('الله')
      ..passage('1.2')
      ..token('الحمد')
      ..token('لله');
    final pack = Pack.open(builder.build());

    final slrJson = jsonEncode([
      {'sura': 1, 'aya': 1, 'start_ms': 0, 'end_ms': 3200},
      {'sura': 1, 'aya': 2, 'start_ms': 3200, 'end_ms': 7000},
    ]);
    final manifest = importOpenSlrSlr132Manifest(
      slrJson,
      editionId: 'quran-test',
      editionSha256: _shaA,
      recordingSha256: _shaB,
      narrator: 'OpenSLR Reciter',
      sourceUrl: 'https://www.openslr.org/132/',
    );
    expect(manifest.recordingLicence, 'MIT');
    expect(manifest.cues, hasLength(2));
    expect(manifest.matches(pack, _shaA, _shaB), isTrue);
    expect(manifest.at(1500)?.ref, '1.1');
    expect(manifest.at(5000)?.ref, '1.2');
  });

  test('imports QUL word-level audio alignment and rejects unreviewed licence', () {
    final qulAudio = jsonEncode({
      'verses': [
        {
          'verse_key': '1:1',
          'timestamp_from': 0,
          'timestamp_to': 2000,
          'segments': [
            [1, 0, 900],
            [2, 900, 2000],
          ],
        },
      ],
    });
    expect(
      () => importQulAudioAlignment(
        qulAudio,
        editionId: 'quran-test',
        editionSha256: _shaA,
        recordingSha256: _shaB,
        narrator: 'Reciter',
        credit: 'QUL',
        sourceUrl: 'https://qul.tarteel.ai',
        recordingLicence: 'Custom-Unreviewed-1.0',
      ),
      throwsFormatException,
    );

    final manifest = importQulAudioAlignment(
      qulAudio,
      editionId: 'quran-test',
      editionSha256: _shaA,
      recordingSha256: _shaB,
      narrator: 'Reciter',
      credit: 'QUL CC-BY',
      sourceUrl: 'https://qul.tarteel.ai',
      recordingLicence: 'CC-BY-4.0',
    );
    expect(manifest.cues, hasLength(2));
    expect(manifest.at(500)?.token, 0);
    expect(manifest.at(1500)?.token, 1);
  });
}
