import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tei.dart';

/// Imports a work as Vetera Novis (veteranovis.org) exports it.
///
/// The Bible is divided by verses and Plato by the pages of Stephanus, which
/// the files have as marks inside the paragraphs: `2.4`, `17a`. Everything else
/// is divided by paragraphs, counted in the smallest part they are in: `1.2.3`
/// is the third paragraph of book 1, chapter 2. The lines of Bekker stay marks,
/// by which a place in Aristotle is found.
ImportResult importVeteraNovis(String source, PackInfo info) => importTei(
  source,
  info,
  cited: true,
  paragraphs: true,
  starts: const {'verse', 'section'},
  prepare: (text) {
    _number(text);
    _firstVerses(text);
  },
);

/// What stands before the first verse of a chapter belongs to it, as in printed
/// editions: the speaker in the Song of Songs, or the title of a prayer.
void _firstVerses(XmlElement text) {
  for (final part in text.descendantElements.where((e) => e.localName == 'div').toList()) {
    final paragraphs = part.childElements.where((e) => e.localName == 'p');
    final verse = paragraphs
        .expand((p) => p.descendantElements)
        .where((e) => e.localName == 'milestone' && e.getAttribute('unit') == 'verse')
        .firstOrNull;
    final first = paragraphs.firstOrNull;
    if (verse == null || first == null || first.firstChild == verse) continue;
    verse.remove();
    first.children.insert(0, verse);
  }
}

bool _isPart(XmlElement e) => e.localName == 'div' && e.getAttribute('type') != 'edition';

/// Numbers the parts by their headings. The number that the files give is only
/// the place in the list: the second chapter of Acts has 1, and the first
/// article after a prologue has 1 or 2.
void _number(XmlElement e) {
  final parts = e.childElements.where(_isPart).toList();
  final names = nameParts([
    for (final p in parts)
      (
        kind: p.getAttribute('type') ?? 'part',
        heading:
            p.childElements
                .where((c) => c.localName == 'head')
                .firstOrNull
                ?.innerText
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim() ??
            '',
      ),
  ]);
  for (final (i, p) in parts.indexed) {
    p.setAttribute('n', names[i]);
  }
  e.childElements.forEach(_number);
}

const _around = {
  'prologus', 'praefatio', 'prooemium', 'proemium', 'introductio', 'preface', 'introduction', //
  'front', 'back', 'index', 'appendix', 'conclusio', 'epilogus',
};

/// What the parts beside each other are cited by, given their kinds and
/// headings: the number in the heading, such as 4 in `Caput IV: De gratia`, or
/// the place among those of the same kind if none has a number. Parts of
/// another kind than most have it before the number: `appendix2`.
List<String> nameParts(List<({String kind, String heading})> parts) {
  final kinds = <String, List<int>>{};
  for (final (i, p) in parts.indexed) {
    kinds.putIfAbsent(p.kind, () => []).add(i);
  }
  final inner = [
    for (final k in kinds.entries)
      if (!_around.contains(k.key)) k,
  ]..sort((a, b) => b.value.length - a.value.length);
  // Boethius has verse and prose by turns, each with numbers of its own.
  final main = inner.length > 1 && inner[1].value.length * 2 > inner[0].value.length
      ? null
      : inner.firstOrNull?.key;

  final out = List.filled(parts.length, '');
  for (final MapEntry(key: kind, value: at) in kinds.entries) {
    final numbers = [for (final i in at) headingNumber(parts[i].heading)];
    final known = numbers.nonNulls;
    final counted = known.isEmpty || known.toSet().length < known.length;
    for (final (k, i) in at.indexed) {
      final number = counted ? k + 1 : numbers[k];
      out[i] = switch (number) {
        null => _slug(parts[i].heading, kind),
        _ when kind == main => '$number',
        _ when at.length == 1 && _around.contains(kind) => kind,
        _ => '$kind$number',
      };
    }
  }
  final used = <String>{};
  for (final (i, name) in out.indexed) {
    for (var n = 2; !used.add(out[i]); n++) {
      out[i] = '$name-$n';
    }
  }
  return out;
}

String _slug(String heading, String kind) {
  final words = RegExp(
    r'[\p{L}\p{M}\p{N}]+',
    unicode: true,
  ).allMatches(heading.toLowerCase()).take(3).map((m) => m[0]!);
  return words.isEmpty ? kind : words.join('-');
}

final _numbered = RegExp(
  r'^\s*(§\s*|\p{L}+\.?\s+)?(\d+|[IVXLCDM]+)(?=$|[\s.:,;–—-])(.*)$',
  unicode: true,
  dotAll: true,
);

/// The number in a heading such as `Caput 2`, `§ 3. De fide` or `XII.`.
int? headingNumber(String heading) => _read(heading)?.number;

/// Whether a heading says no more than which part it is: `Caput 2`.
bool isOnlyNumber(String heading) => _read(heading)?.rest.isEmpty ?? false;

({int number, String rest})? _read(String heading) {
  final m = _numbered.firstMatch(heading);
  if (m == null) return null;
  final written = m[2]!;
  // "C. Plinius" and "D. Thomas" are names.
  if (m[1] == null && const {'L', 'C', 'D', 'M'}.contains(written)) return null;
  final number = int.tryParse(written) ?? _roman(written);
  if (number == null) return null;
  return (number: number, rest: m[3]!.replaceAll(RegExp(r'^[\s.:,;–—-]+'), '').trim());
}

final _wellFormed = RegExp(r'^M{0,3}(CM|CD|D?C{0,4})(XC|XL|L?X{0,4})(IX|IV|V?I{0,4})$');

int? _roman(String s) {
  const values = {'I': 1, 'V': 5, 'X': 10, 'L': 50, 'C': 100, 'D': 500, 'M': 1000};
  if (!_wellFormed.hasMatch(s)) return null;
  var sum = 0;
  for (var i = 0; i < s.length; i++) {
    final value = values[s[i]]!;
    sum += i + 1 < s.length && values[s[i + 1]]! > value ? -value : value;
  }
  return sum;
}
