import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// Joins packs of the same text into one, numbering every passage by the part
/// it came from: the first passage of part 2 is `2.<its own ref>`.
///
/// Layers, annotations and warnings of the parts are kept. Layers that a pack
/// derives itself (`form`, `word`, `lemma~` and the like) are left out and made
/// again from the joined text.
///
/// Parts are added one at a time, so a corpus larger than memory can be built
/// from files read one after the other.
class PackJoiner {
  PackJoiner(this.info);

  final PackInfo info;
  late final PackBuilder _all = PackBuilder(info);
  final Map<String, int> _warnings = {};
  var _parts = 0, _offset = 0;

  /// Adds [part] under the number of the part it is.
  void add(ImportResult part) => addNamed('${_parts + 1}', part);

  /// Adds [part] under [prefix].
  void addNamed(String prefix, ImportResult part) {
    _parts++;
    final pack = Pack.open(part.pack.build());
    part.warnings.forEach((problem, count) {
      _warnings.update(problem, (n) => n + count, ifAbsent: () => count);
    });
    for (var p = 0; p < pack.passageCount; p++) {
      _all.passage('$prefix.${pack.refs[p]}', lead: pack.lead(p));
      for (var t = pack.start(p); t < pack.end(p); t++) {
        _all.token(
          pack.layer('text')!.value(t),
          after: pack.layer('after')!.value(t),
          layers: {
            for (final name in pack.layerNames)
              if (name != 'text' &&
                  name != 'after' &&
                  name != 'form' &&
                  name != 'word' &&
                  !name.endsWith('~'))
                if (pack.layer(name)!.value(t) case final value when value.isNotEmpty) name: value,
          },
        );
      }
    }
    for (final a in pack.annotations) {
      _all.annotations.add(Annotation(a.type, a.start + _offset, a.end + _offset, a.data));
    }
    _offset += pack.tokenCount;
  }

  ImportResult build() => ImportResult(_all, _warnings);
}

/// Joins packs of the same text into one, numbering every passage by its part.
ImportResult joinPacks(PackInfo info, List<ImportResult> parts) {
  final joiner = PackJoiner(info);
  for (final part in parts) {
    joiner.add(part);
  }
  return joiner.build();
}
