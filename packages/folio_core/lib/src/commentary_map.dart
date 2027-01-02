import 'dart:convert';

import 'fold.dart';
import 'pack.dart';

/// Current schema version for declarative `.commentary-map.json(.gz)` datasets.
const int commentaryMapSchemaVersion = 1;

final _validCommentaryMapId = RegExp(r'^[a-z0-9][a-z0-9._-]{0,127}$');

/// Whether [id] is a safe, portable commentary-map identifier (path-safe on all
/// filesystems and URL-safe for dataset hosting).
bool isValidCommentaryMapId(String id) => _validCommentaryMapId.hasMatch(id) && !id.contains('..');

/// Role of an edition inside a [CommentaryMapDocument].
enum CommentaryEditionRole {
  base('base', 'Base text'),
  commentary('commentary', 'Commentary'),
  supercommentary('supercommentary', 'Supercommentary'),
  epitome('epitome', 'Epitome / paraphrase'),
  translation('translation', 'Translation'),
  gloss('gloss', 'Gloss / scholia');

  const CommentaryEditionRole(this.wireName, this.label);

  final String wireName;
  final String label;

  static CommentaryEditionRole parse(String raw) {
    final norm = raw.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    for (final v in values) {
      if (v.wireName == norm || v.name.toLowerCase() == norm) return v;
    }
    return switch (norm) {
      'source' || 'root' || 'primary' => base,
      'super_commentary' || 'hashiya' || 'glosses' => supercommentary,
      'summary' || 'paraphrase' || 'short_commentary' => epitome,
      'scholia' => gloss,
      _ => commentary,
    };
  }
}

/// Explicit review state for any candidate link in a [CommentaryMapDocument].
enum CommentaryLinkReviewStatus {
  /// Default state for unreviewed structural/positional candidates.
  unreviewedCandidate('unreviewed_candidate', 'Unreviewed candidate'),

  /// Independently verified by a human reviewer (incipits/boundaries checked).
  verified('verified', 'Human-reviewed (verified)'),

  /// Flagged by a reviewer as mismatched, doubtful, or needing further collation.
  disputed('disputed', 'Disputed (needs review)'),

  /// Verified against a shifted unit/segment reference rather than the positional slot.
  shifted('shifted', 'Human-reviewed (shifted ref)'),

  /// Confirmed absent in this commentary edition/witness.
  absent('absent', 'Confirmed absent');

  const CommentaryLinkReviewStatus(this.wireName, this.label);

  final String wireName;
  final String label;

  bool get isReviewed => this != unreviewedCandidate;

  static CommentaryLinkReviewStatus parse(String raw) {
    final norm = raw.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    for (final v in values) {
      if (v.wireName == norm || v.name.toLowerCase() == norm) return v;
    }
    return switch (norm) {
      'unreviewed' || 'candidate' || 'positional' => unreviewedCandidate,
      'confirmed' || 'ok' || 'approved' => verified,
      'conflict' || 'rejected' || 'uncertain' => disputed,
      'gap' || 'missing' => absent,
      _ => unreviewedCandidate,
    };
  }
}

/// Metadata & pinned provenance for one edition participating in a
/// [CommentaryMapDocument] (base text, commentary, supercommentary, epitome,
/// gloss, or translation).
class CommentaryMapEdition {
  const CommentaryMapEdition({
    required this.key,
    required this.packId,
    this.author = '',
    this.title = '',
    this.nativeTitle = '',
    this.language = '',
    this.canonicalWorkId = '',
    this.role = CommentaryEditionRole.commentary,
    this.revision = '',
    this.path = '',
    this.sha256 = '',
    this.licence = '',
    this.aliases = const [],
    this.groupSlots = const [],
    this.groupPopulated = const [],
  });

  final String key;
  final String packId;
  final String author;
  final String title;
  final String nativeTitle;
  final String language;
  final String canonicalWorkId;
  final CommentaryEditionRole role;
  final String revision;
  final String path;
  final String sha256;
  final String licence;
  final List<String> aliases;
  final List<int> groupSlots;
  final List<int> groupPopulated;

  String get displayName => author.isNotEmpty ? author : (title.isNotEmpty ? title : key);

  String get displayLabel => title.isNotEmpty
      ? (author.isNotEmpty && !title.toLowerCase().contains(author.toLowerCase())
            ? '$author — $title'
            : title)
      : displayName;

  bool get isBase => role == CommentaryEditionRole.base;

  Map<String, Object?> toJson() => {
    'key': key,
    'pack_id': packId,
    if (author.isNotEmpty) 'author': author,
    if (title.isNotEmpty) 'title': title,
    if (nativeTitle.isNotEmpty) 'native_title': nativeTitle,
    if (language.isNotEmpty) 'language': language,
    if (canonicalWorkId.isNotEmpty) 'canonical_work_id': canonicalWorkId,
    'role': role.wireName,
    if (revision.isNotEmpty) 'revision': revision,
    if (path.isNotEmpty) 'path': path,
    if (sha256.isNotEmpty) 'sha256': sha256,
    if (licence.isNotEmpty) 'licence': licence,
    if (aliases.isNotEmpty) 'aliases': aliases,
    if (groupSlots.isNotEmpty) 'slots': groupSlots,
    if (groupPopulated.isNotEmpty) 'populated': groupPopulated,
  };

  factory CommentaryMapEdition.fromJson(
    Map<String, Object?> j, {
    String? fallbackKey,
    CommentaryEditionRole? fallbackRole,
  }) {
    final key = '${j['key'] ?? fallbackKey ?? ''}'.trim();
    if (key.isEmpty) {
      throw const FormatException('CommentaryMapEdition requires a non-empty "key".');
    }
    final packId = '${j['pack_id'] ?? j['id'] ?? ''}'.trim();
    final roleRaw = j['role']?.toString() ?? '';
    final role = roleRaw.isNotEmpty
        ? CommentaryEditionRole.parse(roleRaw)
        : (fallbackRole ?? CommentaryEditionRole.commentary);
    return CommentaryMapEdition(
      key: key,
      packId: packId,
      author: '${j['author'] ?? ''}'.trim(),
      title: '${j['title'] ?? ''}'.trim(),
      nativeTitle: '${j['native_title'] ?? j['nativeTitle'] ?? ''}'.trim(),
      language: '${j['language'] ?? j['lang'] ?? ''}'.trim(),
      canonicalWorkId: '${j['canonical_work_id'] ?? j['work_id'] ?? ''}'.trim(),
      role: role,
      revision: '${j['revision'] ?? ''}'.trim(),
      path: '${j['path'] ?? ''}'.trim(),
      sha256: '${j['sha256'] ?? ''}'.trim(),
      licence: '${j['licence'] ?? j['license'] ?? ''}'.trim(),
      aliases: _stringList(j['aliases']),
      groupSlots: _intList(j['slots'] ?? j['group_slots']),
      groupPopulated: _intList(j['populated'] ?? j['group_populated']),
    );
  }
}

/// One canonical structural unit (chapter, Bekker page, Stephanus section,
/// distinction/question, *maqāla*, *sūra*/*āya*, etc.) mapping edition keys to
/// their candidate references. Absent keys represent explicit export gaps.
class CommentaryMapUnit {
  const CommentaryMapUnit({
    required this.id,
    required this.label,
    required this.refs,
    this.group = '',
    this.number,
    this.aliases = const [],
    this.notes = const {},
  });

