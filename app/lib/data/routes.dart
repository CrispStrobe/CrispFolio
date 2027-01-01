import 'package:folio_core/folio_core.dart';

import 'daf.dart';
import 'parsha.dart';

/// A parsed deep-link route in the app.
sealed class FolioRoute {
  const FolioRoute();
}

/// One of the top-level tabs of [HomePage].
final class HomeTabRoute extends FolioRoute {
  const HomeTabRoute(this.index, {this.query});

  final int index;
  final String? query;
}

/// A passage, cited range, or whole text in [ReaderPage], optionally compared
/// side by side with [compared] editions (e.g.
/// `/read/luther,vulgata,sblgnt/GEN.1.1-GEN.1.3`).
final class ReadRoute extends FolioRoute {
  const ReadRoute(
    this.id, {
    this.compared = const [],
    this.ref,
    this.endRef,
    this.parallelRef,
    this.query,
  });

  final String id;
  final List<String> compared;
  final String? ref;
  final String? endRef;

  /// A separately positioned second pane. Without this, editions use the
  /// ordinary shared reference or range.
  final String? parallelRef;
  final Query? query;

  /// Canonical range string (`ref-endRef`) when [endRef] is set, otherwise [ref].
  String? get rangeRef => ref == null
      ? null
      : (endRef != null && endRef!.isNotEmpty && endRef != ref ? '$ref-$endRef' : ref);
}

/// The catalogue, with the exact filter state from a shared link.
final class CatalogueRoute extends FolioRoute {
  const CatalogueRoute(this.filter);
  final CatalogueFilterState filter;
}

/// A complete browser URL that preserves the deployment base path and opens
/// the Flutter hash route, including any query parameters in the filter.
Uri catalogueShareUrl(Uri base, CatalogueFilterState filter) => Uri(
  scheme: base.scheme,
  host: base.host,
  port: base.hasPort ? base.port : null,
  path: base.path,
  fragment: filter.toShareUri().toString(),
);

/// The bookmarks and notes page.
final class MarksRoute extends FolioRoute {
  const MarksRoute();
}

/// The saved study sessions, favorites, and download queue page.
final class SessionsRoute extends FolioRoute {
  const SessionsRoute();
}

const _tabPaths = ['/', '/search', '/dictionaries', '/quotations', '/settings', '/learn'];

/// Formats a canonical route URL for top-level tab [index].
String tabRouteName(int index, {String? query}) {
  final path = index >= 0 && index < _tabPaths.length ? _tabPaths[index] : '/';
  if (index == 1 && query != null && query.trim().isNotEmpty) {
    return Uri(path: path, queryParameters: {'q': query.trim()}).toString();
  }
  return path;
}

/// Formats a canonical route URL for opening text [id] (optionally alongside
/// [compared] editions) at optional [ref] or cited range `[ref]..[endRef]`.
String readerRouteName(
  String id, {
  List<String> compared = const [],
  String? ref,
  String? endRef,
  String? parallelRef,
  String? query,
}) {
  final seen = <String>{id};
  final ids = <String>[
    id,
    for (final other in compared)
      if (other.isNotEmpty && seen.add(other)) other,
  ];
  final packPart = ids.map(Uri.encodeComponent).join(',');
  final start = ref?.trim();
  final end = endRef?.trim();
  final hasStart = start != null && start.isNotEmpty;
  final hasEnd = hasStart && end != null && end.isNotEmpty && end != start;
  final params = <String, String>{};
  String path;
  if (ids.length == 2 &&
      hasStart &&
      !hasEnd &&
      parallelRef != null &&
      parallelRef.trim().isNotEmpty) {
    params['parallel'] = parallelRef.trim();
  }
  if (!hasStart) {
    path = '/read/$packPart';
  } else if (hasEnd &&
      !start.contains('-') &&
      !start.contains('–') &&
      !end.contains('-') &&
      !end.contains('–')) {
    path = '/read/$packPart/${Uri.encodeComponent(start)}-${Uri.encodeComponent(end)}';
  } else {
    path = '/read/$packPart/${Uri.encodeComponent(start)}';
    if (hasEnd) params['to'] = end;
  }
  if (query != null && query.trim().isNotEmpty) {
    params['q'] = query.trim();
  }
  if (params.isNotEmpty) {
    final encoded = Uri(queryParameters: params).query;
    return '$path?$encoded';
  }
  return path;
}

