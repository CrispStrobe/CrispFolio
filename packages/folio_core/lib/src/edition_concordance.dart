import 'dart:convert';

import 'fold.dart';

/// Current schema version for declarative `.edition-concordance.json(.gz)` datasets.
const int editionConcordanceSchemaVersion = 1;

final _validEditionConcordanceId = RegExp(r'^[a-z0-9][a-z0-9._-]{0,127}$');

/// Whether [id] is a safe, portable edition-concordance identifier (path-safe on
/// all filesystems and URL-safe for dataset hosting).
bool isValidEditionConcordanceId(String id) =>
    _validEditionConcordanceId.hasMatch(id) && !id.contains('..');

/// One scholarly edition or reference-numbering scheme inside an
/// [EditionConcordanceDocument] (e.g., Quint/Steer `DW`, Pfeiffer 1857,
/// Bekker, Stephanus, Cairo `Shifāʾ`, Bouyges, Dodds, Henry–Schwyzer, Leonine).
///
/// Prefix stripping and alias matching are entirely data-driven via [prefixes]
/// and [aliases], so no author-specific Dart parsing rules are needed.
class EditionScheme {
  const EditionScheme({
    required this.key,
    required this.label,
    this.editor = '',
    this.year = '',
    this.language = '',
    this.packId = '',
    this.licence = '',
    this.prefixes = const [],
    this.aliases = const [],
  });

  /// Short machine key used in [EditionConcordanceEntry.refs] (e.g. `dw`,
  /// `pfeiffer`, `stephanus`, `bekker`, `cairo`, `bouyges`).
  final String key;

  /// Human-readable edition label (e.g. `Quint/Steer (DW)`).
  final String label;
  final String editor;
  final String year;
  final String language;

  /// Optional CrispFolio pack ID corresponding to this edition when installed.
  final String packId;
  final String licence;

  /// Citation prefixes stripped during lookup (e.g. `['DW', 'Q', 'S', 'Pr.']`).
  final List<String> prefixes;

  /// Alternate names accepted when selecting this scheme by key/alias.
  final List<String> aliases;

  bool matchesKey(String query) {
    final q = _normKey(query);
    if (q.isEmpty) return false;
    if (_normKey(key) == q || _normKey(label) == q) return true;
    if (packId.isNotEmpty && _normKey(packId) == q) return true;
    for (final a in aliases) {
      if (_normKey(a) == q) return true;
    }
    return false;
  }

  /// Normalizes a citation string under this scheme's data-driven [prefixes].
  String normalizeRef(String raw) {
    var s = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (s.isEmpty) return '';
    // Try longest prefixes first so "Pfeiffer" wins over "Pf".
    final ordered = <String>[key, ...prefixes]..sort((a, b) => b.length.compareTo(a.length));
    final lower = s.toLowerCase();
    for (final p in ordered) {
      final pn = p.trim().toLowerCase();
      if (pn.isEmpty) continue;
      if (lower.startsWith(pn)) {
        final rest = s.substring(pn.length);
        if (rest.isEmpty) continue;
        final first = rest[0];
        if (first == ' ' || first == '.' || first == ':' || first == '-' || first == '#') {
          s = rest.replaceFirst(RegExp(r'^[\s.:#-]+'), '').trim();
          break;
        }
      }
    }
    return s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Whether [raw] explicitly starts with one of this scheme's declared prefixes.
  bool hasExplicitPrefix(String raw) {
    final trimmed = raw.trim().toLowerCase();
    if (trimmed.isEmpty) return false;
    final ordered = <String>[key, ...prefixes]..sort((a, b) => b.length.compareTo(a.length));
    for (final p in ordered) {
      final pn = p.trim().toLowerCase();
      if (pn.isEmpty) continue;
      if (trimmed.startsWith(pn) && trimmed.length > pn.length) {
        final next = trimmed[pn.length];
        if (next == ' ' || next == '.' || next == ':' || next == '-' || next == '#') {
          return true;
        }
      }
    }
    return false;
  }

  Map<String, Object?> toJson() => {
    'key': key,
    'label': label,
    if (editor.isNotEmpty) 'editor': editor,
    if (year.isNotEmpty) 'year': year,
    if (language.isNotEmpty) 'language': language,
    if (packId.isNotEmpty) 'pack_id': packId,
    if (licence.isNotEmpty) 'licence': licence,
    if (prefixes.isNotEmpty) 'prefixes': prefixes,
    if (aliases.isNotEmpty) 'aliases': aliases,
  };

  factory EditionScheme.fromJson(Map<String, Object?> j) {
    final key = (j['key'] ?? '').toString().trim();
    if (key.isEmpty) {
      throw const FormatException('EditionScheme requires a non-empty "key".');
    }
    final label = (j['label'] ?? key).toString().trim();
    return EditionScheme(
      key: key,
      label: label.isEmpty ? key : label,
      editor: (j['editor'] ?? '').toString().trim(),
      year: (j['year'] ?? '').toString().trim(),
      language: (j['language'] ?? '').toString().trim(),
      packId: (j['pack_id'] ?? j['packId'] ?? '').toString().trim(),
      licence: (j['licence'] ?? j['license'] ?? '').toString().trim(),
      prefixes: _stringList(j['prefixes']),
      aliases: _stringList(j['aliases']),
    );
  }
}

/// One canonical unit (sermon, treatise, dialogue, book, chapter, proposition,
/// epistle, or section) mapped across multiple scholarly edition schemes.
class EditionConcordanceEntry {
  const EditionConcordanceEntry({
    required this.id,
    this.kind = 'unit',
    this.canonicalTitle = '',
    this.incipit = '',
    this.loci = const [],
    this.authenticity = '',
    this.refs = const {},
    this.pages = const {},
    this.metadata = const {},
  });

