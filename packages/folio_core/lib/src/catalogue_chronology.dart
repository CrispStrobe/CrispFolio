import 'licence.dart';
import 'quran_witnesses.dart' show ahToCeYear;

/// The event itself, not the date of an edition or an unspecified life span.
enum HistoricalDateKind { birth, death, floruit }

enum HistoricalDateEra { bce, ce, bh, ah }

enum HistoricalDatePrecision { exactYear, approximate, range }

/// A stated historical year. Display numbering has no year zero. Internally,
/// CE uses astronomical numbering (0 = 1 BCE), but original labels are retained.
class HistoricalYear {
  HistoricalYear(this.year, this.era) {
    if (year < 1 || year > 100000) throw const FormatException('Invalid historical year');
  }

  final int year;
  final HistoricalDateEra era;

  /// Inclusive CE-year limits. For AH/BH use the existing approximate Hijri
  /// conversion, expanded by a year in each direction as a search tolerance for
  /// year-only arithmetic. This is not a guaranteed bound on an observed
  /// historical date or a calendar conversion of a specific day/month. BH 1 precedes AH 1 (no year zero).
  HistoricalDateBounds get ceBounds => switch (era) {
    HistoricalDateEra.ce => HistoricalDateBounds(earliest: year, latest: year),
    HistoricalDateEra.bce => HistoricalDateBounds(earliest: 1 - year, latest: 1 - year),
    HistoricalDateEra.ah || HistoricalDateEra.bh => _hijriBounds(),
  };

  HistoricalDateBounds _hijriBounds() {
    final approximate = ahToCeYear(era == HistoricalDateEra.ah ? year : 1 - year);
    return HistoricalDateBounds(earliest: approximate - 1, latest: approximate + 1);
  }

  Map<String, Object> toJson() => {'year': year, 'era': era.name};
  factory HistoricalYear.fromJson(Map<String, Object?> json) =>
      HistoricalYear(json['year'] as int, HistoricalDateEra.values.byName(json['era'] as String));
}

/// Inclusive chronological bounds in astronomical CE years. Null is an open
/// endpoint, not 0, and a wholly open query matches every known date.
class HistoricalDateBounds {
  HistoricalDateBounds({this.earliest, this.latest}) {
    if (earliest != null && latest != null && earliest! > latest!) {
      throw const FormatException('Historical date bounds are reversed');
    }
  }

  final int? earliest, latest;

  static HistoricalDateBounds fromYears({HistoricalYear? from, HistoricalYear? through}) {
    // Same-calendar year ordering is exact even when CE conversion overlaps.
    if (from != null && through != null) {
      final a = from.era, b = through.era;
      final oldA = a == HistoricalDateEra.bce || a == HistoricalDateEra.bh;
      final oldB = b == HistoricalDateEra.bce || b == HistoricalDateEra.bh;
      final solarA = a == HistoricalDateEra.ce || a == HistoricalDateEra.bce;
      final solarB = b == HistoricalDateEra.ce || b == HistoricalDateEra.bce;
      if (solarA == solarB) {
        final lower = oldA ? 1 - from.year : from.year;
        final upper = oldB ? 1 - through.year : through.year;
        if (lower > upper) throw const FormatException('Historical date bounds are reversed');
      }
    }
    return HistoricalDateBounds(
      earliest: from?.ceBounds.earliest,
      latest: through?.ceBounds.latest,
    );
  }

  bool overlaps(HistoricalDateBounds other) =>
      (latest == null || other.earliest == null || latest! >= other.earliest!) &&
      (earliest == null || other.latest == null || earliest! <= other.latest!);
}

/// One expressly sourced claim about a canonical author's date. No parser
/// turns a legacy floruit string, text date, or publisher date into a birth or
/// death claim. A circa date does not invent an unsupported uncertainty span:
/// its explicit original bounds and precision travel together.
class AuthorDateClaim {
  AuthorDateClaim({
    required this.authorId,
    required this.kind,
    required this.precision,
    required this.originalLabel,
    required this.source,
    required this.licence,
    this.from,
    this.through,
    this.sourceRevision = '',
  }) {
    if (!RegExp(r'^author:[a-z0-9][a-z0-9_-]*$').hasMatch(authorId) ||
        originalLabel.trim().isEmpty ||
        source.trim().isEmpty ||
        (from == null && through == null)) {
      throw const FormatException('Author date claims require a canonical ID, date and evidence');
    }
    if (precision == HistoricalDatePrecision.exactYear &&
        (from == null ||
            through == null ||
            from!.year != through!.year ||
            from!.era != through!.era)) {
      throw const FormatException('An exact year must have equal, explicit bounds');
    }
    bounds = HistoricalDateBounds.fromYears(from: from, through: through);
  }

