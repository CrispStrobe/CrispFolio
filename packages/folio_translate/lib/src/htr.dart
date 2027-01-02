import 'dart:convert';
import 'dart:typed_data';

/// A 2D point in original folio image pixel coordinates.
class HtrPoint {
  const HtrPoint(this.x, this.y);

  final double x;
  final double y;

  List<double> toJson() => [x, y];

  static HtrPoint fromJson(Object? raw) {
    final list = raw as List<Object?>;
    return HtrPoint((list[0] as num).toDouble(), (list[1] as num).toDouble());
  }
}

/// One detected layout region on a manuscript folio.
class HtrRegion {
  const HtrRegion({
    required this.id,
    required this.type,
    required this.bbox,
    required this.polygon,
    required this.score,
  });

  final String id;
  final String type;
  final List<double> bbox; // [x0, y0, x1, y1]
  final List<HtrPoint> polygon;
  final double score;

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type,
    'bbox': bbox,
    'polygon': [for (final p in polygon) p.toJson()],
    'score': score,
  };

  static HtrRegion fromJson(Map<String, Object?> json) => HtrRegion(
    id: '${json['id'] ?? ''}',
    type: '${json['type'] ?? 'text'}',
    bbox: [for (final v in (json['bbox'] as List<Object?>? ?? const [])) (v as num).toDouble()],
    polygon: [
      for (final p in (json['polygon'] as List<Object?>? ?? const [])) HtrPoint.fromJson(p),
    ],
    score: (json['score'] as num?)?.toDouble() ?? 0.0,
  );
}

/// One transcribed line on a manuscript folio in reading order.
///
/// [text] is strictly diplomatic as emitted by the recognizer and is never
/// silently normalised.
class HtrLine {
  const HtrLine({
    required this.id,
    required this.type,
    required this.regionId,
    required this.column,
    required this.baseline,
    required this.boundary,
    required this.bbox,
    required this.score,
    required this.text,
    required this.confidence,
  });

  final String id;
  final String type;
  final String regionId;
  final int column;
  final List<HtrPoint> baseline;
  final List<HtrPoint> boundary;
  final List<double> bbox; // [x0, y0, x1, y1]
  final double score;
  final String text;

  /// Mean token/CTC confidence in `[0, 1]`, or `-1` when unavailable.
  final double confidence;

  HtrLine withReading({
    required String text,
    required double confidence,
    List<HtrPoint>? baseline,
  }) => HtrLine(
    id: id,
    type: type,
    regionId: regionId,
    column: column,
    baseline: baseline ?? this.baseline,
    boundary: boundary,
    bbox: bbox,
    score: score,
    text: text,
    confidence: confidence,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type,
    'region_id': regionId,
    'column': column,
    'baseline': [for (final p in baseline) p.toJson()],
    'boundary': [for (final p in boundary) p.toJson()],
    'bbox': bbox,
    'score': score,
    'text': text,
    'confidence': confidence,
  };

  static HtrLine fromJson(Map<String, Object?> json) => HtrLine(
    id: '${json['id'] ?? ''}',
    type: '${json['type'] ?? 'default'}',
    regionId: '${json['region_id'] ?? ''}',
    column: (json['column'] as num?)?.toInt() ?? 0,
    baseline: [
      for (final p in (json['baseline'] as List<Object?>? ?? const [])) HtrPoint.fromJson(p),
    ],
    boundary: [
      for (final p in (json['boundary'] as List<Object?>? ?? const [])) HtrPoint.fromJson(p),
    ],
    bbox: [for (final v in (json['bbox'] as List<Object?>? ?? const [])) (v as num).toDouble()],
    score: (json['score'] as num?)?.toDouble() ?? 0.0,
    text: '${json['text'] ?? ''}',
    confidence: (json['confidence'] as num?)?.toDouble() ?? -1.0,
  );
}

