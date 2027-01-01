import 'dart:convert';

import 'methods_appendix.dart';
import 'pack.dart';

// ---------------------------------------------------------------------------
// Interactive Research Notebooks (STUDY-03) — Pure Dart, zero dart:io
// ---------------------------------------------------------------------------

/// Kind of ordered cell inside a [ResearchNotebook].
enum NotebookCellKind { narrative, command, passage, table, figure, subcorpus, note }

/// One recorded command executed via the GUI, Console, or CLI.
class NotebookCommandEntry {
  const NotebookCommandEntry({
    required this.command,
    this.origin = 'console',
    this.recordedAt = '',
    this.ok = true,
    this.elapsedMs = 0,
  });

  final String command;
  final String origin;
  final String recordedAt;
  final bool ok;
  final int elapsedMs;

  Map<String, Object?> toJson() => {
    'command': command,
    'origin': origin,
    if (recordedAt.isNotEmpty) 'recorded_at': recordedAt,
    'ok': ok,
    'elapsed_ms': elapsedMs,
  };

  factory NotebookCommandEntry.fromJson(Map<String, Object?> j) => NotebookCommandEntry(
    command: (j['command'] as String?)?.trim() ?? '',
    origin: (j['origin'] as String?)?.trim() ?? 'console',
    recordedAt: (j['recorded_at'] as String?)?.trim() ?? '',
    ok: j['ok'] != false,
    elapsedMs: (j['elapsed_ms'] as num?)?.toInt() ?? 0,
  );
}

/// Named subcorpus saved from selected hits with explicit inclusion and
/// exclusion counts so denominators remain auditable.
class NotebookSubcorpusSelection {
  const NotebookSubcorpusSelection({
    required this.name,
    required this.query,
    required this.includedIds,
    this.excludedIds = const [],
    required this.includedHits,
    this.excludedHits = 0,
    this.exclusionReasons = const {},
  });

  final String name;
  final String query;
  final List<String> includedIds;
  final List<String> excludedIds;
  final int includedHits;
  final int excludedHits;
  final Map<String, String> exclusionReasons;

  int get totalCandidates => includedHits + excludedHits;

  Map<String, Object?> toJson() => {
    'name': name,
    'query': query,
    'included_ids': includedIds,
    'excluded_ids': excludedIds,
    'included_hits': includedHits,
    'excluded_hits': excludedHits,
    'total_candidates': totalCandidates,
    if (exclusionReasons.isNotEmpty) 'exclusion_reasons': exclusionReasons,
  };

  factory NotebookSubcorpusSelection.fromJson(Map<String, Object?> j) => NotebookSubcorpusSelection(
    name: (j['name'] as String?)?.trim() ?? 'subcorpus',
    query: (j['query'] as String?)?.trim() ?? '',
    includedIds: [for (final x in (j['included_ids'] as List?) ?? const []) x.toString()],
    excludedIds: [for (final x in (j['excluded_ids'] as List?) ?? const []) x.toString()],
    includedHits: (j['included_hits'] as num?)?.toInt() ?? 0,
    excludedHits: (j['excluded_hits'] as num?)?.toInt() ?? 0,
    exclusionReasons: {
      if (j['exclusion_reasons'] case final Map<Object?, Object?> m)
        for (final e in m.entries) e.key.toString(): e.value.toString(),
    },
  );
}

/// Cryptographic and licence provenance receipt for one pack referenced by a
/// [ResearchNotebook].
class NotebookPackReceipt {
  const NotebookPackReceipt({
    required this.id,
    required this.title,
    required this.language,
    required this.licence,
    required this.sha256,
    required this.restricted,
  });

  final String id;
  final String title;
  final String language;
  final String licence;
  final String sha256;

