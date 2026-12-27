import 'line_projection.dart';
import 'pack.dart';

/// Chapter-start reference, not a claim about a translated word position.
/// Navigation deliberately jumps to the containing column in every edition.
typedef AristotleChapter = ({int chapter, String line, int? passage});

/// The standard chapter starts for these two works, as documented in the
/// public Cat and Int manifests of Aristotle Reader, revision 7de1a855bf1b.
/// Only factual references, not its text, notes or alignment offsets.
const _starts = {
  'tlg0086.tlg006': [
    '1a1',
    '1a16',
    '1b10',
    '1b25',
    '2a11',
    '4b20',
    '6a36',
    '8b25',
    '11b1',
    '11b15',
    '13b36',
    '14a26',
    '14b24',
    '15a13',
    '15b17',
  ],
  'tlg0086.tlg017': [
    '16a1',
    '16a19',
    '16b6',
    '16b26',
    '17a8',
    '17a25',
    '17a38',
    '18a12',
    '18a28',
    '19b5',
    '20b12',
    '21a34',
    '22a14',
    '23a27',
  ],
};

/// Identical chapter choices across editions, including missing columns.
/// No nearest-column fallback: it would silently map a gap to another chapter.
List<AristotleChapter> aristotleChapters(Pack pack) {
  if (!hasBekkerColumns(pack)) return const [];
  final id = pack.info.id.split('.reader-').first;
  final starts = _starts[id];
  if (starts == null) return const [];
  return [
    for (final (i, line) in starts.indexed)
      (chapter: i + 1, line: line, passage: _column(pack, line)),
  ];
}

int? _column(Pack pack, String line) {
  final column = RegExp(r'^\d+[ab]').stringMatch(line)!;
  final found = pack.find(column);
  return found.length == 1 && pack.refs[found.single] == column ? found.single : null;
}
