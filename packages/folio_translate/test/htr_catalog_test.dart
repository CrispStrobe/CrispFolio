import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

/// Builds a minimal GGUF v3 header containing the given string key-value pairs.
Uint8List _ggufHeader(Map<String, String> kv) {
  final out = BytesBuilder();
  void u32(int v) => out.add((ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List());
  void u64(int v) {
    final b = ByteData(8);
    b.setUint32(0, v & 0xFFFFFFFF, Endian.little);
    b.setUint32(4, v >> 32, Endian.little);
    out.add(b.buffer.asUint8List());
  }

  void str(String s) {
    final bytes = utf8.encode(s);
    u64(bytes.length);
    out.add(bytes);
  }

  out.add(utf8.encode('GGUF'));
  u32(3); // version
  u64(0); // tensor count
  u64(kv.length);
  for (final MapEntry(:key, :value) in kv.entries) {
    str(key);
    u32(8); // GGUF_TYPE_STRING
    str(value);
  }
  return out.toBytes();
}

void main() {
  test('LightOn format 5 cannot be opened as a Lector 4B checkpoint', () {
    expect(
      () => detectHtrRecognizerKind(
        _ggufHeader({'general.architecture': 'qwen35_ocr', 'qwen35_ocr.profile': 'lightonocr3-4b'}),
      ),
      throwsFormatException,
    );
  });

  test('page GGUF profiles use the corresponding native family', () {
    for (final (metadata, kind) in [
      ({'general.architecture': 'minicpm_ocr'}, HtrRecognizerKind.minicpm),
      (
        {'general.architecture': 'qwen2vl', 'paddleocr_vl.runtime_profile': 'upstream-1.5'},
        HtrRecognizerKind.qwen2vl,
      ),
      (
        {'general.architecture': 'qwen35_ocr', 'general.name': 'julioalonzom/Lector-2B-v1'},
        HtrRecognizerKind.lector2b,
      ),
      (
        {'general.architecture': 'qwen35_ocr', 'general.name': 'lector-4b-v2'},
        HtrRecognizerKind.lighton4b,
      ),
    ]) {
      expect(detectHtrRecognizerKind(_ggufHeader(metadata)), kind);
      expect(kind.isFullPageVlm, isTrue);
    }
  });

  test(
    'detectHtrRecognizerKind detects lector-4b-v2, lector-2b-v1, qari/qwen2vl, and tesseract',
    () {
      expect(
        detectHtrRecognizerKind(
          _ggufHeader({
            'general.architecture': 'qwen35_ocr',
            'qwen35_ocr.profile': 'lector-4b-v2',
            'general.source.huggingface.repository': 'julioalonzom/lector-4b-v2',
          }),
        ),
        HtrRecognizerKind.lighton4b,
      );
      expect(
        detectHtrRecognizerKind(
          _ggufHeader({
            'general.architecture': 'qwen35_ocr',
            'qwen35_ocr.profile': 'lector-2b-v1',
            'general.source.huggingface.repository': 'julioalonzom/lector-2b-v1',
          }),
        ),
        HtrRecognizerKind.lector2b,
      );
      expect(
        detectHtrRecognizerKind(
          _ggufHeader({
            'general.architecture': 'qwen2vl',
            'general.source.huggingface.repository': 'NAMAA-Space/Qari-OCR-0.2.2.1-VL-2B-Instruct',
          }),
        ),
        HtrRecognizerKind.qwen2vl,
      );
      expect(
        detectHtrRecognizerKind(_ggufHeader({'general.architecture': 'tesseract_lstm'})),
        HtrRecognizerKind.tesseract,
      );
      expect(
        detectHtrRecognizerKind(_ggufHeader({'general.architecture': 'trocr'})),
        HtrRecognizerKind.trocr,
      );
      expect(HtrRecognizerKind.lighton4b.isFullPageVlm, isTrue);
      expect(HtrRecognizerKind.lector2b.isFullPageVlm, isTrue);
      expect(HtrRecognizerKind.qwen2vl.isFullPageVlm, isTrue);
      expect(HtrRecognizerKind.tesseract.isFullPageVlm, isFalse);
      expect(
        detectHtrRecognizerKind(_ggufHeader({'general.architecture': 'greek_compact'})),
        HtrRecognizerKind.greekCompact,
      );
      expect(HtrRecognizerKind.greekCompact.isFullPageVlm, isFalse);
      expect(HtrRecognizerKind.ppocrv6.isFullPageVlm, isFalse);
    },
  );

  test('knownOcrModels catalog entries are all permissive, store-safe, and well-formed', () {
    const allowedLicences = {'Apache-2.0', 'MIT', 'CC-BY-4.0', 'CC0-1.0'};
    final ids = <String>{};
    for (final m in knownOcrModels) {
      expect(ids.add(m.id), isTrue, reason: 'duplicate id ${m.id}');
      expect(m.repository, contains('/'));
      expect(m.revision, isNotEmpty);
      expect(allowedLicences, contains(m.licence), reason: m.id);
      expect(m.storeSafe, isTrue, reason: m.id);
      expect(m.scripts, isNotEmpty, reason: m.id);
      expect(m.maxSide, greaterThanOrEqualTo(1024));
    }
    expect(
      ids,
      containsAll([
        'lector-4b-v2',
        'lector-2b-v1',
        'qari-ocr-2b',
        'tesseract-frk',
        'tesseract-gt4histocr',
      ]),
    );
  });
}