  /// True when the pack's licence or provenance forbids public text quotation
  /// or redistribution (e.g., NC/ND/private/unknown), causing passage text
  /// bodies to be withheld from public notebook exports by default.
  final bool restricted;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'language': language,
    'licence': licence,
    'sha256': sha256,
    'restricted': restricted,
  };

  factory NotebookPackReceipt.fromJson(Map<String, Object?> j) => NotebookPackReceipt(
    id: (j['id'] as String?)?.trim() ?? '',
    title: (j['title'] as String?)?.trim() ?? '',
    language: (j['language'] as String?)?.trim() ?? '',
    licence: (j['licence'] as String?)?.trim() ?? '',
    sha256: (j['sha256'] as String?)?.trim() ?? '',
    restricted: j['restricted'] == true,
  );
}

/// One ordered cell inside a [ResearchNotebook].
class NotebookCell {
  const NotebookCell({
    required this.id,
    required this.kind,
    this.title = '',
    this.content = '',
    this.command = '',
    this.packId = '',
    this.ref = '',
    this.citation = '',
    this.outputText = '',
    this.tableRows = const [],
    this.figureSvg = '',
    this.privateNote = '',
    this.isPrivate = false,
    this.subcorpus,
    this.metadata = const {},
  });

  final String id;
  final NotebookCellKind kind;
  final String title;
  final String content;
  final String command;
  final String packId;
  final String ref;
  final String citation;
  final String outputText;
  final List<Map<String, Object?>> tableRows;
  final String figureSvg;
  final String privateNote;
  final bool isPrivate;
  final NotebookSubcorpusSelection? subcorpus;
  final Map<String, Object?> metadata;

  NotebookCell copyWith({
    String? title,
    String? content,
    String? command,
    String? outputText,
    List<Map<String, Object?>>? tableRows,
    String? figureSvg,
    String? privateNote,
    bool? isPrivate,
    NotebookSubcorpusSelection? subcorpus,
    Map<String, Object?>? metadata,
  }) => NotebookCell(
    id: id,
    kind: kind,
    title: title ?? this.title,
    content: content ?? this.content,
    command: command ?? this.command,
    packId: packId,
    ref: ref,
    citation: citation,
    outputText: outputText ?? this.outputText,
    tableRows: tableRows ?? this.tableRows,
    figureSvg: figureSvg ?? this.figureSvg,
    privateNote: privateNote ?? this.privateNote,
    isPrivate: isPrivate ?? this.isPrivate,
    subcorpus: subcorpus ?? this.subcorpus,
    metadata: metadata ?? this.metadata,
  );

  Map<String, Object?> toJson({
    bool includePrivate = true,
    Set<String> restrictedPackIds = const {},
  }) {
    final redactText =
        !includePrivate &&
        kind == NotebookCellKind.passage &&
        packId.isNotEmpty &&
        restrictedPackIds.contains(packId);
    return {
      'id': id,
      'kind': kind.name,
      if (title.isNotEmpty) 'title': title,
      if (content.isNotEmpty)
        'content': redactText
            ? '[Restricted text omitted from public export — citation preserved]'
            : content,
      if (redactText) 'text_redacted': true,
      if (command.isNotEmpty) 'command': command,
      if (packId.isNotEmpty) 'pack_id': packId,
      if (ref.isNotEmpty) 'ref': ref,
      if (citation.isNotEmpty) 'citation': citation,
      if (outputText.isNotEmpty) 'output_text': outputText,
      if (tableRows.isNotEmpty) 'table_rows': tableRows,
      if (figureSvg.isNotEmpty) 'figure_svg': figureSvg,
      if (includePrivate && privateNote.isNotEmpty) 'private_note': privateNote,
      if (isPrivate) 'is_private': true,
      if (subcorpus != null) 'subcorpus': subcorpus!.toJson(),
      if (metadata.isNotEmpty) 'metadata': metadata,
    };
  }

