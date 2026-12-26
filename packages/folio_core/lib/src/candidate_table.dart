part of 'pack.dart';

/// Candidate lists have different orders in different sentences, but most
/// headwords, inflected forms and grammatical descriptions recur. Store those
/// fragments once. Splitting at literal boundaries keeps the representation
/// lossless even for older JSON, unknown fields and escape sequences.
void _candidateTable(Map<String, Uint8List> sections, String name, List<String> terms) {
  final fragments = <String, int>{};
  final ids = <int>[];
  final offsets = <int>[0];
  final boundary = RegExp(r'(?=\{"lex":|,"diac":|,"root":|,"pos":|,"modernOrder":|,"nativeRank":)');
  for (final term in terms) {
    for (final fragment in term.split(boundary)) {
      if (fragment.isEmpty) continue;
      ids.add(fragments.putIfAbsent(fragment, () => fragments.length));
    }
    offsets.add(ids.length);
  }
  _strings(sections, '$name.fragments', fragments.keys.toList());
  sections['$name.o'] = _u32(offsets);
  sections['$name.s'] = fragments.length <= 0x10000
      ? Uint16List.fromList(ids).buffer.asUint8List()
      : _u32(ids);
}

/// Only expand the requested word. Keeping every reconstructed list in the
/// ordinary string cache would retain the entire JSON during a pack rebuild.
class _CandidateStrings extends Strings {
  _CandidateStrings(super.offsets, super.data, this.fragments) : super._() {
    final width = fragments.length <= 0x10000 ? 2 : 4;
    if (_offsets.isEmpty || _offsets.last * width != _data.length) {
      throw const FormatException('Invalid candidate table');
    }
    ids = width == 2 ? Uint16List.sublistView(_data) : Uint32List.sublistView(_data);
  }

  final Strings fragments;
  late final List<int> ids;

  @override
  String operator [](int i) {
    final start = _offsets[i], end = _offsets[i + 1];
    if (start > end || end > ids.length) throw const FormatException('Invalid candidate range');
    final value = StringBuffer();
    for (var j = start; j < end; j++) {
      if (ids[j] >= fragments.length) throw const FormatException('Unknown candidate fragment');
      value.write(fragments[ids[j]]);
      if (value.length > 4194304) throw const FormatException('Candidate list too long');
    }
    return value.toString();
  }
}