  final String id;
  final String group;
  final int? number;
  final String label;
  final List<String> aliases;
  final Map<String, String> refs;
  final Map<String, String> notes;

  String? refFor(String editionKey) => refs[editionKey];

  List<String> missingEditions(Iterable<String> editionKeys) => [
    for (final k in editionKeys)
      if (!refs.containsKey(k) || refs[k]!.trim().isEmpty) k,
  ];

  Map<String, Object?> toJson() => {
    'id': id,
    if (group.isNotEmpty) 'group': group,
    if (number != null) 'number': number,
    'label': label,
    if (aliases.isNotEmpty) 'aliases': aliases,
    'refs': refs,
    if (notes.isNotEmpty) 'notes': notes,
  };

  factory CommentaryMapUnit.fromJson(
    Map<String, Object?> j, {
    required String baseKey,
    required int index,
  }) {
    final refs = <String, String>{};
    if (j['refs'] is Map) {
      for (final entry in (j['refs'] as Map).entries) {
        final v = '${entry.value ?? ''}'.trim();
        if (v.isNotEmpty) refs['${entry.key}'.trim()] = v;
      }
    } else {
      // Legacy compact row (such as docs/guide-chapters.json): keys map directly to refs.
      const reserved = {'id', 'group', 'number', 'label', 'aliases', 'notes', 'refs'};
      for (final entry in j.entries) {
        if (reserved.contains(entry.key)) continue;
        final v = '${entry.value ?? ''}'.trim();
        if (v.isNotEmpty) refs[entry.key.trim()] = v;
      }
    }
    final baseRef = refs[baseKey] ?? (refs.isNotEmpty ? refs.values.first : '');
    final inferred = _inferUnitMeta(baseRef, index);
    final id = '${j['id'] ?? ''}'.trim().isNotEmpty
        ? '${j['id']}'.trim()
        : (baseRef.isNotEmpty ? baseRef : 'unit-${index + 1}');
    final group = '${j['group'] ?? ''}'.trim().isNotEmpty ? '${j['group']}'.trim() : inferred.$1;
    final number = j['number'] is int ? j['number'] as int : inferred.$2;
    final label = '${j['label'] ?? ''}'.trim().isNotEmpty ? '${j['label']}'.trim() : inferred.$3;

    final notes = <String, String>{};
    if (j['notes'] is Map) {
      for (final entry in (j['notes'] as Map).entries) {
        final v = '${entry.value ?? ''}'.trim();
        if (v.isNotEmpty) notes['${entry.key}'.trim()] = v;
      }
    }

    return CommentaryMapUnit(
      id: id,
      group: group,
      number: number,
      label: label,
      aliases: _stringList(j['aliases']),
      refs: Map.unmodifiable(refs),
      notes: Map.unmodifiable(notes),
    );
  }
}

/// Optional human review record layered on top of a [CommentaryMapDocument]
/// candidate link without mutating the pinned dataset file.
class CommentaryLinkReviewRecord {
  const CommentaryLinkReviewRecord({
    required this.unitId,
    required this.editionKey,
    required this.status,
    this.candidateRef,
    this.reviewedRef,
    this.reviewer = '',
    this.note = '',
    this.incipitEvidence = '',
    this.reviewedAt = '',
  });

  final String unitId;
  final String editionKey;
  final CommentaryLinkReviewStatus status;
  final String? candidateRef;
  final String? reviewedRef;
  final String reviewer;
  final String note;
  final String incipitEvidence;
  final String reviewedAt;

  String get compositeKey => '${_normKey(unitId)}|${_normKey(editionKey)}';

  Map<String, Object?> toJson() => {
    'unit_id': unitId,
    'edition_key': editionKey,
    'status': status.wireName,
    if (candidateRef != null) 'candidate_ref': candidateRef,
    if (reviewedRef != null && reviewedRef!.isNotEmpty) 'reviewed_ref': reviewedRef,
    if (reviewer.isNotEmpty) 'reviewer': reviewer,
    if (note.isNotEmpty) 'note': note,
    if (incipitEvidence.isNotEmpty) 'incipit_evidence': incipitEvidence,
    if (reviewedAt.isNotEmpty) 'reviewed_at': reviewedAt,
  };
}

/// One directed link (or explicit export gap) between the queried edition and a
/// target edition at a canonical unit of a [CommentaryMapDocument].
class CommentaryCandidateLink {
  const CommentaryCandidateLink({
    required this.unitId,
    required this.unitLabel,
    required this.group,
    required this.sourceKey,
    required this.sourcePackId,
    required this.sourceRef,
    required this.targetKey,
    required this.targetPackId,
    required this.targetAuthor,
    required this.targetTitle,
    required this.targetRole,
    required this.targetRef,
    required this.direction,
    required this.isGap,
    this.gapNotice,
    required this.reviewStatus,
    this.reviewedRef,
    this.reviewer = '',
    this.reviewNote = '',
    this.incipitEvidence = '',
    this.sourceIncipit,
    this.targetIncipit,
    this.lexicalOverlapTokens = const [],
    this.lexicalOverlapRatio,
    this.packInstalled = false,
  });

  final String unitId;
  final String unitLabel;
  final String group;
  final String sourceKey;
  final String sourcePackId;
  final String? sourceRef;
  final String targetKey;
  final String targetPackId;
  final String targetAuthor;
  final String targetTitle;
  final CommentaryEditionRole targetRole;
  final String? targetRef;

  /// `'base_to_commentary'`, `'commentary_to_base'`, or `'edition_to_sibling'`.
  final String direction;
  final bool isGap;
  final String? gapNotice;
  final CommentaryLinkReviewStatus reviewStatus;
  final String? reviewedRef;
  final String reviewer;
  final String reviewNote;
  final String incipitEvidence;
  final String? sourceIncipit;
  final String? targetIncipit;
  final List<String> lexicalOverlapTokens;
  final double? lexicalOverlapRatio;
  final bool packInstalled;

  String get reviewLabel => isGap
      ? (reviewStatus == CommentaryLinkReviewStatus.absent
            ? reviewStatus.label
            : 'Export gap (unreviewed)')
      : reviewStatus.label;

  Map<String, Object?> toJson() => {
    'unit_id': unitId,
    'unit_label': unitLabel,
    if (group.isNotEmpty) 'group': group,
    'source_key': sourceKey,
    'source_pack_id': sourcePackId,
    'source_ref': sourceRef,
    'target_key': targetKey,
    'target_pack_id': targetPackId,
    'target_author': targetAuthor,
    'target_title': targetTitle,
    'target_role': targetRole.wireName,
    'target_ref': targetRef,
    'direction': direction,
    'is_gap': isGap,
    if (gapNotice != null) 'gap_notice': gapNotice,
    'review_status': reviewStatus.wireName,
    'review_label': reviewLabel,
    'is_reviewed': reviewStatus.isReviewed,
    if (reviewedRef != null && reviewedRef!.isNotEmpty) 'reviewed_ref': reviewedRef,
    if (reviewer.isNotEmpty) 'reviewer': reviewer,
    if (reviewNote.isNotEmpty) 'review_note': reviewNote,
    if (incipitEvidence.isNotEmpty) 'incipit_evidence': incipitEvidence,
    'pack_installed': packInstalled,
    if (sourceIncipit != null) 'source_incipit': sourceIncipit,
    if (targetIncipit != null) 'target_incipit': targetIncipit,
    if (lexicalOverlapTokens.isNotEmpty) 'lexical_overlap_tokens': lexicalOverlapTokens,
    if (lexicalOverlapRatio != null)
      'lexical_overlap_ratio': double.parse(lexicalOverlapRatio!.toStringAsFixed(4)),
  };
}

