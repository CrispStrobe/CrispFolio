import 'package:folio_translate/folio_translate.dart';

export 'ocr_weights_stub.dart' if (dart.library.io) 'ocr_weights_io.dart';

class OcrWeight {
  const OcrWeight(this.repo, this.file, this.kind);
  final String repo;
  final OcrGguf file;
  final HtrRecognizerKind? kind;
  String get filename => '${file.alias}.gguf';
  Uri get uri => Uri.https('huggingface.co', '/cstr/$repo/resolve/${file.revision}/$filename');
  String path(String folder) => '$folder/ocr-${file.sha256}-$filename';
}

// Only converted GGUFs with immutable revisions, byte counts and SHA-256.
// All of these conversion repositories declare Apache-2.0.
final ocrWeights = <OcrWeight>[
  OcrWeight(
    'paddleocr-vl-1.8-GGUF',
    OcrGguf(
      'paddleocr-vl-1.8-f16',
      'b922e8c1af97c449479d30786096c5d1362b0c13',
      2392875328,
      'fc6093699582feb01ee68851e8710a5ebc29423fe781fe50011fac70e38671b3',
    ),
    HtrRecognizerKind.qwen2vl,
  ),
  OcrWeight(
    'MiniCPM-OCR-1.0-GGUF',
    OcrGguf(
      'minicpm-ocr-1.0-q8_0',
      '195ba6b111e8d2455fcde9c09903679317ce4e4b',
      1525926080,
      '381065950c5cc5fa5579e7dcde2b0ba9091386732941ad555673e30064e4d412',
    ),
    HtrRecognizerKind.minicpm,
  ),
  OcrWeight(
    'layout-heron-gguf',
    OcrGguf(
      'layout-heron-f32',
      '5feaea857592aaf8da6bde611371b651010f7566',
      168513216,
      'b67d21a44de83bf63e98636b6f387b1d691577c33770d54e241d97f592bfd728',
    ),
    null,
  ),
  OcrWeight(
    'qari-ocr-crispembed-GGUF',
    OcrGguf(
      'qari-ocr-2b-q4_k',
      '9fde29df98b116289c0bd055d541f26c3799bb33',
      1732684160,
      '09ffa04d7876be43000faae76a4f1f99f80d09d2adbb12aa935ac232030df074',
    ),
    HtrRecognizerKind.qwen2vl,
  ),
  for (final model in knownOcrModels.where((m) => m.id.startsWith('lector-')))
    for (final file in model.variants) OcrWeight('${model.id}-GGUF', file, model.kind),
];
