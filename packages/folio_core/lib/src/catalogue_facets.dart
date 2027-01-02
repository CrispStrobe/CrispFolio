import 'licence.dart';
import 'scholarly_identity.dart';

/// Independent research dimensions. A work can carry more than one tag.
enum CatalogueFacetDimension { subject, form, tradition, region }

/// The entity to which the evidence actually applies.
enum CatalogueFacetScope { author, work, edition }

enum CatalogueFacetCertainty { reviewed, provisional }

enum CatalogueFacetMatch { any, all }

/// Unknown is absence of evidence; none is an explicitly reviewed absence.
enum CatalogueFacetCoverage { unknown, none, tagged }

final _facetPath = RegExp(r'^[a-z0-9][a-z0-9_-]*(/[a-z0-9][a-z0-9_-]*)*$');

/// A source-backed classification. The path consists of stable, untranslated
/// identifiers (for example subject: philosophy/ethics); labels are optional
/// translations. A null path is an explicit statement of non-applicability,
/// not a missing or unprocessed record.
class CatalogueFacetClaim {
  CatalogueFacetClaim({
    required this.dimension,
    required this.scope,
    required this.targetId,
    required this.path,
    required this.source,
    required this.licence,
    this.sourceRevision = '',
    this.certainty = CatalogueFacetCertainty.reviewed,
    this.primary = false,
    Map<String, String> labels = const {},
  }) : labels = Map.unmodifiable(labels) {
    if (targetId.trim().isEmpty || source.trim().isEmpty) {
      throw const FormatException('Facet claims require a target and evidence');
    }
    if (path != null && !_facetPath.hasMatch(path!)) {
      throw const FormatException('Invalid catalogue facet path');
    }
    if (primary && (dimension != CatalogueFacetDimension.subject || path == null)) {
      throw const FormatException('Only a subject tag can be primary');
    }
  }

  final CatalogueFacetDimension dimension;
  final CatalogueFacetScope scope;
  final String targetId;
  final String? path;
  final String source, sourceRevision;

  /// Reuse terms of this classification data, separate from the text's licence.
  final Licence licence;
  final CatalogueFacetCertainty certainty;
  final bool primary;
  final Map<String, String> labels;

  Map<String, Object?> toJson() => {
    'dimension': dimension.name,
    'scope': scope.name,
    'targetId': targetId,
    'path': path,
    'source': source,
    if (sourceRevision.isNotEmpty) 'sourceRevision': sourceRevision,
    'licence': licence.id,
    if (certainty != CatalogueFacetCertainty.reviewed) 'certainty': certainty.name,
    if (primary) 'primary': true,
    if (labels.isNotEmpty) 'labels': labels,
  };

  factory CatalogueFacetClaim.fromJson(Map<String, Object?> json) {
    if (!json.containsKey('path')) {
      throw const FormatException('Facet claims must specify a tag or explicit absence');
    }
    return CatalogueFacetClaim(
      dimension: CatalogueFacetDimension.values.byName(json['dimension'] as String),
      scope: CatalogueFacetScope.values.byName(json['scope'] as String),
      targetId: json['targetId'] as String,
      path: json['path'] as String?,
      source: json['source'] as String,
      sourceRevision: json['sourceRevision'] as String? ?? '',
      licence: Licence.parse(json['licence'] as String),
      certainty: CatalogueFacetCertainty.values.byName(json['certainty'] as String? ?? 'reviewed'),
      primary: json['primary'] as bool? ?? false,
      labels: (json['labels'] as Map<String, Object?>?)?.cast<String, String>() ?? const {},
    );
  }
}

/// Resolves explicit assertions by stable scholarly ID, not text similarity
/// or guessed membership in a tradition. Author/work assertions are not
/// inherited from ambiguous or unattributed authors.
class CatalogueFacetIndex {
  CatalogueFacetIndex(Iterable<CatalogueFacetClaim> claims, {required bool forStore}) {
    for (final claim in claims) {
      if (!claim.licence.availableInCorpus(forStore: forStore)) continue;
      (_byTarget[(claim.scope, claim.targetId)] ??= []).add(claim);
    }
  }

  final _byTarget = <(CatalogueFacetScope, String), List<CatalogueFacetClaim>>{};

