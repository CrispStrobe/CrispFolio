part of 'parallel_navigation.dart';

/// Only installed non-store teaching pairs use this sparse passage map.
/// Recognize by ID before checking content so a changed edition abstains.
bool teachingReaderPair(PackInfo a, PackInfo b) =>
    !storeBuild && (_teachingPairs[a.id]?.$1 == b.id || _teachingPairs[b.id]?.$1 == a.id);

final _teachingDigests = Expando<String>();

String _teachingDigest(Pack pack) => _teachingDigests[pack] ??= sha256
    .convert(
      utf8.encode(
        jsonEncode([
          for (var i = 0; i < pack.passageCount; i++) [pack.refs[i], pack.passageText(i)],
        ]),
      ),
    )
    .toString();

class _TeachingMap {
  _TeachingMap(this.data);
  final ByteData data;

  Iterable<int> forward(int line) sync* {
    final code = data.getUint16(2 * line, Endian.little);
    if (code == 0) return;
    final start = (code >> 1) - 1;
    yield start;
    if (code.isOdd) yield start + 1;
  }

  late final reverse = () {
    final rows = <int, List<int>>{};
    for (var i = 0; i < data.lengthInBytes ~/ 2; i++) {
      for (final p in forward(i)) {
        (rows[p] ??= []).add(i);
      }
    }
    return rows;
  }();
}

final _teachingMaps = <String, _TeachingMap>{};

ParallelSuggestions _teachingAt(Pack a, int passage, Pack b) {
  const none = (method: 'none', choices: <ParallelPreview>[]);
  final forward = _teachingPairs.containsKey(a.info.id);
  final (reader, original) = forward ? (a, b) : (b, a);
  final entry = _teachingPairs[reader.info.id];
  if (entry == null ||
      entry.$1 != original.info.id ||
      reader.info.language != 'grc' ||
      original.info.language != 'grc' ||
      _teachingDigest(reader) != entry.$2 ||
      _teachingDigest(original) != entry.$3) {
    return none;
  }
  final map = _teachingMaps[reader.info.id] ??= _TeachingMap(
    ByteData.sublistView(base64Decode(entry.$4)),
  );
  if (map.data.lengthInBytes != reader.passageCount * 2) return none;
  final places = forward ? map.forward(passage) : map.reverse[passage] ?? const <int>[];
  final choices = <ParallelPreview>[];
  for (final p in places) {
    if (p < 0 || p >= b.passageCount || b.end(p) <= b.start(p)) return none;
    final at = b.start(p);
    choices.add((passage: p, token: at, text: _preview(b, p, at)));
  }
  return choices.isEmpty ? none : (method: 'review-candidate', choices: choices);
}
