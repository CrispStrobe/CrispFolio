/// Read-only suggestions between two installed texts.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart';

import '../division_alignment.dart';
import 'chabad_notes_data_vm.dart'
    if (dart.library.js_interop) 'chabad_notes_data_web.dart'
    as chabad_data;
import 'meaning.dart';
import 'models.dart';
import 'translation.dart';

part 'judaica_commentary.dart';
part 'note_verses.g.dart';
part 'bible_commentary.dart';
part 'chabad_notes.dart';
part 'judaica_navigation.g.dart';
part 'parallel_map.dart';
part 'teaching_navigation.dart';
part 'teaching_pairs.g.dart';

typedef ParallelPreview = ({int passage, int token, String text});
typedef ParallelSuggestions = ({String method, List<ParallelPreview> choices});

/// A shared registry group disables positional guesses even if a pair lacks
/// evidence or an installed edition no longer matches the recorded metadata.
bool sharesJudaicaWork(PackInfo a, PackInfo b) {
  final group = _judaicaEditions[a.id]?.$1;
  final other = _judaicaEditions[b.id]?.$1;
  if (group == null || other == null) return false;
  return group == other || _commentaryGroups[group] == other || _commentaryGroups[other] == group;
}

// Resolve literal addresses only. Pack.find also accepts chapter prefixes,
// and PackBuilder disambiguates repeated addresses by appending ~2, ~3, ...
final _judaicaRefs = Expando<Map<String, int>>();
final _duplicateSuffix = RegExp(r'~[0-9]+$');

Map<String, int> _uniqueRefs(Pack pack) {
  final index = <String, int>{};
  for (var i = 0; i < pack.passageCount; i++) {
    final ref = pack.refs[i];
    final suffix = _duplicateSuffix.firstMatch(ref);
    if (suffix != null) {
      index[ref.substring(0, suffix.start)] = -1;
    } else {
      index[ref] = index.containsKey(ref) ? -1 : i;
    }
  }
  return index;
}

int? _exactPassage(Pack pack, String ref) {
  final index = _judaicaRefs[pack] ??= _uniqueRefs(pack);
  final i = index[ref];
  if (i == null || i < 0 || pack.end(i) <= pack.start(i)) return null;
  final words = pack.layer('text')!;
  for (var t = pack.start(i); t < pack.end(i); t++) {
    if (words.value(t).trim().isNotEmpty) return i;
  }
  return null;
}

// Split a sparse list once per registered pair, including reverse lookups.
// Spaces and punctuation inside a reader reference are significant.
final _allowedRefs = <String, Set<String>>{};

(String, Set<String>?)? _judaicaRule(PackInfo a, PackInfo b) {
  for (final info in [a, b]) {
    final entry = _judaicaEditions[info.id];
    if (entry == null || entry.$2 != info.edition || entry.$3 != info.language) return null;
  }
  final key = a.id.compareTo(b.id) < 0 ? '${a.id}|${b.id}' : '${b.id}|${a.id}';
  if (_chabadNotePairs[a.id] == b.id || _chabadNotePairs[b.id] == a.id) {
    if (a.references != 'plain' || b.references != 'plain') return null;
    return ('commentary-quote', null);
  }
  final rule = _judaicaPairs[key];
  if (rule == null) return null;
  final (method, refs) = rule;
  if (method == 'source-ref') return (method, null);
  if (!const {
    'lexical-ref',
    'review-candidate',
    'source-except',
    'lexical-group',
  }.contains(method)) {
    return null;
  }
  return (method, _allowedRefs[key] ??= refs.split('\n').toSet());
}

final _derekhReverse = {
  for (final entry in _derekhSpans.entries)
    for (final ref in entry.value) ref: entry.key,
};

// The entire group must still be contiguous and readable, in both directions.
// A broken group cannot degrade into a misleading one-to-one link.
ParallelSuggestions _derekh(Pack source, String ref, Pack target) {
  const none = (method: 'none', choices: <ParallelPreview>[]);
  final forward = source.info.id == _kehotId;
  final kehot = forward ? source : target, wiki = forward ? target : source;
  final key = forward ? ref : _derekhReverse[ref];
  if (key == null) return none;
  final passage = _exactPassage(kehot, key);
  final group = _derekhSpans[key];
  if (passage == null || group == null) return none;
  final places = <int>[];
  for (final address in group) {
    final p = _exactPassage(wiki, address);
    if (p == null || (places.isNotEmpty && places.last + 1 != p)) return none;
    places.add(p);
  }
  final choices = <ParallelPreview>[];
  for (final p in forward ? places : [passage]) {
    final at = target.start(p);
    final text = _preview(target, p, at);
    if (text.isEmpty) return none;
    choices.add((passage: p, token: at, text: text));
  }
  return (method: places.length == 1 ? 'lexical-ref' : 'lexical-group', choices: choices);
}