/// Bidirectional resolution result for one structural unit in a
/// [CommentaryMapDocument], queried from any participating edition.
class CommentaryUnitResolution {
  const CommentaryUnitResolution({
    required this.mapId,
    required this.mapTitle,
    required this.queryRef,
    required this.fromEdition,
    required this.unit,
    required this.baseRef,
    required this.sourceRef,
    required this.sourceHasGap,
    this.sourceGapNotice,
    required this.links,
    required this.basis,
    required this.disclosure,
  });

  final String mapId;
  final String mapTitle;
  final String queryRef;
  final CommentaryMapEdition fromEdition;
  final CommentaryMapUnit unit;
  final String? baseRef;
  final String? sourceRef;
  final bool sourceHasGap;
  final String? sourceGapNotice;
  final List<CommentaryCandidateLink> links;
  final String basis;
  final String disclosure;

  int get populatedCount => links.where((l) => !l.isGap).length;
  int get gapCount => links.where((l) => l.isGap).length;
  int get reviewedCount => links.where((l) => !l.isGap && l.reviewStatus.isReviewed).length;
  int get unreviewedCount => links.where((l) => !l.isGap && !l.reviewStatus.isReviewed).length;

  Map<String, Object?> toJson() => {
    'map_id': mapId,
    'map_title': mapTitle,
    'query_ref': queryRef,
    'from_key': fromEdition.key,
    'from_pack_id': fromEdition.packId,
    'from_title': fromEdition.displayLabel,
    'from_role': fromEdition.role.wireName,
    'unit_id': unit.id,
    'unit_label': unit.label,
    if (unit.group.isNotEmpty) 'group': unit.group,
    if (baseRef != null) 'base_ref': baseRef,
    'source_ref': sourceRef,
    'source_has_gap': sourceHasGap,
    if (sourceGapNotice != null) 'source_gap_notice': sourceGapNotice,
    'basis': basis,
    'disclosure': disclosure,
    'populated_count': populatedCount,
    'gap_count': gapCount,
    'reviewed_count': reviewedCount,
    'unreviewed_count': unreviewedCount,
    'links': [for (final l in links) l.toJson()],
  };

  String toTsv() {
    final b = StringBuffer()
      ..writeln(
        [
          'map_id',
          'group',
          'unit_id',
          'unit_label',
          'direction',
          'source_key',
          'source_ref',
          'target_key',
          'target_role',
          'target_pack_id',
          'target_ref',
          'is_gap',
          'review_status',
          'review_label',
          'reviewed_ref',
          'reviewer',
          'overlap_tokens',
          'note',
        ].join('\t'),
      );
    for (final l in links) {
      b.writeln(
        [
          _tsvCell(mapId),
          _tsvCell(l.group),
          _tsvCell(l.unitId),
          _tsvCell(l.unitLabel),
          _tsvCell(l.direction),
          _tsvCell(l.sourceKey),
          _tsvCell(l.sourceRef ?? ''),
          _tsvCell(l.targetKey),
          _tsvCell(l.targetRole.wireName),
          _tsvCell(l.targetPackId),
          _tsvCell(l.targetRef ?? ''),
          l.isGap ? 'yes' : 'no',
          _tsvCell(l.reviewStatus.wireName),
          _tsvCell(l.reviewLabel),
          _tsvCell(l.reviewedRef ?? ''),
          _tsvCell(l.reviewer),
          _tsvCell(l.lexicalOverlapTokens.join('; ')),
          _tsvCell(l.reviewNote.isNotEmpty ? l.reviewNote : (l.gapNotice ?? '')),
        ].join('\t'),
      );
    }
    return b.toString();
  }

  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# $mapTitle — ${unit.label} (`${fromEdition.key}`)')
      ..writeln()
      ..writeln('> **Evidence notice:** $disclosure')
      ..writeln()
      ..writeln('- **Map ID:** `$mapId`')
      ..writeln('- **Queried edition:** ${fromEdition.displayLabel} (`${fromEdition.packId}`)')
      ..writeln('- **Canonical unit:** `${unit.id}` (${unit.label})')
      ..writeln(
        sourceHasGap
            ? '- **Queried edition status:** **Gap** — $sourceGapNotice'
            : '- **Queried edition ref:** `$sourceRef`',
      )
      ..writeln(
        '- **Targets:** $populatedCount populated ($reviewedCount reviewed, $unreviewedCount unreviewed), $gapCount gaps',
      )
      ..writeln()
      ..writeln(
        '| Direction | Target | Role | Pack ID | Candidate Ref | Status | Notes / Evidence |',
      )
      ..writeln('|---|---|---|---|---|---|---|');
    for (final l in links) {
      final refCell = l.isGap ? '*(gap)*' : '`${l.targetRef}`';
      final noteParts = <String>[
        if (l.gapNotice != null) l.gapNotice!,
        if (l.reviewNote.isNotEmpty) l.reviewNote,
        if (l.lexicalOverlapTokens.isNotEmpty)
          'Heuristic lexical overlap (${l.lexicalOverlapTokens.length}): '
              '${l.lexicalOverlapTokens.take(5).join(", ")}',
      ];
      b.writeln(
        '| `${l.direction}` | ${_mdCell(l.targetAuthor.isNotEmpty ? l.targetAuthor : l.targetKey)} (`${l.targetKey}`) | '
        '`${l.targetRole.wireName}` | `${l.targetPackId}` | $refCell | ${l.reviewLabel} | '
        '${_mdCell(noteParts.join("; "))} |',
      );
    }
    return b.toString();
  }
}

/// Per-edition coverage and gap breakdown across a [CommentaryMapDocument].
class CommentaryEditionCoverage {
  const CommentaryEditionCoverage({
    required this.edition,
    required this.groupPopulated,
    required this.groupTotals,
    required this.totalPopulated,
    required this.totalUnits,
    required this.gapUnitLabels,
    required this.reviewedCount,
    required this.unreviewedCount,
  });

  final CommentaryMapEdition edition;
  final Map<String, int> groupPopulated;
  final Map<String, int> groupTotals;
  final int totalPopulated;
  final int totalUnits;
  final List<String> gapUnitLabels;
  final int reviewedCount;
  final int unreviewedCount;

  int get totalGaps => totalUnits - totalPopulated;

  Map<String, Object?> toJson() => {
    ...edition.toJson(),
    'filtered_group_populated': groupPopulated,
    'filtered_group_totals': groupTotals,
    'filtered_populated': totalPopulated,
    'filtered_total_units': totalUnits,
    'filtered_gaps': totalGaps,
    'reviewed_count': reviewedCount,
    'unreviewed_count': unreviewedCount,
    'gap_units': gapUnitLabels,
  };
}

