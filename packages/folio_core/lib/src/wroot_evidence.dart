import 'fold.dart';
import 'pack.dart';

bool isWrootReading(PackInfo info) =>
    info.id.startsWith('wroot-bonaventure.bon-') &&
    (info.id.endsWith('-la') || info.id.endsWith('-en'));

/// Wroot's pinned paired editions have the same editorial chunk addresses.
bool sharesWrootChunks(PackInfo a, PackInfo b) =>
    isWrootReading(a) &&
    isWrootReading(b) &&
    a.references == b.references &&
    a.revision != null &&
    a.revision == b.revision &&
    a.id.substring(0, a.id.length - 3) == b.id.substring(0, b.id.length - 3);

typedef WrootSearchResult = ({int total, List<Annotation> rows});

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

  /// Search the raw source ledger, not the reading text. The filters are
  /// conjunctive; author/work filters use only structured authority fields.
  /// Follow source ordering and cap the number of retained result rows.
  WrootSearchResult search({
    String query = '',
    String author = '',
    String work = '',
    String? table,
    int offset = 0,
    int limit = 50,
  }) => _searchSteps(query, author, work, table, offset, limit).last!;

  /// Yield during a full scan on the UI isolate; no second 42 MB pack copy.
  Future<WrootSearchResult> searchAsync({
    String query = '',
    String author = '',
    String work = '',
    String? table,
    int offset = 0,
    int limit = 50,
  }) async {
    for (final result in _searchSteps(query, author, work, table, offset, limit)) {
      if (result != null) return result;
      await Future<void>.delayed(Duration.zero);
    }
    return (total: 0, rows: const <Annotation>[]);
  }

  Iterable<WrootSearchResult?> _searchSteps(
    String query,
    String author,
    String work,
    String? table,
    int offset,
    int limit,
  ) sync* {
    String normalized(String text) => fold(text, 'mul').replaceAll(RegExp(r'\s+'), ' ').trim();
    final terms = normalized(query).split(' ').where((s) => s.isNotEmpty).toList();
    final authorFilter = normalized(author), workFilter = normalized(work);
    final start = offset < 0 ? 0 : offset, count = limit.clamp(1, 100);
    final rows = <Annotation>[];
    var total = 0, scanned = 0;
    for (final a in pack.annotations) {
      if (++scanned % 512 == 0) yield null;
      if (a.type != 'wroot-evidence') continue;
      final data = a.data;
      if (table != null && data['table'] != table) continue;
      if (authorFilter.isNotEmpty && !normalized(data['author'] ?? '').contains(authorFilter)) {
        continue;
      }
      if (workFilter.isNotEmpty && !normalized(data['work'] ?? '').contains(workFilter)) continue;
      if (terms.isNotEmpty) {
        final haystack = normalized(
          [
            for (final key in const [
              'raw_text',
              'raw',
              'normalized_target',
              'author',
              'work',
              'locus',
              'locus_key',
              'class',
              'resolution',
              'chunk_id',
              'volume',
              'note',
              'anchor_label',
              'section',
              'confidence',
            ])
              ?data[key],
          ].join(' '),
        );
        if (!terms.every(haystack.contains)) continue;
      }
      if (total >= start && rows.length < count) rows.add(a);
      total++;
    }
    yield (total: total, rows: List.unmodifiable(rows));
  }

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