/// Complete diplomatic transcription result for one folio image.
class HtrPageResult {
  const HtrPageResult({
    required this.width,
    required this.height,
    required this.regions,
    required this.lines,
    this.segmenter = '',
    this.recognizer = '',
  });

  final int width;
  final int height;
  final List<HtrRegion> regions;
  final List<HtrLine> lines;
  final String segmenter;
  final String recognizer;

  Map<String, Object?> toJson() => {
    'width': width,
    'height': height,
    'segmenter': segmenter,
    'recognizer': recognizer,
    'regions': [for (final r in regions) r.toJson()],
    'lines': [for (final l in lines) l.toJson()],
  };

  static HtrPageResult fromJson(Map<String, Object?> json) => HtrPageResult(
    width: (json['width'] as num?)?.toInt() ?? 0,
    height: (json['height'] as num?)?.toInt() ?? 0,
    segmenter: '${json['segmenter'] ?? ''}',
    recognizer: '${json['recognizer'] ?? ''}',
    regions: [
      for (final r in (json['regions'] as List<Object?>? ?? const []))
        HtrRegion.fromJson(r as Map<String, Object?>),
    ],
    lines: [
      for (final l in (json['lines'] as List<Object?>? ?? const []))
        HtrLine.fromJson(l as Map<String, Object?>),
    ],
  );
}

/// How line crops are cut from a folio image before recognition.
enum HtrCropMode {
  /// Axis-aligned bounding band of the line's boundary polygon.
  band,

  /// Bounding band with pixels outside the line's boundary polygon painted white.
  polygonMask,

  /// The line straightened along its baseline, black outside its outline, as
  /// Kraken trains its recognizers. Needs a Kraken recognizer, a baseline and
  /// an outline. All else is read as [band].
  baseline,
}

/// Native CrispEmbed recognizer engine family.
enum HtrRecognizerKind {
  /// Inspect the GGUF `general.architecture` and profile metadata automatically.
  auto,

  /// Kraken / Paddle PP-OCRv6 CTC recognizer (`arch="ppocrv6"`).
  ppocrv6,

  /// Medieval / handwriting TrOCR encoder-decoder (`arch="trocr"`, `math_ocr_*`).
  trocr,

  /// Qwen3.5-VL line OCR recognizer (`arch="qwen35_ocr"`, e.g. `Medusa0.2Line-4B`,
  /// `LightOnOCR-3-0.8B`).
  qwen35,

  /// Qwen2-VL / Qwen2.5-VL / Qwen3-VL OCR (`arch="qwen2vl"`, e.g. `Qari-OCR`
  /// Arabic with diacritics). Supports full-page OCR without a segmenter.
  qwen2vl,

  /// Tesseract 5 LSTM GGUF (`arch="tesseract_lstm"`, e.g. `frk` / `GT4HistOCR`
  /// Fraktur, `ara`, `grc`, `heb`, `lat`).
  tesseract,

  /// Legacy enum name for `julioalonzom/lector-4b-v2` (Qwen3.5 4B 32-layer VLM,
  /// Apache-2.0, full-page diplomatic Latin print with long `ſ`, footnotes &
  /// marginalia). Supports full-page OCR without a segmenter.
  lighton4b,

  /// `julioalonzom/lector-2b-v1` (Qwen3.5 2B 24-layer VLM, Apache-2.0, compact
  /// page-level Latin print). Supports full-page OCR without a segmenter.
  lector2b,

  /// Eynollah CNN-RNN recognizer for historical print (`arch="eynollah_ocr"`).
  /// Reads lines by their outline and reports where the letters stand.
  eynollah,

  /// Experimental MiniCPM-OCR. Requires both MiniCPM and Qwen3.5 runtime gates.
  minicpm,

  /// Polytonic Greek compact x1 CTC line recognizer.
  greekCompact;

  /// Whether this recognizer natively transcribes a full page image without
  /// needing a separate Kraken BLLA line segmenter.
  bool get isFullPageVlm =>
      this == HtrRecognizerKind.minicpm ||
      this == HtrRecognizerKind.qwen2vl ||
      this == HtrRecognizerKind.lighton4b ||
      this == HtrRecognizerKind.lector2b;
}

