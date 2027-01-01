import 'dart:convert';

import 'pack.dart';

part 'guide_commentaries_data.g.dart';

/// Explicit review state for a positional chapter link between Maimonides'
/// *Guide for the Perplexed* and one of its five medieval Hebrew commentaries.
enum GuideLinkReviewStatus {
  /// Default state for all 726 positional candidates from `docs/guide-chapters.json`.
  unreviewedCandidate('unreviewed_candidate', 'Unreviewed positional candidate'),

  /// Independently verified by a human reviewer (incipit / chapter boundary checked).
  verified('verified', 'Human-reviewed (verified)'),

  /// Flagged by a reviewer as mismatched, doubtful, or needing further collation.
  disputed('disputed', 'Disputed (needs review)'),

  /// Verified against a shifted chapter/segment reference rather than the positional slot.
  shifted('shifted', 'Human-reviewed (shifted ref)'),

  /// Confirmed absent in this commentary edition/witness.
  absent('absent', 'Confirmed absent');

  const GuideLinkReviewStatus(this.wireName, this.label);

  final String wireName;
  final String label;

  bool get isReviewed => this != unreviewedCandidate;

  static GuideLinkReviewStatus parse(String raw) {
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

/// Pinned provenance metadata for Maimonides' *Guide* (Ibn Tibbon) or one of
/// the five classic medieval Hebrew commentaries in `docs/guide-chapters.json`.
class GuideSourceEdition {
  const GuideSourceEdition({
    required this.key,
    required this.packId,
    required this.author,
    required this.title,
    required this.hebrewTitle,
    required this.canonicalWorkId,
    required this.isCommentary,
    required this.revision,
    required this.path,
    required this.sha256,
    required this.partSlots,
    required this.partPopulated,
  });

  final String key;
  final String packId;
  final String author;
  final String title;
  final String hebrewTitle;
  final String canonicalWorkId;
  final bool isCommentary;
  final String revision;
  final String path;
  final String sha256;
  final List<int> partSlots;
  final List<int> partPopulated;

  int get totalSlots => partSlots.fold(0, (a, b) => a + b);
  int get totalPopulated => partPopulated.fold(0, (a, b) => a + b);
  int get totalGaps => GuideChapterIndex.totalGuideChapters - totalPopulated;

  Map<String, Object?> toJson() => {
    'key': key,
    'pack_id': packId,
    'author': author,
    'title': title,
    'hebrew_title': hebrewTitle,
    'canonical_work_id': canonicalWorkId,
    'is_commentary': isCommentary,
    'revision': revision,
    'path': path,
    'sha256': sha256,
    'part_slots': partSlots,
    'part_populated': partPopulated,
    'total_populated': totalPopulated,
    'total_gaps': totalGaps,
  };
}

/// One canonical chapter position (`Part 1.1`..`Part 3.54`) with positional
/// candidate references for any populated commentaries.
class GuideChapterRow {
  const GuideChapterRow({
    required this.part,
    required this.chapter,
    required this.guideRef,
    required this.commentaryRefs,
  });

  final int part;
  final int chapter;
  final String guideRef;
  final Map<String, String> commentaryRefs;

  String get chapterLabel => 'Part $part.$chapter';

  String? refFor(String editionKey) =>
      editionKey == 'guide' ? guideRef : commentaryRefs[editionKey];

  List<String> get missingCommentaries => [
    for (final k in GuideChapterIndex.commentaryKeys)
      if (!commentaryRefs.containsKey(k)) k,
  ];

  bool get hasGaps => commentaryRefs.length < GuideChapterIndex.commentaryKeys.length;
}

/// Optional human review record layered on top of a positional candidate link.
class GuideLinkReviewRecord {
  const GuideLinkReviewRecord({
    required this.guideRef,
    required this.commentaryKey,
    required this.status,
    this.candidateRef,
    this.reviewedRef,
    this.reviewer = '',
    this.note = '',
    this.incipitEvidence = '',
    this.reviewedAt = '',
  });

  final String guideRef;
  final String commentaryKey;
  final GuideLinkReviewStatus status;
  final String? candidateRef;
  final String? reviewedRef;
  final String reviewer;
  final String note;
  final String incipitEvidence;
  final String reviewedAt;

  String get compositeKey => '${guideRef.trim()}|${commentaryKey.trim().toLowerCase()}';

  Map<String, Object?> toJson() => {
    'guide_ref': guideRef,
    'commentary': commentaryKey,
    'status': status.wireName,
    if (candidateRef != null) 'candidate_ref': candidateRef,
    if (reviewedRef != null && reviewedRef!.isNotEmpty) 'reviewed_ref': reviewedRef,
    if (reviewer.isNotEmpty) 'reviewer': reviewer,
    if (note.isNotEmpty) 'note': note,
    if (incipitEvidence.isNotEmpty) 'incipit_evidence': incipitEvidence,
    if (reviewedAt.isNotEmpty) 'reviewed_at': reviewedAt,
  };
}

/// One directed link (or explicit gap) between the queried edition and a target
/// edition at a canonical *Guide* chapter position.
class GuideCandidateLink {
  const GuideCandidateLink({
    required this.part,
    required this.chapter,
    required this.guideRef,
    required this.sourceKey,
    required this.sourcePackId,
    required this.sourceRef,
    required this.targetKey,
    required this.targetPackId,
    required this.targetAuthor,
    required this.targetTitle,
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

  final int part;
  final int chapter;
  final String guideRef;
  final String sourceKey;
  final String sourcePackId;
  final String? sourceRef;
  final String targetKey;
  final String targetPackId;
  final String targetAuthor;
  final String targetTitle;
  final String? targetRef;

  /// `'guide_to_commentary'`, `'commentary_to_guide'`, or `'commentary_to_sibling'`.
  final String direction;
  final bool isGap;
  final String? gapNotice;
  final GuideLinkReviewStatus reviewStatus;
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
      ? (reviewStatus == GuideLinkReviewStatus.absent
            ? reviewStatus.label
            : 'Export gap (unreviewed)')
      : reviewStatus.label;

  Map<String, Object?> toJson() => {
    'part': part,
    'chapter': chapter,
    'guide_ref': guideRef,
    'source_key': sourceKey,
    'source_pack_id': sourcePackId,
    'source_ref': sourceRef,
    'target_key': targetKey,
    'target_pack_id': targetPackId,
    'target_author': targetAuthor,
    'target_title': targetTitle,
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

/// Bidirectional resolution result for a single chapter queried from either the
/// *Guide* or any of its five commentaries.
class GuideChapterResolution {
  const GuideChapterResolution({
    required this.queryRef,
    required this.fromEdition,
    required this.part,
    required this.chapter,
    required this.guideRef,
    required this.sourceRef,
    required this.sourceHasGap,
    this.sourceGapNotice,
    required this.links,
    required this.basis,
    required this.disclosure,
  });

  final String queryRef;
  final GuideSourceEdition fromEdition;
  final int part;
  final int chapter;
  final String guideRef;
  final String? sourceRef;
  final bool sourceHasGap;
  final String? sourceGapNotice;
  final List<GuideCandidateLink> links;
  final String basis;
  final String disclosure;

  String get chapterLabel => 'Part $part.$chapter';
  int get populatedCount => links.where((l) => !l.isGap).length;
  int get gapCount => links.where((l) => l.isGap).length;
  int get reviewedCount => links.where((l) => !l.isGap && l.reviewStatus.isReviewed).length;
  int get unreviewedCount => links.where((l) => !l.isGap && !l.reviewStatus.isReviewed).length;

  Map<String, Object?> toJson() => {
    'query_ref': queryRef,
    'from_key': fromEdition.key,
    'from_pack_id': fromEdition.packId,
    'from_title': fromEdition.title,
    'part': part,
    'chapter': chapter,
    'chapter_label': chapterLabel,
    'guide_ref': guideRef,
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
          'part',
          'chapter',
          'guide_ref',
          'direction',
          'source_key',
          'source_ref',
          'target_key',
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
          '${l.part}',
          '${l.chapter}',
          _tsvCell(l.guideRef),
          _tsvCell(l.direction),
          _tsvCell(l.sourceKey),
          _tsvCell(l.sourceRef ?? ''),
          _tsvCell(l.targetKey),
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
      ..writeln('# Maimonides *Guide* Chapter Links — $chapterLabel (`${fromEdition.key}`)')
      ..writeln()
      ..writeln('> **Evidence notice:** $disclosure')
      ..writeln()
      ..writeln('- **Queried edition:** ${fromEdition.title} (`${fromEdition.packId}`)')
      ..writeln('- **Canonical Guide slot:** `$guideRef`')
      ..writeln(
        sourceHasGap
            ? '- **Queried edition status:** **Gap** — $sourceGapNotice'
            : '- **Queried edition ref:** `$sourceRef`',
      )
      ..writeln(
        '- **Targets:** $populatedCount populated ($reviewedCount reviewed, $unreviewedCount unreviewed candidates), $gapCount gaps',
      )
      ..writeln()
      ..writeln('| Direction | Target | Pack ID | Candidate Ref | Status | Notes / Evidence |')
      ..writeln('|---|---|---|---|---|---|');
    for (final l in links) {
      final refCell = l.isGap ? '*(gap)*' : '`${l.targetRef}`';
      final noteParts = <String>[
        if (l.gapNotice != null) l.gapNotice!,
        if (l.reviewNote.isNotEmpty) l.reviewNote,
        if (l.lexicalOverlapTokens.isNotEmpty)
          'Heuristic Hebrew overlap (${l.lexicalOverlapTokens.length}): ${l.lexicalOverlapTokens.take(5).join(", ")}',
      ];
      b.writeln(
        '| `${l.direction}` | ${l.targetAuthor} (`${l.targetKey}`) | `${l.targetPackId}` | $refCell | ${l.reviewLabel} | ${_mdCell(noteParts.join("; "))} |',
      );
    }
    return b.toString();
  }
}

/// Per-edition coverage and gap breakdown across the *Guide* chapters.
class GuideEditionCoverage {
  const GuideEditionCoverage({
    required this.edition,
    required this.partPopulated,
    required this.partTotals,
    required this.gapChapterLabels,
    required this.reviewedCount,
    required this.unreviewedCount,
  });

  final GuideSourceEdition edition;
  final List<int> partPopulated;
  final List<int> partTotals;
  final List<String> gapChapterLabels;
  final int reviewedCount;
  final int unreviewedCount;

  int get totalPopulated => partPopulated.fold(0, (a, b) => a + b);
  int get totalChapters => partTotals.fold(0, (a, b) => a + b);
  int get totalGaps => totalChapters - totalPopulated;

  Map<String, Object?> toJson() => {
    ...edition.toJson(),
    'filtered_part_populated': partPopulated,
    'filtered_part_totals': partTotals,
    'filtered_populated': totalPopulated,
    'filtered_gaps': totalGaps,
    'reviewed_count': reviewedCount,
    'unreviewed_count': unreviewedCount,
    'gap_chapters': gapChapterLabels,
  };
}

/// Full or part-filtered coverage, gap, and review-status report for the
/// *Guide* and its five commentaries.
class GuideCoverageReport {
  const GuideCoverageReport({
    required this.basis,
    required this.disclosure,
    required this.partFilter,
    required this.gapsOnly,
    required this.totalChapters,
    required this.totalCandidateLinks,
    required this.totalGaps,
    required this.reviewedLinks,
    required this.unreviewedLinks,
    required this.editions,
    required this.rows,
  });

  final String basis;
  final String disclosure;
  final int? partFilter;
  final bool gapsOnly;
  final int totalChapters;
  final int totalCandidateLinks;
  final int totalGaps;
  final int reviewedLinks;
  final int unreviewedLinks;
  final List<GuideEditionCoverage> editions;
  final List<GuideChapterRow> rows;

  Map<String, Object?> toJson() => {
    'basis': basis,
    'disclosure': disclosure,
    if (partFilter != null) 'part_filter': partFilter,
    'gaps_only': gapsOnly,
    'total_chapters': totalChapters,
    'total_candidate_links': totalCandidateLinks,
    'total_gaps': totalGaps,
    'reviewed_links': reviewedLinks,
    'unreviewed_links': unreviewedLinks,
    'editions': [for (final e in editions) e.toJson()],
    'chapters': [
      for (final r in rows)
        {
          'part': r.part,
          'chapter': r.chapter,
          'chapter_label': r.chapterLabel,
          'guide_ref': r.guideRef,
          'commentary_refs': r.commentaryRefs,
          'missing_commentaries': r.missingCommentaries,
          'has_gaps': r.hasGaps,
        },
    ],
  };

  String toTsv() {
    final b = StringBuffer()
      ..writeln(
        [
          'part',
          'chapter',
          'guide',
          'efodi',
          'crescas',
          'abarbanel',
          'shem-tov',
          'narboni',
          'gap_count',
          'missing_commentaries',
          'review_status',
        ].join('\t'),
      );
    for (final r in rows) {
      final missing = r.missingCommentaries;
      b.writeln(
        [
          '${r.part}',
          '${r.chapter}',
          _tsvCell(r.guideRef),
          _tsvCell(r.commentaryRefs['efodi'] ?? '(gap)'),
          _tsvCell(r.commentaryRefs['crescas'] ?? '(gap)'),
          _tsvCell(r.commentaryRefs['abarbanel'] ?? '(gap)'),
          _tsvCell(r.commentaryRefs['shem-tov'] ?? '(gap)'),
          _tsvCell(r.commentaryRefs['narboni'] ?? '(gap)'),
          '${missing.length}',
          _tsvCell(missing.join(',')),
          'unreviewed_positional_candidate',
        ].join('\t'),
      );
    }
    return b.toString();
  }

  String toMarkdown() {
    final scope = partFilter == null ? 'Parts I–III' : 'Part $partFilter';
    final b = StringBuffer()
      ..writeln(
        '# Maimonides *Guide* & Five Commentaries — Bidirectional Chapter Coverage ($scope)',
      )
      ..writeln()
      ..writeln('> **Evidence notice:** $disclosure')
      ..writeln()
      ..writeln(
        '- **Chapters shown:** ${rows.length} (total in scope: $totalChapters) · **Candidate links:** $totalCandidateLinks ($reviewedLinks reviewed, $unreviewedLinks unreviewed positional candidates) · **Export gaps:** $totalGaps',
      )
      ..writeln()
      ..writeln(
        '| Edition | Pack ID | Part I | Part II | Part III | Populated | Gaps | SHA-256 (prefix) |',
      )
      ..writeln('|---|---|---:|---:|---:|---:|---:|---|');
    for (final e in editions) {
      b.writeln(
        '| ${e.edition.author} (`${e.edition.key}`) | `${e.edition.packId}` | ${e.partPopulated[0]}/${e.partTotals[0]} | ${e.partPopulated[1]}/${e.partTotals[1]} | ${e.partPopulated[2]}/${e.partTotals[2]} | ${e.totalPopulated} | ${e.totalGaps} | `${e.edition.sha256.substring(0, 12)}` |',
      );
    }
    if (gapsOnly && rows.isNotEmpty) {
      b
        ..writeln()
        ..writeln('## Chapters with Export Gaps (${rows.length})')
        ..writeln()
        ..writeln('| Guide Chapter | Populated Commentaries | Missing (Export Gaps) |')
        ..writeln('|---|---|---|');
      for (final r in rows) {
        b.writeln(
          '| `${r.guideRef}` | ${r.commentaryRefs.length}/5 | ${r.missingCommentaries.join(", ")} |',
        );
      }
    }
    return b.toString();
  }
}

/// Shared bidirectional chapter-link index for Maimonides' *Guide for the
/// Perplexed* (Ibn Tibbon Hebrew) and its five classic medieval Hebrew
/// commentaries (**Efodi**, **Asher Crescas**, **Isaac Abarbanel**, **Shem Tov**,
/// and **Moses Narboni**), preserving exact source provenance, explicit export
/// gaps, and honest unreviewed-candidate labelling.
class GuideChapterIndex {
  const GuideChapterIndex._();

  static const GuideChapterIndex canonical = GuideChapterIndex._();

  static const int totalGuideChapters = 178;
  static const List<int> guidePartCounts = [76, 48, 54];
  static const List<String> commentaryKeys = [
    'efodi',
    'crescas',
    'abarbanel',
    'shem-tov',
    'narboni',
  ];

  static const String defaultDisclosure =
      'Positional chapter candidates only (178 Guide slots, 726 candidate commentary links). '
      'Unreviewed links are explicitly labelled and make no claim of quotation or sentence '
      'alignment; gaps reflect the pinned Sefaria exports, not manuscript survival.';

  String get basis => _guideChaptersBasis;
  List<GuideSourceEdition> get editions => _guideSourceEditions;
  List<GuideChapterRow> get chapters => _guideChapterRows;

  /// Canonical edition lookup by short key, author alias, or reader pack ID.
  GuideSourceEdition? editionFor(String query) {
    final key = normalizeEditionKey(query);
    if (key == null) return null;
    for (final e in _guideSourceEditions) {
      if (e.key == key) return e;
    }
    return null;
  }

  /// Normalize an edition key, author name, or reader pack ID to one of
  /// `guide`, `efodi`, `crescas`, `abarbanel`, `shem-tov`, or `narboni`.
  static String? normalizeEditionKey(String raw) {
    final q = raw.trim().toLowerCase();
    if (q.isEmpty) return null;
    if (q == 'guide' ||
        q == 'moreh' ||
        q == 'maimonides' ||
        q == 'rambam' ||
        q == 'sefaria-classics.guide-for-the-perplexed' ||
        q == 'work:maimonides/guide-for-the-perplexed' ||
        q.contains('guide-for-the-perplexed') && !q.contains('-on-guide')) {
      return 'guide';
    }
    if (q == 'efodi' ||
        q == 'ephodi' ||
        q == 'duran' ||
        q == 'profiat-duran' ||
        q.contains('efodi')) {
      return 'efodi';
    }
    if (q == 'crescas' || q == 'asher-crescas' || q.contains('crescas')) {
      return 'crescas';
    }
    if (q == 'abarbanel' ||
        q == 'abravanel' ||
        q == 'isaac-abarbanel' ||
        q.contains('abarbanel') ||
        q.contains('abravanel')) {
      return 'abarbanel';
    }
    if (q == 'shem-tov' ||
        q == 'shemtov' ||
        q == 'shem tov' ||
        q.contains('shem-tov') ||
        q.contains('shemtov')) {
      return 'shem-tov';
    }
    if (q == 'narboni' || q == 'moses-narboni' || q.contains('narboni')) {
      return 'narboni';
    }
    return null;
  }

  /// Parse flexible *Guide* chapter references such as `Part 2.19.1`, `Part 2.19`,
  /// `2.19`, `II.19`, `II:19`, or `3 51` into `(part, chapter)`.
  static (int part, int chapter)? parseChapterRef(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final cleaned = trimmed
        .replaceFirst(RegExp(r'^(?:part|pt\.?|book|bk\.?|chelek|חלק)\s*', caseSensitive: false), '')
        .trim();
    final m = RegExp(
      r'^(III|II|I|[123])\s*[.:\s/-]\s*(\d+)(?:\s*[.:\s/-]\s*\d+)?$',
      caseSensitive: false,
    ).firstMatch(cleaned);
    if (m == null) return null;
    final partToken = m.group(1)!.toUpperCase();
    final part = switch (partToken) {
      'I' || '1' => 1,
      'II' || '2' => 2,
      'III' || '3' => 3,
      _ => 0,
    };
    final chapter = int.tryParse(m.group(2)!) ?? 0;
    if (part < 1 || part > 3) return null;
    if (chapter < 1 || chapter > guidePartCounts[part - 1]) return null;
    return (part, chapter);
  }

  /// Return the canonical [GuideChapterRow] for `(part, chapter)`, or null if out of range.
  GuideChapterRow? chapterAt(int part, int chapter) {
    for (final row in _guideChapterRows) {
      if (row.part == part && row.chapter == chapter) return row;
    }
    return null;
  }

  /// Resolve chapter links bidirectionally from [from] (`guide` or any of the
  /// five commentary keys/pack IDs) at [ref], showing explicit gaps and honest
  /// review labels. Optional [reviews] overlay human judgments without mutating
  /// the pinned candidates; optional [installedPacks] extract live incipit
  /// snippets and heuristic Hebrew token overlap without auto-promoting status.
  GuideChapterResolution? resolve(
    String ref, {
    String from = 'guide',
    Map<String, GuideLinkReviewRecord> reviews = const {},
    Map<String, Pack> installedPacks = const {},
  }) {
    final fromEd = editionFor(from);
    if (fromEd == null) return null;
    final parsed = parseChapterRef(ref);
    if (parsed == null) return null;
    final row = chapterAt(parsed.$1, parsed.$2);
    if (row == null) return null;

    final sourceRef = row.refFor(fromEd.key);
    final sourceHasGap = sourceRef == null;
    final sourceGapNotice = sourceHasGap
        ? 'No populated segment for ${fromEd.author} at ${row.chapterLabel} in the pinned '
              'Sefaria export (${fromEd.packId}); does not assert absence in manuscripts or other editions.'
        : null;

    final sourcePack = _findInstalledPack(installedPacks, fromEd);
    final sourcePassageText = sourcePack != null && sourceRef != null
        ? _extractPassageText(sourcePack, sourceRef, row.part, row.chapter)
        : null;
    final sourceIncipit = sourcePassageText != null ? _makeIncipit(sourcePassageText) : null;

    final targets = fromEd.key == 'guide'
        ? [for (final k in commentaryKeys) editionFor(k)!]
        : [
            editionFor('guide')!,
            for (final k in commentaryKeys)
              if (k != fromEd.key) editionFor(k)!,
          ];

    final links = <GuideCandidateLink>[];
    for (final target in targets) {
      final targetRef = row.refFor(target.key);
      final isGap = targetRef == null;
      final direction = fromEd.key == 'guide'
          ? 'guide_to_commentary'
          : (target.key == 'guide' ? 'commentary_to_guide' : 'commentary_to_sibling');

      // Human review records are keyed by (guideRef, commentaryKey).
      final reviewCommentaryKey = target.key == 'guide' ? fromEd.key : target.key;
      final review = reviews['${row.guideRef}|$reviewCommentaryKey'];
      final reviewStatus = review?.status ?? GuideLinkReviewStatus.unreviewedCandidate;

      final gapNotice = isGap
          ? _gapNoticeFor(target, row)
          : (sourceHasGap
                ? 'Source edition (${fromEd.author}) has an export gap at ${row.chapterLabel}; '
                      'target slot is shown for cross-reference.'
                : null);

      final targetPack = _findInstalledPack(installedPacks, target);
      final targetPassageText = targetPack != null && targetRef != null
          ? _extractPassageText(targetPack, targetRef, row.part, row.chapter)
          : null;
      final targetIncipit = targetPassageText != null ? _makeIncipit(targetPassageText) : null;

      var overlapTokens = const <String>[];
      double? overlapRatio;
      if (sourcePassageText != null && targetPassageText != null) {
        final ov = _hebrewLexicalOverlap(sourcePassageText, targetPassageText);
        overlapTokens = ov.$1;
        overlapRatio = ov.$2;
      }

      links.add(
        GuideCandidateLink(
          part: row.part,
          chapter: row.chapter,
          guideRef: row.guideRef,
          sourceKey: fromEd.key,
          sourcePackId: fromEd.packId,
          sourceRef: sourceRef,
          targetKey: target.key,
          targetPackId: target.packId,
          targetAuthor: target.author,
          targetTitle: target.title,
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

    return GuideChapterResolution(
      queryRef: ref,
      fromEdition: fromEd,
      part: row.part,
      chapter: row.chapter,
      guideRef: row.guideRef,
      sourceRef: sourceRef,
      sourceHasGap: sourceHasGap,
      sourceGapNotice: sourceGapNotice,
      links: List.unmodifiable(links),
      basis: _guideChaptersBasis,
      disclosure: defaultDisclosure,
    );
  }

  /// Compute full or part-filtered coverage, gap lists, and review counts across
  /// Maimonides' *Guide* and all five commentaries.
  GuideCoverageReport coverageReport({
    int? part,
    bool gapsOnly = false,
    Map<String, GuideLinkReviewRecord> reviews = const {},
  }) {
    final scopedRows = [
      for (final r in _guideChapterRows)
        if (part == null || r.part == part) r,
    ];
    final shownRows = gapsOnly
        ? [
            for (final r in scopedRows)
              if (r.hasGaps) r,
          ]
        : scopedRows;

    final partTotals = [
      for (var p = 1; p <= 3; p++)
        if (part == null || part == p) guidePartCounts[p - 1] else 0,
    ];

    var totalCandidates = 0;
    var totalGaps = 0;
    var totalReviewed = 0;
    var totalUnreviewed = 0;

    final editionCoverages = <GuideEditionCoverage>[];
    for (final ed in _guideSourceEditions) {
      final popByPart = [0, 0, 0];
      final gapLabels = <String>[];
      var edReviewed = 0;
      var edUnreviewed = 0;
      for (final r in scopedRows) {
        final hasRef = r.refFor(ed.key) != null;
        if (hasRef) {
          popByPart[r.part - 1]++;
          if (ed.isCommentary) {
            totalCandidates++;
            final rev = reviews['${r.guideRef}|${ed.key}'];
            if (rev != null && rev.status.isReviewed) {
              edReviewed++;
              totalReviewed++;
            } else {
              edUnreviewed++;
              totalUnreviewed++;
            }
          }
        } else {
          gapLabels.add(r.chapterLabel);
          if (ed.isCommentary) totalGaps++;
        }
      }
      editionCoverages.add(
        GuideEditionCoverage(
          edition: ed,
          partPopulated: popByPart,
          partTotals: partTotals,
          gapChapterLabels: List.unmodifiable(gapLabels),
          reviewedCount: edReviewed,
          unreviewedCount: edUnreviewed,
        ),
      );
    }

    return GuideCoverageReport(
      basis: _guideChaptersBasis,
      disclosure: defaultDisclosure,
      partFilter: part,
      gapsOnly: gapsOnly,
      totalChapters: scopedRows.length,
      totalCandidateLinks: totalCandidates,
      totalGaps: totalGaps,
      reviewedLinks: totalReviewed,
      unreviewedLinks: totalUnreviewed,
      editions: List.unmodifiable(editionCoverages),
      rows: List.unmodifiable(shownRows),
    );
  }
}

/// Parse optional human review records from JSON (array or `{"reviews": [...]}`)
/// or TSV (`guide_ref\tcommentary\tstatus\treviewed_ref\treviewer\tnote`).
Map<String, GuideLinkReviewRecord> parseGuideLinkReviews(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const {};
  final out = <String, GuideLinkReviewRecord>{};
  if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
    final decoded = jsonDecode(trimmed);
    final list = decoded is List
        ? decoded
        : (decoded is Map && decoded['reviews'] is List
              ? decoded['reviews'] as List
              : const <Object?>[]);
    for (final item in list) {
      if (item is! Map) continue;
      final gRefRaw = '${item['guide_ref'] ?? item['guideRef'] ?? item['ref'] ?? ''}'.trim();
      final commRaw = '${item['commentary'] ?? item['commentary_key'] ?? item['target_key'] ?? ''}'
          .trim();
      final parsedRef = GuideChapterIndex.parseChapterRef(gRefRaw);
      final commKey = GuideChapterIndex.normalizeEditionKey(commRaw);
      if (parsedRef == null || commKey == null || commKey == 'guide') continue;
      final canonicalGuideRef = 'Part ${parsedRef.$1}.${parsedRef.$2}.1';
      final rec = GuideLinkReviewRecord(
        guideRef: canonicalGuideRef,
        commentaryKey: commKey,
        status: GuideLinkReviewStatus.parse('${item['status'] ?? item['review_status'] ?? ''}'),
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
    if (i == 0 && cols.isNotEmpty && cols[0].toLowerCase().contains('guide')) continue;
    if (cols.length < 3) continue;
    final parsedRef = GuideChapterIndex.parseChapterRef(cols[0]);
    final commKey = GuideChapterIndex.normalizeEditionKey(cols[1]);
    if (parsedRef == null || commKey == null || commKey == 'guide') continue;
    final canonicalGuideRef = 'Part ${parsedRef.$1}.${parsedRef.$2}.1';
    final rec = GuideLinkReviewRecord(
      guideRef: canonicalGuideRef,
      commentaryKey: commKey,
      status: GuideLinkReviewStatus.parse(cols[2]),
      reviewedRef: cols.length > 3 && cols[3].trim().isNotEmpty ? cols[3].trim() : null,
      reviewer: cols.length > 4 ? cols[4].trim() : '',
      note: cols.length > 5 ? cols[5].trim() : '',
    );
    out[rec.compositeKey] = rec;
  }
  return out;
}

String _gapNoticeFor(GuideSourceEdition target, GuideChapterRow row) {
  if (target.key == 'abarbanel' && row.part == 2 && row.chapter < 19) {
    return 'Gap in Sefaria export (Abarbanel Part II begins at ch. 19; supplementary treatises carry separate titles).';
  }
  return 'Gap in pinned Sefaria export (${target.packId}) at ${row.chapterLabel}; does not assert absence in manuscripts or other editions.';
}

Pack? _findInstalledPack(Map<String, Pack> installed, GuideSourceEdition ed) {
  if (installed.isEmpty) return null;
  if (installed[ed.packId] case final exact?) return exact;
  if (installed[ed.key] case final byKey?) return byKey;
  for (final entry in installed.entries) {
    if (GuideChapterIndex.normalizeEditionKey(entry.key) == ed.key) return entry.value;
    if (GuideChapterIndex.normalizeEditionKey(entry.value.info.id) == ed.key) return entry.value;
  }
  return null;
}

String? _extractPassageText(Pack pack, String targetRef, int part, int chapter) {
  final exactIdx = pack.findExact(targetRef);
  if (exactIdx != null) {
    final text = pack.passageText(exactIdx).trim();
    if (text.isNotEmpty) return text;
  }
  final exactNorm = targetRef.trim().toLowerCase();
  final prefixA = 'part $part.$chapter.';
  final prefixB = '$part.$chapter.';
  final exactB = '$part.$chapter';
  for (var i = 0; i < pack.passageCount; i++) {
    final refNorm = pack.refs[i].trim().toLowerCase();
    if (refNorm == exactNorm ||
        refNorm == exactB ||
        refNorm.startsWith(prefixA) ||
        refNorm.startsWith(prefixB)) {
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

final _hebrewMarks = RegExp(r'[\u0591-\u05C7]');
final _nonHebrewWord = RegExp(r'[^\u05D0-\u05EA]+');
const _hebrewStopwords = {
  'את',
  'על',
  'אל',
  'מן',
  'כי',
  'לא',
  'לו',
  'לה',
  'הם',
  'הוא',
  'היא',
  'זה',
  'זאת',
  'אשר',
  'כל',
  'כמו',
  'אבל',
  'גם',
  'או',
  'אם',
  'עד',
  'עם',
  'בין',
  'אין',
  'יש',
  'הנה',
  'כבר',
  'היה',
  'אמר',
  'פרק',
  'והוא',
  'שלא',
  'מזה',
  'וזה',
  'לפי',
};

Set<String> _hebrewContentWords(String text) {
  final stripped = text.replaceAll(_hebrewMarks, '');
  final words = <String>{};
  for (final raw in stripped.split(_nonHebrewWord)) {
    if (raw.length < 3) continue;
    if (_hebrewStopwords.contains(raw)) continue;
    words.add(raw);
    if (raw.length >= 4 && 'והבכלמש'.contains(raw[0])) {
      final stem = raw.substring(1);
      if (stem.length >= 3 && !_hebrewStopwords.contains(stem)) words.add(stem);
    }
  }
  return words;
}

(List<String>, double) _hebrewLexicalOverlap(String sourceText, String targetText) {
  final a = _hebrewContentWords(sourceText);
  final b = _hebrewContentWords(targetText);
  if (a.isEmpty || b.isEmpty) return (const [], 0.0);
  final shared = a.intersection(b).toList()..sort();
  final denom = a.length < b.length ? a.length : b.length;
  return (shared, denom == 0 ? 0.0 : shared.length / denom);
}

String _tsvCell(String value) {
  final cleaned = value.replaceAll('\t', ' ').replaceAll('\r', ' ').replaceAll('\n', ' ');
  if (cleaned.isNotEmpty && '=+-@'.contains(cleaned[0])) return "'$cleaned";
  return cleaned;
}

String _mdCell(String value) =>
    value.replaceAll('|', r'\|').replaceAll('\r', ' ').replaceAll('\n', ' ');