/// Full or group-filtered coverage, gap, and review-status report for any
/// [CommentaryMapDocument].
class CommentaryCoverageReport {
  const CommentaryCoverageReport({
    required this.mapId,
    required this.mapTitle,
    required this.baseKey,
    required this.basis,
    required this.disclosure,
    required this.groupFilter,
    required this.gapsOnly,
    required this.groups,
    required this.totalUnits,
    required this.totalCandidateLinks,
    required this.totalGaps,
    required this.reviewedLinks,
    required this.unreviewedLinks,
    required this.editions,
    required this.units,
  });

  final String mapId;
  final String mapTitle;
  final String baseKey;
  final String basis;
  final String disclosure;
  final String? groupFilter;
  final bool gapsOnly;
  final List<String> groups;
  final int totalUnits;
  final int totalCandidateLinks;
  final int totalGaps;
  final int reviewedLinks;
  final int unreviewedLinks;
  final List<CommentaryEditionCoverage> editions;
  final List<CommentaryMapUnit> units;

  Map<String, Object?> toJson() => {
    'map_id': mapId,
    'map_title': mapTitle,
    'base_key': baseKey,
    'basis': basis,
    'disclosure': disclosure,
    if (groupFilter != null && groupFilter!.isNotEmpty) 'group_filter': groupFilter,
    'gaps_only': gapsOnly,
    'groups': groups,
    'total_units': totalUnits,
    'total_candidate_links': totalCandidateLinks,
    'total_gaps': totalGaps,
    'reviewed_links': reviewedLinks,
    'unreviewed_links': unreviewedLinks,
    'editions': [for (final e in editions) e.toJson()],
    'units': [
      for (final u in units)
        {
          'id': u.id,
          if (u.group.isNotEmpty) 'group': u.group,
          if (u.number != null) 'number': u.number,
          'label': u.label,
          'refs': u.refs,
          'missing_editions': u.missingEditions([
            for (final e in editions)
              if (e.edition.key != baseKey) e.edition.key,
          ]),
        },
    ],
  };

  String toTsv() {
    final edKeys = [for (final e in editions) e.edition.key];
    final nonBaseKeys = [
      for (final k in edKeys)
        if (k != baseKey) k,
    ];
    final b = StringBuffer()
      ..writeln(
        [
          'group',
          'unit_id',
          'unit_label',
          ...edKeys,
          'gap_count',
          'missing_editions',
          'default_status',
        ].join('\t'),
      );
    for (final u in units) {
      final missing = u.missingEditions(nonBaseKeys);
      b.writeln(
        [
          _tsvCell(u.group),
          _tsvCell(u.id),
          _tsvCell(u.label),
          for (final k in edKeys) _tsvCell(u.refs[k] ?? '(gap)'),
          '${missing.length}',
          _tsvCell(missing.join(',')),
          'unreviewed_candidate',
        ].join('\t'),
      );
    }
    return b.toString();
  }

  String toMarkdown() {
    final scope = (groupFilter == null || groupFilter!.isEmpty) ? 'All groups' : groupFilter!;
    final b = StringBuffer()
      ..writeln('# $mapTitle — Bidirectional Coverage ($scope)')
      ..writeln()
      ..writeln('> **Evidence notice:** $disclosure')
      ..writeln()
      ..writeln(
        '- **Map ID:** `$mapId` · **Units shown:** ${units.length} (total in scope: $totalUnits) · '
        '**Candidate links:** $totalCandidateLinks ($reviewedLinks reviewed, $unreviewedLinks unreviewed) · '
        '**Export gaps:** $totalGaps',
      )
      ..writeln();

    final headers = ['Edition', 'Role', 'Pack ID', ...groups, 'Populated', 'Gaps', 'SHA-256'];
    b
      ..writeln('| ${headers.join(' | ')} |')
      ..writeln('|${List.filled(headers.length, '---').join('|')}|');
    for (final e in editions) {
      final sha = e.edition.sha256.length >= 12
          ? '`${e.edition.sha256.substring(0, 12)}`'
          : (e.edition.sha256.isEmpty ? '—' : '`${e.edition.sha256}`');
      final gCells = [
        for (final g in groups) '${e.groupPopulated[g] ?? 0}/${e.groupTotals[g] ?? 0}',
      ];
      b.writeln(
        '| ${_mdCell(e.edition.displayName)} (`${e.edition.key}`) | `${e.edition.role.wireName}` | '
        '`${e.edition.packId}` | ${gCells.join(' | ')} | ${e.totalPopulated} | ${e.totalGaps} | $sha |',
      );
    }
    if (gapsOnly && units.isNotEmpty) {
      final nonBaseKeys = [
        for (final e in editions)
          if (e.edition.key != baseKey) e.edition.key,
      ];
      b
        ..writeln()
        ..writeln('## Units with Export Gaps (${units.length})')
        ..writeln()
        ..writeln('| Unit | Populated | Missing (Export Gaps) |')
        ..writeln('|---|---|---|');
      for (final u in units) {
        final missing = u.missingEditions(nonBaseKeys);
        final pop = nonBaseKeys.length - missing.length;
        b.writeln(
          '| `${u.id}` (${u.label}) | $pop/${nonBaseKeys.length} | ${missing.join(", ")} |',
        );
      }
    }
    return b.toString();
  }
}

/// Universal, data-driven bidirectional commentary map loaded from any
/// declarative `.commentary-map.json(.gz)` (or legacy chapter-index JSON such
/// as `docs/guide-chapters.json`). Contains zero work-specific hardcoding.
class CommentaryMapDocument {
  const CommentaryMapDocument({
    this.version = commentaryMapSchemaVersion,
    required this.id,
    required this.title,
    required this.baseKey,
    this.baseWorkId = '',
    required this.basis,
    required this.disclosure,
    this.licence = '',
    required this.editions,
    required this.units,
  });

  final int version;
  final String id;
  final String title;
  final String baseKey;
  final String baseWorkId;
  final String basis;
  final String disclosure;
  final String licence;
  final List<CommentaryMapEdition> editions;
  final List<CommentaryMapUnit> units;

  List<String> get editionKeys => [for (final e in editions) e.key];

  List<String> get commentaryKeys => [
    for (final e in editions)
      if (e.key != baseKey) e.key,
  ];

  List<String> get groups {
    final seen = <String>{};
    final out = <String>[];
    for (final u in units) {
      final g = u.group.isEmpty ? 'All' : u.group;
      if (seen.add(g)) out.add(g);
    }
    return out;
  }

  /// Whether this map references [packId] or [workId] in any participating edition.
  bool matchesWork({String? packId, String? workId, Iterable<String> packIds = const []}) {
    final normWork = workId?.trim().toLowerCase() ?? '';
    if (normWork.isNotEmpty && baseWorkId.toLowerCase() == normWork) return true;
    final packSet = <String>{
      if (packId != null && packId.trim().isNotEmpty) packId.trim().toLowerCase(),
      for (final p in packIds)
        if (p.trim().isNotEmpty) p.trim().toLowerCase(),
    };
    for (final e in editions) {
      if (normWork.isNotEmpty && e.canonicalWorkId.toLowerCase() == normWork) return true;
      if (e.packId.isNotEmpty && packSet.contains(e.packId.toLowerCase())) return true;
    }
    return false;
  }