/// A registered native file, separate from the training checkpoint.
class OcrGguf {
  const OcrGguf(this.alias, this.revision, this.bytes, this.sha256);
  final String alias, revision, sha256;
  final int bytes;
}

/// Curated specification of a permissive / store-safe OCR or HTR model that
/// runs natively via CrispEmbed or BYOK Vision APIs.
class OcrModelSpec {
  const OcrModelSpec({
    required this.id,
    required this.name,
    required this.repository,
    required this.revision,
    required this.licence,
    required this.scripts,
    required this.kind,
    required this.maxSide,
    this.variants = const [],
    this.storeSafe = true,
    this.notes = '',
  });

  final String id;
  final String name;
  final String repository;
  final String revision;
  final String licence;
  final List<String> scripts;
  final HtrRecognizerKind kind;
  final int maxSide;
  final List<OcrGguf> variants;
  final bool storeSafe;
  final String notes;
}

/// Curated store-safe permissive OCR/HTR models recommended for CrispFolio.
const List<OcrModelSpec> knownOcrModels = [
  OcrModelSpec(
    id: 'lector-4b-v2',
    variants: [
      OcrGguf(
        'lector-4b-v2-f16',
        '581c2ec364a32b1a98cd2e459a415a77734e10cf',
        9091117408,
        'f4fc2cf89720bf84de70df693401323c33e14e668d9cfa6905caf47fdd47af19',
      ),
      OcrGguf(
        'lector-4b-v2-q8_0',
        '581c2ec364a32b1a98cd2e459a415a77734e10cf',
        4863799680,
        '5587d439786a56a5a9469e982324734a6def904e0822215acacee20ee2241b2f',
      ),
      OcrGguf(
        'lector-4b-v2-q4_k',
        '581c2ec364a32b1a98cd2e459a415a77734e10cf',
        2761404800,
        'a7aa551887eb30a2e764c48b8aaa91c405f7ab4a069aa28add68d0a92d851c69',
      ),
    ],
    name: 'Lector 4B v2 (Historical Latin Print)',
    repository: 'julioalonzom/lector-4b-v2',
    revision: 'bb88fba590026c62d2c3e1f601b7028f633361bc',
    licence: 'Apache-2.0',
    scripts: ['la'],
    kind: HtrRecognizerKind.lighton4b,
    maxSide: 1600,
    notes: '1.4% CER on 249 held-out Latin print pages; long s F1 0.996; footnotes & marginalia.',
  ),
  OcrModelSpec(
    id: 'lector-2b-v1',
    variants: [
      OcrGguf(
        'lector-2b-v1-f16',
        '56f7ad470f46edc6b16382bdd7317a7f28df2129',
        4438235072,
        '5337ce713a6cf7184218077889fccd10156531a834ddf654b862039bf76fe01b',
      ),
      OcrGguf(
        'lector-2b-v1-q8_0',
        '56f7ad470f46edc6b16382bdd7317a7f28df2129',
        2389211104,
        'd59474030c091dc5a51bf97a460f75041a99640d2aeaaf038a9cdc44dc43b1e7',
      ),
      OcrGguf(
        'lector-2b-v1-q4_k',
        '56f7ad470f46edc6b16382bdd7317a7f28df2129',
        1448572896,
        'cf7659c1689d3b7ccdf76ad8287c1969d046b851100d749466ec023950ebc5c6',
      ),
    ],
    name: 'Lector 2B v1 (Compact Latin Print)',
    repository: 'julioalonzom/lector-2b-v1',
    revision: 'b9cae26117e5c0571820f8d9251735d1ad6cd35e',
    licence: 'Apache-2.0',
    scripts: ['la'],
    kind: HtrRecognizerKind.lector2b,
    maxSide: 1280,
    notes: 'Compact Qwen3.5-2B fine-tune for modern/19th-20th c. Latin print.',
  ),
  OcrModelSpec(
    id: 'qari-ocr-2b',
    name: 'Qari-OCR 2B (Arabic with Diacritics)',
    repository: 'NAMAA-Space/Qari-OCR-0.2.2.1-VL-2B-Instruct',
    revision: 'main',
    licence: 'Apache-2.0',
    scripts: ['ar'],
    kind: HtrRecognizerKind.qwen2vl,
    maxSide: 1400,
    notes: 'Qwen2-VL-2B Arabic OCR preserving vocalization/tashkeel and classical typography.',
  ),
  OcrModelSpec(
    id: 'tesseract-gt4histocr',
    name: 'GT4HistOCR Fraktur (Tesseract LSTM)',
    repository: 'tesseract-ocr/tessdata_best',
    revision: 'main',
    licence: 'CC-BY-4.0',
    scripts: ['de', 'deu_frak', 'la'],
    kind: HtrRecognizerKind.tesseract,
    maxSide: 2048,
    notes: '2-4 MB GGUF for 15th-19th c. German Fraktur & Early Modern print; preserves long s.',
  ),
  OcrModelSpec(
    id: 'tesseract-frk',
    name: 'Tesseract Fraktur (frk LSTM)',
    repository: 'tesseract-ocr/tessdata_best',
    revision: 'main',
    licence: 'Apache-2.0',
    scripts: ['de', 'frk'],
    kind: HtrRecognizerKind.tesseract,
    maxSide: 2048,
    notes: 'Ultra-lightweight 3 MB LSTM GGUF for 19th-20th c. German Fraktur.',
  ),
  OcrModelSpec(
    id: 'tesseract-ara',
    name: 'Tesseract Arabic (ara LSTM)',
    repository: 'tesseract-ocr/tessdata_best',
    revision: 'main',
    licence: 'Apache-2.0',
    scripts: ['ar'],
    kind: HtrRecognizerKind.tesseract,
    maxSide: 2048,
    notes: 'Lightweight CPU Arabic line OCR GGUF.',
  ),
  OcrModelSpec(
    id: 'openiti-aocp-arabic-print',
    name: 'OpenITI AOCP Classical Arabic Print (Kraken)',
    repository: 'OpenITI/arabic_ocr_data',
    revision: 'main',
    licence: 'CC-BY-4.0',
    scripts: ['ar', 'fa'],
    kind: HtrRecognizerKind.ppocrv6,
    maxSide: 2048,
    notes:
        'OpenITI AOCP / MAKHZAN classical Arabic & Persian print/lithograph HTR; '
        'use baseline line crops and verify CER against held-out tafsir/print pages.',
  ),
  OcrModelSpec(
    id: 'openiti-makhzan-arabic-ms',
    name: 'OpenITI MAKHZAN Arabic Manuscript HTR (Kraken, Naskh/Maghribi/Early)',
    repository: 'OpenITI/MAKHZAN',
    revision: 'main',
    licence: 'CC-BY-4.0',
    scripts: ['ar'],
    kind: HtrRecognizerKind.ppocrv6,
    maxSide: 2048,
    notes:
        'OpenITI MAKHZAN manuscript HTR benchmark & Kraken baseline pipeline '
        '(Naskh/Maghribi; early Hijazi/Kufic rasm transcription remains experimental/needs_review).',
  ),
];

