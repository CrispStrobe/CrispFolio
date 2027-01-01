import 'catalogue_chronology.dart';
import 'catalogue_facets.dart';

/// Serializable Arabic coverage criteria. The import package supplies the
/// measured values; core only carries the selection across catalogue links.
class CatalogueArabicCoverage {
  const CatalogueArabicCoverage({
    this.metric = 'words',
    this.min = 0,
    this.max = 100,
    this.unknown = false,
    this.tierA = false,
    this.excludeOcr = false,
  }) : assert(min >= 0 && min <= max && max <= 100);

  final String metric;
  final int min, max;
  final bool unknown, tierA, excludeOcr;

  static const _metrics = {'words', 'letters', 'finalMarks', 'everyLetter'};

  void _encodeInto(Map<String, String> params) {
    params['am'] = metric;
    if (unknown) {
      params['au'] = '1';
    } else {
      if (min != 0) params['amin'] = '$min';
      if (max != 100) params['amax'] = '$max';
    }
    if (tierA) params['atier'] = '1';
    if (excludeOcr) params['aocr'] = '1';
  }

  static CatalogueArabicCoverage? _decode(Map<String, String> params) {
    final metric = params['am'];
    if (metric == null || !_metrics.contains(metric)) return null;
    final unknown = params['au'] == '1';
    final min = unknown ? 0 : int.tryParse(params['amin'] ?? '0');
    final max = unknown ? 100 : int.tryParse(params['amax'] ?? '100');
    if (min == null || max == null || min < 0 || max > 100 || min > max) return null;
    return CatalogueArabicCoverage(
      metric: metric,
      min: min,
      max: max,
      unknown: unknown,
      tierA: params['atier'] == '1',
      excludeOcr: params['aocr'] == '1',
    );
  }
}

/// Deterministic, shareable catalogue filter and grouping state (`CAT-01` / `CAT-03`).
///
/// Serializes cleanly to compact URL query parameters and parses untrusted
/// links defensively (invalid tokens are ignored rather than crashing).
class CatalogueFilterState {
  const CatalogueFilterState({
    this.query = '',
    this.collectionId,
    this.language,
    this.arabicCoverage,
    this.licence = 'all',
    this.sort = 'defaultOrder',
    this.groupBy = 'source',
    this.letter,
    this.facets = const {},
    this.dateKind = HistoricalDateKind.death,
    this.dateFrom,
    this.dateThrough,
    this.dateCoverage = HistoricalDateCoverage.any,
    this.dateOrder = 'source',
  });

  final String query;
  final String? collectionId;
  final String? language;
  final CatalogueArabicCoverage? arabicCoverage;
  final String licence;
  final String sort;

  /// `'source'`, `'author'`, or `'work'` (filtered grouping view for `CAT-01`).
  final String groupBy;
  final String? letter;
  final Map<CatalogueFacetDimension, CatalogueFacetSelection> facets;
  final HistoricalDateKind dateKind;
  final HistoricalYear? dateFrom;
  final HistoricalYear? dateThrough;
  final HistoricalDateCoverage dateCoverage;

  /// `'source'`, `'oldest'`, or `'newest'` (matches `CatalogueDateOrder.name`).
  final String dateOrder;

  bool get isEmpty =>
      query.trim().isEmpty &&
      collectionId == null &&
      language == null &&
      arabicCoverage == null &&
      licence == 'all' &&
      sort == 'defaultOrder' &&
      groupBy == 'source' &&
      letter == null &&
      facets.isEmpty &&
      dateFrom == null &&
      dateThrough == null &&
      dateCoverage == HistoricalDateCoverage.any &&
      dateOrder == 'source';

  static String _encodeYear(HistoricalYear y) => '${y.year}:${y.era.name}';

  static HistoricalYear? _decodeYear(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final year = int.tryParse(parts[0]);
    if (year == null || year < 1 || year > 100000) return null;
    for (final era in HistoricalDateEra.values) {
      if (era.name == parts[1]) return HistoricalYear(year, era);
    }
    return null;
  }

  /// Encodes this filter state into deterministic query parameters.
  Map<String, String> toQueryParameters() {
    final params = <String, String>{};
    final q = query.trim();
    if (q.isNotEmpty) params['q'] = q;
    if (collectionId != null && collectionId!.isNotEmpty) params['col'] = collectionId!;
    if (language != null && language!.isNotEmpty) params['lang'] = language!;
    arabicCoverage?._encodeInto(params);
    if (licence != 'all') params['lic'] = licence;
    if (sort != 'defaultOrder') params['sort'] = sort;
    if (groupBy != 'source') params['group'] = groupBy;
    if (letter != null && letter!.isNotEmpty) params['letter'] = letter!;

    for (final dim in CatalogueFacetDimension.values) {
      final sel = facets[dim];
      if (sel == null) continue;
      if (sel.coverage != null) {
        params['f_${dim.name}_cov'] = sel.coverage!.name;
      } else if (sel.paths.isNotEmpty) {
        final sorted = sel.paths.toList()..sort();
        params['f_${dim.name}'] = sorted.join(',');
        if (sel.mode != CatalogueFacetMatch.any) {
          params['f_${dim.name}_mode'] = sel.mode.name;
        }
      }
      if (sel.includeProvisional) {
        params['f_${dim.name}_prov'] = '1';
      }
    }

    final hasDates =
        dateFrom != null ||
        dateThrough != null ||
        dateCoverage != HistoricalDateCoverage.any ||
        dateOrder != 'source';
    if (hasDates) {
      params['dk'] = dateKind.name;
      if (dateFrom != null) params['df'] = _encodeYear(dateFrom!);
      if (dateThrough != null) params['dt'] = _encodeYear(dateThrough!);
      if (dateCoverage != HistoricalDateCoverage.any) params['dcov'] = dateCoverage.name;
      if (dateOrder != 'source') params['dord'] = dateOrder;
    }
    return params;
  }

