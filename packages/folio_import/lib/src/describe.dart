import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

/// What the header of a TEI document says: `title`, `author`, `language`,
/// `licence`, `edition`.
Map<String, String> describeTei(String source) {
  final end = source.indexOf('</teiHeader>');
  if (end < 0) return const {};
  final from = source.indexOf('<teiHeader');
  if (from < 0) return const {};
  final XmlDocument header;
  try {
    header = XmlDocument.parse(
      source.substring(from, end + '</teiHeader>'.length),
      entityMapping: const XmlDefaultEntityMapping.html5(),
    );
  } on XmlException {
    return const {};
  }
  XmlElement? first(XmlNode? node, String name) =>
      node?.descendantElements.where((e) => e.localName == name).firstOrNull;
  String? text(XmlElement? e) {
    final value = e?.innerText.replaceAll(RegExp(r'\s+'), ' ').trim();
    return value == null || value.isEmpty ? null : value;
  }

  final statement = first(header, 'titleStmt'), licence = first(header, 'licence');
  final spoken = RegExp(r'<text\b[^>]*\bxml:lang="([^"]+)"').firstMatch(source)?[1];
  return {
    'title': ?text(first(statement, 'title')),
    'author': ?text(first(statement, 'author')),
    'language': ?(spoken ?? first(header, 'language')?.getAttribute('ident')),
    'licence':
        ?(licence?.getAttribute('target') ?? text(licence) ?? text(first(header, 'availability'))),
    'edition': ?text(first(header, 'edition')),
  };
}

/// The licence that a text or a link means, or null if it is none we know.
Licence? licenceIn(String text) {
  final t = text.toLowerCase();
  for (final l in Licence.known) {
    if (t.trim() == l.id.toLowerCase() || t.trim() == l.name.toLowerCase()) return l;
  }
  Licence? known(String id) => Licence.known.where((l) => l.id == id).firstOrNull;
  if (RegExp(r'publicdomain/zero|\bcc0\b|cc zero').hasMatch(t)) return known('CC0-1.0');
  if (RegExp(r'publicdomain/mark|^\s*(in the )?public domain\W*$|^\s*gemeinfrei\W*$').hasMatch(t)) {
    return known('LicenseRef-Public-Domain');
  }
  if (RegExp(r'etalab\.gouv\.fr/licence-ouverte|licence-ouverte|\betalab\s*2\.0\b').hasMatch(t)) {
    return known('LicenseRef-Etalab-2.0');
  }
  final m =
      RegExp(r'creativecommons\.org/licenses/([a-z-]+)/(\d\.\d)').firstMatch(t) ??
      RegExp(r'\bcc[ -](by(?:[ -](?:nc|sa|nd))*)[ -](\d\.\d)').firstMatch(t);
  if (m == null) return null;
  return known('CC-${m[1]!.replaceAll(' ', '-').toUpperCase()}-${m[2]}');
}

const _words = {
  'la': 'et in est non ut cum quod ad qui sed si per enim ex sunt quae autem esse ab',
  'de': 'und der die das ist nicht ein zu den mit von sich auf dem des wie auch es als',
  'en': 'the and of to in is that it for was with as his be not which by this are',
  'fr': 'et le la les des est un une que qui dans pour pas du ne il ce sur au',
  'it': 'e di il la che non un una per sono del con le si della ma come nel gli',
  'es': 'y de la que el en los no se las por un una con del para es al lo como',
  'nl': 'en de het een van in is dat op te zijn met voor niet aan er die ook als',
};

/// The language a text most likely has, by its script and frequent words, or
/// null.
String? guessLanguage(String text) {
  final part = text.length > 20000 ? text.substring(0, 20000) : text;
  final scripts = <String, int>{};
  for (final r in part.runes) {
    final script = switch (r) {
      >= 0x1F00 && <= 0x1FFF => 'polytonic',
      >= 0x370 && <= 0x3FF => 'greek',
      >= 0x5D0 && <= 0x5EA => 'hebrew',
      >= 0x591 && <= 0x5AF => 'accents',
      0x67E || 0x686 || 0x698 || 0x6AF => 'persian',
      >= 0x620 && <= 0x6D3 => 'arabic',
      >= 0x710 && <= 0x74F => 'syriac',
      >= 0x41 && <= 0x24F => 'latin',
      _ => null,
    };
    if (script != null) scripts[script] = (scripts[script] ?? 0) + 1;
  }
  int of(String script) => scripts[script] ?? 0;
  final greek = of('greek') + of('polytonic'), arabic = of('arabic') + of('persian');
  final most = [
    ('grc', greek),
    ('hbo', of('hebrew')),
    ('ar', arabic),
    ('syc', of('syriac')),
    ('latin', of('latin')),
  ].reduce((a, b) => b.$2 > a.$2 ? b : a);
  if (most.$2 < 10) return null;
  switch (most.$1) {
    case 'grc':
      return of('polytonic') * 50 > greek ? 'grc' : 'el';
    case 'hbo':
      return of('accents') > 0 ? 'hbo' : 'he';
    case 'ar':
      return of('persian') * 100 > arabic ? 'fa' : 'ar';
    case 'syc':
      return 'syc';
  }
  final count = <String, int>{};
  for (final m in wordPattern.allMatches(part)) {
    final word = m[0]!.toLowerCase();
    count[word] = (count[word] ?? 0) + 1;
  }
  final scores = [
    for (final MapEntry(key: language, value: list) in _words.entries)
      (language, list.split(' ').fold<int>(0, (sum, w) => sum + (count[w] ?? 0))),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  return scores[0].$2 >= 3 && scores[0].$2 > scores[1].$2 ? scores[0].$1 : null;
}
