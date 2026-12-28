import 'package:folio_core/folio_core.dart';

/// What programs take small capitals for.
const _alike = {
  'h': ['u', 'n', 'r', 'm', 'ı', 'i', 'ır', 'ir', 'iı', 'ıi', 'il'],
  'k': ['x', 'r', 'xk', 'xr', 'rk', 'kr'],
  't': ['r', 'ı', 'rt', 'tr'],
  'l': ['r', 'ı', 'i', 'll'],
  'p': ['r'],
  'i': ['ı', 'r', 'x'],
  'g': ['c'],
  'a': ['ı', 'aı', 'i'],
  'e': ['r', 'ı', 'er'],
  'n': ['x', 'w', 'nx', 'm'],
  'd': ['p', 'n'],
  'o': ['oo'],
};

/// How far what was read is from the name of a speaker.
double misreadDistance(String read, String name) {
  final rows = [for (var i = 0; i <= name.length; i++) List.filled(read.length + 1, 99.0)];
  rows[0][0] = 0;
  for (var i = 0; i <= name.length; i++) {
    for (var j = 0; j <= read.length; j++) {
      void step(int di, int dj, double cost) {
        if (i + di > name.length || j + dj > read.length) return;
        if (rows[i][j] + cost < rows[i + di][j + dj]) rows[i + di][j + dj] = rows[i][j] + cost;
      }

      step(1, 0, 1);
      step(0, 1, 1);
      step(1, 1, i < name.length && j < read.length && name[i] == read[j] ? 0 : 1);
      if (i < name.length) {
        for (final a in _alike[name[i]] ?? const <String>[]) {
          if (read.startsWith(a, j)) step(1, a.length, .3);
        }
      }
    }
  }
  return rows.last.last;
}

/// [pack] with the names of the [speakers] of a dialogue as they are printed, such as
/// `Sok` where `Sox` was read. A name begins a sentence and ends with a full stop.
Pack nameSpeakers(Pack pack, List<String> speakers) {
  final text = pack.layer('text')!, after = pack.layer('after')!;
  final words = [for (var t = 0; t < pack.tokenCount; t++) text.value(t)];
  final read = pack.layer(misreadLayer);
  final was = [for (var t = 0; t < words.length; t++) read?.value(t) ?? ''];
  final ends = RegExp(r'[.?!:—–-]\s*$'), begins = RegExp(r'^\p{Lu}', unicode: true);
  // How often each name was read so. What often was one is one, whatever stands before.
  final often = <String, int>{};
  for (var i = 0; i < 2 * (words.length - 1); i++) {
    final t = i % (words.length - 1), again = i >= words.length - 1;
    final word = words[t];
    if (word.length < 2 || word.length > 8 || speakers.contains(word)) continue;
    if (!RegExp(r'^\s*[.,]\s').hasMatch(after.value(t)) || !begins.hasMatch(word)) continue;
    if (!begins.hasMatch(words[t + 1])) continue;
    if (again ? (often[word] ?? 0) < 3 : t > 0 && !ends.hasMatch(after.value(t - 1))) continue;
    final near = [
      for (final s in speakers)
        (name: s, far: misreadDistance(word.toLowerCase(), s.toLowerCase())),
    ]..sort((a, b) => a.far.compareTo(b.far));
    if (near.first.far > near.first.name.length * .45) continue;
    if (near.length > 1 && near[1].far - near.first.far < .3) continue;
    often.update(word, (n) => n + 1, ifAbsent: () => 1);
    if (was[t].isEmpty) was[t] = word;
    words[t] = near.first.name;
  }
  final out = PackBuilder(pack.info);
  for (var p = 0; p < pack.passageCount; p++) {
    out.passage(pack.refs[p], lead: pack.lead(p));
    for (var t = pack.start(p); t < pack.end(p); t++) {
      out.token(
        words[t],
        after: words[t] == text.value(t)
            ? after.value(t)
            : after.value(t).replaceFirst(RegExp(r'^\s*,'), '.'),
      );
    }
  }
  for (final name in pack.layerNames) {
    if (const {'text', 'after', 'form', 'word', misreadLayer}.contains(name)) continue;
    if (name.endsWith('~')) continue;
    final layer = pack.layer(name)!;
    out.layer(name, [for (var t = 0; t < words.length; t++) layer.value(t)]);
  }
  if (was.any((w) => w.isNotEmpty)) out.layer(misreadLayer, was);
  out.annotations.addAll(pack.annotations);
  return Pack.open(out.build());
}
