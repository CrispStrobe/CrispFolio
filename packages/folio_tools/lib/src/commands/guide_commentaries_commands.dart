part of '../commands.dart';

const _guideCommentariesCommands = <Command>[_guideLinksCommand];

const _guideLinksCommand = Command(
  'guide-links',
  'guide_commentary_links',
  'Looks up positional chapter links between Maimonides’ Guide for the Perplexed (Ibn Tibbon '
      'Hebrew) and its five medieval Hebrew commentaries (Efodi, Asher Crescas, Isaac Abarbanel, '
      'Shem Tov, Moses Narboni) in both directions, showing explicit export gaps, honest '
      'unreviewed-candidate labels, optional human review overlays, and live incipit attestation '
      'when packs are installed.',
  [
    Param(
      'ref',
      'Optional chapter reference (e.g. "Part 2.19.1", "II.19", "1.4"); omit for full coverage and gap summary',
    ),
    Param(
      'from',
      'Edition to resolve from: guide (default), efodi, crescas, abarbanel, shem-tov, narboni, or a pack ID',
      fallback: 'guide',
    ),
    Param(
      'part',
      'Optional part filter (1, 2, or 3) when inspecting the coverage/gap summary',
      type: 'integer',
    ),
    Param(
      'gaps_only',
      'yes: restrict coverage summary rows to chapters with at least one commentary export gap',
      fallback: 'no',
    ),
    Param(
      'reviews',
      'Optional JSON or TSV human review overlay (inline or @path/to/reviews.tsv) layered over unreviewed candidates',
      table: true,
    ),
    Param(
      'attest',
      'yes: inspect installed Guide/commentary packs for live incipits and heuristic Hebrew overlap (never auto-promotes unreviewed links)',
      fallback: 'yes',
    ),
    Param('format', 'Output format: text, markdown, tsv, or json', fallback: 'text'),
  ],
  _runGuideLinks,
  _showGuideLinks,
);

Future<Json> _runGuideLinks(Library library, Json a) async {
  final fmt = (a['format'] as String? ?? 'text').trim().toLowerCase();
  if (!const {'text', 'markdown', 'tsv', 'json'}.contains(fmt)) {
    throw UserError('Unknown format "${a['format']}": use text, markdown, tsv, or json');
  }

  final fromRaw = (a['from'] as String? ?? 'guide').trim();
  final fromEdition = GuideChapterIndex.canonical.editionFor(fromRaw);
  if (fromEdition == null) {
    throw UserError(
      'Unknown edition "$fromRaw": use guide, efodi, crescas, abarbanel, shem-tov, or narboni',
    );
  }

  final rawReviews = (a['reviews'] as String?)?.trim() ?? '';
  final Map<String, GuideLinkReviewRecord> reviews;
  try {
    reviews = rawReviews.isEmpty ? const {} : parseGuideLinkReviews(rawReviews);
  } on FormatException catch (e) {
    throw UserError('Invalid review overlay: ${e.message}');
  }

  final refRaw = (a['ref'] as String?)?.trim() ?? '';
  final attest = (a['attest'] as String? ?? 'yes').trim().toLowerCase() != 'no';

  if (refRaw.isNotEmpty) {
    final installedPacks = <String, Pack>{};
    if (attest) {
      for (final info in library.packs) {
        if (GuideChapterIndex.normalizeEditionKey(info.id) != null) {
          installedPacks[info.id] = await openOnce(library, info.id);
        }
      }
    }

    final resolution = GuideChapterIndex.canonical.resolve(
      refRaw,
      from: fromEdition.key,
      reviews: reviews,
      installedPacks: installedPacks,
    );
    if (resolution == null) {
      throw UserError(
        'Could not parse Guide chapter reference "$refRaw": use e.g. "Part 1.1.1", "II.19", or "3.51"',
      );
    }

    final output = switch (fmt) {
      'markdown' => resolution.toMarkdown(),
      'tsv' => resolution.toTsv(),
      'json' => const JsonEncoder.withIndent('  ').convert(resolution.toJson()),
      _ => '',
    };

    return {
      'mode': 'chapter',
      'format': fmt,
      if (output.isNotEmpty) 'output': output,
      ...resolution.toJson(),
    };
  }

  final part = a['part'] as int?;
  if (part != null && (part < 1 || part > 3)) {
    throw UserError('Invalid part "$part": Maimonides’ Guide has Parts 1, 2, and 3');
  }
  final gapsOnly = (a['gaps_only'] as String? ?? 'no').trim().toLowerCase() == 'yes';
  final report = GuideChapterIndex.canonical.coverageReport(
    part: part,
    gapsOnly: gapsOnly,
    reviews: reviews,
  );
  final output = switch (fmt) {
    'markdown' => report.toMarkdown(),
    'tsv' => report.toTsv(),
    'json' => const JsonEncoder.withIndent('  ').convert(report.toJson()),
    _ => '',
  };

  return {
    'mode': 'coverage',
    'format': fmt,
    if (output.isNotEmpty) 'output': output,
    ...report.toJson(),
  };
}