/// Reads a single string metadata entry [targetKey] from the prefix of a GGUF
/// v2/v3 file without loading tensor data into memory.
String? peekGgufString(Uint8List prefix, String targetKey) {
  if (prefix.length < 24) return null;
  if (prefix[0] != 0x47 || prefix[1] != 0x47 || prefix[2] != 0x55 || prefix[3] != 0x46) {
    return null; // 'GGUF'
  }
  final data = ByteData.sublistView(prefix);
  final version = data.getUint32(4, Endian.little);
  if (version != 2 && version != 3) return null;
  final kvCount = data.getUint32(16, Endian.little);
  var at = 24;

  bool need(int n) => n >= 0 && n <= prefix.length - at;
  int? u32() {
    if (!need(4)) return null;
    final v = data.getUint32(at, Endian.little);
    at += 4;
    return v;
  }

  int? u64() {
    if (!need(8)) return null;
    final lo = data.getUint32(at, Endian.little);
    final hi = data.getUint32(at + 4, Endian.little);
    at += 8;
    return hi * 0x100000000 + lo;
  }

  String? str() {
    final len = u64();
    if (len == null || !need(len)) return null;
    final s = utf8.decode(Uint8List.sublistView(prefix, at, at + len), allowMalformed: true);
    at += len;
    return s;
  }

  bool skipValue(int type) {
    switch (type) {
      case 0 || 1 || 7: // u8, i8, bool
        if (!need(1)) return false;
        at += 1;
        return true;
      case 2 || 3: // u16, i16
        if (!need(2)) return false;
        at += 2;
        return true;
      case 4 || 5 || 6: // u32, i32, f32
        if (!need(4)) return false;
        at += 4;
        return true;
      case 8: // string
        return str() != null;
      case 9: // array
        final elemType = u32();
        final count = u64();
        if (elemType == null || elemType == 9 || count == null || !need(count)) return false;
        for (var i = 0; i < count; i++) {
          if (!skipValue(elemType)) return false;
        }
        return true;
      case 10 || 11 || 12: // u64, i64, f64
        if (!need(8)) return false;
        at += 8;
        return true;
      default:
        return false;
    }
  }

  for (var i = 0; i < kvCount; i++) {
    final key = str();
    final type = u32();
    if (key == null || type == null) return null;
    if (key == targetKey && type == 8) {
      return str();
    }
    if (!skipValue(type)) return null;
  }
  return null;
}

