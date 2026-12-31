/// Edition-local structural coordinates, deliberately distinct from word links.
library;

import 'dart:math' as math;

import 'aristotle_chapters.dart';
import 'line_projection.dart';
import 'pack.dart';

/// The start of an independently identified shared division in one edition.
typedef EditorialAnchor = ({String key, int token});

/// Estimated token position and the half-open bounds of its target division.
typedef EditorialProjection = ({String key, int token, int start, int end});

/// Two edition-local coordinate sequences. Equal labels are accepted only
/// after an edition-specific adapter has checked their shared numbering.
class EditorialAnchorMap {
  EditorialAnchorMap._(this.source, this.target, this.sourceLength, this.targetLength);

  final List<EditorialAnchor> source, target;
  final int sourceLength, targetLength;

  /// Refuse incomplete, reordered, duplicate or empty divisions, including
  /// unaccounted leading text. Extents must cover the reviewed reading text.
  static EditorialAnchorMap? create(
    List<EditorialAnchor> source,
    List<EditorialAnchor> target,
    int sourceLength,
    int targetLength,
  ) {
    if (source.length < 2 || source.length != target.length) return null;
    bool valid(List<EditorialAnchor> anchors, int length) {
      if (anchors.first.token != 0 || anchors.last.token >= length) return false;
      final keys = <String>{};
      var previous = -1;
      for (final a in anchors) {
        if (a.key.isEmpty || !keys.add(a.key) || a.token <= previous) return false;
        previous = a.token;
      }
      return true;
    }

    if (!valid(source, sourceLength) || !valid(target, targetLength)) return null;
    for (var i = 0; i < source.length; i++) {
      if (source[i].key != target[i].key) return null;
    }
    return EditorialAnchorMap._(
      List.unmodifiable(source),
      List.unmodifiable(target),
      sourceLength,
      targetLength,
    );
  }

  int _index(int token) {
    var a = 0, b = source.length;
    while (a + 1 < b) {
      final mid = (a + b) ~/ 2;
      if (source[mid].token <= token) {
        a = mid;
      } else {
        b = mid;
      }
    }
    return a;
  }

  int _sourceEnd(int i) => i + 1 == source.length ? sourceLength : source[i + 1].token;
  int _targetEnd(int i) => i + 1 == target.length ? targetLength : target[i + 1].token;

  /// Piecewise length interpolation, not a word alignment. At a shared start
  /// the target may only be the first word on the containing printed line.
  EditorialProjection? project(int token) {
    if (token < 0 || token >= sourceLength) return null;
    final i = _index(token), from = source[i].token, start = target[i].token;
    final stop = _sourceEnd(i), end = _targetEnd(i);
    return (
      key: source[i].key,
      token: start + (token - from) * (end - start) ~/ (stop - from),
      start: start,
      end: end,
    );
  }

  /// The cut at the end of one row is exactly the cut at the start of the
  /// next. Thus adjacent source rows neither repeat nor discard target text.
  int? cut(int token) => token == sourceLength ? targetLength : project(token)?.token;

  /// Split a range at shared chapter starts. Each span uses half-open cuts;
  /// empty target spans are possible and must not be forced onto another row.
  Iterable<({int from, int to, int otherFrom, int otherTo})> spans(int from, int to) sync* {
    if (from < 0 || to > sourceLength || from >= to) return;
    for (var i = _index(from); i < source.length && source[i].token < to; i++) {
      final a = math.max(from, source[i].token), b = math.min(to, _sourceEnd(i));
      if (a < b) yield (from: a, to: b, otherFrom: cut(a)!, otherTo: cut(b)!);
    }
  }

  /// Split the translated range by actual target passages, retaining its
  /// edition's own references. Never duplicate a whole crossing column.
  List<({int from, int to})> beside(Pack targetPack, int from, int to) {
    if (from < 0 || to > sourceLength || from >= to || targetPack.tokenCount != targetLength) {
      return const [];
    }
    final a = cut(from)!, b = cut(to)!;
    if (a >= b) return const [];
    return [
      for (var p = targetPack.passageOf(a); p <= targetPack.passageOf(b - 1); p++)
        if (math.max(a, targetPack.start(p)) < math.min(b, targetPack.end(p)))
          (from: math.max(a, targetPack.start(p)), to: math.min(b, targetPack.end(p))),
    ];
  }
}

