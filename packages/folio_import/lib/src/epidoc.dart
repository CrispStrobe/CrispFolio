import 'tei.dart';

String _clean(String s) => s
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String? _first(String source, String pattern) {
  final m = RegExp(pattern, dotAll: true).firstMatch(source);
  final text = m == null ? '' : _clean(m[1]!);
  return text.isEmpty ? null : text;
}

/// Nothing that says only that nothing is known.
String _told(Iterable<String?> facts) => [
  for (final f in facts)
    if (f != null &&
        !const {'unbekannt', 'unknown', 'keiner', 'none'}.contains(f.toLowerCase()) &&
        !f.startsWith(RegExp(r'ISic\d')))
      f,
].join(' · ');

/// What a papyrus [source] of papyri.info is called in its volume, `2.271`,
/// and the number of its description.
({String number, String? described}) papyrusNumber(String source, {required bool volumes}) {
  final [series, volume, number, ...] = [
    ...(_first(source, r'<idno type="(?:ddb|dclp)-hybrid">(.*?)</idno>') ?? ';;').split(';'),
    '',
    '',
  ];
  final name = [
    if (volumes && volume.isNotEmpty) volume,
    if (number.isNotEmpty) number else series,
  ].map((s) => s.replaceAll(RegExp(r'[\s.,:]+'), '_')).join('.');
  return (
    number: name,
    described: _first(source, r'<idno type="HGV">(.*?)</idno>')?.split(' ').first,
  );
}

/// What a papyrus is, where and when it was written: from its [source], or from
/// the [description] of the Heidelberg index, whose own words are German.
String papyrusHeading(String source, String? description) => _told([
  if (_first(source, r'<bibl type="publication" subtype="ancient">(.*?)</bibl>') case final work?)
    work
  else if (description != null)
    _first(description, r'<title>(.*?)</title>'),
  _first(description ?? source, r'<origPlace>(.*?)</origPlace>'),
  _first(description ?? source, r'<origDate\b[^>]*>(.*?)</origDate>'),
]);

/// What an inscription of I.Sicily or Aphrodisias is and when it was written.
String inscriptionHeading(String source) => _told([
  _first(source, r'<title>(.*?)</title>'),
  _first(source, r'<origDate\b[^>]*>(.*?)</origDate>') ??
      _first(source, r'<div[^>]*type="description"[^>]*n="date"[^>]*>.*?<date\b[^>]*>(.*?)</date>'),
]);

/// Puts papyri into the order of their numbers, which may have letters.
List<TeiDocument> inOrder(List<TeiDocument> documents) {
  List<Object> parts(String ref) => [
    for (final m in RegExp(r'\d+|\D+').allMatches(ref)) int.tryParse(m[0]!) ?? m[0]!,
  ];
  int compare(List<Object> a, List<Object> b) {
    for (var i = 0; i < a.length && i < b.length; i++) {
      final order = switch ((a[i], b[i])) {
        (final int x, final int y) => x.compareTo(y),
        (int(), _) => -1,
        (_, int()) => 1,
        (final x, final y) => '$x'.compareTo('$y'),
      };
      if (order != 0) return order;
    }
    return a.length.compareTo(b.length);
  }

  final keyed = [for (final d in documents) (parts(d.ref), d)]..sort((a, b) => compare(a.$1, b.$1));
  return [for (final (_, d) in keyed) d];
}