// Leaf headings delimit chapters even when their parent paths differ.
List<(int, int)> _chapters(Pack p) {
  final heads = <int>[];
  var depth = 0;
  for (var i = 0; i < p.passageCount; i++) {
    final ref = p.refs[i];
    if (!ref.endsWith('.head1')) continue;
    final level = '.'.allMatches(ref).length;
    if (level < depth) continue;
    if (level > depth) {
      depth = level;
      heads.clear();
    }
    heads.add(i);
  }
  return [
    for (final (i, start) in heads.indexed)
      (start, i + 1 < heads.length ? heads[i + 1] : p.passageCount),
  ];
}

Plan? _chaptersPlan(Pack a, Pack b) {
  final x = _chapters(a), y = _chapters(b);
  if (x.length < 4 || y.length < 4) return null;
  List<int> sizes(Pack p, List<(int, int)> blocks) => [
    for (final (start, end) in blocks) p.end(end - 1) - p.start(start),
  ];
  final left = sizes(a, x), right = sizes(b, y);
  var plan = divisionPlan(left, right, chapterRuns: true);
  // Keep the original passage intervals when removing a heading. Rebuilding
  // ranges from the remaining starts would absorb the gap into its neighbour.
  if (plan == null && (x.length - y.length).abs() == 1) {
    final longer = x.length > y.length ? x : y;
    final lengths = x.length > y.length ? left : right;
    var best = double.infinity, second = double.infinity, gap = -1;
    // Only the historical introductory omission also searches for moves.
    // Other trials preserve order, bounding the whole search to quadratic work.
    final limit = longer.length <= 101 ? longer.length : 1;
    for (var i = 0; i < limit; i++) {
      final reduced = [...lengths]..removeAt(i);
      final candidate = divisionPlan(
        x.length > y.length ? reduced : left,
        x.length > y.length ? right : reduced,
        chapterRuns: i == 0,
        orderedOnly: i != 0,
      );
      if (candidate == null) continue;
      if (candidate.distance < best) {
        second = best;
        best = candidate.distance;
        plan = candidate;
        gap = i;
      } else {
        second = math.min(second, candidate.distance);
      }
    }
    if (gap < 0 || best > .03 || second - best < .005) return null;
    longer.removeAt(gap);
  }
  if (plan == null) return null;
  return (
    method: plan.method,
    distance: plan.distance,
    blocks: [
      for (final p in plan.blocks) (a: x[p.a].$1, b: x[p.b - 1].$2, c: y[p.c].$1, d: y[p.d - 1].$2),
    ],
  );
}

String _preview(Pack p, int passage, int token) {
  final start = math.max(p.start(passage), token - 22), end = math.min(p.end(passage), token + 23);
  return p.text(start, end).trim();
}

/// Reuse the sentence matcher within one known corresponding address.
Pack _singlePassage(Pack p, int passage) {
  final b = PackBuilder(p.info);
  b.passage(p.refs[passage], lead: p.lead(passage));
  final text = p.layer('text')!, after = p.layer('after')!;
  for (var t = p.start(passage); t < p.end(passage); t++) {
    b.token(text.value(t), after: after.value(t));
  }
  return Pack.open(b.build());
}

int? _sentencePosition(Pack source, int passage, Pack target, int other, int token) {
  final from = source.start(passage), to = source.end(passage);
  final start = target.start(other), end = target.end(other);
  // Whole works can be large; keep the local matcher bounded, and do not
  // force a potentially omitted source sentence into a translation.
  if (math.min(to - from, end - start) < 80 || math.max(to - from, end - start) > 4000) return null;
  final matcher = TextMatcher(_singlePassage(source, passage), _singlePassage(target, other));
  for (final _ in matcher.run()) {}
  final local = token - from;
  if (matcher.trust == MatchTrust.doubtful ||
      matcher.doubtful.any((d) => local >= d.from && local < d.to)) {
    return null;
  }
  final matches = matcher.sentences.where((s) => local >= s.from && local < s.to);
  if (matches.length != 1) return null;
  final s = matches.single;
  // A matched span is not a word link. Preview the containing target span.
  return start + (s.start + s.end - 1) ~/ 2;
}