  factory NotebookCell.fromJson(Map<String, Object?> j) {
    final rawKind = (j['kind'] as String?)?.trim().toLowerCase() ?? 'narrative';
    final kind =
        NotebookCellKind.values.where((k) => k.name == rawKind).firstOrNull ??
        NotebookCellKind.narrative;
    return NotebookCell(
      id: (j['id'] as String?)?.trim() ?? 'cell',
      kind: kind,
      title: (j['title'] as String?)?.trim() ?? '',
      content: (j['content'] as String?) ?? '',
      command: (j['command'] as String?)?.trim() ?? '',
      packId: (j['pack_id'] as String?)?.trim() ?? '',
      ref: (j['ref'] as String?)?.trim() ?? '',
      citation: (j['citation'] as String?)?.trim() ?? '',
      outputText: (j['output_text'] as String?) ?? '',
      tableRows: [
        for (final row in (j['table_rows'] as List?) ?? const [])
          if (row is Map) row.cast<String, Object?>(),
      ],
      figureSvg: (j['figure_svg'] as String?) ?? '',
      privateNote: (j['private_note'] as String?) ?? '',
      isPrivate: j['is_private'] == true || kind == NotebookCellKind.note,
      subcorpus: j['subcorpus'] is Map
          ? NotebookSubcorpusSelection.fromJson((j['subcorpus'] as Map).cast<String, Object?>())
          : null,
      metadata: j['metadata'] is Map ? (j['metadata'] as Map).cast<String, Object?>() : const {},
    );
  }
}

/// Ordered, replayable scholarly research notebook combining narrative prose,
/// executable Workbench Console commands, passage citations, tables, figures,
/// named subcorpora, and cryptographic pack receipts (STUDY-03).
class ResearchNotebook {
  const ResearchNotebook({
    this.schemaVersion = 1,
    required this.id,
    required this.title,
    this.author = '',
    this.createdAt = '',
    this.cells = const [],
    this.commandHistory = const [],
    this.subcorpora = const [],
    this.packReceipts = const [],
    this.pinnedRecipe = const {},
  });

  final int schemaVersion;
  final String id;
  final String title;
  final String author;
  final String createdAt;
  final List<NotebookCell> cells;
  final List<NotebookCommandEntry> commandHistory;
  final List<NotebookSubcorpusSelection> subcorpora;
  final List<NotebookPackReceipt> packReceipts;
  final Map<String, Object?> pinnedRecipe;

  /// Returns `true` if [info] carries a restricted, non-commercial,
  /// no-derivatives, unknown, or private licence/provenance whose text body
  /// must be withheld from public notebook exports by default.
  static bool isRestrictedPack(PackInfo info) {
    final lic = info.licence.id.toUpperCase();
    if (lic.contains('-NC') ||
        lic.contains('-ND') ||
        lic.contains('UNKNOWN') ||
        lic.contains('PRIVATE') ||
        lic.contains('NOC-NC')) {
      return true;
    }
    final meta = '${info.source} ${info.notes.join(' ')}'.toLowerCase();
    return meta.contains('private import') || meta.contains('restricted');
  }

  Set<String> get restrictedPackIds => {
    for (final r in packReceipts)
      if (r.restricted) r.id,
  };

  /// Stamps cryptographic SHA-256 and licence receipts for [packs].
  ResearchNotebook withPackReceipts(List<Pack> packs) {
    final byId = {for (final r in packReceipts) r.id: r};
    for (final p in packs) {
      byId[p.info.id] = NotebookPackReceipt(
        id: p.info.id,
        title: p.info.title,
        language: p.info.language,
        licence: p.info.licence.id,
        sha256: sha256Hex(p.bytes),
        restricted: isRestrictedPack(p.info),
      );
    }
    final sorted = byId.values.toList()..sort((a, b) => a.id.compareTo(b.id));
    return copyWith(packReceipts: sorted);
  }

  ResearchNotebook copyWith({
    String? title,
    String? author,
    String? createdAt,
    List<NotebookCell>? cells,
    List<NotebookCommandEntry>? commandHistory,
    List<NotebookSubcorpusSelection>? subcorpora,
    List<NotebookPackReceipt>? packReceipts,
    Map<String, Object?>? pinnedRecipe,
  }) => ResearchNotebook(
    schemaVersion: schemaVersion,
    id: id,
    title: title ?? this.title,
    author: author ?? this.author,
    createdAt: createdAt ?? this.createdAt,
    cells: cells ?? this.cells,
    commandHistory: commandHistory ?? this.commandHistory,
    subcorpora: subcorpora ?? this.subcorpora,
    packReceipts: packReceipts ?? this.packReceipts,
    pinnedRecipe: pinnedRecipe ?? this.pinnedRecipe,
  );

