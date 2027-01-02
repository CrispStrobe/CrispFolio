import 'alcorpus_cited_data.g.dart';

bool get alcorpusCitedDataLoaded => true;

Future<void> ensureAlcorpusCitedDataLoaded() => Future<void>.value();

Map<String, (String, String, int, int)> get citedRangePacksData => citedRangePacks;

Map<(String, String), List<(int, int, int, int, String, String)>> get citedRangePairsData =>
    citedRangePairs;
