import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(loadOcrQualityScores);

  test('parses compact OCR score rows and exposes JSON metrics', () {
    final score = OcrQualityScore.fromCompact('2.5|1.2|0.1|0.3|32000|16|400000')!;
    expect(score.bpc, 2.5);
    expect(score.junkPercent, 1.2);
    expect(score.vowellessPercent, 0.1);
    expect(score.weirdPermille, 0.3);
    expect(score.chars, 32000);
    expect(score.referenceFiles, 16);
    expect(score.referenceChars, 400000);
    expect(score.hasMetrics, isTrue);
    expect(score.toJson(), {
      'method': OcrQualityScore.method,
      'bpc': 2.5,
      'junkPercent': 1.2,
      'vowellessPercent': 0.1,
      'weirdPermille': 0.3,
      'chars': 32000,
      'referenceFiles': 16,
      'referenceChars': 400000,
    });
    expect(OcrQualityScore.fromCompact('||'), isNull);
  });

  test('generated score table exposes SCTA and raw-OCR volumes', () async {
    final scta = await loadOcrQualityScoreFor('scta.ghyaf3');
    expect(scta, isNotNull);
    expect(scta!.bpc, closeTo(2.5771, 1e-9));
    expect(scta.junkPercent, closeTo(0.104, 1e-9));
    expect(scta.chars, 32000);
    final raw = ocrQualityScoreFor('medieval-ocr.blb-7483635');
    expect(raw, isNotNull);
    expect(raw!.bpc! > scta.bpc!, isTrue);
    expect(raw.junkPercent! > scta.junkPercent!, isTrue);
    final info = PackInfo(
      id: 'scta.ghyaf3',
      title: 'Abbreviatio',
      language: 'la',
      licence: Licence.known.first,
      attribution: 'SCTA',
      source: 'https://example.org',
    );
    expect(info.ocrQuality?.bpc, closeTo(2.5771, 1e-9));
    expect(ocrQualityScoreFor('missing.volume'), isNull);
  });
}