  ResearchNotebook addCell(NotebookCell cell) => copyWith(cells: [...cells, cell]);

  /// Records a GUI or console filter/query command both in [commandHistory]
  /// and optionally as an editable command cell.
  ResearchNotebook recordCommand(
    String command, {
    String origin = 'gui',
    String recordedAt = '',
    bool ok = true,
    int elapsedMs = 0,
    bool appendCell = false,
    String cellTitle = '',
  }) {
    final trimmed = command.trim();
    if (trimmed.isEmpty) return this;
    final entry = NotebookCommandEntry(
      command: trimmed,
      origin: origin,
      recordedAt: recordedAt,
      ok: ok,
      elapsedMs: elapsedMs,
    );
    final nextCells = appendCell
        ? [
            ...cells,
            NotebookCell(
              id: 'c-${cells.length + 1}',
              kind: NotebookCellKind.command,
              title: cellTitle.isEmpty ? 'Command (${origin.toUpperCase()})' : cellTitle,
              command: trimmed,
            ),
          ]
        : cells;
    return copyWith(cells: nextCells, commandHistory: [...commandHistory, entry]);
  }

  /// Saves a named subcorpus selection with explicit inclusion/exclusion counts
  /// and appends a corresponding [NotebookCellKind.subcorpus] cell.
  ResearchNotebook saveSubcorpus(NotebookSubcorpusSelection selection) {
    final nextSubs = [
      for (final s in subcorpora)
        if (s.name != selection.name) s,
      selection,
    ];
    final summary =
        'Subcorpus "${selection.name}" from query `${selection.query}`: '
        'included ${selection.includedHits}/${selection.totalCandidates} hits '
        '(${selection.includedIds.length} works included, ${selection.excludedIds.length} excluded, '
        '${selection.excludedHits} hits excluded).';
    return copyWith(
      subcorpora: nextSubs,
      cells: [
        ...cells,
        NotebookCell(
          id: 'sub-${cells.length + 1}',
          kind: NotebookCellKind.subcorpus,
          title: 'Subcorpus: ${selection.name}',
          content: summary,
          subcorpus: selection,
        ),
      ],
    );
  }

  /// Serializes this notebook into a `.folio` workbench script that executes
  /// directly in `folio run`, `folio shell`, or `ConsolePage`, and round-trips
  /// back via [ResearchNotebook.fromFolioScript].
  String toFolioScript({bool includePrivate = false}) {
    final restricted = restrictedPackIds;
    final b = StringBuffer()
      ..writeln('# @notebook id=$id title=$title')
      ..writeln('# CrispFolio Research Notebook (.folio round-trip script)');
    for (final c in cells) {
      if (!includePrivate && (c.isPrivate || c.kind == NotebookCellKind.note)) continue;
      final header = [
        '# @cell id=${c.id} kind=${c.kind.name}',
        if (c.title.isNotEmpty) 'title=${c.title.replaceAll('\n', ' ')}',
        if (c.packId.isNotEmpty) 'pack=${c.packId}',
        if (c.ref.isNotEmpty) 'ref=${c.ref}',
        if (c.isPrivate) 'private=yes',
      ].join(' | ');
      b.writeln(header);
      if (c.kind == NotebookCellKind.command && c.command.isNotEmpty) {
        for (final line in const LineSplitter().convert(c.command)) {
          b.writeln(line);
        }
      } else if (c.kind == NotebookCellKind.passage) {
        final redact = !includePrivate && c.packId.isNotEmpty && restricted.contains(c.packId);
        final body = redact
            ? '[Restricted text omitted from public export — citation preserved]'
            : c.content;
        for (final line in const LineSplitter().convert(body)) {
          b.writeln('# > $line');
        }
      } else if (c.content.isNotEmpty) {
        for (final line in const LineSplitter().convert(c.content)) {
          b.writeln('# $line');
        }
      }
      b.writeln();
    }
    return b.toString().trimRight();
  }

