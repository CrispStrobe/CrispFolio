import 'package:folio_core/folio_core.dart';

const _macaulay = 'tlg0016.tlg001.macaulay-eng1';
const _histories = {_macaulay, 'tlg0016.tlg001.perseus-eng2', 'tlg0016.tlg001.perseus-grc2'};
const _yoga = {
  'mtp-sanskrit-b.patanjali.yogasutra-with-bhasya',
  'mtp-sanskrit-b.bhoja.rajamartanda',
};

/// Only offer editions with a known common addressing scheme. The two
/// Sanskrit commentaries share numbered base-text quotations only.
bool canSwitchEdition(PackInfo a, PackInfo b) =>
    a.id != b.id &&
    (_histories.contains(a.id) && _histories.contains(b.id) ||
        _yoga.contains(a.id) && _yoga.contains(b.id) ||
        sharesWrootChunks(a, b));

final _repeated = RegExp(r'~[0-9]+$');
final _sutra = RegExp(r'^ys\.[1-4]\.[1-9]\d*$');
final _chapter = RegExp(r'^[1-9]\.[1-9]\d*$');
// The lettered subdivisions of e.g. 2.121 belong to a single Macaulay
// chapter. Leave 1.1.pr, 1.1.0, prefaces and headings out of the index.
final _section = RegExp(r'^([1-9]\.[1-9]\d*)[A-Z]?\.[1-9]\d*$');

class _Addresses {
  _Addresses(Pack pack) {
    final id = pack.info.id;
    for (var i = 0; i < pack.passageCount; i++) {
      final ref = pack.refs[i];
      if (ref.isEmpty) continue;
      // PackBuilder disambiguates repeated references with ~2, ~3, …
      if (_repeated.firstMatch(ref) case final suffix?) {
        unique[ref.substring(0, suffix.start)] = -1;
        continue;
      }
      if (_yoga.contains(id) && !_sutra.hasMatch(ref)) continue;
      if (_histories.contains(id)) {
        if (id == _macaulay) {
          if (!_chapter.hasMatch(ref)) continue;
        } else {
          final chapter = _section.firstMatch(ref)?.group(1);
          if (chapter == null) continue;
          (chapters[chapter] ??= []).add(i);
        }
      }
      // A repeated address cannot select a unique passage in either direction.
      unique[ref] = unique.containsKey(ref) ? -1 : i;
    }
  }

  final unique = <String, int>{};
  final chapters = <String, List<int>>{};
}

final _index = Expando<_Addresses>();
_Addresses _addresses(Pack pack) => _index[pack] ??= _Addresses(pack);

/// Map an explicit address without estimating a position or substituting a
/// nearby passage. `exact` means identical references, not verified meaning.
/// When granularities differ, return the whole chapter in reading order.
({String reference, List<int> passages, bool exact})? editionPassages(
  Pack source,
  int passage,
  Pack target,
) {
  if (passage < 0 || passage >= source.passageCount || !canSwitchEdition(source.info, target.info))
    return null;
  final ref = source.refs[passage];
  if (_addresses(source).unique[ref] != passage) return null;
  final other = _addresses(target);
  if (source.info.id == _macaulay) {
    final group = other.chapters[ref];
    if (group == null || group.any((i) => other.unique[target.refs[i]] != i)) return null;
    return (reference: ref, passages: List<int>.unmodifiable(group), exact: false);
  }
  final exact = target.info.id != _macaulay;
  final key = exact ? ref : _section.firstMatch(ref)!.group(1)!;
  final hit = other.unique[key];
  if (hit == null || hit < 0) return null;
  return (reference: key, passages: [hit], exact: exact);
}
