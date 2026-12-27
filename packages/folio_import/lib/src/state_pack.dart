import 'package:folio_core/folio_core.dart';

import 'tokenise.dart';

/// The type of the marks in a pack made by [packOfState]. `basis` is the name of a [StateBasis], and
/// `edition` what the edition has there. Without words of its own, the state leaves something out there.
const stateMark = 'state';

/// The id of the pack that has the text of one [state] of the text [id].
///
/// The signs of manuscripts can have any letters, ids only a few.
String stateId(String id, String state) =>
    '$id$_between${state.replaceAllMapped(_noSign, (m) => '_${m[0]!.codeUnitAt(0).toRadixString(16)}_')}';

/// The text and the state that [id] names, if it is one of a state.
(String, String)? stateOfId(String id) => switch (id.lastIndexOf(_between)) {
  final at when at > 0 => (
    id.substring(0, at),
    id
        .substring(at + _between.length)
        .replaceAllMapped(_signs, (m) => String.fromCharCode(int.parse(m[1]!, radix: 16))),
  ),
  _ => null,
};

const _between = '.state-';
final _noSign = RegExp('[^A-Za-z0-9-]'), _signs = RegExp('_([0-9a-f]+)_');

/// The text of [pack] as [state] has it: a manuscript, the second hand in it, a first draft.
///
/// It has the same passages. So it can stand beside the edition or beside another state, and can be searched
/// and compared like any text. Words that it shares with the edition keep their lemma and their meaning.
/// Marks of the type [stateMark] say where it differs, and where nobody knows.
Pack? packOfState(Pack pack, String state) {
  final states = TextStates.of(pack), own = states.states[state];
  if (own == null) return null;
  final info = pack.info;
  final out = PackBuilder(
    PackInfo.fromJson({...info.toJson(), 'id': stateId(info.id, state), 'edition': own.label}),
  );
  final layers = {
    for (final name in pack.layerNames)
      // Numbers of other words, and what is said of the edition alone.
      if (!_ownLayers.contains(name) && !wordLayers.contains(name) && !name.endsWith('~'))
        name: pack.layer(name)!,
  };
  final written = pack.layer('text')!, after = pack.layer('after')!;
  for (var p = 0; p < pack.passageCount; p++) {
    // Where the words of the edition begin.
    final tokenAt = <int, int>{};
    var length = pack.lead(p).length;
    for (var t = pack.start(p); t < pack.end(p); t++) {
      tokenAt[length] = t;
      length += written.value(t).length + after.value(t).length;
    }
    // The text, and for each sign its place in the edition, or -1.
    final text = StringBuffer(), from = <int>[];
    final marks = <({int start, int end, Map<String, String> data})>[];
    var open = true;
    void write(String s, int? at) {
      for (var i = 0; i < s.length; i++) {
        final blank = s.codeUnitAt(i) == 32;
        // Around words that are left out there are two spaces.
        if (blank && open) continue;
        open = blank;
        text.writeCharCode(s.codeUnitAt(i));
        from.add(at == null ? -1 : at + i);
      }
    }

    for (final run in states.textOf(pack, p, state)) {
      final start = text.length;
      write(run.text, run.at);
      if (run.at != null && run.basis != StateBasis.unrecorded) continue;
      marks.add((
        start: start,
        end: text.length,
        data: {
          'basis': run.basis.name,
          if (run.at == null)
            if (run.place!.wordsOf(pack) case final words when words.isNotEmpty) 'edition': words,
        },
      ));
    }
    final whole = '$text', spans = tokenSpans(whole), first = out.tokenCount;
    bool isWhole(FixedToken s, int t) {
      final length = s.end - s.start;
      if (written.value(t).length != length) return false;
      return from[s.end - 1] == from[s.start] + length - 1;
    }

    addPassage(
      out,
      pack.refs[p],
      whole,
      fixed: [
        for (final s in spans)
          if (from[s.start] >= 0)
            if (tokenAt[from[s.start]] case final t? when isWhole(s, t))
              (
                start: s.start,
                end: s.end,
                layers: {for (final l in layers.entries) l.key: l.value.value(t)},
              ),
      ],
    );
    for (final m in marks) {
      final a = first + spans.where((s) => s.end <= m.start).length;
      final z = first + spans.where((s) => s.start < m.end).length;
      out.annotations.add(
        Annotation(stateMark, a, z > a ? z : a, {
          ...m.data,
          // Between two passages, a point belongs to the earlier one unless it says where it stands.
          if (z <= a && a == first)
            if (spans.isEmpty) 'in': pack.refs[p] else 'at': '0',
        }),
      );
    }
  }
  return Pack.open(out.build());
}

const _ownLayers = {'text', 'after', 'form', 'word', 'step', 'editions', 'camelCandidates'};
