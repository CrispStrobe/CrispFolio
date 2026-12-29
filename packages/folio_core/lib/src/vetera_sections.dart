import 'pack.dart';

// Exclude the earlier paragraph-numbered vetera-novis collection, independent
// replacements and copies redivided by the matcher.
final _witness = RegExp(
  r'^vetera-(?:library|commentaries)-[ab]\.([a-z0-9-]+)-([a-z]{2,3})(?:-section-view)?$',
);
final _revision = RegExp(r'^[0-9a-f]{40}$');
final _section = RegExp(r'^section-[0-9]+$');

/// Whether this pack uses Vetera Novis source sections as its references.
bool isVeteraSectionWitness(PackInfo info) =>
    info.id.startsWith('vetera-') && _witness.hasMatch(info.id);

/// The two witnesses have a known section system. A failed lookup in it
/// must not silently fall through to inference by position or length.
bool isVeteraSectionPair(PackInfo a, PackInfo b) =>
    isVeteraSectionWitness(a) && isVeteraSectionWitness(b);

String? _work(PackInfo info) {
  final m = _witness.firstMatch(info.id);
  if (m == null || m[2] != info.language || info.references != 'plain') return null;
  return info.source == 'https://veteranovis.org/works/${m[1]}' ? m[1] : null;
}

/// Works in the catalogue can be identified before either has been installed.
bool sameVeteraWork(PackInfo a, PackInfo b) {
  final slug = _work(a);
  return slug != null && slug == _work(b);
}

/// A translation may be published after its original or in another tier.
/// The importer verifies each payload against its own pin.
bool sharesVeteraSections(PackInfo a, PackInfo b) =>
    sameVeteraWork(a, b) &&
    _revision.hasMatch(a.revision ?? '') &&
    _revision.hasMatch(b.revision ?? '');

final _indices = Expando<Map<String, int>>();

Map<String, int> _index(Pack pack) => _indices[pack] ??= () {
  final index = <String, int>{};
  for (var p = 0; p < pack.passageCount; p++) {
    final ref = pack.refs[p];
    // PackBuilder suffixes repeated references with ~2, ~3, etc. Neither
    // occurrence is a safe endpoint, even in a locally modified pack.
    final split = ref.indexOf('~');
    final key = split < 0 ? ref : ref.substring(0, split);
    if (!_section.hasMatch(key)) continue;
    index[key] = split >= 0 || index.containsKey(key) || pack.start(p) == pack.end(p) ? -1 : p;
  }
  return index;
}();

/// A unique, nonempty section of the same work in either direction. No
/// assertion about individual words or sentences follows from a shared ID.
int? veteraSectionAt(Pack source, int passage, Pack target) {
  if (passage < 0 ||
      passage >= source.passageCount ||
      !sharesVeteraSections(source.info, target.info)) {
    return null;
  }
  final ref = source.refs[passage];
  if (_index(source)[ref] != passage) return null;
  final other = _index(target)[ref];
  return other != null && other >= 0 ? other : null;
}

/// Local review of the pinned Latin witnesses. A shared ID remains useful
/// for navigation even if text is missing or mixed with later commentary.
/// Keep the check here so previously installed packs get the same protection.
String? veteraSectionCaution(PackInfo info, String ref) {
  if (info.revision != '22b86619d938f76a9a00659d67c31ba400098999') return null;
  return switch ((info.id, ref)) {
    ('vetera-library-a.aristotelis-meteorologica-la', 'section-72296') =>
      'Only the closing sentence is present in Latin',
    (
      'vetera-library-a.on-the-divine-names-la',
      'section-11055' || 'section-11107' || 'section-11159',
    ) =>
      'Latin translation includes later commentary',
    _ => null,
  };
}

/// Both half-open spans lie in corresponding reading text. An attested
/// heading standing in for a notes-only body is a navigation anchor only.
bool veteraReadingSpan(Pack a, int from, int to, Pack b, int start, int end) {
  if (from < 0 ||
      from >= to ||
      to > a.tokenCount ||
      start < 0 ||
      start >= end ||
      end > b.tokenCount) {
    return false;
  }
  final p = a.passageOf(from), q = b.passageOf(start);
  bool heading(Pack pack, int i) => pack
      .annotationsOf(i)
      .any((n) => n.type == 'head' && n.start == pack.start(i) && n.end == pack.end(i));
  return to <= a.end(p) &&
      end <= b.end(q) &&
      veteraSectionAt(a, p, b) == q &&
      veteraSectionCaution(a.info, a.refs[p]) == null &&
      veteraSectionCaution(b.info, b.refs[q]) == null &&
      !heading(a, p) &&
      !heading(b, q);
}