  List<CatalogueFacetClaim> claimsFor(ScholarlyIdentity identity) => [
    ...?_byTarget[(CatalogueFacetScope.edition, identity.editionId)],
    if (!identity.ambiguousAuthor && identity.canonicalAuthor.isNotEmpty) ...[
      ...?_byTarget[(CatalogueFacetScope.work, identity.workId)],
      ...?_byTarget[(CatalogueFacetScope.author, identity.authorId)],
    ],
  ];
}

Iterable<CatalogueFacetClaim> _eligible(
  Iterable<CatalogueFacetClaim> claims,
  CatalogueFacetDimension dimension,
  bool includeProvisional,
) => claims.where(
  (claim) =>
      claim.dimension == dimension &&
      (includeProvisional || claim.certainty == CatalogueFacetCertainty.reviewed),
);

CatalogueFacetCoverage _coverage(Iterable<CatalogueFacetClaim> claims) {
  if (claims.any((claim) => claim.path != null)) return CatalogueFacetCoverage.tagged;
  if (claims.isNotEmpty) return CatalogueFacetCoverage.none;
  return CatalogueFacetCoverage.unknown;
}

/// An independent filter for one dimension. Parent selections include their
/// descendants, but do not match siblings with a similar string prefix.
/// A provisional assertion participates only when explicitly requested.
class CatalogueFacetSelection {
  CatalogueFacetSelection({
    required this.dimension,
    Iterable<String> paths = const [],
    this.mode = CatalogueFacetMatch.any,
    this.coverage,
    this.includeProvisional = false,
  }) : paths = Set.unmodifiable(paths) {
    if (this.paths.any((path) => !_facetPath.hasMatch(path))) {
      throw const FormatException('Invalid catalogue facet selection');
    }
    if (coverage != null && this.paths.isNotEmpty) {
      throw const FormatException('Select tags or a coverage state, not both');
    }
  }

  final CatalogueFacetDimension dimension;
  final Set<String> paths;
  final CatalogueFacetMatch mode;
  final CatalogueFacetCoverage? coverage;
  final bool includeProvisional;

  bool matches(Iterable<CatalogueFacetClaim> claims) {
    final eligible = _eligible(claims, dimension, includeProvisional);
    if (coverage != null) return _coverage(eligible) == coverage;
    if (paths.isEmpty) return true;
    final tags = eligible.map((claim) => claim.path).whereType<String>().toSet();
    bool has(String path) => tags.any((tag) => tag == path || tag.startsWith('$path/'));
    return mode == CatalogueFacetMatch.all ? paths.every(has) : paths.any(has);
  }
}

/// AND across independent dimensions; each dimension controls its own any/all.
bool matchesCatalogueFacets(
  Iterable<CatalogueFacetClaim> claims,
  Iterable<CatalogueFacetSelection> selections,
) => selections.every((selection) => selection.matches(claims));

class CatalogueFacetCounts {
  CatalogueFacetCounts(Map<String, int> tags, {required this.unknown, required this.none})
    : tags = Map.unmodifiable(tags);

  /// Counts include all ancestors; each input edition counts once per path.
  final Map<String, int> tags;
  final int unknown, none;
}

/// Counts classifications on a caller's already-filtered, eligible edition
/// rows. Duplicated claims on a row do not inflate totals. Positive assertions
/// take precedence over explicit absence for coverage, but neither is erased.
CatalogueFacetCounts countCatalogueFacets(
  Iterable<Iterable<CatalogueFacetClaim>> rows,
  CatalogueFacetDimension dimension, {
  bool includeProvisional = false,
}) {
  final counts = <String, int>{};
  var unknown = 0, none = 0;
  for (final row in rows) {
    final claims = _eligible(row, dimension, includeProvisional);
    switch (_coverage(claims)) {
      case CatalogueFacetCoverage.unknown:
        unknown++;
      case CatalogueFacetCoverage.none:
        none++;
      case CatalogueFacetCoverage.tagged:
        final paths = <String>{};
        for (final claim in claims) {
          var path = claim.path;
          while (path != null) {
            paths.add(path);
            final split = path.lastIndexOf('/');
            path = split < 0 ? null : path.substring(0, split);
          }
        }
        for (final path in paths) {
          counts.update(path, (n) => n + 1, ifAbsent: () => 1);
        }
    }
  }
  return CatalogueFacetCounts(counts, unknown: unknown, none: none);
}
