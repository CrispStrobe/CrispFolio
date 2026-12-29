import 'package:folio_core/folio_core.dart';

const _macaulay = 'tlg0016.tlg001.macaulay-eng1';
const _histories = {_macaulay, 'tlg0016.tlg001.perseus-eng2', 'tlg0016.tlg001.perseus-grc2'};
// The proem has its own address in each edition. Only the pinned
// Macaulay file is known to use the generated paragraph label 1.p1.
const _proems = {
  _macaulay: '1.p1',
  'tlg0016.tlg001.perseus-eng2': '1.1.pr',
  'tlg0016.tlg001.perseus-grc2': '1.1.0',
};
const _greekToEnglish = {
  '6.11.3': '6.11.4',
  '6.49.2': '6.49.3',
  '6.58.3': '6.58.6',
  '7.19.2': '7.19.3',
  '7.37.3': '7.37.4',
  '7.41.2': '7.41.3',
  '7.67.2': '7.67.3',
  '7.83.2': '7.83.3',
};
final _englishToGreek = {for (final e in _greekToEnglish.entries) e.value: e.key};
const _buddha = 'mtp-sanskrit-b.asvaghosa.buddhacarita';
const _cowell = '$_buddha-cowell';
const _cowellSa = '$_cowell-sa';
const _abt = {_cowell, _cowellSa};
const _buddhacarita = {_buddha, ..._abt};
// See the four printed correspondences in docs/MTP-INDIC-REVIEW.md.
// These supplement the automatic matches for the reviewed files only.
const _additional = {'4.87': '4.87', '10.33': '10.33', '12.89': '12.92', '14.22': '14.21'};
const _reviewedRevisions = {
  _cowell: '658e8c03b2203e419b04701ad0507fa9aa4ccdfd',
  _cowellSa: 'bc01fb4f242c467aa68ea4058e2c6758a49e474b',
};
const _bhoja = 'mtp-sanskrit-b.bhoja.rajamartanda';
const _yoga = {'spiritual-texts.pg2526', 'mtp-sanskrit-b.patanjali.yogasutra-with-bhasya', _bhoja};

final _cts = RegExp(
  r'^((?:phi\d+\.phi\d+|tlg\d+\.tlg\d+|tlg0007\.tlg08[24][ab]))\.perseus-[a-z]{3}\d+$',
);
final _numbered = RegExp(r'^\d+[A-Za-z]?(?:\.\d+[A-Za-z]?)*$');

// Reviewed native addresses in the pinned Perseus Attic orators. Generated
// headings and paragraph numbers are never stripped in unrelated editions.
final _oratorLinks = _buildOratorLinks();
Map<String, Map<String, List<String>>> _buildOratorLinks() {
  final links = <String, Map<String, List<String>>>{};
  void pair(String work, String greek, String english) {
    final stem = 'tlg$work.perseus-';
    ((links['${stem}grc2'] ??= {})[greek] ??= []).add(english);
    ((links['${stem}eng2'] ??= {})[english] ??= []).add(greek);
  }

  // The English divisions in Andocides describe the argument. Numbering
  // continues across them, including the combined Narrative_Proof division.
  void parts(String work, Map<String, int> ends) {
    var start = 1;
    for (final part in ends.entries) {
      for (; start <= part.value; start++) {
        pair('0027.tlg$work', '$start', '${part.key}.$start');
      }
    }
  }

  parts('001', {'Intro': 10, 'Narrative': 70, 'Proof': 145, 'Conclusion': 150});
  parts('002', {'Intro': 5, 'Narrative': 26, 'Conclusion': 28});
  parts('004', {'Intro': 7, 'Narrative_Proof': 41, 'Conclusion': 42});
  // Norlin's 269 begins with the Greek 268. Equal 269s are a false match.
  pair('0010.tlg021', '268', '269');
  pair('0010.tlg021', '269', '269a');
  for (final entry in const {
    '001': ['1', '2', '3', '3a', '4', '4a', '4b'],
    '002': ['1', '6', '8', '10', '11', '15a', '15b', '21'],
    '005': ['1', '2', '3', '4', '5', '6', '7', '8', '9'],
  }.entries) {
    for (final n in entry.value) {
      pair('0030.tlg${entry.key}', 'frag_$n.head1', 'frag_$n');
    }
  }
  pair('0030.tlg005', 'citations', 'citations');
  pair('0034.tlg001', 'hyp.head1', 'hyp.head1');
  pair('0034.tlg001', '119.decree and inscription', '119');
  for (final n in [100, 107, 119]) {
    pair('0034.tlg001', '$n.p1', '$n');
  }
  return links;
}