  /// Return the edition key matching [packId] or [workId], or null.
  String? editionKeyForWork({String? packId, String? workId, Iterable<String> packIds = const []}) {
    final packSet = <String>{
      if (packId != null && packId.trim().isNotEmpty) packId.trim().toLowerCase(),
      for (final p in packIds)
        if (p.trim().isNotEmpty) p.trim().toLowerCase(),
    };
    for (final e in editions) {
      if (e.packId.isNotEmpty && packSet.contains(e.packId.toLowerCase())) return e.key;
    }
    final normWork = workId?.trim().toLowerCase() ?? '';
    if (normWork.isNotEmpty) {
      for (final e in editions) {
        if (e.canonicalWorkId.toLowerCase() == normWork) return e.key;
      }
      if (baseWorkId.toLowerCase() == normWork) return baseKey;
    }
    return null;
  }

  /// Look up a participating edition by exact key, pack ID, canonical work ID,
  /// declared alias, or unambiguous author/title match.
  CommentaryMapEdition? editionFor(String raw) {
    final q = raw.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final e in editions) {
      if (e.key.toLowerCase() == q ||
          (e.packId.isNotEmpty && e.packId.toLowerCase() == q) ||
          (e.canonicalWorkId.isNotEmpty && e.canonicalWorkId.toLowerCase() == q)) {
        return e;
      }
    }
    for (final e in editions) {
      for (final alias in e.aliases) {
        if (alias.toLowerCase() == q) return e;
      }
      if (e.author.isNotEmpty && e.author.toLowerCase() == q) return e;
      if (e.title.isNotEmpty && e.title.toLowerCase() == q) return e;
    }
    final normQ = _normKey(q);
    CommentaryMapEdition? partial;
    for (final e in editions) {
      final hay = [e.key, e.packId, e.author, e.title, ...e.aliases].map(_normKey).join(' ');
      if (normQ.isNotEmpty && hay.contains(normQ)) {
        if (partial != null) return null; // ambiguous
        partial = e;
      }
    }
    return partial;
  }

  /// Resolve a flexible unit reference (e.g. `Part 2.19.1`, `II.19`, `2:19`,
  /// `Met. 1028a`, `Tim. 27d`, `Dist. 1 q. 2`, or any edition-specific ref).
  CommentaryMapUnit? resolveUnit(String raw, {String? fromKey}) {
    final q = raw.trim();
    if (q.isEmpty) return null;
    final lower = q.toLowerCase();

    // 1. Exact ID, label, alias, or edition ref match.
    for (final u in units) {
      if (u.id.toLowerCase() == lower || u.label.toLowerCase() == lower) return u;
      for (final a in u.aliases) {
        if (a.toLowerCase() == lower) return u;
      }
      if (fromKey != null && u.refs[fromKey]?.toLowerCase() == lower) return u;
      for (final ref in u.refs.values) {
        if (ref.toLowerCase() == lower) return u;
      }
    }

    // 2. Normalized group+number match (handles Roman numerals I/II/III, Part 2.19, 2:19, 2.19.1).
    final parsed = _parseGroupNumber(q);
    if (parsed != null) {
      for (final u in units) {
        final uGroupNum = _extractGroupIndex(u.group);
        if (uGroupNum == parsed.$1 && u.number == parsed.$2) return u;
      }
    }

    // 3. Normalized string / ref prefix match.
    final normQ = _normRef(q);
    if (normQ.isNotEmpty) {
      for (final u in units) {
        if (_normRef(u.id) == normQ || _normRef(u.label) == normQ) return u;
        for (final ref in u.refs.values) {
          final nr = _normRef(ref);
          if (nr == normQ || nr.startsWith('$normQ.')) return u;
        }
      }
    }
    return null;
  }

  /// Resolve links bidirectionally from [from] (any edition key, pack ID, or
  /// alias; defaults to [baseKey]) at unit reference [ref].
  CommentaryUnitResolution? resolve(
    String ref, {
    String? from,
    Map<String, CommentaryLinkReviewRecord> reviews = const {},
    Map<String, Pack> installedPacks = const {},
  }) {
    final fromEd = (from == null || from.trim().isEmpty) ? editionFor(baseKey) : editionFor(from);
    if (fromEd == null) return null;
    final unit = resolveUnit(ref, fromKey: fromEd.key);
    if (unit == null) return null;

    final sourceRef = unit.refFor(fromEd.key);
    final sourceHasGap = sourceRef == null || sourceRef.isEmpty;
    final sourceGapNotice = sourceHasGap
        ? 'No populated segment for ${fromEd.displayName} (${fromEd.key}) at ${unit.label} in the '
              'pinned export (${fromEd.packId.isEmpty ? fromEd.key : fromEd.packId}); does not '
              'assert absence in manuscripts or other editions.'
        : null;

    final sourcePack = _findInstalledPack(installedPacks, fromEd);
    final sourcePassageText = sourcePack != null && !sourceHasGap
        ? _extractPassageText(sourcePack, sourceRef)
        : null;
    final sourceIncipit = sourcePassageText != null ? _makeIncipit(sourcePassageText) : null;

    final targets = fromEd.key == baseKey
        ? [
            for (final e in editions)
              if (e.key != baseKey) e,
          ]
        : [
            ?editionFor(baseKey),
            for (final e in editions)
              if (e.key != baseKey && e.key != fromEd.key) e,
          ];

    final links = <CommentaryCandidateLink>[];
    for (final target in targets) {
      final targetRef = unit.refFor(target.key);
      final isGap = targetRef == null || targetRef.isEmpty;
      final direction = fromEd.key == baseKey
          ? 'base_to_commentary'
          : (target.key == baseKey ? 'commentary_to_base' : 'edition_to_sibling');

      // Reviews are keyed canonically by (unitId, nonBaseEditionKey).
      final reviewEditionKey = target.key == baseKey ? fromEd.key : target.key;
      final review = _findReview(reviews, unit, reviewEditionKey);
      final reviewStatus = review?.status ?? CommentaryLinkReviewStatus.unreviewedCandidate;

      final unitNote = unit.notes[target.key];
      final gapNotice = isGap
          ? (unitNote ??
                'Export gap for ${target.displayName} (${target.packId.isEmpty ? target.key : target.packId}) '
                    'at ${unit.label}; does not assert absence in manuscripts or other editions.')
          : (sourceHasGap
                ? 'Source edition (${fromEd.displayName}) has an export gap at ${unit.label}; '
                      'target slot is shown for cross-reference.'
                : null);

      final targetPack = _findInstalledPack(installedPacks, target);
      final targetPassageText = targetPack != null && !isGap
          ? _extractPassageText(targetPack, targetRef)
          : null;
      final targetIncipit = targetPassageText != null ? _makeIncipit(targetPassageText) : null;

      var overlapTokens = const <String>[];
      double? overlapRatio;
      if (sourcePassageText != null && targetPassageText != null) {
        final lang = target.language.isNotEmpty
            ? target.language
            : (fromEd.language.isNotEmpty
                  ? fromEd.language
                  : (targetPack?.info.language ?? sourcePack?.info.language ?? ''));
        final ov = _scriptAgnosticLexicalOverlap(sourcePassageText, targetPassageText, lang);
        overlapTokens = ov.$1;
        overlapRatio = ov.$2;
      }

      links.add(
        CommentaryCandidateLink(
          unitId: unit.id,
          unitLabel: unit.label,
          group: unit.group,
          sourceKey: fromEd.key,
          sourcePackId: fromEd.packId,
          sourceRef: sourceRef,
          targetKey: target.key,
          targetPackId: target.packId,
          targetAuthor: target.author,
          targetTitle: target.title,
          targetRole: target.role,
          targetRef: targetRef,
          direction: direction,
          isGap: isGap,
          gapNotice: gapNotice,
          reviewStatus: reviewStatus,
          reviewedRef: review?.reviewedRef,
          reviewer: review?.reviewer ?? '',
          reviewNote: review?.note ?? '',
          incipitEvidence: review?.incipitEvidence ?? '',
          sourceIncipit: sourceIncipit,
          targetIncipit: targetIncipit,
          lexicalOverlapTokens: overlapTokens,
          lexicalOverlapRatio: overlapRatio,
          packInstalled: targetPack != null,
        ),
      );
    }

    return CommentaryUnitResolution(
      mapId: id,
      mapTitle: title,
      queryRef: ref,
      fromEdition: fromEd,
      unit: unit,
      baseRef: unit.refFor(baseKey),
      sourceRef: sourceRef,
      sourceHasGap: sourceHasGap,
      sourceGapNotice: sourceGapNotice,
      links: List.unmodifiable(links),
      basis: basis,
      disclosure: disclosure,
    );
  }

  /// Compute full or group-filtered coverage, explicit export gaps, and
  /// review-status counts across all editions in this map.
  CommentaryCoverageReport coverageReport({
    String? group,
    bool gapsOnly = false,
    Map<String, CommentaryLinkReviewRecord> reviews = const {},
  }) {
    final normGroup = group?.trim() ?? '';
    final scopedUnits = [
      for (final u in units)
        if (normGroup.isEmpty || _matchesGroup(u.group, normGroup)) u,
    ];
    final nonBaseKeys = commentaryKeys;
    final shownUnits = gapsOnly
        ? [
            for (final u in scopedUnits)
              if (u.missingEditions(nonBaseKeys).isNotEmpty) u,
          ]
        : scopedUnits;

    final activeGroups = <String>[];
    final groupTotals = <String, int>{};
    for (final u in scopedUnits) {
      final g = u.group.isEmpty ? 'All' : u.group;
      if (!groupTotals.containsKey(g)) activeGroups.add(g);
      groupTotals[g] = (groupTotals[g] ?? 0) + 1;
    }

    var totalCandidates = 0;
    var totalGaps = 0;
    var totalReviewed = 0;
    var totalUnreviewed = 0;

    final editionCoverages = <CommentaryEditionCoverage>[];
    for (final ed in editions) {
      final popByGroup = <String, int>{for (final g in activeGroups) g: 0};
      final gapLabels = <String>[];
      var edPop = 0;
      var edReviewed = 0;
      var edUnreviewed = 0;
      final isCommentator = ed.key != baseKey;

      for (final u in scopedUnits) {
        final g = u.group.isEmpty ? 'All' : u.group;
        final hasRef = (u.refFor(ed.key) ?? '').isNotEmpty;
        if (hasRef) {
          edPop++;
          popByGroup[g] = (popByGroup[g] ?? 0) + 1;
          if (isCommentator) {
            totalCandidates++;
            final rev = _findReview(reviews, u, ed.key);
            if (rev != null && rev.status.isReviewed) {
              edReviewed++;
              totalReviewed++;
            } else {
              edUnreviewed++;
              totalUnreviewed++;
            }
          }
        } else {
          gapLabels.add(u.label);
          if (isCommentator) totalGaps++;
        }
      }

      editionCoverages.add(
        CommentaryEditionCoverage(
          edition: ed,
          groupPopulated: Map.unmodifiable(popByGroup),
          groupTotals: Map.unmodifiable(groupTotals),
          totalPopulated: edPop,
          totalUnits: scopedUnits.length,
          gapUnitLabels: List.unmodifiable(gapLabels),
          reviewedCount: edReviewed,
          unreviewedCount: edUnreviewed,
        ),
      );
    }

    return CommentaryCoverageReport(
      mapId: id,
      mapTitle: title,
      baseKey: baseKey,
      basis: basis,
      disclosure: disclosure,
      groupFilter: normGroup.isEmpty ? null : normGroup,
      gapsOnly: gapsOnly,
      groups: List.unmodifiable(activeGroups),
      totalUnits: scopedUnits.length,
      totalCandidateLinks: totalCandidates,
      totalGaps: totalGaps,
      reviewedLinks: totalReviewed,
      unreviewedLinks: totalUnreviewed,
      editions: List.unmodifiable(editionCoverages),
      units: List.unmodifiable(shownUnits),
    );
  }

  Map<String, Object?> toJson() => {
    'version': version,
    'id': id,
    'title': title,
    'base_key': baseKey,
    if (baseWorkId.isNotEmpty) 'base_work_id': baseWorkId,
    'basis': basis,
    'disclosure': disclosure,
    if (licence.isNotEmpty) 'licence': licence,
    'editions': [for (final e in editions) e.toJson()],
    'units': [for (final u in units) u.toJson()],
  };

  String encodeJson({bool pretty = false}) =>
      pretty ? const JsonEncoder.withIndent('  ').convert(toJson()) : jsonEncode(toJson());

  /// Parses either a native v1 `.commentary-map.json` document OR a compact
  /// chapter-index JSON document (`{"basis": ..., "sources": {...}, "chapters": [...]}`)
  /// purely from data without work-specific hardcoding.
  factory CommentaryMapDocument.fromJson(Map<String, Object?> j, {String? fallbackId}) {
    final version = j['version'] is int ? j['version'] as int : commentaryMapSchemaVersion;
    final basis = '${j['basis'] ?? 'Structural candidate commentary map.'}'.trim();
    final editions = <CommentaryMapEdition>[];

    String baseKey = '${j['base_key'] ?? j['baseKey'] ?? ''}'.trim();

    if (j['editions'] is List) {
      for (final raw in j['editions'] as List) {
        if (raw is! Map) continue;
        editions.add(CommentaryMapEdition.fromJson(raw.cast<String, Object?>()));
      }
    } else if (j['sources'] is Map) {
      final sources = (j['sources'] as Map).cast<String, Object?>();
      // Detect base edition: explicit base_key, role=='base', key=='base'/'guide'/'text',
      // or the source without '-on-' in its pack ID that has the highest populated count.
      if (baseKey.isEmpty) {
        for (final entry in sources.entries) {
          final m = entry.value is Map
              ? (entry.value as Map).cast<String, Object?>()
              : const <String, Object?>{};
          final r = '${m['role'] ?? ''}'.trim().toLowerCase();
          if (r == 'base' || entry.key == 'base' || entry.key == 'guide') {
            baseKey = entry.key;
            break;
          }
        }
        if (baseKey.isEmpty && sources.isNotEmpty) {
          baseKey = sources.keys.first;
        }
      }
      // Put base edition first, then remaining editions sorted deterministically.
      final orderedKeys = [
        if (sources.containsKey(baseKey)) baseKey,
        for (final k in sources.keys.where((k) => k != baseKey).toList()..sort()) k,
      ];
      for (final k in orderedKeys) {
        final raw = sources[k];
        if (raw is! Map) continue;
        final map = raw.cast<String, Object?>();
        editions.add(
          CommentaryMapEdition.fromJson(
            map,
            fallbackKey: k,
            fallbackRole: k == baseKey
                ? CommentaryEditionRole.base
                : CommentaryEditionRole.commentary,
          ),
        );
      }
    }

    if (editions.length < 2) {
      throw const FormatException(
        'CommentaryMapDocument requires at least two editions (a base text and a commentary).',
      );
    }

    if (baseKey.isEmpty) {
      final baseEd = editions.where((e) => e.isBase).firstOrNull ?? editions.first;
      baseKey = baseEd.key;
    }

    final rawUnits = (j['units'] ?? j['chapters']) as List?;
    if (rawUnits == null || rawUnits.isEmpty) {
      throw const FormatException(
        'CommentaryMapDocument requires a non-empty "units" or "chapters" list.',
      );
    }
    final units = <CommentaryMapUnit>[];
    for (var i = 0; i < rawUnits.length; i++) {
      final raw = rawUnits[i];
      if (raw is! Map) continue;
      units.add(
        CommentaryMapUnit.fromJson(raw.cast<String, Object?>(), baseKey: baseKey, index: i),
      );
    }

    final baseEdition = editions.where((e) => e.key == baseKey).firstOrNull ?? editions.first;
    final rawId = '${j['id'] ?? fallbackId ?? ''}'.trim();
    final derivedId = rawId.isNotEmpty
        ? rawId
        : _slugifyId(
            baseEdition.packId.isNotEmpty
                ? '${baseEdition.packId}-commentaries'
                : '$baseKey-commentaries',
          );
    if (!isValidCommentaryMapId(derivedId)) {
      throw FormatException('Invalid commentary map id "$derivedId".');
    }

    final title = '${j['title'] ?? ''}'.trim().isNotEmpty
        ? '${j['title']}'.trim()
        : (baseEdition.title.isNotEmpty
              ? '${baseEdition.title} & ${editions.length - 1} Commentaries'
              : '$derivedId (${editions.length - 1} commentaries)');

    final baseWorkId = '${j['base_work_id'] ?? j['baseWorkId'] ?? baseEdition.canonicalWorkId}'
        .trim();
    final disclosure = '${j['disclosure'] ?? ''}'.trim().isNotEmpty
        ? '${j['disclosure']}'.trim()
        : '$basis Unreviewed candidates are explicitly labelled and make no claim of direct '
              'quotation or sentence alignment; gaps reflect the pinned exports, not manuscript survival.';

    return CommentaryMapDocument(
      version: version,
      id: derivedId,
      title: title,
      baseKey: baseKey,
      baseWorkId: baseWorkId,
      basis: basis,
      disclosure: disclosure,
      licence: '${j['licence'] ?? j['license'] ?? ''}'.trim(),
      editions: List.unmodifiable(editions),
      units: List.unmodifiable(units),
    );
  }
}