  final String id;
  final String kind;
  final String canonicalTitle;

  /// Incipit, lemma, or opening cue in the original language.
  final String incipit;

  /// Associated canonical loci (e.g. biblical pericopes, parallel passages).
  final List<String> loci;
  final String authenticity;

  /// Edition scheme key → reference identifier (e.g. `{'dw': '52', 'pfeiffer': '87'}`).
  final Map<String, String> refs;

  /// Optional edition scheme key → page/line/folio span (e.g. `{'pfeiffer': '280,1-284,12'}`).
  final Map<String, String> pages;

  /// Arbitrary factual bibliographic metadata (e.g. volume, editor, manuscript witness).
  final Map<String, String> metadata;

  String? refFor(String schemeKey) {
    final direct = refs[schemeKey];
    if (direct != null && direct.trim().isNotEmpty) return direct;
    final target = _normKey(schemeKey);
    for (final e in refs.entries) {
      if (_normKey(e.key) == target && e.value.trim().isNotEmpty) return e.value;
    }
    return null;
  }

  String? pagesFor(String schemeKey) {
    final direct = pages[schemeKey];
    if (direct != null && direct.trim().isNotEmpty) return direct;
    final target = _normKey(schemeKey);
    for (final e in pages.entries) {
      if (_normKey(e.key) == target && e.value.trim().isNotEmpty) return e.value;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind,
    if (canonicalTitle.isNotEmpty) 'canonical_title': canonicalTitle,
    if (incipit.isNotEmpty) 'incipit': incipit,
    if (loci.isNotEmpty) 'loci': loci,
    if (authenticity.isNotEmpty) 'authenticity': authenticity,
    'refs': refs,
    if (pages.isNotEmpty) 'pages': pages,
    if (metadata.isNotEmpty) 'metadata': metadata,
  };

  factory EditionConcordanceEntry.fromJson(Map<String, Object?> j) {
    final id = (j['id'] ?? '').toString().trim();
    if (id.isEmpty) {
      throw const FormatException('EditionConcordanceEntry requires a non-empty "id".');
    }
    return EditionConcordanceEntry(
      id: id,
      kind: (j['kind'] ?? 'unit').toString().trim(),
      canonicalTitle: (j['canonical_title'] ?? j['canonicalTitle'] ?? j['title'] ?? '')
          .toString()
          .trim(),
      incipit: (j['incipit'] ?? j['latin_lemma'] ?? j['lemma'] ?? '').toString().trim(),
      loci: _stringList(j['loci'] ?? j['bible_ref']),
      authenticity: (j['authenticity'] ?? '').toString().trim(),
      refs: _stringMap(j['refs']),
      pages: _stringMap(j['pages']),
      metadata: _stringMap(j['metadata']),
    );
  }
}

/// Result of crosswalking one reference from [sourceScheme] to [targetScheme].
class ConcordanceCrosswalkResult {
  const ConcordanceCrosswalkResult({
    required this.concordanceId,
    required this.sourceScheme,
    required this.queryRef,
    required this.targetScheme,
    required this.found,
    required this.targetPresent,
    this.entry,
    this.sourceRef,
    this.targetRef,
    this.targetPages,
    this.note = '',
  });

  final String concordanceId;
  final String sourceScheme;
  final String queryRef;
  final String targetScheme;
  final bool found;
  final bool targetPresent;
  final EditionConcordanceEntry? entry;
  final String? sourceRef;
  final String? targetRef;
  final String? targetPages;
  final String note;