// In these specific Plutarch witnesses a heading and the entire reading
// share one address. Other headings (including names over individual sayings)
// are not passages. Keep the pack's original label for display and navigation.
final _plutarchHeads = <String, Set<String>>{
  for (final work in ['068', '070', '071', '086', '096', '129'])
    'tlg0007.tlg$work.perseus-eng4': {'1'},
  for (final work in ['129', '130']) 'tlg0007.tlg$work.perseus-eng3': {'1'},
  'tlg0007.tlg078.perseus-eng4': {'0'},
  'tlg0007.tlg081.perseus-eng4': {'73', '78'},
  'tlg0007.tlg081.perseus-grc4': {'1.1'},
  'tlg0007.tlg082.perseus-eng4': {for (var i = 1; i <= 69; i++) '$i'},
  for (final v in ['eng3', 'eng4', 'grc3', 'grc4'])
    'tlg0007.tlg083.perseus-$v': {for (var i = v == 'grc4' ? 1 : 0; i <= 27; i++) '$i'},
  for (final v in ['eng3', 'eng4'])
    for (final w in {'114': 5, '121': 13}.entries)
      'tlg0007.tlg${w.key}.perseus-$v': {for (var i = 1; i <= w.value; i++) '$i'},
  'tlg0007.tlg125.perseus-eng2': {for (var i = 1; i <= 39; i++) '$i'},
  'tlg0007.tlg138.perseus-eng2': {'1'},
};

String _address(String id, String ref) {
  if (!id.startsWith('tlg0007.')) return ref;
  if (ref.endsWith('.head1')) {
    final key = ref.substring(0, ref.length - 6);
    if (_plutarchHeads[id]?.contains(key) == true) return key;
  }
  return switch ((id, ref)) {
    ('tlg0007.tlg007.perseus-eng2', '11.11') => '11.1',
    ('tlg0007.tlg057.perseus-eng2', '33.5') => '33.4',
    ('tlg0007.tlg083.perseus-eng3', 'V8.head1') => '8',
    ('tlg0007.tlg085.perseus-grc3', 'intro') => '0',
    _ => ref,
  };
}

final _lifeSection = RegExp(r'^(Agis|Cleomenes|Tiberius|Caius)\.[1-9]\d*\.[1-9]\d*$');
bool _pairedLife(String id, String ref) {
  if (!id.startsWith('tlg0007.tlg05')) return false;
  final life = _lifeSection.firstMatch(ref)?[1];
  return switch (life) {
    'Agis' || 'Cleomenes' => id.startsWith('tlg0007.tlg051.'),
    'Tiberius' || 'Caius' => id.startsWith('tlg0007.tlg052.'),
    _ => false,
  };
}

// A shared number alone would drop part of the counterpart in these editions.
const _joined = [
  ('tlg0007.tlg011.perseus-eng2', '6.3', 'tlg0007.tlg011.perseus-grc2', '6.4'),
  ('tlg0007.tlg011.perseus-grc2', '38.3', 'tlg0007.tlg011.perseus-eng2', '38.4'),
  ('tlg0007.tlg081.perseus-eng3', '89.14', 'tlg0007.tlg081.perseus-grc3', '89.15'),
  ('tlg0007.tlg081.perseus-eng3', '89.14', 'tlg0007.tlg081.perseus-grc4', '89.15'),
];

bool _sameCts(PackInfo a, PackInfo b) {
  if (a.references != b.references || a.numbering != b.numbering) return false;
  final work = _cts.firstMatch(a.id)?[1];
  return work != null && work == _cts.firstMatch(b.id)?[1];
}

/// Only offer editions with a known common addressing scheme. The two
/// Sanskrit commentaries share numbered base-text quotations only.
bool canSwitchEdition(PackInfo a, PackInfo b) =>
    a.id != b.id &&
    (_histories.contains(a.id) && _histories.contains(b.id) ||
        _buddhacarita.contains(a.id) && _buddhacarita.contains(b.id) ||
        _yoga.contains(a.id) && _yoga.contains(b.id) ||
        sharesWrootChunks(a, b) ||
        _sameCts(a, b));

final _repeated = RegExp(r'~[0-9]+$');
final _sutra = RegExp(r'^ys\.[1-4]\.[1-9]\d*$');
final _chapter = RegExp(r'^[1-9]\.[1-9]\d*$');
// The lettered subdivisions of e.g. 2.121 belong to a single Macaulay
// chapter. Leave 1.1.pr, 1.1.0, prefaces and headings out of the index.
final _section = RegExp(r'^([1-9]\.[1-9]\d*)[A-Z]?\.[1-9]\d*$');

