import 'dart:math';
import 'dart:typed_data';

import 'pack.dart';
import 'proofread.dart';

/// A point in pixels of the page image.
typedef PagePoint = ({double x, double y});

/// Where a text line stands on its page. Both lists can be empty.
class LineShape {
  const LineShape({this.baseline = const [], this.polygon = const []});

  /// The line that the letters stand on, from left to right in the image.
  final List<PagePoint> baseline;

  /// The outline of the ink.
  final List<PagePoint> polygon;

  static LineShape box(double left, double top, double right, double bottom) => LineShape(
    baseline: [(x: left, y: bottom), (x: right, y: bottom)],
    polygon: [(x: left, y: top), (x: right, y: top), (x: right, y: bottom), (x: left, y: bottom)],
  );

  ({double left, double top, double right, double bottom})? get bounds {
    final points = polygon.isEmpty ? baseline : polygon;
    if (points.isEmpty) return null;
    final xs = points.map((p) => p.x), ys = points.map((p) => p.y);
    return (
      left: xs.reduce(min),
      top: ys.reduce(min),
      right: xs.reduce(max),
      bottom: ys.reduce(max),
    );
  }

  /// A new shape for a baseline drawn by hand, as high as [height].
  static LineShape around(List<PagePoint> baseline, double height) => LineShape(
    baseline: baseline,
    polygon: [
      for (final p in baseline) (x: p.x, y: p.y - height * .75),
      for (final p in baseline.reversed) (x: p.x, y: p.y + height * .25),
    ],
  );

  /// Moves one point of the baseline and takes the outline above and below along.
  LineShape moveBaselinePoint(int index, PagePoint to) {
    final from = baseline[index], dx = to.x - from.x, dy = to.y - from.y;
    // Up to the next points the outline follows less and less.
    double share(double x) {
      final other = x < from.x
          ? (index > 0 ? baseline[index - 1].x : null)
          : (index + 1 < baseline.length ? baseline[index + 1].x : null);
      if (other == null || other == from.x) return 1;
      return (1 - (x - from.x) / (other - from.x)).clamp(0.0, 1.0);
    }

    return LineShape(
      baseline: [
        for (final (i, p) in baseline.indexed)
          if (i == index) to else p,
      ],
      polygon: [
        for (final p in polygon)
          if (share(p.x) case final s) (x: p.x + dx * s, y: p.y + dy * s),
      ],
    );
  }

  LineShape movePolygonPoint(int index, PagePoint to) => LineShape(
    baseline: baseline,
    polygon: [
      for (final (i, p) in polygon.indexed)
        if (i == index) to else p,
    ],
  );

  LineShape clamped(double width, double height) {
    List<PagePoint> inside(List<PagePoint> points) => [
      for (final p in points) (x: p.x.clamp(0.0, width), y: p.y.clamp(0.0, height)),
    ];
    return LineShape(baseline: inside(baseline), polygon: inside(polygon));
  }

  /// Leaves out points of the outline that lie within [tolerance] of the rest.
  LineShape simplified(double tolerance) {
    if (polygon.length < 8) return this;
    var far = 0;
    for (var i = 1; i < polygon.length; i++) {
      if (_distance(polygon[i], polygon.first) > _distance(polygon[far], polygon.first)) far = i;
    }
    final result = [
      polygon.first,
      ..._simplify(polygon.sublist(0, far + 1), tolerance),
      ..._simplify([...polygon.sublist(far), polygon.first], tolerance),
    ]..removeLast();
    return result.length < 3 ? this : LineShape(baseline: baseline, polygon: result);
  }

  /// The parts left and right of [x], or null if one of them would be empty.
  (LineShape, LineShape)? split(double x) {
    final box = bounds;
    if (box == null || x <= box.left + 1 || x >= box.right - 1) return null;
    LineShape part(bool left) => LineShape(
      baseline: _clip(baseline, x, left, closed: false),
      polygon: _clip(polygon, x, left, closed: true),
    );
    return (part(true), part(false));
  }