/// Reads `general.architecture` from the prefix of a GGUF v2/v3 file without
/// loading tensor data into memory. Returns `null` if not found or truncated.
String? peekGgufArchitecture(Uint8List prefix) => peekGgufString(prefix, 'general.architecture');

/// Maps a GGUF header prefix to the matching [HtrRecognizerKind], defaulting to
/// [HtrRecognizerKind.ppocrv6] when unrecognized.
HtrRecognizerKind detectHtrRecognizerKind(Uint8List ggufPrefix) {
  final arch = peekGgufArchitecture(ggufPrefix)?.toLowerCase() ?? '';
  final profile = (peekGgufString(ggufPrefix, 'qwen35_ocr.profile') ?? '').toLowerCase();
  final repo = (peekGgufString(ggufPrefix, 'general.source.huggingface.repository') ?? '')
      .toLowerCase();
  if (arch == 'eynollah_ocr') return HtrRecognizerKind.eynollah;
  if (arch == 'minicpm_ocr') return HtrRecognizerKind.minicpm;
  if (arch == 'greek_compact') return HtrRecognizerKind.greekCompact;
  if (arch == 'trocr') return HtrRecognizerKind.trocr;
  if (arch == 'tesseract_lstm' || arch == 'tesseract') return HtrRecognizerKind.tesseract;
  if (arch == 'qwen2vl' || arch == 'qwen2_vl' || arch == 'qwen2_5_vl' || arch == 'qwen3vl') {
    return HtrRecognizerKind.qwen2vl;
  }
  final name = (peekGgufString(ggufPrefix, 'general.name') ?? '').toLowerCase();
  if (profile == 'lector-2b-v1' || repo.contains('lector-2b') || name.contains('lector-2b')) {
    return HtrRecognizerKind.lector2b;
  }
  if (profile == 'lightonocr3-4b' || repo.contains('lightonocr-3-4b')) {
    // The pinned qwen35_ocr_init deliberately rejects LightOn format 5.
    throw const FormatException(
      'LightOnOCR-3-4B is not supported by this native engine. Use Lector-4B-v2 for Latin print.',
    );
  }
  if (profile == 'lector-4b-v2' || repo.contains('lector-4b') || name.contains('lector-4b')) {
    return HtrRecognizerKind.lighton4b;
  }
  if (arch == 'qwen35_ocr' || arch.startsWith('qwen35')) return HtrRecognizerKind.qwen35;
  return HtrRecognizerKind.ppocrv6;
}