  Map<String, Object?> toJson() => {
    'concordance_id': concordanceId,
    'source_scheme': sourceScheme,
    'query_ref': queryRef,
    'target_scheme': targetScheme,
    'found': found,
    'target_present': targetPresent,
    if (sourceRef != null) 'source_ref': sourceRef,
    if (targetRef != null) 'target_ref': targetRef,
    if (targetPages != null) 'target_pages': targetPages,
    if (entry != null) 'entry': entry!.toJson(),
    if (note.isNotEmpty) 'note': note,
  };
}

/// Summary of edition coverage and pairwise scheme overlap in an
/// [EditionConcordanceDocument].
class EditionConcordanceCoverage {
  const EditionConcordanceCoverage({
    required this.concordanceId,
    required this.totalEntries,
    required this.byKind,
    required this.byScheme,
    required this.pairwiseOverlap,
  });

  final String concordanceId;
  final int totalEntries;
  final Map<String, int> byKind;
  final Map<String, int> byScheme;

  /// Keys formatted as `schemeA::schemeB` (lexicographically ordered).
  final Map<String, int> pairwiseOverlap;

  Map<String, Object?> toJson() => {
    'concordance_id': concordanceId,
    'total_entries': totalEntries,
    'by_kind': byKind,
    'by_scheme': byScheme,
    'pairwise_overlap': pairwiseOverlap,
  };
}

/// Universal, declarative multi-edition numbering concordance
/// (`.edition-concordance.json` / `.edition-concordance.json.gz`).
///
/// Replaces per-author hardcoded Dart concordances with one reusable pure-Dart
/// engine backed by external JSON/TSV datasets for any author or tradition
/// (Meister Eckhart, Aristotle, Plato, Proclus, Avicenna, Averroes, Plotinus,
/// Aquinas, Nicholas of Cusa, Maimonides, etc.).
class EditionConcordanceDocument {
  EditionConcordanceDocument({
    required this.id,
    required this.title,
    this.author = '',
    this.canonicalAuthorId = '',
    this.canonicalWorkId = '',
    this.description = '',
    this.licence = 'CC0-1.0',
    this.sourcesCited = const [],
    required Iterable<EditionScheme> schemes,
    required Iterable<EditionConcordanceEntry> entries,
    this.schemaVersion = editionConcordanceSchemaVersion,
  }) : schemes = List.unmodifiable(schemes),
       entries = List.unmodifiable(entries);

  final int schemaVersion;
  final String id;
  final String title;
  final String author;
  final String canonicalAuthorId;
  final String canonicalWorkId;
  final String description;
  final String licence;
  final List<String> sourcesCited;
  final List<EditionScheme> schemes;
  final List<EditionConcordanceEntry> entries;

  /// Looks up a declared [EditionScheme] by key, label, pack ID, or alias.
  EditionScheme? schemeFor(String keyOrAlias) {
    for (final s in schemes) {
      if (s.matchesKey(keyOrAlias)) return s;
    }
    return null;
  }

  /// Looks up an entry by canonical [id] (case-insensitive).
  EditionConcordanceEntry? byId(String entryId) {
    final q = entryId.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final e in entries) {
      if (e.id.toLowerCase() == q) return e;
    }
    return null;
  }

  /// Resolves all entries matching [rawRef] under [schemeKeyOrAlias].
  List<EditionConcordanceEntry> resolveAll(String schemeKeyOrAlias, String rawRef) {
    final scheme = schemeFor(schemeKeyOrAlias);
    final schemeKey = scheme?.key ?? schemeKeyOrAlias.trim();
    final q = scheme != null
        ? scheme.normalizeRef(rawRef)
        : rawRef.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (q.isEmpty) return const [];

    final hits = <EditionConcordanceEntry>[];
    for (final e in entries) {
      final candidate = e.refFor(schemeKey);
      if (candidate == null) continue;
      final normCandidate = scheme != null
          ? scheme.normalizeRef(candidate)
          : candidate.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
      if (normCandidate == q) hits.add(e);
    }
    return hits;
  }

  /// Resolves the first entry matching [rawRef] under [schemeKeyOrAlias].
  EditionConcordanceEntry? resolve(String schemeKeyOrAlias, String rawRef) {
    final all = resolveAll(schemeKeyOrAlias, rawRef);
    return all.isEmpty ? null : all.first;
  }

  /// Resolves an untyped reference string across canonical IDs and declared
  /// edition schemes (preferring explicit scheme prefixes such as `DW 52`,
  /// `Pf. 87`, `St. 327a`, `Bekker 1028a`).
  EditionConcordanceEntry? resolveAny(String rawRef) {
    final trimmed = rawRef.trim();
    if (trimmed.isEmpty) return null;

    final directId = byId(trimmed);
    if (directId != null) return directId;

    // 1. Explicit scheme prefix wins immediately.
    for (final s in schemes) {
      if (s.hasExplicitPrefix(trimmed)) {
        final hit = resolve(s.key, trimmed);
        if (hit != null) return hit;
      }
    }

    // 2. Unambiguous match across any scheme.
    EditionConcordanceEntry? unique;
    for (final s in schemes) {
      for (final hit in resolveAll(s.key, trimmed)) {
        if (unique == null) {
          unique = hit;
        } else if (unique.id != hit.id) {
          return null; // Ambiguous bare number without scheme prefix.
        }
      }
    }
    return unique;
  }