const _petersId = 'tlg0086.tlg010.peters-eng';
const _greekId = 'tlg0086.tlg010.reader-grc';
const _petersRevision = '0282c8ffd368230fd484a3d506320cf0bf39681a';
const _greekRevision = 'f6bef505cf1e977965a31dbbe545a1c726bb13e1';
const _petersSource = 'https://dev.oll.libertyfund.org/titles/peters-the-nicomachean-ethics/read';
final _petersRef = RegExp(r'^([1-9]\d*)\.([1-9]\d*)\.([1-9]\d*)$');

bool _isPeters(Pack p) =>
    p.info.id == _petersId &&
    p.info.language == 'en' &&
    p.info.source == _petersSource &&
    p.info.revision == _petersRevision;
bool _isGreek(Pack p) =>
    p.info.id == _greekId &&
    p.info.language == 'grc' &&
    hasBekkerColumns(p) &&
    p.info.revision == _greekRevision;

/// Registered structural correspondence, not general acceptance of numeric
/// references. The 116 book/chapter identifiers match in these two revisions.
bool isRegisteredEditorialPair(Pack a, Pack b) =>
    _isPeters(a) && _isGreek(b) || _isGreek(a) && _isPeters(b);

List<EditorialAnchor>? _petersAnchors(Pack p) {
  if (p.passageCount != 1205) return null;
  final out = <EditorialAnchor>[];
  var oldBook = 0, oldChapter = 0, oldParagraph = 0;
  for (var i = 0; i < p.passageCount; i++) {
    final m = _petersRef.firstMatch(p.refs[i]);
    if (m == null || p.start(i) >= p.end(i)) return null;
    final book = int.parse(m[1]!), chapter = int.parse(m[2]!), paragraph = int.parse(m[3]!);
    if (book < oldBook || (book == oldBook && chapter < oldChapter)) return null;
    if (book != oldBook || chapter != oldChapter) {
      if (paragraph != 1) return null;
      out.add((key: '$book.$chapter', token: p.start(i)));
    } else if (paragraph <= oldParagraph) {
      return null;
    }
    oldBook = book;
    oldChapter = chapter;
    oldParagraph = paragraph;
  }
  return out.length == 116 ? out : null;
}

List<EditorialAnchor>? _greekAnchors(Pack p) {
  if (p.passageCount != 176) return null;
  final out = <EditorialAnchor>[];
  for (var i = 0; i < p.passageCount; i++) {
    if (p.refs[i] != '${1094 + i ~/ 2}${i.isEven ? 'a' : 'b'}' || p.start(i) >= p.end(i)) {
      return null;
    }
    for (final a in aristotleChapterAnchors(p, i)) {
      if (a.evidence != 'source') return null;
      out.add((key: '${a.chapter.book}.${a.chapter.chapter}', token: a.token));
    }
  }
  return out.length == 116 ? out : null;
}

// A Pack is immutable; its registered map is cached by the two actual Pack
// instances. Reopening or replacing either pack forces fresh validation.
final _registered = Expando<Expando<(EditorialAnchorMap?,)>>();

/// Returns null for a stale/unknown edition or a missing/ambiguous start.
/// Other reviewed pairs can be added here without changing the map algorithm.
EditorialAnchorMap? registeredEditorialAlignment(Pack a, Pack b) {
  if (!isRegisteredEditorialPair(a, b)) return null;
  final byTarget = _registered[a] ??= Expando<(EditorialAnchorMap?,)>();
  return (byTarget[b] ??= (_build(a, b),)).$1;
}

EditorialAnchorMap? _build(Pack a, Pack b) {
  final x = _isPeters(a) ? _petersAnchors(a) : _greekAnchors(a);
  final y = _isPeters(b) ? _petersAnchors(b) : _greekAnchors(b);
  if (x == null || y == null) return null;
  return EditorialAnchorMap.create(x, y, a.tokenCount, b.tokenCount);
}
