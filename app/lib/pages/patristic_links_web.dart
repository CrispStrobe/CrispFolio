import 'patristic_links.dart' deferred as patristic_links_lib;

bool _loaded = false;
Future<void>? _loading;

bool get patristicLinksLoaded => _loaded;

/// Loads the deferred Athanasius NPNF II.4 biblical citation index on web.
Future<void> ensurePatristicLinksLoaded() {
  if (_loaded) return Future<void>.value();
  return _loading ??= patristic_links_lib.loadLibrary().then(
    (_) {
      _loaded = true;
    },
    onError: (Object error, StackTrace stack) {
      _loading = null;
      Error.throwWithStackTrace(error, stack);
    },
  );
}

Map<String, List<(String, String, String)>> get athanasiusLinksTable =>
    _loaded ? patristic_links_lib.athanasiusLinks : const {};
