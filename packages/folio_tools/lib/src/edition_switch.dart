import 'package:folio_core/folio_core.dart';

const _macaulay = 'tlg0016.tlg001.macaulay-eng1';
const _histories = {_macaulay, 'tlg0016.tlg001.perseus-eng2', 'tlg0016.tlg001.perseus-grc2'};
const _buddha = 'mtp-sanskrit-b.asvaghosa.buddhacarita';
const _cowell = '$_buddha-cowell';
const _bhoja = 'mtp-sanskrit-b.bhoja.rajamartanda';
const _yoga = {'spiritual-texts.pg2526', 'mtp-sanskrit-b.patanjali.yogasutra-with-bhasya', _bhoja};

final _cts = RegExp(r'^((?:phi\d+\.phi\d+|tlg\d+\.tlg\d+))\.perseus-[a-z]{3}\d+$');
final _numbered = RegExp(r'^\d+[A-Za-z]?(?:\.\d+[A-Za-z]?)*$');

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
        a.id == _cowell && b.id == _buddha ||
        b.id == _cowell && a.id == _buddha ||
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
      } else if (perseus) {
        if (!_numbered.hasMatch(ref)) continue;
        final dot = ref.lastIndexOf('.');
        levels.add(ref.split('.').length);
        if (dot > 0) (chapters[ref.substring(0, dot)] ??= []).add(i);
      }
      // A repeated address cannot select a unique passage in either direction.
      unique[ref] = unique.containsKey(ref) ? -1 : i;
    }
    if (id == _cowell) {
      for (final a in pack.annotations.where((a) => a.type == 'sarit-verse')) {
        final local = pack.refs[pack.passageOf(a.start)];
        final other = a.data['reference'];
        if (other is! String || toSanskrit.containsKey(local) || toEnglish.containsKey(other)) {
          toSanskrit.clear();
          toEnglish.clear();
          return;
        }
        toSanskrit[local] = other;
        toEnglish[other] = local;
      }
    }
  }

  final toSanskrit = <String, String>{};
  final toEnglish = <String, String>{};
  final levels = <int>{};

  /// Do not project a missing section to a parent in a mixed-depth edition.
  bool oneLevelAbove(_Addresses other) =>
      levels.length == 1 && other.levels.length == 1 && levels.single + 1 == other.levels.single;

  List<int>? group(Pack pack, String key) {
    final positions = chapters[key];
    if (positions == null || positions.any((p) => unique[pack.refs[p]] != p)) return null;
    return positions;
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
  if (passage < 0 ||
      passage >= source.passageCount ||
      !canSwitchEdition(source.info, target.info)) {
    return null;
  }
  final ref = source.refs[passage];
  final here = _addresses(source), other = _addresses(target);
  if (here.unique[ref] != passage) return null;
  if (source.info.id == _macaulay || here.oneLevelAbove(other)) {
    final group = other.group(target, ref);
    if (group == null) return null;
    return (reference: ref, passages: List<int>.unmodifiable(group), exact: false);
  }
  var key = ref;
  if (source.info.id == _cowell || target.info.id == _cowell) {
    final mapped = source.info.id == _cowell ? here.toSanskrit[ref] : other.toEnglish[ref];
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
  return (reference: key, passages: [hit], exact: key == ref);
}
