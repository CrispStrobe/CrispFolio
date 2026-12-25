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

  /// Mean CTC confidence in `[0, 1]`, or `-1` when unavailable.
  final double confidence;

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
}

/// Segments and diplomatically transcribes manuscript folio images.
abstract interface class HtrEngine {
  Future<HtrPageResult> transcribeImage(
    Uint8List imageBytes, {
    double baselineThreshold = 0.30,
    double regionThreshold = 0.50,
    HtrCropMode cropMode = HtrCropMode.band,
  });
}