/// Whether a recognizer was trained on line images that Kraken cut out.
bool isKrakenRecognizer(Uint8List ggufPrefix) =>
    peekGgufString(ggufPrefix, 'ppocrv6.source_format') == 'kraken';

/// Whether a line segmenter comes from Eynollah, not from Kraken.
bool isEynollahSegmenter(Uint8List ggufPrefix) =>
    peekGgufArchitecture(ggufPrefix) == 'eynollah_seg';

/// Segments and diplomatically transcribes manuscript folio images.
abstract interface class HtrEngine {
  Future<HtrPageResult> transcribeImage(
    Uint8List imageBytes, {
    double baselineThreshold = 0.30,
    double regionThreshold = 0.50,
    HtrCropMode cropMode = HtrCropMode.band,
  });
}

/// Optional capability for re-recognizing specific pre-segmented lines on a
/// folio image without re-running layout segmentation (used by `--redo=doubtful`
/// and local semi-diplomatic expansion).
abstract interface class HtrLineRecognizer {
  /// Recognizer label for provenance tagging.
  String get recognizerName;

  Future<List<HtrLine>> recognizeLines(
    Uint8List imageBytes,
    List<HtrLine> lines, {
    HtrCropMode cropMode = HtrCropMode.band,
  });
}

/// Environment switches the installed CrispEmbed must see at launch. Mirror
/// core/env_gate.h, including its case-insensitive negative spellings. Filename
/// inference is for the registered aliases, not an authority on arbitrary GGUFs.
List<String> missingOcrGates(
  HtrRecognizerKind kind,
  Map<String, String> environment, {
  String model = '',
}) {
  final name = model.toLowerCase().split(RegExp(r'[/\\]')).last;
  if (kind == HtrRecognizerKind.auto) {
    if (name.contains('lector-2b')) kind = HtrRecognizerKind.lector2b;
    if (name.contains('lector-4b')) kind = HtrRecognizerKind.lighton4b;
    if (name.contains('minicpm-ocr')) kind = HtrRecognizerKind.minicpm;
    if (name.contains('medusa')) kind = HtrRecognizerKind.qwen35;
  }
  final lector = kind == HtrRecognizerKind.lighton4b || kind == HtrRecognizerKind.lector2b;
  final mini = kind == HtrRecognizerKind.minicpm;
  if (!lector && !mini && kind != HtrRecognizerKind.qwen35) return const [];
  final gates = [
    'CRISPEMBED_QWEN35_OCR',
    if (lector) 'CRISPEMBED_LECTOR_OCR',
    if (mini) 'CRISPEMBED_MINICPM_OCR',
    if (kind == HtrRecognizerKind.qwen35 && name.contains('medusa')) 'CRISPEMBED_MEDUSA_HTR',
    if (RegExp(r'q[48]([_-]|\b)').hasMatch(name)) 'CRISPEMBED_QWEN35_QUANT',
  ];
  const off = {'', '0', 'false', 'off', 'no'};
  return [
    for (final gate in gates)
      if (off.contains((environment[gate] ?? '').toLowerCase())) gate,
  ];
}

/// Lector always requires the trained prompt, including after an idle reload.
bool acceptsLectorProfile(HtrRecognizerKind kind, int size, String prompt) => switch (size) {
  0 => kind != HtrRecognizerKind.lector2b && kind != HtrRecognizerKind.lighton4b,
  2 => kind == HtrRecognizerKind.lector2b && prompt.isEmpty,
  4 => kind == HtrRecognizerKind.lighton4b && prompt.isEmpty,
  _ => false,
};