  /// Crosswalks [rawRef] from [fromScheme] to [toScheme], explicitly reporting
  /// when the entry exists in [fromScheme] but is absent in [toScheme].
  ConcordanceCrosswalkResult crosswalk(String fromScheme, String toScheme, String rawRef) {
    final srcScheme = schemeFor(fromScheme);
    final dstScheme = schemeFor(toScheme);
    final srcKey = srcScheme?.key ?? fromScheme.trim();
    final dstKey = dstScheme?.key ?? toScheme.trim();

    final entry = resolve(srcKey, rawRef);
    if (entry == null) {
      return ConcordanceCrosswalkResult(
        concordanceId: id,
        sourceScheme: srcKey,
        queryRef: rawRef.trim(),
        targetScheme: dstKey,
        found: false,
        targetPresent: false,
        note: 'No entry matching "$rawRef" in scheme "$srcKey".',
      );
    }

    final targetRef = entry.refFor(dstKey);
    final targetPages = entry.pagesFor(dstKey);
    return ConcordanceCrosswalkResult(
      concordanceId: id,
      sourceScheme: srcKey,
      queryRef: rawRef.trim(),
      targetScheme: dstKey,
      found: true,
      targetPresent: targetRef != null,
      entry: entry,
      sourceRef: entry.refFor(srcKey),
      targetRef: targetRef,
      targetPages: targetPages,
      note: targetRef == null
          ? 'Entry "${entry.id}" has no attested mapping in scheme "$dstKey".'
          : '',
    );
  }

  /// Diacritic-folded search across IDs, titles, incipits, loci, authenticity,
  /// edition references, and metadata.
  List<EditionConcordanceEntry> search(String query, {String language = 'en'}) {
    final q = fold(query.trim(), language);
    if (q.isEmpty) return entries;
    final out = <EditionConcordanceEntry>[];
    for (final e in entries) {
      if (_matchesFolded(e, q, language)) out.add(e);
    }
    return out;
  }

  bool _matchesFolded(EditionConcordanceEntry e, String q, String language) {
    if (fold(e.id, language).contains(q)) return true;
    if (e.canonicalTitle.isNotEmpty && fold(e.canonicalTitle, language).contains(q)) return true;
    if (e.incipit.isNotEmpty && fold(e.incipit, language).contains(q)) return true;
    if (e.authenticity.isNotEmpty && fold(e.authenticity, language).contains(q)) return true;
    for (final l in e.loci) {
      if (fold(l, language).contains(q)) return true;
    }
    for (final r in e.refs.entries) {
      if (fold('${r.key} ${r.value}', language).contains(q)) return true;
    }
    for (final m in e.metadata.values) {
      if (fold(m, language).contains(q)) return true;
    }
    return false;
  }

  /// Computes per-kind, per-scheme, and pairwise overlap statistics.
  EditionConcordanceCoverage coverageSummary() {
    final byKind = <String, int>{};
    final byScheme = <String, int>{for (final s in schemes) s.key: 0};
    final pairwise = <String, int>{};

    for (final e in entries) {
      byKind[e.kind] = (byKind[e.kind] ?? 0) + 1;
      final present = <String>[];
      for (final r in e.refs.entries) {
        if (r.value.trim().isEmpty) continue;
        byScheme[r.key] = (byScheme[r.key] ?? 0) + 1;
        present.add(r.key);
      }
      present.sort();
      for (var i = 0; i < present.length; i++) {
        for (var j = i + 1; j < present.length; j++) {
          final pair = '${present[i]}::${present[j]}';
          pairwise[pair] = (pairwise[pair] ?? 0) + 1;
        }
      }
    }

    return EditionConcordanceCoverage(
      concordanceId: id,
      totalEntries: entries.length,
      byKind: Map.unmodifiable(byKind),
      byScheme: Map.unmodifiable(byScheme),
      pairwiseOverlap: Map.unmodifiable(pairwise),
    );
  }

  /// Whether this concordance matches optional library filters.
  bool matchesFilter({String? packId, String? authorId, String? workId}) {
    if (packId != null && packId.trim().isNotEmpty) {
      final p = packId.trim().toLowerCase();
      if (!schemes.any((s) => s.packId.toLowerCase() == p)) return false;
    }
    if (authorId != null && authorId.trim().isNotEmpty) {
      final a = authorId.trim().toLowerCase();
      if (canonicalAuthorId.toLowerCase() != a && !author.toLowerCase().contains(a)) return false;
    }
    if (workId != null && workId.trim().isNotEmpty) {
      final w = workId.trim().toLowerCase();
      if (canonicalWorkId.toLowerCase() != w && id.toLowerCase() != w) return false;
    }
    return true;
  }