  /// Reconstructs a [ResearchNotebook] from a `.folio` script produced by
  /// [toFolioScript] (or any plain `.folio` script).
  factory ResearchNotebook.fromFolioScript(String script, {String fallbackTitle = 'Notebook'}) {
    var nbId = 'notebook';
    var nbTitle = fallbackTitle;
    final parsedCells = <NotebookCell>[];

    String? curId;
    NotebookCellKind? curKind;
    var curTitle = '';
    var curPack = '';
    var curRef = '';
    var curPrivate = false;
    final buf = <String>[];

    void flush() {
      if (curKind == null) return;
      final body = buf.join('\n').trim();
      final id = curId ?? 'c-${parsedCells.length + 1}';
      if (curKind == NotebookCellKind.command) {
        if (body.isNotEmpty) {
          parsedCells.add(
            NotebookCell(
              id: id,
              kind: NotebookCellKind.command,
              title: curTitle,
              command: body,
              isPrivate: curPrivate,
            ),
          );
        }
      } else {
        parsedCells.add(
          NotebookCell(
            id: id,
            kind: curKind!,
            title: curTitle,
            content: body,
            packId: curPack,
            ref: curRef,
            isPrivate: curPrivate || curKind == NotebookCellKind.note,
          ),
        );
      }
      curId = null;
      curKind = null;
      curTitle = '';
      curPack = '';
      curRef = '';
      curPrivate = false;
      buf.clear();
    }

    for (final rawLine in const LineSplitter().convert(script)) {
      final trimmed = rawLine.trim();
      if (trimmed.startsWith('# @notebook ')) {
        final rest = trimmed.substring('# @notebook '.length);
        final idMatch = RegExp(r'id=([^\s]+)').firstMatch(rest);
        final titleMatch = RegExp(r'title=(.+)$').firstMatch(rest);
        if (idMatch != null) nbId = idMatch.group(1)!.trim();
        if (titleMatch != null) nbTitle = titleMatch.group(1)!.trim();
        continue;
      }
      if (trimmed.startsWith('# @cell ')) {
        flush();
        final parts = trimmed.substring('# @cell '.length).split(' | ');
        for (final part in parts) {
          for (final tok in part.split(RegExp(r'\s+'))) {
            if (tok.startsWith('id=')) curId = tok.substring(3);
            if (tok.startsWith('kind=')) {
              final kName = tok.substring(5);
              curKind =
                  NotebookCellKind.values.where((k) => k.name == kName).firstOrNull ??
                  NotebookCellKind.narrative;
            }
            if (tok.startsWith('pack=')) curPack = tok.substring(5);
            if (tok.startsWith('ref=')) curRef = tok.substring(4);
            if (tok == 'private=yes') curPrivate = true;
          }
          if (part.trim().startsWith('title=')) {
            curTitle = part.trim().substring(6);
          }
        }
        curKind ??= NotebookCellKind.narrative;
        continue;
      }
      if (curKind == null) {
        if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
        curKind = NotebookCellKind.command;
        curTitle = 'Command';
        buf.add(rawLine);
        continue;
      }
      if (curKind == NotebookCellKind.command) {
        if (trimmed.isNotEmpty) buf.add(rawLine);
      } else if (trimmed.startsWith('# > ')) {
        buf.add(trimmed.substring(4));
      } else if (trimmed.startsWith('# ')) {
        buf.add(trimmed.substring(2));
      } else if (trimmed == '#') {
        buf.add('');
      }
    }
    flush();

    return ResearchNotebook(id: nbId, title: nbTitle, cells: parsedCells);
  }

  /// Counts what private or restricted content is withheld when exporting
  /// publicly (`includePrivate: false`).
  Map<String, int> privacyRedactionSummary({bool includePrivate = false}) {
    if (includePrivate) {
      return const {
        'stripped_private_cells': 0,
        'stripped_private_notes': 0,
        'redacted_restricted_passages': 0,
      };
    }
    final restricted = restrictedPackIds;
    var strippedCells = 0;
    var strippedNotes = 0;
    var redactedPassages = 0;
    for (final c in cells) {
      if (c.isPrivate || c.kind == NotebookCellKind.note) {
        strippedCells++;
        continue;
      }
      if (c.privateNote.isNotEmpty) strippedNotes++;
      if (c.kind == NotebookCellKind.passage &&
          c.packId.isNotEmpty &&
          restricted.contains(c.packId)) {
        redactedPassages++;
      }
    }
    return {
      'stripped_private_cells': strippedCells,
      'stripped_private_notes': strippedNotes,
      'redacted_restricted_passages': redactedPassages,
    };
  }

