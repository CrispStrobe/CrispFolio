/// Sparse, source-supplied passage correspondences between nonidentical
/// recensions. They permit navigation, not claims about individual words.
library;

import 'pack.dart';

const _arabicId = 'eiw-banat-suad-ar';
const _englishId = 'eiw-banat-suad-en';
const _source = 'https://islamicworks.vercel.app/texts/banat-suad';
const _revisions = {
  'ad9ce870caa1e84cb2fefc9143b7dffdc3dfeacb', // Identical original reader TSV.
  '124ccde40b3fb6f51571eed526ebfb6fefcdcbf5',
};

/// Recognize a registered pair even when one edition is not the reviewed
/// revision. An unsupported revision must abstain, never guess by position.
bool isSourceRecensionPair(PackInfo a, PackInfo b) =>
    (a.id == _arabicId && b.id == _englishId) || (a.id == _englishId && b.id == _arabicId);

bool _verified(PackInfo info) =>
    info.source == _source &&
    info.references == 'plain' &&
    _revisions.contains(info.revision) &&
    switch (info.id) {
      _arabicId =>
        info.language == 'ar' && info.edition == 'EIW/OpenITI Ibn Hishām recension, EIW row order',
      _englishId => info.language == 'en' && info.edition == 'Redhouse 1881',
      _ => false,
    };

bool sharesSourceRecension(PackInfo a, PackInfo b) =>
    isSourceRecensionPair(a, b) && _verified(a) && _verified(b);

// The verified source alignment has 57 same-reference pairs, an Arabic-only
// extra-3 and an English-only 43. Do not infer adjacency or fill either gap.
final _pairedRefs = {
  for (var n = 1; n <= 58; n++)
    if (n != 43) '$n',
};
final _indices = Expando<Map<String, int>>();

Map<String, int> _index(Pack pack) => _indices[pack] ??= () {
  final index = <String, int>{};
  for (var p = 0; p < pack.passageCount; p++) {
    final ref = pack.refs[p], key = ref.split('~').first;
    if (!_pairedRefs.contains(key)) continue;
    final readable =
        pack.start(p) < pack.end(p) && pack.text(pack.start(p), pack.end(p)).trim().isNotEmpty;
    index[key] = ref != key || index.containsKey(key) || !readable ? -1 : p;
  }
  return index;
}();

/// Only explicitly paired, unique, readable passages in known editions.
int? sourceRecensionAt(Pack source, int passage, Pack target) {
  if (passage < 0 ||
      passage >= source.passageCount ||
      !sharesSourceRecension(source.info, target.info)) {
    return null;
  }
  final ref = source.refs[passage];
  if (_index(source)[ref] != passage) return null;
  final other = _index(target)[ref];
  return other != null && other >= 0 ? other : null;
}

/// Restrict optional lexical estimates to an actual source-paired line.
bool sourceRecensionSpan(Pack a, int from, int to, Pack b, int start, int end) {
  if (from < 0 ||
      from >= to ||
      to > a.tokenCount ||
      start < 0 ||
      start >= end ||
      end > b.tokenCount) {
    return false;
  }
  final p = a.passageOf(from), q = b.passageOf(start);
  return to <= a.end(p) && end <= b.end(q) && sourceRecensionAt(a, p, b) == q;
}