/// Infer a local offset from the pattern of short and long passages, without
/// reading their labels. Only use it when the two editions have similar counts.
int? sequenceMatch(List<int> a, int passage, List<int> b) {
  final n = a.length, m = b.length;
  if (n < 24 || m < 24 || (n - m).abs() > n * .1 || passage < 0 || passage >= n) return null;
  int? search(int width, double minScore) {
    final center = ((passage + .5) * m / n).floor();
    final radius = math.min(40, 8 + (n - m).abs());
    final from = math.max(0, math.min(passage - width ~/ 2, n - width));
    final end = math.min(n, from + width);
    var top = -1.0, second = -1.0;
    int? best;
    for (var j = math.max(0, center - radius); j <= math.min(m - 1, center + radius); j++) {
      var x = 0.0, y = 0.0, xx = 0.0, yy = 0.0, xy = 0.0, count = 0;
      for (var i = from; i < end; i++) {
        final k = i + j - passage;
        if (k < 0 || k >= m || a[i] <= 0 || b[k] <= 0) continue;
        final u = math.log(a[i]), v = math.log(b[k]);
        x += u;
        y += v;
        xx += u * u;
        yy += v * v;
        xy += u * v;
        count++;
      }
      if (count < width * .7) continue;
      final vx = xx - x * x / count, vy = yy - y * y / count;
      if (vx < .02 * count || vy < .02 * count) continue;
      final r = (xy - x * y / count) / math.sqrt(vx * vy);
      if (r > top) {
        second = top;
        top = r;
        best = j;
      } else {
        second = math.max(second, r);
      }
    }
    return top >= minScore && top - second >= .12 ? best : null;
  }

  return search(25, .7) ?? (n >= 51 && m >= 51 ? search(51, .6) : null);
}

/// Reuse profiles and learned landmarks for repeated lookups in a pair.
class ParallelIndex {
  ParallelIndex(this.source, this.target);
  final Pack source, target;
  late final _teaching = teachingReaderPair(source.info, target.info);
  late final _study = bibleStudyPair(source.info, target.info);
  late final _judaica = sharesJudaicaWork(source.info, target.info);
  late final _rule = _judaicaRule(source.info, target.info);
  late final _vn = isVeteraSectionPair(source.info, target.info);
  late final _recension = isSourceRecensionPair(source.info, target.info);
  late final _reference =
      !_vn && source.info.references == 'bible' && target.info.references == 'bible';

  /// An omitted editorial address must stay unmapped, including in refinement.
  late final usesEditorialAddresses =
      _vn ||
      _recension ||
      sharesWrootChunks(source.info, target.info) ||
      hasBekkerColumns(source) && hasBekkerColumns(target) && sameWork(source.info, target.info);
  late final _editorialPair = !_judaica && isRegisteredEditorialPair(source, target);
  late final _editorial = _judaica ? null : registeredEditorialAlignment(source, target);

  /// Approximate edition-local position for a visible token in a reviewed pair.
  EditorialProjection? editorialPosition(int sourceToken) => _editorial?.project(sourceToken);

  late final _left = passageSizes(source), _right = passageSizes(target);
  late final _plan = divisionPlan(_left, _right) ?? _chaptersPlan(source, target);
  late final _points = landmarks(source, target, _plan!);

  final _offsets = <int, int?>{};
  int? _offset(int p) => _offsets.putIfAbsent(p, () {
    final j = sequenceMatch(_left, p, _right);
    return j == null ? null : j - p;
  });

  // Short or unusual passages can spoil a whole local window. Only bridge
  // a weak interval when strong windows on both sides agree on its offset.
  int? _sequence(int p) {
    final direct = _offset(p);
    if (direct != null) return p + direct;
    for (final step in [12, 25, 40]) {
      if (p < step || p + step >= _left.length) break;
      final before = _offset(p - step), after = _offset(p + step);
      if (before == null || after == null) continue;
      if (before != after) return null;
      final j = p + before;
      return j >= 0 && j < _right.length ? j : null;
    }
    return null;
  }

