import 'pack.dart';

bool isWrootReading(PackInfo info) =>
    info.id.startsWith('wroot-bonaventure.bon-') &&
    (info.id.endsWith('-la') || info.id.endsWith('-en'));

/// The source index is an auxiliary pack, not a critical edition or a verified
/// citation graph. Incoming links include exact admitted destinations only.
class WrootEvidence {
  WrootEvidence._(this.pack);

  static WrootEvidence of(Pack pack) => _cache[pack] ??= WrootEvidence._(pack);
  static final _cache = Expando<WrootEvidence>();
  final Pack pack;

  ({String id, String ref})? source(String chunk, String language) {
    for (final p in pack.find(chunk)) {
      if (pack.refs[p] != chunk) continue;
      for (final a in pack.annotationsOf(p)) {
        if (a.type == 'wroot-index-source') {
          return place(a, destination: false, language: language);
        }
      }
    }
    return null;
  }

  List<Annotation> outgoing(String chunk) => [
    for (final p in pack.find(chunk))
      if (pack.refs[p] == chunk)
        for (final a in pack.annotationsOf(p))
          if (a.type == 'wroot-evidence') a,
  ];

  late final _incoming = <String, List<Annotation>>{}
    ..addAll(() {
      final groups = <String, List<Annotation>>{};
      for (final a in pack.annotations) {
        if (a.type == 'wroot-evidence' &&
            a.data['targetWork'] != null &&
            a.data['normalized_target'] != null) {
          (groups[a.data['normalized_target']!] ??= []).add(a);
        }
      }
      return groups;
    }());

  List<Annotation> incoming(String chunk) => List.unmodifiable(_incoming[chunk] ?? const []);

  /// An exact admitted source/destination, to be opened as an editorial
  /// suggestion in a reading edition. Never use a guessed chapter or book.
  static ({String id, String ref})? place(
    Annotation evidence, {
    required bool destination,
    required String language,
  }) {
    if (!const {'wroot-evidence', 'wroot-index-source'}.contains(evidence.type) ||
        !const {'en', 'la'}.contains(language)) {
      return null;
    }
    final work = evidence.data[destination ? 'targetWork' : 'sourceWork'];
    final chunk = evidence.data[destination ? 'normalized_target' : 'chunk_id'];
    return work == null || chunk == null ? null : (id: '$work-$language', ref: chunk);
  }
}