class _Addresses {
  _Addresses(Pack pack) {
    final id = pack.info.id;
    final perseus = _cts.hasMatch(id);
    for (var i = 0; i < pack.passageCount; i++) {
      final ref = _address(id, pack.refs[i]);
      if (ref.isEmpty) continue;
      // PackBuilder disambiguates repeated references with ~2, ~3, …
      if (_repeated.firstMatch(ref) case final suffix?) {
        unique[_address(id, ref.substring(0, suffix.start))] = -1;
        continue;
      }
      if (_yoga.contains(id) && !_sutra.hasMatch(ref)) continue;
      if (_histories.contains(id)) {
        if (ref == _proems[id]) {
          if (id == _macaulay && pack.info.revision != '53879f98fbbf37d88e2d05e9874eb2b66d1fc68d') {
            continue;
          }
        } else if (id == _macaulay) {
          if (!_chapter.hasMatch(ref)) continue;
        } else {
          final chapter = _section.firstMatch(ref)?.group(1);
          if (chapter == null) continue;
          (chapters[chapter] ??= []).add(i);
        }
      } else if (perseus) {
        if (!_numbered.hasMatch(ref)) {
          if (!_pairedLife(id, ref) && _oratorLinks[id]?.containsKey(ref) != true) continue;
        } else {
          final dot = ref.lastIndexOf('.');
          levels.add(ref.split('.').length);
          if (dot > 0) (chapters[ref.substring(0, dot)] ??= []).add(i);
        }
      }
      // A repeated address cannot select a unique passage in either direction.
      unique[ref] = unique.containsKey(ref) ? -1 : i;
    }
    if (_abt.contains(id)) {
      for (final a in pack.annotations.where((a) => a.type == 'sarit-verse')) {
        final local = pack.refs[pack.passageOf(a.start)];
        final other = a.data['reference'];
        if (other is! String || toSarit.containsKey(local) || fromSarit.containsKey(other)) {
          toSarit.clear();
          fromSarit.clear();
          return;
        }
        toSarit[local] = other;
        fromSarit[other] = local;
      }
      if (pack.info.revision == _reviewedRevisions[id]) {
        for (final pair in _additional.entries) {
          if (unique[pair.key] == null ||
              toSarit.containsKey(pair.key) ||
              fromSarit.containsKey(pair.value)) {
            continue;
          }
          toSarit[pair.key] = pair.value;
          fromSarit[pair.value] = pair.key;
        }
      }
    }
  }

  final toSarit = <String, String>{};
  final fromSarit = <String, String>{};
  final levels = <int>{};

  /// Do not project a missing section to a parent in a mixed-depth edition.
  bool oneLevelAbove(_Addresses other) =>
      levels.length == 1 && other.levels.length == 1 && levels.single + 1 == other.levels.single;

  List<int>? group(Pack pack, String key) {
    final positions = chapters[key];
    if (positions == null ||
        positions.any((p) => unique[_address(pack.info.id, pack.refs[p])] != p)) {
      return null;
    }
    return positions;
  }

  final unique = <String, int>{};
  final chapters = <String, List<int>>{};
}

final _index = Expando<_Addresses>();
_Addresses _addresses(Pack pack) => _index[pack] ??= _Addresses(pack);

/// Distinguish renumbered passages from a chapter-to-sections projection.
/// Call with the source address of a successful non-exact match.
bool editionRenumbered(PackInfo source, String ref, PackInfo target) {
  if (_histories.contains(source.id)) {
    return _proems[source.id] == ref || (source.id != _macaulay && target.id != _macaulay);
  }
  if (source.id.startsWith('tlg0007.')) {
    // These are chapter projections even when a label includes a heading.
    const chapters = {
      'tlg0007.tlg081.perseus-eng4',
      'tlg0007.tlg082.perseus-eng4',
      'tlg0007.tlg121.perseus-grc2',
    };
    if (chapters.contains(source.id) || chapters.contains(target.id)) return false;
    return !_joined.any(
      (pair) =>
          (source.id == pair.$1 && target.id == pair.$3 && ref == pair.$2) ||
          (source.id == pair.$3 && target.id == pair.$1 && (ref == pair.$2 || ref == pair.$4)),
    );
  }
  return _yoga.contains(source.id) ||
      _buddhacarita.contains(source.id) ||
      (_oratorLinks[source.id]?.containsKey(ref) == true && _oratorLinks.containsKey(target.id));
}