  /// Target passage for this address, with no guesses outside it.
  int? editorialPassage(int passage) {
    if (!usesEditorialAddresses || passage < 0 || passage >= source.passageCount) return null;
    if (_vn) return veteraSectionAt(source, passage, target);
    if (_recension) return sourceRecensionAt(source, passage, target);
    final ref = source.refs[passage];
    return target.find(ref).where((p) => target.refs[p] == ref).singleOrNull;
  }

  ParallelSuggestions at(int passage) {
    const none = (method: 'none', choices: <ParallelPreview>[]);
    if (passage < 0 ||
        passage >= source.passageCount ||
        source.end(passage) <= source.start(passage) ||
        target.tokenCount == 0) {
      return none;
    }
    if (_teaching) return _teachingAt(source, passage, target);
    if (_study) {
      final links = source.info.references == 'bible'
          ? _studyLinks(source, target)
          : _studyLinks(target, source);
      return links.at(passage, target);
    }
    if (_judaica) {
      final rule = _rule;
      if (rule == null) return none;
      final ref = source.refs[passage];
      if (ref.trim().isEmpty || _exactPassage(source, ref) != passage) return none;
      if (rule.$1 == 'commentary-quote') return _commentaryAt(source, ref, target);
      if (rule.$1 == 'lexical-group') return _derekh(source, ref, target);
      final exclude = rule.$1 == 'source-except';
      if (rule.$2?.contains(ref) == exclude) return none;
      final p = _exactPassage(target, ref);
      if (p == null) return none;
      // The evidence locates a passage, never a particular word within it.
      final at = target.start(p);
      final text = _preview(target, p, at);
      if (text.isEmpty) return none;
      return (
        method: exclude ? 'source-ref' : rule.$1,
        choices: [(passage: p, token: at, text: text)],
      );
    }
    final token = (source.start(passage) + source.end(passage)) / 2;
    if (_editorialPair) return _atEditorial(token.floor());
    if (StandoffAlignment.of(source, target) case final standoff?) {
      final stretches = standoff.partBesideFor(source, passage, target);
      if (stretches != null) {
        final seen = <int>{};
        final choices = <ParallelPreview>[];
        for (final s in stretches) {
          if (s.to <= s.from) continue;
          final p = target.passageOf(s.from);
          if (!seen.add(p)) continue;
          final at = s.from;
          final text = _preview(target, p, at);
          if (text.isNotEmpty) choices.add((passage: p, token: at, text: text));
        }
        return (method: standoff.methodLabel, choices: choices);
      }
    }
    if (_reference) {
      final choices = <ParallelPreview>[];
      for (final i in alongside(source, passage, target)) {
        if (target.end(i) <= target.start(i)) continue;
        final at = (target.start(i) + target.end(i)) ~/ 2;
        choices.add((passage: i, token: at, text: _preview(target, i, at)));
      }
      return (method: 'reference', choices: choices);
    }
    if (usesEditorialAddresses) {
      final p = editorialPassage(passage);
      if (p == null) return none;
      final a = target.start(p), b = target.end(p);
      if (b <= a) return none;
      // A VN section can be an entire dialogue. Its opening is the only
      // supplied address. Do not invent several locations around its middle.
      if (_recension) {
        return (
          method: 'recension-ref',
          choices: [(passage: p, token: a, text: _preview(target, p, a))],
        );
      }
      if (_vn) {
        return (method: 'address', choices: [(passage: p, token: a, text: _preview(target, p, a))]);
      }
      final sentence = _sentencePosition(source, passage, target, p, token.floor());
      final estimate = sentence ?? (a + b - 1) ~/ 2;
      final points = <int>{estimate};
      if (b - a > 90) {
        for (final d in [-45, 45, -90, 90]) {
          if (estimate + d >= a && estimate + d < b) points.add(estimate + d);
        }
      }
      return (
        method: sentence == null ? 'address' : 'sentence',
        choices: [for (final at in points) (passage: p, token: at, text: _preview(target, p, at))],
      );
    }
    final prediction = _predict(passage);
    return prediction == null ? none : _render(prediction);
  }