  /// Exports a human-readable Markdown research notebook with optional
  /// embedded [MethodsAppendix] (stripping private notes and restricted text
  /// bodies by default).
  String toMarkdown({
    bool includePrivate = false,
    List<Pack> packs = const [],
    String toolVersion = 'CrispFolio',
  }) {
    final restricted = {
      ...restrictedPackIds,
      for (final p in packs)
        if (isRestrictedPack(p.info)) p.info.id,
    };
    final b = StringBuffer()
      ..writeln('# $title')
      ..writeln();
    if (author.isNotEmpty) b.writeln('- **Author:** $author');
    if (createdAt.isNotEmpty) b.writeln('- **Created:** $createdAt');
    b.writeln(
      '- **Export mode:** ${includePrivate ? 'Internal (includes private notes)' : 'Public (private notes & restricted texts withheld)'}',
    );
    b.writeln();

    for (final c in cells) {
      if (!includePrivate && (c.isPrivate || c.kind == NotebookCellKind.note)) continue;
      if (c.title.isNotEmpty) {
        b.writeln('## ${c.title}');
        b.writeln();
      }
      switch (c.kind) {
        case NotebookCellKind.narrative:
        case NotebookCellKind.note:
          b.writeln(c.content);
          b.writeln();
        case NotebookCellKind.command:
          b.writeln('```sh');
          b.writeln(c.command);
          b.writeln('```');
          if (c.outputText.isNotEmpty) {
            b.writeln();
            b.writeln('```text');
            b.writeln(c.outputText);
            b.writeln('```');
          }
          b.writeln();
        case NotebookCellKind.passage:
          final redact = !includePrivate && c.packId.isNotEmpty && restricted.contains(c.packId);
          final body = redact
              ? '[Restricted text omitted from public export — citation preserved]'
              : c.content;
          b.writeln('> $body');
          final cite = c.citation.isNotEmpty
              ? c.citation
              : '${c.packId}${c.ref.isNotEmpty ? ' ${c.ref}' : ''}';
          if (cite.isNotEmpty) b.writeln('> — *$cite*');
          b.writeln();
        case NotebookCellKind.table:
          if (c.tableRows.isNotEmpty) {
            final cols = c.tableRows.first.keys.toList();
            b.writeln('| ${cols.join(' | ')} |');
            b.writeln('|${List.filled(cols.length, '---').join('|')}|');
            for (final row in c.tableRows) {
              b.writeln('| ${cols.map((k) => '${row[k] ?? ''}').join(' | ')} |');
            }
            b.writeln();
          }
        case NotebookCellKind.figure:
          if (c.content.isNotEmpty) b.writeln(c.content);
          if (c.figureSvg.isNotEmpty) {
            b.writeln('*(Embedded SVG figure: ${c.figureSvg.length} chars)*');
          }
          b.writeln();
        case NotebookCellKind.subcorpus:
          b.writeln(c.content);
          if (c.subcorpus case final sc?) {
            b.writeln();
            b.writeln('| Field | Count / Value |');
            b.writeln('|---|---|');
            b.writeln('| Name | `${sc.name}` |');
            b.writeln('| Query | `${sc.query}` |');
            b.writeln('| Included hits | ${sc.includedHits} |');
            b.writeln('| Excluded hits | ${sc.excludedHits} |');
            b.writeln('| Total candidates | ${sc.totalCandidates} |');
            b.writeln('| Included works | ${sc.includedIds.join(', ')} |');
            if (sc.excludedIds.isNotEmpty) {
              b.writeln('| Excluded works | ${sc.excludedIds.join(', ')} |');
            }
          }
          b.writeln();
      }
      if (includePrivate && c.privateNote.isNotEmpty) {
        b.writeln('*Private note:* ${c.privateNote}');
        b.writeln();
      }
    }

    if (packs.isNotEmpty) {
      final app = buildMethodsAppendix(
        packs,
        title: '$title — Methods Appendix',
        script: toFolioScript(includePrivate: includePrivate),
        toolVersion: toolVersion,
      );
      b.writeln('---');
      b.writeln();
      b.writeln(app.toMarkdown());
    }
    return b.toString();
  }