  /// Non-destructively merges [other] into this concordance by scheme key and
  /// entry ID (combining refs, pages, loci, and metadata for matching IDs).
  EditionConcordanceDocument merge(EditionConcordanceDocument other) {
    final mergedSchemes = <String, EditionScheme>{for (final s in schemes) s.key: s};
    for (final s in other.schemes) {
      mergedSchemes.putIfAbsent(s.key, () => s);
    }

    final mergedEntries = <String, EditionConcordanceEntry>{for (final e in entries) e.id: e};
    for (final e in other.entries) {
      final prev = mergedEntries[e.id];
      if (prev == null) {
        mergedEntries[e.id] = e;
      } else {
        mergedEntries[e.id] = EditionConcordanceEntry(
          id: prev.id,
          kind: prev.kind.isNotEmpty ? prev.kind : e.kind,
          canonicalTitle: prev.canonicalTitle.isNotEmpty ? prev.canonicalTitle : e.canonicalTitle,
          incipit: prev.incipit.isNotEmpty ? prev.incipit : e.incipit,
          loci: {...prev.loci, ...e.loci}.toList(),
          authenticity: prev.authenticity.isNotEmpty ? prev.authenticity : e.authenticity,
          refs: {...prev.refs, ...e.refs},
          pages: {...prev.pages, ...e.pages},
          metadata: {...prev.metadata, ...e.metadata},
        );
      }
    }

    return EditionConcordanceDocument(
      id: id,
      title: title,
      author: author.isNotEmpty ? author : other.author,
      canonicalAuthorId: canonicalAuthorId.isNotEmpty ? canonicalAuthorId : other.canonicalAuthorId,
      canonicalWorkId: canonicalWorkId.isNotEmpty ? canonicalWorkId : other.canonicalWorkId,
      description: description.isNotEmpty ? description : other.description,
      licence: licence.isNotEmpty ? licence : other.licence,
      sourcesCited: {...sourcesCited, ...other.sourcesCited}.toList(),
      schemes: mergedSchemes.values,
      entries: mergedEntries.values,
    );
  }

  Map<String, Object?> toJson() => {
    'schema': 'crispfolio.edition-concordance.v$schemaVersion',
    'schema_version': schemaVersion,
    'id': id,
    'title': title,
    if (author.isNotEmpty) 'author': author,
    if (canonicalAuthorId.isNotEmpty) 'canonical_author_id': canonicalAuthorId,
    if (canonicalWorkId.isNotEmpty) 'canonical_work_id': canonicalWorkId,
    if (description.isNotEmpty) 'description': description,
    'licence': licence,
    if (sourcesCited.isNotEmpty) 'sources_cited': sourcesCited,
    'schemes': [for (final s in schemes) s.toJson()],
    'entries': [for (final e in entries) e.toJson()],
  };

  String encodeJson({bool pretty = false}) =>
      pretty ? const JsonEncoder.withIndent('  ').convert(toJson()) : jsonEncode(toJson());

  /// Exports a portable flat TSV table (`id`, `kind`, `canonical_title`,
  /// `incipit`, `loci`, `authenticity`, followed by one `ref:<scheme>` column
  /// per declared scheme).
  String toTsv() {
    String cell(String s) => s.replaceAll('\t', ' ').replaceAll('\r', ' ').replaceAll('\n', ' ');
    final schemeKeys = [for (final s in schemes) s.key];
    final buf = StringBuffer()
      ..writeln(
        [
          'id',
          'kind',
          'canonical_title',
          'incipit',
          'loci',
          'authenticity',
          for (final k in schemeKeys) 'ref:$k',
        ].join('\t'),
      );
    for (final e in entries) {
      buf.writeln(
        [
          cell(e.id),
          cell(e.kind),
          cell(e.canonicalTitle),
          cell(e.incipit),
          cell(e.loci.join('; ')),
          cell(e.authenticity),
          for (final k in schemeKeys) cell(e.refFor(k) ?? ''),
        ].join('\t'),
      );
    }
    return buf.toString();
  }