String _showGuideLinks(Json r) {
  final fmt = r['format'] as String? ?? 'text';
  if (fmt != 'text' && r['output'] is String) {
    return r['output'] as String;
  }

  final b = StringBuffer();
  if (r['mode'] == 'chapter') {
    b
      ..writeln(
        'Maimonides Guide Chapter Links — ${r['chapter_label']} (from ${r['from_key']}: ${r['from_title']})',
      )
      ..writeln('  Evidence notice: ${r['disclosure']}')
      ..writeln('  Canonical Guide slot: ${r['guide_ref']}');
    if (r['source_has_gap'] == true) {
      b.writeln('  Queried edition: [GAP] ${r['source_gap_notice']}');
    } else {
      b.writeln('  Queried edition ref: ${r['source_ref']}');
    }
    b.writeln(
      '  Targets: ${r['populated_count']} populated (${r['reviewed_count']} reviewed, '
      '${r['unreviewed_count']} unreviewed candidates), ${r['gap_count']} gaps',
    );
    for (final link in _list(r, 'links')) {
      final isGap = link['is_gap'] == true;
      final tag = isGap ? 'GAP' : (link['is_reviewed'] == true ? 'REVIEWED' : 'UNREVIEWED');
      final refText = isGap ? '(no populated segment in export)' : '${link['target_ref']}';
      b.writeln(
        '  [$tag] ${link['direction']} -> ${link['target_author']} (${link['target_key']}): '
        '$refText · ${link['review_label']}',
      );
      if (link['gap_notice'] case final String g when g.isNotEmpty) {
        b.writeln('      Gap note: $g');
      }
      if (link['review_note'] case final String n when n.isNotEmpty) {
        b.writeln('      Review note (${link['reviewer']}): $n');
      }
      if (link['target_incipit'] case final String inc when inc.isNotEmpty) {
        b.writeln('      Incipit: $inc');
      }
      final overlap = (link['lexical_overlap_tokens'] as List?)?.cast<String>() ?? const [];
      if (overlap.isNotEmpty) {
        b.writeln(
          '      Heuristic Hebrew overlap (${overlap.length} words; not verification): '
          '${overlap.take(8).join(', ')}',
        );
      }
    }
    return b.toString().trimRight();
  }

  final partFilter = r['part_filter'];
  final scope = partFilter == null ? 'Parts I–III' : 'Part $partFilter';
  b
    ..writeln('Maimonides Guide & Five Commentaries — Bidirectional Chapter Coverage ($scope)')
    ..writeln('  Evidence notice: ${r['disclosure']}')
    ..writeln(
      '  Chapters: ${r['total_chapters']} · Candidate links: ${r['total_candidate_links']} '
      '(${r['reviewed_links']} reviewed, ${r['unreviewed_links']} unreviewed) · '
      'Export gaps: ${r['total_gaps']}',
    );
  for (final ed in _list(r, 'editions')) {
    final pop = (ed['filtered_part_populated'] as List).cast<int>();
    final tot = (ed['filtered_part_totals'] as List).cast<int>();
    b.writeln(
      '  - ${ed['author']} (${ed['key']} / ${ed['pack_id']}): '
      'I ${pop[0]}/${tot[0]}, II ${pop[1]}/${tot[1]}, III ${pop[2]}/${tot[2]} '
      '(populated ${ed['filtered_populated']}, gaps ${ed['filtered_gaps']})',
    );
  }
  if (r['gaps_only'] == true) {
    final rows = _list(r, 'chapters');
    b.writeln('  Chapters with export gaps (${rows.length}):');
    for (final row in rows.take(20)) {
      final missing = (row['missing_commentaries'] as List).join(', ');
      b.writeln('    ${row['guide_ref']}: missing $missing');
    }
    if (rows.length > 20) {
      b.writeln('    … and ${rows.length - 20} more (use --format=tsv or --format=json for all)');
    }
  }
  return b.toString().trimRight();
}