  /// Exports a complete JSON publication bundle containing the sanitized
  /// notebook, cryptographic Methods Appendix, pinned recipe, `.folio` replay
  /// script, and R/Python starter bridges.
  Map<String, Object?> toPublicBundle({
    bool includePrivate = false,
    List<Pack> packs = const [],
    String toolVersion = 'CrispFolio',
  }) {
    final stamped = packs.isEmpty ? this : withPackReceipts(packs);
    final script = stamped.toFolioScript(includePrivate: includePrivate);
    final appendix = packs.isEmpty
        ? null
        : buildMethodsAppendix(
            packs,
            title: '$title — Methods Appendix',
            script: script,
            toolVersion: toolVersion,
          );
    return {
      'schema_version': schemaVersion,
      'export_mode': includePrivate ? 'internal' : 'public',
      'privacy_summary': stamped.privacyRedactionSummary(includePrivate: includePrivate),
      'notebook': stamped.toJson(includePrivate: includePrivate),
      'folio_script': script,
      if (appendix != null) 'methods_appendix': appendix.toJson(),
      if (pinnedRecipe.isNotEmpty) 'pinned_recipe': pinnedRecipe,
      'r_client': generateRBridgeClient(),
      'python_client': generatePythonBridgeClient(),
    };
  }

  Map<String, Object?> toJson({bool includePrivate = true}) {
    final restricted = restrictedPackIds;
    final outCells = <Map<String, Object?>>[];
    for (final c in cells) {
      if (!includePrivate && (c.isPrivate || c.kind == NotebookCellKind.note)) continue;
      outCells.add(c.toJson(includePrivate: includePrivate, restrictedPackIds: restricted));
    }
    return {
      'schema_version': schemaVersion,
      'id': id,
      'title': title,
      if (author.isNotEmpty) 'author': author,
      if (createdAt.isNotEmpty) 'created_at': createdAt,
      'cells': outCells,
      'command_history': [for (final h in commandHistory) h.toJson()],
      'subcorpora': [for (final s in subcorpora) s.toJson()],
      'pack_receipts': [for (final r in packReceipts) r.toJson()],
      if (pinnedRecipe.isNotEmpty) 'pinned_recipe': pinnedRecipe,
    };
  }

  factory ResearchNotebook.fromJson(Map<String, Object?> j) => ResearchNotebook(
    schemaVersion: (j['schema_version'] as num?)?.toInt() ?? 1,
    id: (j['id'] as String?)?.trim() ?? 'notebook',
    title: (j['title'] as String?)?.trim() ?? 'Research Notebook',
    author: (j['author'] as String?)?.trim() ?? '',
    createdAt: (j['created_at'] as String?)?.trim() ?? '',
    cells: [
      for (final c in (j['cells'] as List?) ?? const [])
        if (c is Map) NotebookCell.fromJson(c.cast<String, Object?>()),
    ],
    commandHistory: [
      for (final h in (j['command_history'] as List?) ?? const [])
        if (h is Map) NotebookCommandEntry.fromJson(h.cast<String, Object?>()),
    ],
    subcorpora: [
      for (final s in (j['subcorpora'] as List?) ?? const [])
        if (s is Map) NotebookSubcorpusSelection.fromJson(s.cast<String, Object?>()),
    ],
    packReceipts: [
      for (final r in (j['pack_receipts'] as List?) ?? const [])
        if (r is Map) NotebookPackReceipt.fromJson(r.cast<String, Object?>()),
    ],
    pinnedRecipe: j['pinned_recipe'] is Map
        ? (j['pinned_recipe'] as Map).cast<String, Object?>()
        : const {},
  );
}