  /// Exports a concise scholarly Markdown concordance table.
  String toMarkdown({int maxRows = 100}) {
    String md(String s) => s.replaceAll('|', r'\|').replaceAll('\n', ' ').trim();
    final schemeKeys = [for (final s in schemes) s.key];
    final buf = StringBuffer()..writeln('# $title');
    if (author.isNotEmpty || licence.isNotEmpty) {
      buf.writeln();
      final meta = <String>[
        if (author.isNotEmpty) 'Author: $author',
        'Entries: ${entries.length}',
        'Schemes: ${schemes.length}',
        if (licence.isNotEmpty) 'Licence: $licence',
      ];
      buf.writeln(meta.join(' · '));
    }
    buf
      ..writeln()
      ..writeln(
        '| ID | Kind | ${[for (final s in schemes) md(s.label)].join(' | ')} | Title / Incipit |',
      )
      ..writeln('| --- | --- | ${List.filled(schemes.length, '---').join(' | ')} | --- |');
    final shown = entries.take(maxRows);
    for (final e in shown) {
      final label = e.canonicalTitle.isNotEmpty ? e.canonicalTitle : e.incipit;
      final refsCols = [for (final k in schemeKeys) md(e.refFor(k) ?? '—')].join(' | ');
      buf.writeln('| `${md(e.id)}` | ${md(e.kind)} | $refsCols | ${md(label)} |');
    }
    if (entries.length > maxRows) {
      buf.writeln();
      buf.writeln('_Showing first $maxRows of ${entries.length} entries._');
    }
    return buf.toString();
  }

  /// Parses a universal `EditionConcordanceDocument` from JSON.
  ///
  /// Also transparently upgrades legacy `crispfolio.eckhart-concordance.v1`
  /// JSON datasets into the universal schema.
  factory EditionConcordanceDocument.fromJson(Map<String, Object?> j, {String? fallbackId}) {
    final schema = (j['schema'] ?? '').toString().trim();
    if (schema == 'crispfolio.eckhart-concordance.v1' ||
        (j.containsKey('sermons') && !j.containsKey('entries'))) {
      return EditionConcordanceDocument.fromLegacyEckhartJson(j, idOverride: fallbackId);
    }

    final rawId = (j['id'] ?? fallbackId ?? '').toString().trim();
    if (!isValidEditionConcordanceId(rawId)) {
      throw FormatException('Invalid or missing edition concordance id "$rawId".');
    }
    final title = (j['title'] ?? rawId).toString().trim();
    final rawSchemes = j['schemes'];
    final schemes = <EditionScheme>[
      if (rawSchemes is List)
        for (final item in rawSchemes)
          if (item is Map<Object?, Object?>) EditionScheme.fromJson(_castJsonMap(item)),
    ];
    final rawEntries = j['entries'];
    final entries = <EditionConcordanceEntry>[
      if (rawEntries is List)
        for (final item in rawEntries)
          if (item is Map<Object?, Object?>) EditionConcordanceEntry.fromJson(_castJsonMap(item)),
    ];

    // If entries reference scheme keys not explicitly listed in `schemes`, synthesize them.
    final knownKeys = {for (final s in schemes) s.key};
    for (final e in entries) {
      for (final k in e.refs.keys) {
        if (knownKeys.add(k)) {
          schemes.add(EditionScheme(key: k, label: k));
        }
      }
    }

    return EditionConcordanceDocument(
      schemaVersion: (j['schema_version'] as num?)?.toInt() ?? editionConcordanceSchemaVersion,
      id: rawId,
      title: title.isEmpty ? rawId : title,
      author: (j['author'] ?? '').toString().trim(),
      canonicalAuthorId: (j['canonical_author_id'] ?? j['canonicalAuthorId'] ?? '')
          .toString()
          .trim(),
      canonicalWorkId: (j['canonical_work_id'] ?? j['canonicalWorkId'] ?? '').toString().trim(),
      description: (j['description'] ?? '').toString().trim(),
      licence: (j['licence'] ?? j['license'] ?? 'CC0-1.0').toString().trim(),
      sourcesCited: _stringList(j['sources_cited'] ?? j['sourcesCited']),
      schemes: schemes,
      entries: entries,
    );
  }