/// Map an explicit address without estimating a position or substituting a
/// nearby passage. `exact` means identical references, not verified meaning.
/// When granularities differ, return the whole chapter in reading order.
({String reference, List<int> passages, bool exact})? editionPassages(
  Pack source,
  int passage,
  Pack target,
) {
  if (passage < 0 ||
      passage >= source.passageCount ||
      !canSwitchEdition(source.info, target.info)) {
    return null;
  }
  final native = source.refs[passage];
  final ref = _address(source.info.id, native);
  final here = _addresses(source), other = _addresses(target);
  if (here.unique[ref] != passage) return null;
  if (source.info.id.startsWith('tlg0007.')) {
    for (final (one, first, many, last) in _joined) {
      final toMany = source.info.id == one && target.info.id == many;
      final toOne = source.info.id == many && target.info.id == one;
      if (!(toMany && ref == first || toOne && (ref == first || ref == last))) continue;
      final single = toMany ? here : other, split = toMany ? other : here;
      final a = single.unique[first], b = split.unique[first];
      if (a == null ||
          a < 0 ||
          single.unique.containsKey(last) ||
          b == null ||
          b < 0 ||
          split.unique[last] != b + 1) {
        return null;
      }
      return (reference: first, passages: toMany ? [b, b + 1] : [a], exact: false);
    }
  }
  final forward = _oratorLinks[source.info.id], reverse = _oratorLinks[target.info.id];
  if (forward != null && reverse != null) {
    final keys = forward[ref];
    if (keys == null && reverse.containsKey(ref)) return null;
    if (keys != null) {
      final positions = <int>[];
      for (final key in keys) {
        final index = other.unique[key];
        if (index == null || index < 0 || (positions.isNotEmpty && index != positions.last + 1)) {
          return null;
        }
        final back = reverse[key]!;
        final first = here.unique[back.first];
        if (first == null || first < 0) return null;
        for (final (i, label) in back.indexed) {
          if (here.unique[label] != first + i) return null;
        }
        positions.add(index);
      }
      return (
        reference: keys.first,
        passages: List<int>.unmodifiable(positions),
        exact: keys.singleOrNull == ref,
      );
    }
  }
  if (_histories.contains(source.info.id)) {
    final proem = ref == _proems[source.info.id];
    final key = proem
        ? _proems[target.info.id]
        : source.info.id == _macaulay || target.info.id == _macaulay
        ? null
        : source.info.id.endsWith('-grc2')
        ? _greekToEnglish[ref]
        : _englishToGreek[ref];
    if (key != null) {
      final hit = other.unique[key];
      if (hit == null ||
          hit < 0 ||
          (!proem && (other.unique.containsKey(ref) || here.unique.containsKey(key)))) {
        return null;
      }
      return (reference: key, passages: [hit], exact: false);
    }
  }
  if (source.info.id == _macaulay || here.oneLevelAbove(other)) {
    final group = other.group(target, ref);
    if (group == null) return null;
    return (reference: ref, passages: List<int>.unmodifiable(group), exact: false);
  }
  var key = ref;
  if (_abt.contains(source.info.id) && _abt.contains(target.info.id)) {
    // The two ABT files share native labels, including 9.42a/b through 9.51a/b.
    // The coal and dream comparisons occur in opposite order in Book XI.
    key = switch (ref) {
      '11.29' => '11.30',
      '11.30' => '11.29',
      _ => ref,
    };
  } else if (_buddhacarita.contains(source.info.id)) {
    final mapped = _abt.contains(source.info.id) ? here.toSarit[ref] : other.fromSarit[ref];
    if (mapped == null) return null;
    key = mapped;
  }
  // Bhoja omits the independent 4.16 of the Bhāṣya and Johnston.
  // Keep the native addresses and translate only at the edition boundary.
  if (_yoga.contains(source.info.id) &&
      ref.startsWith('ys.4.') &&
      (source.info.id == _bhoja || target.info.id == _bhoja)) {
    final n = int.parse(ref.substring(5));
    if (n >= 16) {
      if (source.info.id == _bhoja) {
        if (n > 33) return null;
        key = 'ys.4.${n + 1}';
      } else {
        if (n == 16 || n > 34) return null;
        key = 'ys.4.${n - 1}';
      }
    }
  }
  if (target.info.id == _macaulay || other.oneLevelAbove(here)) {
    key = target.info.id == _macaulay
        ? _section.firstMatch(ref)!.group(1)!
        : ref.substring(0, ref.lastIndexOf('.'));
    if (here.group(source, key) == null) return null;
  }
  final hit = other.unique[key];
  if (hit == null || hit < 0) return null;
  final label = target.refs[hit];
  return (reference: label, passages: [hit], exact: label == native);
}
