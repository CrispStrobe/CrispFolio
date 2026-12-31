Future<Set<String>> installed() async => {};
String? location(String url) => null;
Future<Stream<List<int>>?> read(String url) async => null;
Future<void> save(String url, int bytes, Stream<List<int>> source) async =>
    throw UnsupportedError('Local asset storage unavailable');
Future<void> remove(String url) async {}