  /// Imports a legacy `tool/eckhart_concordance.json` (`crispfolio.eckhart-concordance.v1`)
  /// dataset into the universal [EditionConcordanceDocument] representation.
  factory EditionConcordanceDocument.fromLegacyEckhartJson(
    Map<String, Object?> j, {
    String? idOverride,
  }) {
    final docId = (idOverride != null && isValidEditionConcordanceId(idOverride))
        ? idOverride
        : 'meister-eckhart-german';
    final rawRows = <Map<String, Object?>>[
      if (j['sermons'] is List)
        for (final row in j['sermons'] as List<Object?>)
          if (row is Map<Object?, Object?>) _castJsonMap(row),
      if (j['treatises'] is List)
        for (final row in j['treatises'] as List<Object?>)
          if (row is Map<Object?, Object?>) _castJsonMap(row),
    ];

    final entries = <EditionConcordanceEntry>[];
    for (final r in rawRows) {
      final id = (r['id'] ?? '').toString().trim();
      if (id.isEmpty) continue;
      final refs = <String, String>{};
      void addRef(String key, Object? value) {
        if (value == null) return;
        final s = value.toString().trim();
        if (s.isNotEmpty) refs[key] = s;
      }

      addRef('dw', r['dw']);
      addRef('pfeiffer', r['pfeiffer']);
      addRef('evans', r['evans']);
      addRef('paradisus', r['paradisus']);
      addRef('jostes', r['jostes']);
      addRef('sievers', r['sievers']);
      addRef('field_1909', r['field_1909']);

      final pages = <String, String>{};
      final pfPages = (r['pfeiffer_pages'] ?? '').toString().trim();
      if (pfPages.isNotEmpty) pages['pfeiffer'] = pfPages;

      final metadata = <String, String>{};
      final dwVol = (r['dw_volume'] ?? '').toString().trim();
      if (dwVol.isNotEmpty) metadata['dw_volume'] = dwVol;
      final dwEd = (r['dw_editor'] ?? '').toString().trim();
      if (dwEd.isNotEmpty) metadata['dw_editor'] = dwEd;

      final bibleRef = (r['bible_ref'] ?? '').toString().trim();
      entries.add(
        EditionConcordanceEntry(
          id: id,
          kind: (r['kind'] ?? 'sermon').toString().trim(),
          canonicalTitle: (r['canonical_title'] ?? '').toString().trim(),
          incipit: (r['latin_lemma'] ?? '').toString().trim(),
          loci: bibleRef.isEmpty ? const [] : [bibleRef],
          authenticity: (r['authenticity'] ?? '').toString().trim(),
          refs: refs,
          pages: pages,
          metadata: metadata,
        ),
      );
    }

    return EditionConcordanceDocument(
      id: docId,
      title: 'Meister Eckhart German Works Multi-Edition Concordance',
      author: 'Meister Eckhart',
      canonicalAuthorId: 'author:meister-eckhart',
      description: (j['description'] ?? '').toString().trim(),
      licence: (j['licence'] ?? 'CC0-1.0').toString().trim(),
      sourcesCited: _stringList(j['sources_cited']),
      schemes: eckhartEditionSchemes,
      entries: entries,
    );
  }
}

/// Standard declarative [EditionScheme] definitions for Meister Eckhart's German
/// works (shared by legacy JSON upgrades and `EckhartConcordance.toUniversal()`).
const List<EditionScheme> eckhartEditionSchemes = <EditionScheme>[
  EditionScheme(
    key: 'dw',
    label: 'Quint/Steer (DW)',
    editor: 'Josef Quint & Georg Steer',
    year: '1936-2024',
    language: 'gmh',
    prefixes: ['DW', 'Q', 'S', 'Pr.', 'Pr'],
    aliases: ['quint', 'steer', 'deutsche-werke'],
  ),
  EditionScheme(
    key: 'pfeiffer',
    label: 'Pfeiffer (1857)',
    editor: 'Franz Pfeiffer',
    year: '1857',
    language: 'gmh',
    prefixes: ['Pf.', 'Pf', 'Pfeiffer'],
    aliases: ['pf', 'pfeiffer-1857'],
  ),
  EditionScheme(
    key: 'paradisus',
    label: 'Paradisus anime intelligentis (Strauch 1919)',
    editor: 'Philipp Strauch',
    year: '1919',
    language: 'gmh',
    prefixes: ['Par.', 'Par', 'Paradisus'],
    aliases: ['par', 'strauch'],
  ),
  EditionScheme(
    key: 'jostes',
    label: 'Jostes (1895)',
    editor: 'Franz Jostes',
    year: '1895',
    language: 'gmh',
    prefixes: ['Jostes', 'J.'],
  ),
  EditionScheme(
    key: 'sievers',
    label: 'Sievers (1872)',
    editor: 'Eduard Sievers',
    year: '1872',
    language: 'gmh',
    prefixes: ['Sievers'],
  ),
  EditionScheme(
    key: 'field_1909',
    label: 'Claud Field (1909)',
    editor: 'Claud Field',
    year: '1909',
    language: 'en',
    prefixes: ['Field'],
    aliases: ['field', 'field1909'],
  ),
  EditionScheme(
    key: 'evans',
    label: 'C. de B. Evans (1924/1931)',
    editor: 'C. de B. Evans',
    year: '1924',
    language: 'en',
    prefixes: ['Evans'],
  ),
];

/// Parses an [EditionConcordanceDocument] from a UTF-8 JSON string.
EditionConcordanceDocument parseEditionConcordanceJson(String raw, {String? fallbackId}) {
  final dynamic decoded = jsonDecode(raw);
  if (decoded is! Map<Object?, Object?>) {
    throw const FormatException('Edition concordance JSON must be an object.');
  }
  return EditionConcordanceDocument.fromJson(_castJsonMap(decoded), fallbackId: fallbackId);
}

/// Parses an [EditionConcordanceDocument] from a flat TSV table produced by
/// [EditionConcordanceDocument.toTsv] or authored in a spreadsheet.
///
/// Recognized header columns: `id`, `kind`, `canonical_title` (or `title`),
/// `incipit`, `loci`, `authenticity`, `ref:<scheme>` (or any unknown column name
/// treated as a scheme key), and `pages:<scheme>`.
EditionConcordanceDocument parseEditionConcordanceTsv(
  String raw, {
  required String id,
  String title = '',
  String author = '',
  String licence = 'CC0-1.0',
}) {
  if (!isValidEditionConcordanceId(id)) {
    throw FormatException('Invalid edition concordance id "$id".');
  }
  final lines = raw
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .where((l) => l.trim().isNotEmpty)
      .toList();
  if (lines.length < 2) {
    throw const FormatException('Edition concordance TSV must have a header and at least one row.');
  }
  final headers = lines.first.split('\t').map((h) => h.trim()).toList();
  final schemeKeys = <String>[];
  final refCols = <int, String>{};
  final pageCols = <int, String>{};
  int? idCol, kindCol, titleCol, incipitCol, lociCol, authCol;

  for (var i = 0; i < headers.length; i++) {
    final h = headers[i];
    final low = h.toLowerCase();
    if (low == 'id') {
      idCol = i;
    } else if (low == 'kind') {
      kindCol = i;
    } else if (low == 'canonical_title' || low == 'title') {
      titleCol = i;
    } else if (low == 'incipit' || low == 'lemma') {
      incipitCol = i;
    } else if (low == 'loci' || low == 'bible_ref') {
      lociCol = i;
    } else if (low == 'authenticity') {
      authCol = i;
    } else if (low.startsWith('ref:') && h.length > 4) {
      final k = h.substring(4).trim();
      refCols[i] = k;
      if (!schemeKeys.contains(k)) schemeKeys.add(k);
    } else if (low.startsWith('pages:') && h.length > 6) {
      final k = h.substring(6).trim();
      pageCols[i] = k;
      if (!schemeKeys.contains(k)) schemeKeys.add(k);
    } else if (h.isNotEmpty) {
      // Allow plain scheme column names in user spreadsheets (e.g. `stephanus`, `bekker`).
      refCols[i] = h;
      if (!schemeKeys.contains(h)) schemeKeys.add(h);
    }
  }

  if (idCol == null) {
    throw const FormatException('Edition concordance TSV requires an "id" column.');
  }

  final entries = <EditionConcordanceEntry>[];
  for (var r = 1; r < lines.length; r++) {
    final cols = lines[r].split('\t');
    String at(int? idx) => (idx != null && idx < cols.length) ? cols[idx].trim() : '';
    final rowId = at(idCol);
    if (rowId.isEmpty) continue;
    final refs = <String, String>{};
    for (final e in refCols.entries) {
      final v = at(e.key);
      if (v.isNotEmpty) refs[e.value] = v;
    }
    final pages = <String, String>{};
    for (final e in pageCols.entries) {
      final v = at(e.key);
      if (v.isNotEmpty) pages[e.value] = v;
    }
    final rawLoci = at(lociCol);
    final loci = rawLoci.isEmpty
        ? const <String>[]
        : rawLoci.split(';').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    entries.add(
      EditionConcordanceEntry(
        id: rowId,
        kind: at(kindCol).isEmpty ? 'unit' : at(kindCol),
        canonicalTitle: at(titleCol),
        incipit: at(incipitCol),
        loci: loci,
        authenticity: at(authCol),
        refs: refs,
        pages: pages,
      ),
    );
  }

  return EditionConcordanceDocument(
    id: id,
    title: title.trim().isEmpty ? id : title.trim(),
    author: author.trim(),
    licence: licence.trim().isEmpty ? 'CC0-1.0' : licence.trim(),
    schemes: [for (final k in schemeKeys) EditionScheme(key: k, label: k)],
    entries: entries,
  );
}

String _normKey(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'[\s._-]+'), '');

Map<String, Object?> _castJsonMap(Map<Object?, Object?> raw) => {
  for (final e in raw.entries) e.key.toString(): e.value,
};

List<String> _stringList(Object? raw) {
  if (raw is List) {
    return [
      for (final x in raw)
        if (x != null && x.toString().trim().isNotEmpty) x.toString().trim(),
    ];
  }
  if (raw is String && raw.trim().isNotEmpty) return [raw.trim()];
  return const [];
}

Map<String, String> _stringMap(Object? raw) {
  if (raw is! Map<Object?, Object?>) return const {};
  final out = <String, String>{};
  for (final e in raw.entries) {
    final k = e.key?.toString().trim() ?? '';
    final v = e.value?.toString().trim() ?? '';
    if (k.isNotEmpty && v.isNotEmpty) out[k] = v;
  }
  return out;
}