  /// True for the explicitly supported reference/edition routes. Scrolling
  /// need not run an expensive generic alignment merely to abstain.
  bool get hasReferenceEvidence =>
      _teaching ||
      _judaica ||
      _reference ||
      usesEditorialAddresses ||
      _editorialPair ||
      StandoffAlignment.of(source, target) != null;

  /// Optional structural estimate for a visible token, not a stored word link.
  /// Preserve the same moved/omitted chapter boundaries as passage previews.
  /// Never use the unbounded whole-text proportional fallback.
  ({int token, String method})? estimatedScrollPosition(int token) {
    if (token < 0 || token >= source.tokenCount || target.tokenCount == 0) return null;
    if (StandoffAlignment.of(source, target) case final standoff?) {
      final at = standoff.targetTokenFor(source, token, target);
      if (at != null && at >= 0 && at < target.tokenCount) {
        return (token: at, method: standoff.methodLabel);
      }
      return null;
    }
    if (hasReferenceEvidence) {
      return null;
    }
    final prediction = _predict(source.passageOf(token), visible: token);
    if (prediction == null) return null;
    final (method, at, first, last) = prediction;
    if (!const {'structure', 'lexical', 'sequence'}.contains(method) ||
        at < 0 ||
        at >= target.tokenCount) {
      return null;
    }
    final passage = target.passageOf(at);
    if (passage < first || passage >= last) return null;
    return (token: at, method: method);
  }

  /// Use an explicit word position (rather than a passage midpoint) when an
  /// editorial chapter map or stand-off alignment is available. Other pairs keep
  /// their existing passage-level behavior.
  ParallelSuggestions atToken(int token) {
    if (token < 0 || token >= source.tokenCount) {
      return (method: 'none', choices: <ParallelPreview>[]);
    }
    if (_editorialPair) return _atEditorial(token);
    if (StandoffAlignment.of(source, target) case final standoff?) {
      final targetTok = standoff.targetTokenFor(source, token, target);
      if (targetTok != null && targetTok >= 0 && targetTok < target.tokenCount) {
        final p = target.passageOf(targetTok);
        final text = _preview(target, p, targetTok);
        if (text.isNotEmpty) {
          return (
            method: standoff.methodLabel,
            choices: [(passage: p, token: targetTok, text: text)],
          );
        }
      }
    }
    return at(source.passageOf(token));
  }

  ParallelSuggestions _atEditorial(int token) {
    final projection = editorialPosition(token);
    if (projection == null) return (method: 'none', choices: <ParallelPreview>[]);
    final (key: _, token: estimate, :start, :end) = projection;
    final center = target.passageOf(estimate), hits = <ParallelPreview>[];
    final seen = <int>{};
    void add(int passage, int at) {
      if (at < start || at >= end || !seen.add(at)) return;
      final a = math.max(start, math.max(target.start(passage), at - 22));
      final b = math.min(end, math.min(target.end(passage), at + 23));
      if (a < b) hits.add((passage: passage, token: at, text: target.text(a, b).trim()));
    }

    add(center, estimate);
    for (final delta in [-1, 1, -2, 2]) {
      final p = center + delta;
      if (p < 0 || p >= target.passageCount) continue;
      final from = math.max(start, target.start(p)), to = math.min(end, target.end(p));
      if (from < to) add(p, (from + to - 1) ~/ 2);
    }
    // Both suggestions and snippets remain inside the target chapter, even
    // when several chapters begin inside the same Greek column.
    if (hits.length == 1) {
      for (final delta in [-45, 45, -90, 90]) {
        final at = estimate + delta;
        if (at >= target.start(center) && at < target.end(center)) add(center, at);
      }
    }
    return (method: 'chapter', choices: hits);
  }

  /// Interpolate only inside the open interval between confirmed passages.
  ParallelSuggestions? betweenLinks(int i, (int, int) left, (int, int) right) {
    if (_teaching || _study || _judaica || _recension) return null;
    final (a, b) = left;
    final (c, d) = right;
    if (usesEditorialAddresses ||
        a < 0 ||
        a >= i ||
        i >= c ||
        c >= source.passageCount ||
        b < 0 ||
        b + 1 >= d ||
        d >= target.passageCount) {
      return null;
    }
    final start = source.end(a), span = source.start(c) - start;
    final first = target.end(b), length = target.start(d) - first;
    if (source.end(i) <= source.start(i) || span <= 0 || length <= 0) return null;
    final ratio = ((source.start(i) + source.end(i)) / 2 - start) / span;
    final token = first + math.min<int>(length - 1, (ratio * length).floor());
    return _render(('anchors', token, b + 1, d));
  }

