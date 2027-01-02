import 'alcorpus_cited_data.g.dart' deferred as alcorpus_cited_lib;

bool _loaded = false;
Future<void>? _loading;

bool get alcorpusCitedDataLoaded => _loaded;

/// Loads the deferred ALCorpus cited-range coordinate tables on web builds.
Future<void> ensureAlcorpusCitedDataLoaded() {
  if (_loaded) return Future<void>.value();
  return _loading ??= alcorpus_cited_lib.loadLibrary().then(
    (_) {
      _loaded = true;
    },
    onError: (Object error, StackTrace stack) {
      _loading = null;
      Error.throwWithStackTrace(error, stack);
    },
  );
}

Map<String, (String, String, int, int)> get citedRangePacksData =>
    _loaded ? alcorpus_cited_lib.citedRangePacks : const {};

Map<(String, String), List<(int, int, int, int, String, String)>> get citedRangePairsData =>
    _loaded ? alcorpus_cited_lib.citedRangePairs : const {};
