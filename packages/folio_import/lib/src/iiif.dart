import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'describe.dart';

/// One folio (canvas) inside an IIIF Presentation manifest.
class IiifCanvas {
  IiifCanvas({
    required this.index,
    required this.label,
    required this.id,
    required this.imageUrl,
    this.serviceId = '',
    this.width,
    this.height,
  });

  /// 1-based position in the manifest.
  final int index;
  final String label;
  final String id;

  /// Full image URL as declared or built for the default height cap.
  final String imageUrl;

  /// Base IIIF Image API service URL, when advertised by the manifest.
  final String serviceId;
  final int? width, height;

  /// Builds an IIIF Image API URL scaled to [maxHeight] pixels when [serviceId]
  /// is available, otherwise returns [imageUrl].
  Uri imageUriForHeight(int maxHeight) {
    if (serviceId.isEmpty) return Uri.parse(imageUrl);
    final base = serviceId.replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$base/full/,$maxHeight/0/default.jpg');
  }
}

/// A parsed IIIF Presentation v2 or v3 manuscript manifest.
class IiifManifest {
  IiifManifest({
    required this.version,
    required this.id,
    required this.title,
    required this.canvases,
    this.rights = '',
    this.attribution = '',
    this.metadata = const {},
  });

  /// `2` for Presentation API 2.x, `3` for Presentation API 3.x.
  final int version;
  final String id;
  final String title;
  final String rights;
  final String attribution;
  final Map<String, String> metadata;
  final List<IiifCanvas> canvases;

  /// Known CrispFolio licence parsed from [rights], or null if unrecognised.
  Licence? get licence => rights.isEmpty ? null : licenceIn(rights);
}

/// Builds the IIIF Presentation manifest URI for a codex hosted on
/// `manuscripta.at`, such as `AT5000` (Klosterneuburg) + `1018`.
Uri manuscriptaAtManifest(String libraryCode, String shelfmark) {
  final lib = libraryCode.trim(), sig = shelfmark.trim();
  if (lib.isEmpty || sig.isEmpty) {
    throw const FormatException('Both library code and shelfmark are required');
  }
  return Uri.https('manuscripta.at', '/diglit/iiif/$lib-$sig/manifest.json');
}

/// Parses an IIIF Presentation v2 or v3 manifest JSON string (as served by
/// `manuscripta.at`, ÖNB, e-codices, Gallica, BSB, VatLib and others).
IiifManifest parseIiifManifest(String jsonSource, {int maxHeight = 2200}) {
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonSource);
  } on FormatException catch (e) {
    throw FormatException('Malformed IIIF manifest JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('IIIF manifest root must be a JSON object');
  }

  final title = _textOf(decoded['label']);
  final rights = _stringOf(decoded['rights'] ?? decoded['license']);
  final requiredStmt = decoded['requiredStatement'];
  final attribution = _textOf(
    decoded['attribution'] ?? (requiredStmt is Map ? requiredStmt['value'] : null),
  );
  final metadata = _parseMetadata(decoded['metadata']);

  if (decoded['items'] is List) {
    final canvases = _parseV3Canvases(decoded['items'] as List, maxHeight: maxHeight);
    return IiifManifest(
      version: 3,
      id: _stringOf(decoded['id'] ?? decoded['@id']),
      title: title,
      rights: rights,
      attribution: attribution,
      metadata: metadata,
      canvases: canvases,
    );
  }

  if (decoded['sequences'] is List && (decoded['sequences'] as List).isNotEmpty) {
    final firstSeq = (decoded['sequences'] as List).first;
    if (firstSeq is! Map<String, Object?> || firstSeq['canvases'] is! List) {
      throw const FormatException('IIIF v2 sequence has no canvases');
    }
    final canvases = _parseV2Canvases(firstSeq['canvases'] as List, maxHeight: maxHeight);
    return IiifManifest(
      version: 2,
      id: _stringOf(decoded['@id'] ?? decoded['id']),
      title: title,
      rights: rights,
      attribution: attribution,
      metadata: metadata,
      canvases: canvases,
    );
  }

  throw const FormatException('Not an IIIF Presentation v2 or v3 manifest');
}

/// Selects canvases matching a folio range (`1r-5v`), comma list (`1r,2v,12r`),
/// or 1-based numeric range (`1-10`). Returns all canvases when [spec] is empty.
List<IiifCanvas> selectIiifCanvases(IiifManifest manifest, String spec) {
  final trimmed = spec.trim();
  if (trimmed.isEmpty) return List.of(manifest.canvases);

  if (trimmed.contains('-') && !trimmed.contains(',')) {
    final parts = trimmed.split('-').map((s) => s.trim().toLowerCase()).toList();
    if (parts.length == 2) {
      final lo = manifest.canvases.indexWhere((c) => c.label.trim().toLowerCase() == parts[0]);
      final hi = manifest.canvases.indexWhere((c) => c.label.trim().toLowerCase() == parts[1]);
      if (lo >= 0 && hi >= lo) return manifest.canvases.sublist(lo, hi + 1);

      final nLo = int.tryParse(parts[0]), nHi = int.tryParse(parts[1]);
      if (nLo != null && nHi != null && nLo >= 1 && nHi >= nLo) {
        return [
          for (final c in manifest.canvases)
            if (c.index >= nLo && c.index <= nHi) c,
        ];
      }
    }
  }

  final wanted = {
    for (final part in trimmed.split(','))
      if (part.trim().isNotEmpty) part.trim().toLowerCase(),
  };
  return [
    for (final c in manifest.canvases)
      if (wanted.contains(c.label.trim().toLowerCase()) || wanted.contains('${c.index}')) c,
  ];
}