  _Prediction? _predict(int passage, {int? visible}) {
    if (source.end(passage) <= source.start(passage)) return null;
    final token = visible?.toDouble() ?? (source.start(passage) + source.end(passage)) / 2;
    final plan = _plan;
    var x = 0, y = 0, end = source.tokenCount, stop = target.tokenCount;
    var first = 0, last = target.passageCount;
    var method = 'position';
    if (plan != null) {
      final index = plan.blocks.indexWhere((p) => p.a <= passage && passage < p.b);
      if (index < 0) return null;
      final p = plan.blocks[index];
      first = p.c;
      last = p.d;
      x = source.start(p.a);
      y = target.start(p.c);
      end = source.end(p.b - 1);
      stop = target.end(p.d - 1);
      method = 'structure';
      if (source.tokenCount <= 150000 && target.tokenCount <= 150000) {
        for (final (u, v) in _points[index]) {
          if (u <= x || v <= y) continue;
          method = 'lexical';
          if (u > token) {
            end = u;
            stop = v;
            break;
          }
          x = u;
          y = v;
        }
      }
    }
    if (plan == null) {
      final candidate = _sequence(passage);
      if (candidate != null && target.end(candidate) > target.start(candidate)) {
        method = 'sequence';
        x = source.start(passage);
        end = source.end(passage);
        y = target.start(candidate);
        stop = target.end(candidate);
      }
    }
    if (end <= x || stop <= y) return null;
    final estimate = math.min(stop - 1, y + ((token - x) * (stop - y) / (end - x)).round());
    return (method, estimate, first, last);
  }

  ParallelSuggestions _render(_Prediction prediction) {
    final (method, estimate, first, last) = prediction;
    final center = target.passageOf(estimate);
    final choices = <ParallelPreview>[];
    for (final delta in [0, -1, 1, -2, 2]) {
      final i = center + delta;
      if (i < first || i >= last || target.end(i) <= target.start(i)) continue;
      if (i != center && target.refs[i].contains('.head')) continue;
      final at = i == center ? estimate : (target.start(i) + target.end(i)) ~/ 2;
      choices.add((passage: i, token: at, text: _preview(target, i, at)));
    }
    if (choices.length == 1 && target.end(center) - target.start(center) > 90) {
      for (final delta in [-45, 45, -90, 90]) {
        final at = estimate + delta;
        if (at < target.start(center) || at >= target.end(center)) continue;
        choices.add((passage: center, token: at, text: _preview(target, center, at)));
      }
    }
    return (method: method, choices: choices);
  }
}

ParallelSuggestions suggestParallel(Pack source, int passage, Pack target) =>
    ParallelIndex(source, target).at(passage);

/// Rerank only the small preview set, keeping the positional result available.
Future<List<ParallelPreview>> rankParallel(
  Pack source,
  int passage,
  List<ParallelPreview> choices,
  Encoder encoder,
  MeaningSearchModel model,
) async {
  if (choices.length < 2) return choices;
  final query = _preview(source, passage, (source.start(passage) + source.end(passage)) ~/ 2);
  final input = [query, for (final c in choices) c.text];
  final vectors = await encoder.encode([for (final s in input) forModel(model, s)]).toList();
  if (vectors.length != input.length ||
      vectors.first.isEmpty ||
      vectors.any((v) => v.length != vectors.first.length || v.any((x) => !x.isFinite))) {
    throw const FormatException('Invalid embedding batch');
  }
  double score(int i) {
    var dot = 0.0;
    for (var k = 0; k < vectors.first.length; k++) {
      dot += vectors.first[k] * vectors[i + 1][k];
    }
    return dot;
  }

  final scores = [for (var i = 0; i < choices.length; i++) score(i)];
  final order = List.generate(choices.length, (i) => i)
    ..sort((i, j) {
      final cmp = scores[j].compareTo(scores[i]);
      return cmp != 0 ? cmp : i.compareTo(j);
    });
  return [for (final i in order) choices[i]];
}