/// Parse a JSON string into a [CommentaryMapDocument].
CommentaryMapDocument parseCommentaryMapJson(String raw, {String? fallbackId}) {
  final decoded = jsonDecode(raw);
  if (decoded is! Map<Object?, Object?>) {
    throw const FormatException('Commentary map JSON must be an object.');
  }
  return CommentaryMapDocument.fromJson(decoded.cast<String, Object?>(), fallbackId: fallbackId);
}

/// Parse optional human review records from JSON (array or `{"reviews": [...]}`)
/// or TSV (`unit_id\tedition_key\tstatus\treviewed_ref\treviewer\tnote`).
/// Also accepts legacy header names (`guide_ref`, `commentary`).
Map<String, CommentaryLinkReviewRecord> parseCommentaryLinkReviews(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const {};
  final out = <String, CommentaryLinkReviewRecord>{};
  if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
    final decoded = jsonDecode(trimmed);
    final list = decoded is List
        ? decoded
        : (decoded is Map && decoded['reviews'] is List
              ? decoded['reviews'] as List
              : const <Object?>[]);
    for (final item in list) {
      if (item is! Map) continue;
      final unitId =
          '${item['unit_id'] ?? item['unitId'] ?? item['guide_ref'] ?? item['base_ref'] ?? item['ref'] ?? ''}'
              .trim();
      final edKey =
          '${item['edition_key'] ?? item['editionKey'] ?? item['commentary'] ?? item['target_key'] ?? ''}'
              .trim();
      if (unitId.isEmpty || edKey.isEmpty) continue;
      final rec = CommentaryLinkReviewRecord(
        unitId: unitId,
        editionKey: edKey,
        status: CommentaryLinkReviewStatus.parse(
          '${item['status'] ?? item['review_status'] ?? ''}',
        ),
        candidateRef: item['candidate_ref']?.toString(),
        reviewedRef: item['reviewed_ref']?.toString(),
        reviewer: '${item['reviewer'] ?? ''}'.trim(),
        note: '${item['note'] ?? item['review_note'] ?? ''}'.trim(),
        incipitEvidence: '${item['incipit_evidence'] ?? ''}'.trim(),
        reviewedAt: '${item['reviewed_at'] ?? ''}'.trim(),
      );
      out[rec.compositeKey] = rec;
    }
    return out;
  }

  final lines = const LineSplitter().convert(trimmed);
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final cols = line.split('\t');
    if (i == 0 &&
        cols.isNotEmpty &&
        (cols[0].toLowerCase().contains('unit') || cols[0].toLowerCase().contains('guide'))) {
      continue;
    }
    if (cols.length < 3) continue;
    final unitId = cols[0].trim();
    final edKey = cols[1].trim();
    if (unitId.isEmpty || edKey.isEmpty) continue;
    final rec = CommentaryLinkReviewRecord(
      unitId: unitId,
      editionKey: edKey,
      status: CommentaryLinkReviewStatus.parse(cols[2]),
      reviewedRef: cols.length > 3 && cols[3].trim().isNotEmpty ? cols[3].trim() : null,
      reviewer: cols.length > 4 ? cols[4].trim() : '',
      note: cols.length > 5 ? cols[5].trim() : '',
    );
    out[rec.compositeKey] = rec;
  }
  return out;
}