/// Parses a route name or browser URL fragment into a [FolioRoute].
FolioRoute parseFolioRoute(String? raw) {
  if (raw == null || raw.isEmpty) return const HomeTabRoute(0);
  final trimmed = raw.startsWith('#') ? raw.substring(1) : raw;
  final uri = Uri.tryParse(trimmed.startsWith('/') ? trimmed : '/$trimmed');
  if (uri == null) return const HomeTabRoute(0);
  final List<String> segments;
  final String? queryText;
  final String? toParam, parallelParam;
  try {
    segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    queryText = uri.queryParameters['q']?.trim();
    toParam = uri.queryParameters['to']?.trim();
    parallelParam = uri.queryParameters['parallel']?.trim();
  } on FormatException {
    // Characters that were cut off or damaged on the way.
    return const HomeTabRoute(0);
  }
  if (segments.isEmpty) return const HomeTabRoute(0);
  switch (segments.first) {
    case 'daf' when segments.length == 3:
      final daf = Daf.parse(segments[1], segments[2]);
      if (daf == null) return const HomeTabRoute(0);
      return ReadRoute(daf.id, ref: daf.page);
    case 'tanach' when segments.length == 1:
      return ReadRoute(
        'wlc',
        ref: weeklyPortion(DateTime.now(), israel: uri.queryParameters['region'] == 'israel'),
      );
    case 'texts':
      return const HomeTabRoute(0);
    case 'search':
      return HomeTabRoute(1, query: queryText != null && queryText.isNotEmpty ? queryText : null);
    case 'dictionaries':
      return const HomeTabRoute(2);
    case 'quotations':
      return const HomeTabRoute(3);
    case 'settings':
      return const HomeTabRoute(4);
    case 'learn':
      return const HomeTabRoute(5);
    case 'marks':
      return const MarksRoute();
    case 'sessions':
      return const SessionsRoute();
    case 'catalogue' when segments.length == 1:
      return CatalogueRoute(CatalogueFilterState.fromUri(uri));
    case 'read' when segments.length >= 2:
      final ids = [
        for (final part in segments[1].split(','))
          if (part.trim().isNotEmpty) part.trim(),
      ];
      if (ids.isEmpty) return const HomeTabRoute(0);
      final id = ids.first;
      final seen = <String>{id};
      final compared = [
        for (final other in ids.skip(1))
          if (seen.add(other)) other,
      ];
      final rawRef = segments.length >= 3 ? segments.sublist(2).join('/') : null;
      // Independent references can contain hyphens, including in the primary.
      if (compared.length == 1 &&
          rawRef != null &&
          rawRef.isNotEmpty &&
          parallelParam != null &&
          parallelParam.isNotEmpty &&
          (toParam == null || toParam.isEmpty)) {
        return ReadRoute(id, compared: compared, ref: rawRef, parallelRef: parallelParam);
      }
      String? ref;
      String? endRef;
      if (rawRef != null && rawRef.isNotEmpty) {
        if (toParam != null && toParam.isNotEmpty) {
          ref = rawRef;
          endRef = toParam == rawRef ? null : toParam;
        } else {
          final parts = rawRef.split(RegExp('[-–]'));
          if (parts.length == 2 && parts[0].trim().isNotEmpty && parts[1].trim().isNotEmpty) {
            ref = parts[0].trim();
            final end = parts[1].trim();
            endRef = end == ref ? null : end;
          } else {
            ref = rawRef;
          }
        }
      }
      Query? parsedQuery;
      if (queryText != null && queryText.isNotEmpty) {
        try {
          parsedQuery = Query.parse(queryText);
        } on FormatException {
          parsedQuery = null;
        }
      }
      return ReadRoute(id, compared: compared, ref: ref, endRef: endRef, query: parsedQuery);
    default:
      return const HomeTabRoute(0);
  }
}
