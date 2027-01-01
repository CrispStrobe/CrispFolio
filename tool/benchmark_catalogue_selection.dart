import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

/// Offline, reproducible Dart VM measurement against the checked-in collection
/// modules. This is not a Flutter/browser or physical-device measurement.
Future<void> main(List<String> args) async {
  final eager = args.contains('--eager');
  final rows = <(CatalogueSelectionOffer, String)>[];
  final clock = Stopwatch()..start();
  final loadTimes = <String, int>{};
  var offered = 0;
  for (final collection in collections) {
    // The release-only dataset is not present in the generated fallback.
    if (collection.id == 'dataset-etext') continue;
    final start = clock.elapsedMilliseconds;
    final works = await worksOf(collection);
    offered += works.length;
    for (final work in works) {
      final licence = Licence.parse(work.licence ?? collection.licence);
      if (!licence.availableInCorpus(forStore: false)) continue;
      CatalogueMetadataRow metadata() =>
          CatalogueMetadataRow(collection.entry(work).info(), collectionId: collection.id);
      final built = eager ? metadata() : null;
      rows.add((
        CatalogueSelectionOffer(work.id, licence, () => built ?? metadata()),
        work.language,
      ));
    }
    loadTimes[collection.id] = clock.elapsedMilliseconds - start;
  }
  final setupMs = clock.elapsedMilliseconds;
  final setupRss = ProcessInfo.currentRss;
  final elapsed = <int>[];
  final counts = <String, int>{};
  CatalogueSelectionSnapshot? full;
  final selections = <String, Iterable<(CatalogueSelectionOffer, String)>>{
    'all': rows,
    'ar': rows.where((r) => r.$2.split('-').first == 'ar'),
    'he': rows.where((r) => r.$2.split('-').first == 'he'),
    'grc': rows.where((r) => r.$2.split('-').first == 'grc'),
    'la': rows.where((r) => r.$2.split('-').first == 'la'),
    'complete duplicates': rows.followedBy(rows),
  };
  final coldStart = Stopwatch()..start();
  full = CatalogueSelectionSnapshot.fromOffers(
    rows.map((r) => r.$1),
    forStore: false,
    partial: false,
  );
  final coldUs = coldStart.elapsedMicroseconds;
  final byScope = <String, List<int>>{};
  for (var round = 0; round < 21; round++) {
    for (final entry in selections.entries) {
      final timer = Stopwatch()..start();
      final selection = CatalogueSelectionSnapshot.fromOffers(
        entry.value.map((r) => r.$1),
        forStore: false,
        partial: false,
      );
      final micros = timer.elapsedMicroseconds;
      counts[entry.key] = selection.editionCount;
      if (round > 0) {
        elapsed.add(micros);
        (byScope[entry.key] ??= []).add(micros);
      }
    }
  }
  if (counts['all'] != counts['complete duplicates']) {
    throw StateError('Duplicate group membership changed edition count');
  }
  final scopeClock = Stopwatch()..start();
  final scope = full.toSearchScope('Benchmark');
  final scopeMs = scopeClock.elapsedMicroseconds / 1000;
  if (scope.editionIds.length != full.editionCount) throw StateError('Scope count differs');
  double percentile(List<int> times, double p) {
    times.sort();
    return times[((times.length - 1) * p).round()] / 1000;
  }

  stdout.writeln(
    jsonEncode({
      'platform': 'Dart VM, generated offline modules; not physical mobile',
      'metadataMode': eager ? 'eager' : 'lazy',
      'offerRows': offered,
      'eligibleRows': rows.length,
      'collectionCount': loadTimes.length,
      'setupMs': setupMs,
      'fullColdSnapshotMs': coldUs / 1000,
      'warmP50Ms': percentile(elapsed, .50),
      'warmP95Ms': percentile(elapsed, .95),
      'warmP95BySelectionMs': {for (final e in byScope.entries) e.key: percentile(e.value, .95)},
      'scopeMs': scopeMs,
      'counts': counts,
      'setupRssMiB': setupRss / (1024 * 1024),
      'maxRssMiB': ProcessInfo.maxRss / (1024 * 1024),
    }),
  );
}