  final String authorId, originalLabel, source, sourceRevision;
  final HistoricalDateKind kind;
  final HistoricalDatePrecision precision;
  final HistoricalYear? from, through;
  final Licence licence;

  late final HistoricalDateBounds bounds;

  Map<String, Object?> toJson() => {
    'authorId': authorId,
    'kind': kind.name,
    'precision': precision.name,
    'originalLabel': originalLabel,
    'source': source,
    'licence': licence.id,
    if (from != null) 'from': from!.toJson(),
    if (through != null) 'through': through!.toJson(),
    if (sourceRevision.isNotEmpty) 'sourceRevision': sourceRevision,
  };

  factory AuthorDateClaim.fromJson(Map<String, Object?> json) => AuthorDateClaim(
    authorId: json['authorId'] as String,
    kind: HistoricalDateKind.values.byName(json['kind'] as String),
    precision: HistoricalDatePrecision.values.byName(json['precision'] as String),
    originalLabel: json['originalLabel'] as String,
    source: json['source'] as String,
    sourceRevision: json['sourceRevision'] as String? ?? '',
    licence: Licence.parse(json['licence'] as String),
    from: json['from'] == null
        ? null
        : HistoricalYear.fromJson(json['from'] as Map<String, Object?>),
    through: json['through'] == null
        ? null
        : HistoricalYear.fromJson(json['through'] as Map<String, Object?>),
  );
}

enum HistoricalDateCoverage { any, known, unknown }

/// A calendar-independent author-date index. Conflicting claims remain visible
/// and matching uses any overlapping eligible claim of the chosen event kind.
class CatalogueChronologyIndex {
  CatalogueChronologyIndex(Iterable<AuthorDateClaim> claims, {required bool forStore}) {
    for (final claim in claims) {
      if (claim.licence.availableInCorpus(forStore: forStore)) {
        final key = (claim.authorId, claim.kind);
        (_claims[key] ??= []).add(claim);
        final earliest = claim.bounds.earliest;
        if (earliest != null && (_first[key] == null || earliest < _first[key]!)) {
          _first[key] = earliest;
        }
      }
    }
  }

  final _claims = <(String, HistoricalDateKind), List<AuthorDateClaim>>{};
  final _first = <(String, HistoricalDateKind), int>{};

  List<AuthorDateClaim> claimsFor(String authorId, HistoricalDateKind kind) =>
      List.unmodifiable(_claims[(authorId, kind)] ?? const <AuthorDateClaim>[]);

  bool matches(
    String authorId,
    HistoricalDateKind kind, {
    HistoricalDateBounds? range,
    HistoricalDateCoverage coverage = HistoricalDateCoverage.any,
  }) {
    final claims = claimsFor(authorId, kind);
    if (coverage == HistoricalDateCoverage.unknown) {
      if (range != null) throw ArgumentError('An unknown date has no chronological bounds');
      return claims.isEmpty;
    }
    if (claims.isEmpty) return coverage == HistoricalDateCoverage.any && range == null;
    return range == null || claims.any((claim) => claim.bounds.overlaps(range));
  }

  /// Sort by the earliest stated lower bound of this event. Authors without a
  /// lower bound belong at the end in both directions, with a stable ID tie-break.
  int compareAuthors(String a, String b, HistoricalDateKind kind, {bool descending = false}) {
    final x = _first[(a, kind)], y = _first[(b, kind)];
    if (x == null || y == null) {
      if (x == null && y != null) return 1;
      if (y == null && x != null) return -1;
      return a.compareTo(b);
    }
    final cmp = descending ? y.compareTo(x) : x.compareTo(y);
    return cmp == 0 ? a.compareTo(b) : cmp;
  }
}