  /// Encodes this filter state as a shareable relative URI (e.g. `/catalogue?q=...`).
  Uri toShareUri({String path = '/catalogue'}) {
    final params = toQueryParameters();
    return Uri(path: path, queryParameters: params.isEmpty ? null : params);
  }

  /// Parses a [CatalogueFilterState] defensively from URL query parameters.
  factory CatalogueFilterState.fromQueryParameters(Map<String, String> params) {
    final facets = <CatalogueFacetDimension, CatalogueFacetSelection>{};
    for (final dim in CatalogueFacetDimension.values) {
      final covRaw = params['f_${dim.name}_cov'];
      final pathsRaw = params['f_${dim.name}'];
      final modeRaw = params['f_${dim.name}_mode'];
      final includeProv = params['f_${dim.name}_prov'] == '1';
      CatalogueFacetCoverage? cov;
      if (covRaw != null) {
        for (final c in CatalogueFacetCoverage.values) {
          if (c.name == covRaw) cov = c;
        }
      }
      var mode = CatalogueFacetMatch.any;
      if (modeRaw != null) {
        for (final m in CatalogueFacetMatch.values) {
          if (m.name == modeRaw) mode = m;
        }
      }
      try {
        if (cov != null) {
          facets[dim] = CatalogueFacetSelection(
            dimension: dim,
            coverage: cov,
            includeProvisional: includeProv,
          );
        } else if (pathsRaw != null && pathsRaw.trim().isNotEmpty) {
          final paths = [
            for (final p in pathsRaw.split(','))
              if (p.trim().isNotEmpty) p.trim(),
          ];
          if (paths.isNotEmpty) {
            facets[dim] = CatalogueFacetSelection(
              dimension: dim,
              paths: paths,
              mode: mode,
              includeProvisional: includeProv,
            );
          }
        }
      } on FormatException {
        // Ignore malformed untrusted facet paths.
      }
    }

    var dateKind = HistoricalDateKind.death;
    if (params['dk'] case final raw?) {
      for (final k in HistoricalDateKind.values) {
        if (k.name == raw) dateKind = k;
      }
    }
    var dateCov = HistoricalDateCoverage.any;
    if (params['dcov'] case final raw?) {
      for (final c in HistoricalDateCoverage.values) {
        if (c.name == raw) dateCov = c;
      }
    }
    final rawDateOrd = params['dord'];
    final dateOrder = const {'source', 'oldest', 'newest'}.contains(rawDateOrd)
        ? rawDateOrd!
        : 'source';
    var from = dateCov == HistoricalDateCoverage.unknown ? null : _decodeYear(params['df']);
    var through = dateCov == HistoricalDateCoverage.unknown ? null : _decodeYear(params['dt']);
    try {
      HistoricalDateBounds.fromYears(from: from, through: through);
    } on FormatException {
      // Reversed bounds cannot be used. Keep the event, coverage and ordering.
      from = null;
      through = null;
    }

    final rawGroup = params['group'];
    final groupBy = const {'source', 'author', 'work'}.contains(rawGroup) ? rawGroup! : 'source';
    final rawLetter = params['letter']?.trim().toUpperCase();
    final letter =
        groupBy != 'source' && rawLetter != null && RegExp(r'^[A-Z]$').hasMatch(rawLetter)
        ? rawLetter
        : null;

    return CatalogueFilterState(
      query: params['q']?.trim() ?? '',
      collectionId: params['col']?.trim().isEmpty ?? true ? null : params['col']!.trim(),
      language: params['lang']?.trim().isEmpty ?? true ? null : params['lang']!.trim(),
      arabicCoverage: CatalogueArabicCoverage._decode(params),
      licence: params['lic']?.trim().isEmpty ?? true ? 'all' : params['lic']!.trim(),
      sort: params['sort']?.trim().isEmpty ?? true ? 'defaultOrder' : params['sort']!.trim(),
      groupBy: groupBy,
      letter: letter,
      facets: Map.unmodifiable(facets),
      dateKind: dateKind,
      dateFrom: from,
      dateThrough: through,
      dateCoverage: dateCov,
      dateOrder: dateOrder,
    );
  }

  factory CatalogueFilterState.fromUri(Uri uri) {
    try {
      return CatalogueFilterState.fromQueryParameters(uri.queryParameters);
    } on FormatException {
      return const CatalogueFilterState();
    }
  }
}