List<IiifCanvas> _parseV3Canvases(List<Object?> items, {required int maxHeight}) {
  final out = <IiifCanvas>[];
  for (var i = 0; i < items.length; i++) {
    final canvas = items[i];
    if (canvas is! Map<String, Object?>) continue;
    final label = _textOf(canvas['label']);
    var serviceId = '', imageUrl = '';
    final pages = canvas['items'];
    if (pages is List) {
      outer:
      for (final page in pages) {
        if (page is! Map || page['items'] is! List) continue;
        for (final anno in page['items'] as List) {
          if (anno is! Map) continue;
          var body = anno['body'];
          if (body is List && body.isNotEmpty) body = body.first;
          if (body is! Map) continue;
          serviceId = _serviceId(body['service']);
          imageUrl = _stringOf(body['id'] ?? body['@id']);
          if (serviceId.isNotEmpty || imageUrl.isNotEmpty) break outer;
        }
      }
    }
    final resolved = serviceId.isNotEmpty ? _scaledUrl(serviceId, maxHeight) : imageUrl;
    out.add(
      IiifCanvas(
        index: i + 1,
        label: label.isEmpty ? '${i + 1}' : label,
        id: _stringOf(canvas['id'] ?? canvas['@id']),
        imageUrl: resolved,
        serviceId: serviceId,
        width: _intOf(canvas['width']),
        height: _intOf(canvas['height']),
      ),
    );
  }
  return out;
}

List<IiifCanvas> _parseV2Canvases(List<Object?> items, {required int maxHeight}) {
  final out = <IiifCanvas>[];
  for (var i = 0; i < items.length; i++) {
    final canvas = items[i];
    if (canvas is! Map<String, Object?>) continue;
    final label = _textOf(canvas['label']);
    var serviceId = '', imageUrl = '';
    final images = canvas['images'];
    if (images is List) {
      for (final img in images) {
        if (img is! Map) continue;
        final res = img['resource'];
        if (res is! Map) continue;
        serviceId = _serviceId(res['service']);
        imageUrl = _stringOf(res['@id'] ?? res['id']);
        if (serviceId.isNotEmpty || imageUrl.isNotEmpty) break;
      }
    }
    final resolved = serviceId.isNotEmpty ? _scaledUrl(serviceId, maxHeight) : imageUrl;
    out.add(
      IiifCanvas(
        index: i + 1,
        label: label.isEmpty ? '${i + 1}' : label,
        id: _stringOf(canvas['@id'] ?? canvas['id']),
        imageUrl: resolved,
        serviceId: serviceId,
        width: _intOf(canvas['width']),
        height: _intOf(canvas['height']),
      ),
    );
  }
  return out;
}

String _serviceId(Object? service) {
  if (service is Map) return _stringOf(service['id'] ?? service['@id']);
  if (service is List && service.isNotEmpty && service.first is Map) {
    final first = service.first as Map;
    return _stringOf(first['id'] ?? first['@id']);
  }
  return '';
}

String _scaledUrl(String serviceId, int maxHeight) {
  final base = serviceId.replaceFirst(RegExp(r'/+$'), '');
  if (RegExp(r'/full/[^/]+/0/default\.(jpg|png|tif)$').hasMatch(base)) return base;
  return '$base/full/,$maxHeight/0/default.jpg';
}

Map<String, String> _parseMetadata(Object? raw) {
  if (raw is! List) return const {};
  final out = <String, String>{};
  for (final item in raw) {
    if (item is! Map) continue;
    final k = _textOf(item['label']), v = _textOf(item['value']);
    if (k.isNotEmpty && v.isNotEmpty) out[k] = v;
  }
  return out;
}

String _stringOf(Object? value) => value is String ? value.trim() : '';

int? _intOf(Object? value) => value is num ? value.round() : int.tryParse('$value');

String _textOf(Object? value) {
  if (value == null) return '';
  if (value is String) return value.trim();
  if (value is List) {
    for (final item in value) {
      final s = _textOf(item);
      if (s.isNotEmpty) return s;
    }
    return '';
  }
  if (value is Map) {
    if (value.containsKey('@value')) return _textOf(value['@value']);
    for (final lang in const ['en', 'de', 'la', 'none']) {
      if (value.containsKey(lang)) {
        final s = _textOf(value[lang]);
        if (s.isNotEmpty) return s;
      }
    }
    for (final v in value.values) {
      final s = _textOf(v);
      if (s.isNotEmpty) return s;
    }
  }
  return '$value'.trim();
}
