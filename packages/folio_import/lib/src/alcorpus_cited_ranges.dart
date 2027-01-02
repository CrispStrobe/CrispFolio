import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'alcorpus_cited_data_vm.dart'
    if (dart.library.js_interop) 'alcorpus_cited_data_web.dart'
    as cited_data;

const _alcorpusSource = 'https://doi.org/10.5281/zenodo.21065898';

/// Whether [info] can participate in ALCorpus cited-range lookups.
bool isAlcorpusCitedPack(PackInfo info) =>
    !storeBuild && info.source == _alcorpusSource && info.licence.id == 'CC-BY-SA-4.0';

/// Whether the ALCorpus cited-range data tables are loaded (always `true` on VM).
bool get alcorpusCitedDataLoaded => cited_data.alcorpusCitedDataLoaded;

/// Ensures the deferred ALCorpus cited-range tables are loaded on web builds.
Future<void> ensureAlcorpusCitedDataLoaded() => cited_data.ensureAlcorpusCitedDataLoaded();

/// A source-cited editorial interval, not a word alignment. The source
/// excerpt is clipped to the selected passage; the target is the complete
/// verified interval. All cuts are half-open whole-token coordinates.
typedef CitedCounterpartRange = ({
  int sourceFrom,
  int sourceTo,
  int targetFrom,
  int targetTo,
  String citationStart,
  String citationEndExclusive,
});

// Pack backing bytes are read-only and the cache does not retain unloaded packs.
final _fingerprints = Expando<String>('ALCorpus cited range fingerprint');

bool _verified(Pack pack) {
  final pin = cited_data.citedRangePacksData[pack.info.id];
  if (pin == null ||
      pack.info.source != _alcorpusSource ||
      pack.info.licence.id != 'CC-BY-SA-4.0' ||
      !pack.info.id.endsWith('.${pack.info.language}') ||
      pack.info.revision != pin.$2 ||
      pack.tokenCount != pin.$3 ||
      pack.passageCount != pin.$4) {
    return false;
  }
  return (_fingerprints[pack] ??= sha256.convert(pack.bytes).toString()) == pin.$1;
}

/// Each translation remains a separate counterpart. A locally changed pack
/// must not receive the edition-specific coordinates.
List<String> citedCounterpartEditions(Pack pack) {
  if (storeBuild || !_verified(pack)) return const [];
  final id = pack.info.id;
  return [
    for (final (source, target) in cited_data.citedRangePairsData.keys)
      if (source == id) target else if (target == id) source,
  ];
}

/// Exact scoped excerpts backed by explicit editorial references, requiring
/// both pack fingerprints. Querying gaps or a changed edition abstains.
/// No interpolation, heuristic ranking, or claim that whole passages match.
List<CitedCounterpartRange> citedCounterpartRanges(
  Pack source,
  int passage,
  Pack target, {
  int? token,
}) {
  if (storeBuild ||
      passage < 0 ||
      passage >= source.passageCount ||
      !_verified(source) ||
      !_verified(target)) {
    return const [];
  }
  final from = source.start(passage), to = source.end(passage);
  if (from >= to || token != null && (token < from || token >= to)) return const [];
  final pairs = cited_data.citedRangePairsData;
  final forward = pairs[(source.info.id, target.info.id)];
  final candidates = forward ?? pairs[(target.info.id, source.info.id)];
  if (candidates == null) return const [];
  final result = <CitedCounterpartRange>[];
  // Verified ranges are sorted and disjoint in BOTH editions. Binary search
  // the first range that can intersect the selected whole passage or token.
  final queryFrom = token ?? from, queryTo = token == null ? to : token + 1;
  int start((int, int, int, int, String, String) r) => forward != null ? r.$1 : r.$3;
  int end((int, int, int, int, String, String) r) => forward != null ? r.$2 : r.$4;
  var lo = 0, hi = candidates.length;
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    if (end(candidates[mid]) <= queryFrom) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  for (var i = lo; i < candidates.length; i++) {
    final r = candidates[i];
    final a = start(r), b = end(r);
    if (a >= queryTo) break;
    final c = forward != null ? r.$3 : r.$1, d = forward != null ? r.$4 : r.$2;
    if (a < 0 || a >= b || b > source.tokenCount || c < 0 || c >= d || d > target.tokenCount) {
      return const [];
    }
    result.add((
      sourceFrom: a > from ? a : from,
      sourceTo: b < to ? b : to,
      targetFrom: c,
      targetTo: d,
      citationStart: r.$5,
      citationEndExclusive: r.$6,
    ));
  }
  return result;
}
