import 'line_projection.dart';
import 'pack.dart';

part 'aristotle_chapter_data.dart';

/// Chapter-start line, not a claim about a translated word position.
/// Navigation jumps to the containing column in every matching edition.
typedef AristotleChapter = ({int book, int chapter, String line, int? passage});

/// A chapter annotation at the start of its containing line. Where a chapter
/// begins mid-line this is not the chapter's exact word boundary.
typedef AristotleChapterAnchor = ({AristotleChapter chapter, int token, String evidence});

class _ChapterIndex {
  _ChapterIndex(this.chapters) {
    for (final c in chapters) {
      if (c.passage case final p?) (byPassage[p] ??= []).add(c);
    }
  }

  final List<AristotleChapter> chapters;
  final byPassage = <int, List<AristotleChapter>>{};
}

final _indexes = Expando<_ChapterIndex>();
final _suffix = RegExp(r'\.(?:reader-(?:grc|eng)|gutenberg-deu)$');
final _columnPattern = RegExp(r'^\d+[ab]');

_ChapterIndex _index(Pack pack) => _indexes[pack] ??= _build(pack);

_ChapterIndex _build(Pack pack) {
  // A similar title or ID alone does not establish a coordinate scheme.
  if (!hasBekkerColumns(pack) || !_suffix.hasMatch(pack.info.id)) {
    return _ChapterIndex(const []);
  }
  final starts = _chapterStarts[pack.info.id.replaceFirst(_suffix, '')];
  if (starts == null) return _ChapterIndex(const []);
  final out = <AristotleChapter>[];
  for (final MapEntry(key: book, value: refs) in starts.entries) {
    for (final ref in refs.split(' ')) {
      final [chapter, line] = ref.split(':');
      final column = _columnPattern.stringMatch(line)!;
      final found = pack.find(column);
      out.add((
        book: book,
        chapter: int.parse(chapter),
        line: line,
        passage: found.length == 1 && pack.refs[found.single] == column ? found.single : null,
      ));
    }
  }
  return _ChapterIndex(List.unmodifiable(out));
}

/// Identical chapter choices across editions, including missing columns.
/// No nearest-column fallback: it would silently map a gap to another chapter.
List<AristotleChapter> aristotleChapters(Pack pack) => _index(pack).chapters;

/// A book prefix is necessary for multi-book works where chapter numbers
/// restart; one-book works keep their traditional chapter labels.
String aristotleChapterLabel(Pack pack, AristotleChapter chapter) =>
    (_index(pack).chapters.lastOrNull?.book ?? chapter.book) == 1
    ? '${chapter.chapter}'
    : '${chapter.book}.${chapter.chapter}';

/// Inline chapter marks on edition-attested lines or explicitly approximate
/// word-link projections. Stored markers take precedence. An ambiguous,
/// missing or out-of-range marker never becomes a fabricated boundary.
List<AristotleChapterAnchor> aristotleChapterAnchors(
  Pack pack,
  int passage, {
  Iterable<LineProjection> projections = const [],
}) {
  final chapters = _index(pack).byPassage[passage];
  if (chapters == null) return const [];
  final from = pack.start(passage), to = pack.end(passage);
  final stored = <String, List<Annotation>>{};
  for (final a in pack.annotationsOf(passage)) {
    if (a.type != 'milestone' || a.data['unit'] != 'line' || a.data['n'] == null) continue;
    (stored[a.data['n']!] ??= []).add(a);
  }
  final out = <AristotleChapterAnchor>[];
  for (final chapter in chapters) {
    final marks = stored[chapter.line] ?? const [];
    if (marks.isNotEmpty) {
      if (marks.length != 1) continue;
      final m = marks.single;
      if (m.start < from || m.start >= to) continue;
      final raw = m.data['placement'];
      final evidence = switch (raw) {
        'source' || 'printed' || 'reviewed' || 'aligned' || 'approximate' => raw!,
        null when pack.info.language == 'grc' => 'source',
        _ => 'approximate',
      };
      out.add((chapter: chapter, token: m.start, evidence: evidence));
    } else {
      final candidates = projections
          .where((p) => p.ref == chapter.line && p.targetToken >= from && p.targetToken < to)
          .toList();
      if (candidates.length == 1) {
        out.add((chapter: chapter, token: candidates.single.targetToken, evidence: 'projected'));
      }
    }
  }
  return out;
}