  /// One shape for two pieces of the same line.
  LineShape joined(LineShape other) {
    final a = bounds, b = other.bounds;
    if (a == null) return other;
    if (b == null) return this;
    final (first, second) = a.left + a.right <= b.left + b.right ? (this, other) : (other, this);
    final (top1, bottom1) = _sides(first.polygon);
    final (top2, bottom2) = _sides(second.polygon);
    final start = second.baseline.firstOrNull?.x ?? double.infinity;
    final kept = [
      for (final p in first.baseline)
        if (p.x < start) p,
    ];
    return LineShape(
      baseline: [...kept, ...second.baseline],
      polygon: [...top1, ...top2, ...bottom2.reversed, ...bottom1.reversed],
    );
  }

  /// `x,y x,y …` as in the `line` annotations of a pack.
  static String format(List<PagePoint> points) =>
      points.map((p) => '${_number(p.x)},${_number(p.y)}').join(' ');

  static List<PagePoint> parse(String? raw) => [
    for (final pair in (raw ?? '').trim().split(RegExp(r'\s+')))
      if (pair.split(',').map(double.tryParse).toList() case [
        final x?,
        final y?,
      ] when x.isFinite && y.isFinite)
        (x: x, y: y),
  ];
}

String _number(double v) {
  final rounded = (v * 10).round() / 10;
  return rounded == rounded.roundToDouble() ? '${rounded.round()}' : '$rounded';
}

double _distance(PagePoint a, PagePoint b) => sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2));

/// All points but the first that are needed to stay within [tolerance].
List<PagePoint> _simplify(List<PagePoint> points, double tolerance) {
  if (points.length < 2) return const [];
  final a = points.first, b = points.last, length = _distance(a, b);
  var far = 0, most = tolerance;
  for (var i = 1; i < points.length - 1; i++) {
    final p = points[i];
    final d = length == 0
        ? _distance(p, a)
        : ((p.x - a.x) * (b.y - a.y) - (p.y - a.y) * (b.x - a.x)).abs() / length;
    if (d > most) (far, most) = (i, d);
  }
  if (far == 0) return [b];
  return [
    ..._simplify(points.sublist(0, far + 1), tolerance),
    ..._simplify(points.sublist(far), tolerance),
  ];
}

List<PagePoint> _clip(List<PagePoint> points, double x, bool left, {required bool closed}) {
  final out = <PagePoint>[];
  bool keep(PagePoint p) => left ? p.x <= x : p.x >= x;
  for (var i = 0; i < points.length; i++) {
    final p = points[i];
    if (keep(p)) out.add(p);
    if (i + 1 == points.length && !closed) break;
    final next = points[(i + 1) % points.length];
    if (keep(p) != keep(next)) {
      out.add((x: x, y: p.y + (x - p.x) * (next.y - p.y) / (next.x - p.x)));
    }
  }
  return out;
}

/// The upper and lower side of an outline, both from left to right.
(List<PagePoint>, List<PagePoint>) _sides(List<PagePoint> polygon) {
  if (polygon.length < 3) return (polygon, const []);
  var left = 0, right = 0;
  for (final (i, p) in polygon.indexed) {
    if (p.x < polygon[left].x) left = i;
    if (p.x > polygon[right].x) right = i;
  }
  List<PagePoint> walk(int from, int to) => [
    for (var i = from; i != to; i = (i + 1) % polygon.length) polygon[i],
    polygon[to],
  ];
  // An upright end belongs to both sides with its nearer corner only.
  List<PagePoint> trimmed(List<PagePoint> side) => side.sublist(
    side.length > 2 && side[0].x == side[1].x ? 1 : 0,
    side.length > 2 && side[side.length - 1].x == side[side.length - 2].x ? side.length - 1 : null,
  );
  final one = trimmed(walk(left, right)), two = trimmed(walk(right, left).reversed.toList());
  double height(List<PagePoint> side) => side.map((p) => p.y).reduce((a, b) => a + b) / side.length;
  return height(one) <= height(two) ? (one, two) : (two, one);
}

/// A line of a page after its layout was edited.
class PageLine {
  const PageLine({this.passages = const [], this.text, this.region = '', required this.shape});

  /// The passages whose text it takes over, in this order. None for a new line.
  final List<int> passages;

