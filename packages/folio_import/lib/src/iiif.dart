import 'dart:convert';
import 'dart:math' as math;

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
    this.image,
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

  /// The image as the manifest describes it.
  final IiifImage? image;

  /// Address of the image, at most [maxHeight] pixels high if there is a
  /// service that can scale it, otherwise [imageUrl].
  Uri imageUriForHeight(int maxHeight) {
    if (serviceId.isEmpty) return Uri.parse(imageUrl);
    return Uri.parse((image ?? IiifImage(service: serviceId)).address(maxHeight));
  }
}

/// An image of a manifest, and what its service can do.
class IiifImage {
  const IiifImage({
    this.url = '',
    this.service = '',
    this.height,
    this.fixedSizes = false,
    this.quality = 'default',
  });

  /// Reads the image [resource] of a canvas that is [canvasHeight] high.
  factory IiifImage.of(Map<Object?, Object?> resource, int? canvasHeight) {
    // Some canvases offer several images, such as one in ultraviolet light.
    final Object? first = switch (resource) {
      {'default': final Map<Object?, Object?> image} => image,
      {'type': 'Choice', 'items': [final Map<Object?, Object?> image, ...]} => image,
      {'type': 'SpecificResource', 'source': final Map<Object?, Object?> image} => image,
      _ => null,
    };
    if (first is Map<Object?, Object?>) return IiifImage.of(first, canvasHeight);

    final url = _stringOf(resource['id'] ?? resource['@id']);
    final services = resource['service'];
    final service = services is List ? services.firstOrNull : services;
    if (service is! Map) return IiifImage(url: url);
    final about = '${service['profile']} ${service['@context']}';
    final own = _intOf(resource['height']);
    return IiifImage(
      url: url,
      service: _stringOf(service['id'] ?? service['@id']),
      // The manifest may show a small copy of the image.
      height:
          _intOf(service['height']) ??
          (_wholeSize.hasMatch(url) ? own : null) ??
          (canvasHeight == null || own != null && own > canvasHeight ? own : canvasHeight),
      fixedSizes: about.contains(RegExp(r'level-?0')),
      quality: about.contains(RegExp(r'image(?:-api)?/1\b')) ? 'native' : 'default',
    );
  }

  final String url;

  /// Address of the IIIF Image API service, or empty.
  final String service;

  /// Height of the image in pixels, if the manifest tells it.
  final int? height;

  /// Whether the service cannot scale the image as one likes.
  final bool fixedSizes;

  /// What the service calls the normal look of the image.
  final String quality;

  static final _wholeSize = RegExp(r'/full/(?:full|max)/0/\w+\.\w+$');
  static final _finished = RegExp(r'/full/[^/]+/0/(?:default|native)\.(?:jpg|png|tif)$');

  /// Address of the image at [maxHeight] pixels, or as large as it is: many
  /// services refuse to enlarge.
  String address(int maxHeight) {
    final base = service.replaceFirst(RegExp(r'/+$'), '');
    if (base.isEmpty) return url;
    if (_finished.hasMatch(base)) return base;
    final small = height != null && height! <= maxHeight;
    if (url.isNotEmpty && (fixedSizes || small && _wholeSize.hasMatch(url))) return url;
    return '$base/full/,${small ? height : maxHeight}/0/$quality.jpg';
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

/// Selects canvases by folios and ranges with commas between them, such as
/// `1r-5v,12r`. A number is the position of a canvas if none has it as its
/// label. Returns all canvases when [spec] is empty, and throws a
/// [FormatException] for a part that fits nothing, so that no folio is missing
/// unnoticed.
List<IiifCanvas> selectIiifCanvases(IiifManifest manifest, String spec) {
  final all = manifest.canvases;
  final labels = [for (final c in all) c.label.trim().toLowerCase()];
  final whole = spec.trim().toLowerCase();
  if (whole.isEmpty) return List.of(all);

  Iterable<int> places(String part) {
    final same = [
      for (final (i, l) in labels.indexed)
        if (l == part) i,
    ];
    if (same.isNotEmpty) return same;
    final ends = [for (final end in part.split(RegExp('[-–]'))) end.trim()];
    if (ends.length > 2) return const [];
    var from = labels.indexOf(ends.first), to = labels.indexOf(ends.last);
    if (from < 0 && to < 0) {
      from = (int.tryParse(ends.first) ?? 0) - 1;
      to = math.min((int.tryParse(ends.last) ?? 0) - 1, all.length - 1);
    }
    return [
      if (from >= 0)
        for (var i = from; i <= to; i++) i,
    ];
  }

  final chosen = <int>{};
  // A label can have a comma itself.
  for (final part in labels.contains(whole) ? [whole] : whole.split(',')) {
    if (part.trim().isEmpty) continue;
    final found = places(part.trim());
    if (found.isEmpty) throw FormatException('No folio fits "${part.trim()}"');
    chosen.addAll(found);
  }
  return [
    for (final (i, c) in all.indexed)
      if (chosen.contains(i)) c,
  ];
}

List<IiifCanvas> _parseV3Canvases(List<Object?> items, {required int maxHeight}) {
  final out = <IiifCanvas>[];
  for (var i = 0; i < items.length; i++) {
    final canvas = items[i];
    if (canvas is! Map<String, Object?>) continue;
    final label = _textOf(canvas['label']);
    final height = _intOf(canvas['height']);
    var image = const IiifImage();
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
          image = IiifImage.of(body, height);
          if (image.address(maxHeight).isNotEmpty) break outer;
        }
      }
    }
    out.add(
      IiifCanvas(
        index: i + 1,
        label: label.isEmpty ? '${i + 1}' : label,
        id: _stringOf(canvas['id'] ?? canvas['@id']),
        imageUrl: image.address(maxHeight),
        serviceId: image.service,
        width: _intOf(canvas['width']),
        height: height,
        image: image,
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
    final height = _intOf(canvas['height']);
    var image = const IiifImage();
    final images = canvas['images'];
    if (images is List) {
      for (final img in images) {
        if (img is! Map) continue;
        final res = img['resource'];
        if (res is! Map) continue;
        image = IiifImage.of(res, height);
        if (image.address(maxHeight).isNotEmpty) break;
      }
    }
    out.add(
      IiifCanvas(
        index: i + 1,
        label: label.isEmpty ? '${i + 1}' : label,
        id: _stringOf(canvas['@id'] ?? canvas['id']),
        imageUrl: image.address(maxHeight),
        serviceId: image.service,
        width: _intOf(canvas['width']),
        height: height,
        image: image,
      ),
    );
  }
  return out;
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
    return '';
  }
  return '$value'.trim();
}