CommentaryLinkReviewRecord? _findReview(
  Map<String, CommentaryLinkReviewRecord> reviews,
  CommentaryMapUnit unit,
  String editionKey,
) {
  if (reviews.isEmpty) return null;
  final kEd = _normKey(editionKey);
  if (reviews['${_normKey(unit.id)}|$kEd'] case final exact?) return exact;
  if (reviews['${_normKey(unit.label)}|$kEd'] case final byLabel?) return byLabel;
  for (final ref in unit.refs.values) {
    if (reviews['${_normKey(ref)}|$kEd'] case final byRef?) return byRef;
  }
  return null;
}

(String group, int? number, String label) _inferUnitMeta(String baseRef, int index) {
  if (baseRef.isEmpty) return ('', index + 1, 'Unit ${index + 1}');
  final partMatch = RegExp(
    r'^(Part|Book|Vol\.?|Maqala|Dist\.?|Section|Ch\.?)\s+([IVXLC]+|\d+)[.:\s/-]+(\d+)(?:[.:\s/-]\d+)?$',
    caseSensitive: false,
  ).firstMatch(baseRef.trim());
  if (partMatch != null) {
    final prefix = partMatch.group(1)!;
    final gTok = partMatch.group(2)!;
    final numVal = int.tryParse(partMatch.group(3)!);
    final group = '$prefix $gTok';
    return (group, numVal, '$group.${partMatch.group(3)!}');
  }
  final dotMatch = RegExp(r'^([^.:\s]+)[.:](\d+)(?:[.:]\d+)?$').firstMatch(baseRef.trim());
  if (dotMatch != null) {
    final g = dotMatch.group(1)!;
    final n = int.tryParse(dotMatch.group(2)!);
    return (g, n, '$g.${dotMatch.group(2)!}');
  }
  return ('', index + 1, baseRef);
}

