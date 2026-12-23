part of 'pack.dart';

/// A remark attached to a stretch of text: note, variant reading, page.
class Annotation {
  Annotation(this.type, this.start, this.end, [this.data = const {}]);

  /// `note`, `reading`, `page`, `head`, `alternative`, `deleted` or `added`.
  final String type;

  /// Token positions; [end] is exclusive and equals [start] for a point.
  final int start, end;
  final Map<String, String> data;

  Map<String, Object?> toJson() => {'t': type, 's': start, if (end != start) 'e': end, 'd': data};

  static Annotation fromJson(Map<String, Object?> j) => Annotation(
    j['t'] as String,
    j['s'] as int,
    j['e'] as int? ?? j['s'] as int,
    (j['d'] as Map<String, Object?>).cast(),
  );
}