  /// The new text. Without it, the text of [passages] stays word for word.
  final String? text;

  /// What kind of region the line belongs to, such as `paragraph` or `marginalia`.
  final String region;
  final LineShape shape;
}

/// The lines of the passages [first] to [last] as they stand in [pack].
List<PageLine> pageLinesOf(Pack pack, int first, int last) => [
  for (var p = first; p <= last; p++)
    if (pack.annotationsOf(p).where((a) => a.type == 'line').firstOrNull?.data ?? const {}
        case final data)
      PageLine(passages: [p], region: data['region'] ?? '', shape: _shapeOf(data)),
];

LineShape _shapeOf(Map<String, String> data) {
  final baseline = LineShape.parse(data['baseline']);
  var polygon = LineShape.parse(data['polygon']);
  if (polygon.length < 3) {
    final box = (data['bbox'] ?? '').split(',').map(double.tryParse).toList();
    if (box case [final x?, final y?, final w?, final h?]) {
      final shape = LineShape.box(x, y, x + w, y + h);
      polygon = shape.polygon;
      if (baseline.length < 2) return shape;
    }
  }
  return LineShape(baseline: baseline, polygon: polygon);
}

/// Puts [lines] in place of the passages [first] to [last] of [pack], which are
/// those of one page. Passages that no line takes over are left out with their
/// notes. `moved` says where each old passage is now, or for one that was left
/// out, the line in its place.
({Uint8List bytes, List<int> moved}) editPageLines(
  Pack pack,
  int first,
  int last,
  List<PageLine> lines,
) {
  RangeError.checkValidRange(first, last + 1, pack.passageCount);
  if (lines.isEmpty) throw ArgumentError.value(lines, 'lines', 'A page keeps at least one line');
  final taken = [for (final line in lines) ...line.passages];
  if (taken.toSet().length != taken.length || taken.any((p) => p < first || p > last)) {
    throw ArgumentError.value(taken, 'lines', 'Each passage of the page at most once');
  }

  final text = pack.layer('text')!, after = pack.layer('after')!;
  final extra = {
    for (final name in pack.layerNames)
      if (!const {'text', 'after', 'form', 'word'}.contains(name) && !name.endsWith('~'))
        name: pack.layer(name)!,
  };
  final builder = PackBuilder(pack.info);
  // For each old token its new place. Words of a rewritten line have none.
  final places = List<int?>.filled(pack.tokenCount, null);
  final starts = List<int?>.filled(pack.passageCount, null);
  final ends = List<int?>.filled(pack.passageCount, null);
  final moved = List<int>.filled(pack.passageCount, -1);
  final rewritten = <int>{};

  void copy(int p, {String? lastAfter}) {
    starts[p] = builder.tokenCount;
    for (var t = pack.start(p); t < pack.end(p); t++) {
      places[t] = builder.tokenCount;
      builder.token(
        text.value(t),
        after: t + 1 == pack.end(p) ? lastAfter ?? after.value(t) : after.value(t),
        layers: {
          for (final MapEntry(:key, :value) in extra.entries)
            if (value.value(t).isNotEmpty) key: value.value(t),
        },
      );
    }
    ends[p] = builder.tokenCount;
  }

  for (var p = 0; p < first; p++) {
    moved[p] = p;
    builder.passage(pack.refs[p], lead: pack.lead(p));
    copy(p);
  }

  final refs = <String>{for (var p = 0; p < pack.passageCount; p++) pack.refs[p]};
  String freshRef(String near) {
    for (var n = 0; ; n++) {
      final ref = '$near${n < 26 ? String.fromCharCode(97 + n) : '-$n'}';
      if (refs.add(ref)) return ref;
    }
  }

  final pageStart = builder.tokenCount;
  final added = <Annotation>[];
  var near = pack.refs[first];
  for (final (i, line) in lines.indexed) {
    final from = builder.tokenCount, index = first + i, parts = line.passages;
    if (parts.isNotEmpty) near = pack.refs[parts.first];
    final ref = parts.isEmpty ? freshRef(near) : near;
    for (final p in parts) {
      moved[p] = index;
    }
    final kept = line.text == null && parts.isNotEmpty;
    if (kept) {
      builder.passage(ref, lead: pack.lead(parts.first));
      for (final (k, p) in parts.indexed) {
        final end = pack.end(p);
        final space = end > pack.start(p) ? after.value(end - 1).trimRight() : '';
        copy(p, lastAfter: k + 1 < parts.length ? '$space ' : null);
      }
    } else {
      final (:lead, :tokens) = tokenisePassage((line.text ?? '').trim());
      builder.passage(ref, lead: lead);
      for (final (:word, :after) in tokens) {
        builder.token(word, after: after);
      }
    }
    if (builder.tokenCount == from) builder.token('');
    final to = builder.tokenCount;
    if (!kept) {
      for (final p in parts) {
        starts[p] = from;
        ends[p] = to;
        rewritten.add(p);
      }
    }

    final old = parts.isEmpty
        ? null
        : pack.annotationsOf(parts.first).where((a) => a.type == 'line').firstOrNull;
    final box = line.shape.bounds;
    added.add(
      Annotation(
        'line',
        from,
        to,
        {
          ...?old?.data,
          if (old == null) 'id': ref,
          'region': line.region,
          if (box != null)
            'bbox': [
              box.left,
              box.top,
              box.right - box.left,
              box.bottom - box.top,
            ].map(_number).join(','),
          'baseline': LineShape.format(line.shape.baseline),
          'polygon': LineShape.format(line.shape.polygon),
        }..removeWhere((key, value) => value.isEmpty && key != 'id'),
      ),
    );
    // What the recogniser read stays on record when a line gets other words.
    if (parts.length > 1 || !kept && parts.isNotEmpty) {
      final raw = [
        for (final p in parts) proofreadStateOf(pack, p).rawOcr ?? pack.passageText(p).trim(),
      ].join(' ');
      final edited = parts.any((p) => proofreadStateOf(pack, p).edited);
      if (!kept || edited) added.add(Annotation('ocr', from, to, {'raw': raw}));
      rewritten.addAll(parts);
    }
  }
  final pageEnd = builder.tokenCount, shift = lines.length - (last - first + 1);
  for (var p = last + 1; p < pack.passageCount; p++) {
    moved[p] = p + shift;
    builder.passage(pack.refs[p], lead: pack.lead(p));
    copy(p);
  }
  for (var p = first; p <= last; p++) {
    if (moved[p] >= 0) continue;
    final next = [
      for (var q = p + 1; q <= last; q++)
        if (taken.contains(q)) moved[q],
    ].firstOrNull;
    moved[p] = next ?? first + lines.length - 1;
  }

  final oldStart = pack.start(first), oldEnd = pack.end(last);
  final delta = pageEnd - oldEnd;
  for (final a in pack.annotations) {
    final inside = a.start >= oldStart && a.start < oldEnd;
    // Marks of the page itself stay at its beginning.
    if (inside && a.type == 'page') {
      builder.annotations.add(Annotation(a.type, pageStart, pageStart, a.data));
      continue;
    }
    if (inside && a.end <= oldEnd) {
      final p = pack.passageOf(a.start);
      if (a.end <= pack.end(p)) {
        if (a.type == 'line' || !taken.contains(p)) continue;
        if (rewritten.contains(p) && const {'ocr', 'proofread'}.contains(a.type)) continue;
        final from = places[a.start] ?? starts[p]!;
        final to = a.end == a.start
            ? from
            : (places[a.end - 1] == null ? ends[p]! : places[a.end - 1]! + 1);
        builder.annotations.add(Annotation(a.type, from, to, a.data));
        continue;
      }
    }
    // The rest goes over several lines, so its ends stay in reading order.
    int place(int t) => t <= oldStart
        ? t
        : t >= oldEnd
        ? t + delta
        : t < pack.tokenCount && places[t] != null
        ? places[t]!
        : pack.start(first) + (t - oldStart) * (pageEnd - pageStart) ~/ (oldEnd - oldStart);
    final from = place(a.start), to = place(a.end);
    builder.annotations.add(Annotation(a.type, min(from, to), max(from, to), a.data));
  }
  builder.annotations.addAll(added);
  return (bytes: builder.build(), moved: moved);
}