(int groupIndex, int unitNumber)? _parseGroupNumber(String raw) {
  final cleaned = raw
      .trim()
      .replaceFirst(
        RegExp(r'^(?:part|pt\.?|book|bk\.?|vol\.?|section|ch\.?)\s*', caseSensitive: false),
        '',
      )
      .trim();
  final m = RegExp(
    r'^(X{0,3}(?:IX|IV|V?I{0,3})|\d+)\s*[.:\s/-]\s*(\d+)(?:\s*[.:\s/-]\s*\d+)?$',
    caseSensitive: false,
  ).firstMatch(cleaned);
  if (m == null) return null;
  final gStr = m.group(1)!;
  final gNum = int.tryParse(gStr) ?? _romanToInt(gStr.toUpperCase());
  final uNum = int.tryParse(m.group(2)!);
  if (gNum == null || gNum <= 0 || uNum == null || uNum <= 0) return null;
  return (gNum, uNum);
}

int? _extractGroupIndex(String group) {
  final m = RegExp(
    r'(\d+|X{0,3}(?:IX|IV|V?I{0,3}))$',
    caseSensitive: false,
  ).firstMatch(group.trim());
  if (m == null) return null;
  final tok = m.group(1)!;
  return int.tryParse(tok) ?? _romanToInt(tok.toUpperCase());
}

int? _romanToInt(String s) {
  if (s.isEmpty) return null;
  const vals = {'I': 1, 'V': 5, 'X': 10, 'L': 50, 'C': 100};
  var total = 0;
  for (var i = 0; i < s.length; i++) {
    final cur = vals[s[i]];
    if (cur == null) return null;
    final next = i + 1 < s.length ? vals[s[i + 1]] ?? 0 : 0;
    total += cur < next ? -cur : cur;
  }
  return total > 0 ? total : null;
}

bool _matchesGroup(String unitGroup, String filter) {
  if (unitGroup.toLowerCase() == filter.toLowerCase()) return true;
  final fIdx =
      int.tryParse(filter) ?? _romanToInt(filter.toUpperCase()) ?? _extractGroupIndex(filter);
  final uIdx = _extractGroupIndex(unitGroup);
  if (fIdx != null && uIdx != null && fIdx == uIdx) return true;
  return _normKey(unitGroup) == _normKey(filter);
}

Pack? _findInstalledPack(Map<String, Pack> installed, CommentaryMapEdition ed) {
  if (installed.isEmpty) return null;
  if (ed.packId.isNotEmpty) {
    if (installed[ed.packId] case final exact?) return exact;
  }
  if (installed[ed.key] case final byKey?) return byKey;
  final targetLower = ed.packId.toLowerCase();
  if (targetLower.isNotEmpty) {
    for (final entry in installed.entries) {
      if (entry.key.toLowerCase() == targetLower ||
          entry.value.info.id.toLowerCase() == targetLower) {
        return entry.value;
      }
    }
  }
  return null;
}

String? _extractPassageText(Pack pack, String targetRef) {
  final exactIdx = pack.findExact(targetRef);
  if (exactIdx != null) {
    final text = pack.passageText(exactIdx).trim();
    if (text.isNotEmpty) return text;
  }
  final normTarget = _normRef(targetRef);
  for (var i = 0; i < pack.passageCount; i++) {
    final ref = pack.refs[i];
    final nr = _normRef(ref);
    if (nr == normTarget || nr.startsWith('$normTarget.')) {
      final text = pack.passageText(i).trim();
      if (text.isNotEmpty) return text;
    }
  }
  return null;
}

String _makeIncipit(String text, {int maxChars = 120}) {
  final singleLine = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (singleLine.length <= maxChars) return singleLine;
  return '${singleLine.substring(0, maxChars).trimRight()}…';
}

final _wordSplitter = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

Set<String> _foldedContentTokens(String text, String language) {
  final lang = language.isEmpty ? 'la' : language;
  final folded = fold(text, lang);
  final out = <String>{};
  for (final raw in folded.split(_wordSplitter)) {
    if (raw.length < 3) continue;
    out.add(raw);
    // Light Semitic proclitic stripping for Hebrew/Arabic/Syriac/Judaeo-Arabic overlap.
    if ((lang == 'he' || lang == 'ar' || lang == 'jrb' || lang == 'syc') && raw.length >= 4) {
      if (lang == 'ar' && raw.startsWith('ال') && raw.length >= 5) {
        out.add(raw.substring(2));
      } else if (lang == 'he' && 'והבכלמש'.contains(raw[0])) {
        out.add(raw.substring(1));
      } else if (lang == 'ar' && 'وفبكل'.contains(raw[0])) {
        out.add(raw.substring(1));
      }
    }
  }
  return out;
}

(List<String>, double) _scriptAgnosticLexicalOverlap(
  String sourceText,
  String targetText,
  String language,
) {
  final a = _foldedContentTokens(sourceText, language);
  final b = _foldedContentTokens(targetText, language);
  if (a.isEmpty || b.isEmpty) return (const [], 0.0);
  final shared = a.intersection(b).toList()..sort();
  final denom = a.length < b.length ? a.length : b.length;
  return (shared, denom == 0 ? 0.0 : shared.length / denom);
}

List<String> _stringList(Object? raw) => raw is List
    ? [
        for (final v in raw)
          if ('$v'.trim().isNotEmpty) '$v'.trim(),
      ]
    : const [];

List<int> _intList(Object? raw) => raw is List
    ? [
        for (final v in raw)
          if (v is int) v,
      ]
    : const [];

String _normKey(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');

String _normRef(String s) =>
    s.trim().toLowerCase().replaceAll(RegExp(r'[:/\s]+'), '.').replaceAll(RegExp(r'\.+'), '.');

String _slugifyId(String raw) {
  final s = raw
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9._-]+'), '-')
      .replaceAll(RegExp(r'-+'), '-')
      .replaceAll(RegExp(r'^[^a-z0-9]+'), '');
  if (s.isEmpty) return 'commentary-map';
  return s.length <= 120 ? s : s.substring(0, 120);
}

String _tsvCell(String value) {
  final cleaned = value.replaceAll('\t', ' ').replaceAll('\r', ' ').replaceAll('\n', ' ');
  if (cleaned.isNotEmpty && '=+-@'.contains(cleaned[0])) return "'$cleaned";
  return cleaned;
}

String _mdCell(String value) =>
    value.replaceAll('|', r'\|').replaceAll('\r', ' ').replaceAll('\n', ' ');
