import 'package:folio_core/folio_core.dart' show PackInfo;
import 'package:folio_import/folio_import.dart' show CatalogueEntry, catalogue, hadithEditions;

final _entryInfoCache = Expando<PackInfo>('catalogueEntryInfo');

/// Returns the cached read-only [PackInfo] for [entry] so repeated UI reads
/// never re-invoke `entry.info()`, `Licence.parse`, or `translatorOf`.
PackInfo cachedEntryInfo(CatalogueEntry entry) => _entryInfoCache[entry] ??= entry.info();

Map<String, ({CatalogueEntry entry, PackInfo info})>? _catalogueById;

/// Lazily builds an O(1) lookup table covering [catalogue] and [hadithEditions]
/// keyed by pack ID.
Map<String, ({CatalogueEntry entry, PackInfo info})> catalogueLookup() {
  if (_catalogueById case final cached?) return cached;
  final map = <String, ({CatalogueEntry entry, PackInfo info})>{};
  for (final entry in catalogue.followedBy(hadithEditions)) {
    final info = cachedEntryInfo(entry);
    map.putIfAbsent(info.id, () => (entry: entry, info: info));
  }
  return _catalogueById = Map.unmodifiable(map);
}
