/// Portable many-to-many and unaligned-span alignment exchange format across
/// paragraph, sentence, and word granularities (`EVD-02`).
///
/// Preserves direction, edition revisions/digests, model revision,
/// segmentation, settings, and reader edits across round trips, merges,
/// conflicts, and reinstalls. Pure Dart, no `dart:io`.
library;

import 'dart:convert';

import 'links.dart';
import 'numbering.dart';
import 'pack.dart';

/// Structural granularity of an alignment unit (`EVD-02`).
enum AlignmentGranularity { paragraph, sentence, word }

/// Provenance origin of an alignment unit (`EVD-02`).
enum AlignmentLinkOrigin {
  /// Produced automatically by a model or deterministic aligner.
  automatic,

  /// Supplied by an editorial or published reference alignment.
  editorial,

  /// Explicitly edited or confirmed by a human reader.
  reviewed,
}

/// Strategy when merging an incoming [AlignmentExchangeDocument] with local
/// reader edits (`EVD-02`).
enum AlignmentConflictResolution {
  /// Preserve local reader edits (`editedByReader == true`) over incoming rows.
  keepReaderEdits,

  /// Overwrite local units with incoming units on key collision.
  keepIncoming,

  /// Keep the local unit and also record the incoming alternative in conflicts.
  reportOnly,
}

/// One span inside a source or target edition, addressed by passage [ref] and
/// optional token half-open range `[startToken, endToken)` within that passage.
class AlignmentSpan {
  const AlignmentSpan({required this.ref, this.startToken, this.endToken, this.text = ''});

  final String ref;

  /// Zero-based half-open token range within [ref], or `null` for whole-passage
  /// / paragraph alignments.
  final int? startToken;
  final int? endToken;

  /// Optional surface wording captured at export time for staleness/reinstall
  /// verification.
  final String text;

  String get stableKey =>
      startToken == null ? ref : '$ref[$startToken:${endToken ?? startToken! + 1}]';

  Map<String, Object?> toJson() => {
    'ref': ref,
    if (startToken != null) 'startToken': startToken,
    if (endToken != null) 'endToken': endToken,
    if (text.isNotEmpty) 'text': text,
  };

  factory AlignmentSpan.fromJson(Map<String, Object?> json) => AlignmentSpan(
    ref: (json['ref'] as String? ?? '').trim(),
    startToken: (json['startToken'] as num?)?.toInt(),
    endToken: (json['endToken'] as num?)?.toInt(),
    text: (json['text'] as String? ?? '').trim(),
  );

  @override
  bool operator ==(Object other) =>
      other is AlignmentSpan &&
      other.ref == ref &&
      other.startToken == startToken &&
      other.endToken == endToken &&
      other.text == text;

  @override
  int get hashCode => Object.hash(ref, startToken, endToken, text);
}

/// One many-to-many or unaligned (`1:0` / `0:1`) correspondence unit (`EVD-02`).
class AlignmentUnit {
  const AlignmentUnit({
    required this.id,
    required this.granularity,
    required this.sourceSpans,
    required this.targetSpans,
    this.origin = AlignmentLinkOrigin.automatic,
    this.confidence,
    this.editedByReader = false,
    this.note = '',
    this.updatedAt,
  });

  final String id;
  final AlignmentGranularity granularity;
  final List<AlignmentSpan> sourceSpans;
  final List<AlignmentSpan> targetSpans;
  final AlignmentLinkOrigin origin;
  final double? confidence;
  final bool editedByReader;
  final String note;
  final DateTime? updatedAt;

  /// Whether one side is intentionally empty (unaligned omission or addition).
  bool get isUnaligned => sourceSpans.isEmpty || targetSpans.isEmpty;

  /// Whether either side spans multiple elements (`1:N`, `N:1`, or `M:N`).
  bool get isManyToMany => sourceSpans.length > 1 || targetSpans.length > 1;

  /// Deterministic correspondence signature for conflict detection across
  /// merges and reinstalls.
  String get conflictKey {
    final s = sourceSpans.map((e) => e.stableKey).join('+');
    final t = targetSpans.map((e) => e.stableKey).join('+');
    return '${granularity.name}:$s=>$t';
  }

  /// Anchor key representing the primary addressed span (used to detect when
  /// two alignments map the same span to different counterparts).
  String get anchorKey {
    final primary = targetSpans.isNotEmpty
        ? 't:${targetSpans.map((e) => e.stableKey).join('+')}'
        : 's:${sourceSpans.map((e) => e.stableKey).join('+')}';
    return '${granularity.name}:$primary';
  }

  AlignmentUnit copyWith({
    List<AlignmentSpan>? sourceSpans,
    List<AlignmentSpan>? targetSpans,
    AlignmentLinkOrigin? origin,
    double? confidence,
    bool? editedByReader,
    String? note,
    DateTime? updatedAt,
  }) => AlignmentUnit(
    id: id,
    granularity: granularity,
    sourceSpans: sourceSpans ?? this.sourceSpans,
    targetSpans: targetSpans ?? this.targetSpans,
    origin: origin ?? this.origin,
    confidence: confidence ?? this.confidence,
    editedByReader: editedByReader ?? this.editedByReader,
    note: note ?? this.note,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'granularity': granularity.name,
    'source': [for (final s in sourceSpans) s.toJson()],
    'target': [for (final t in targetSpans) t.toJson()],
    'origin': origin.name,
    if (confidence != null) 'confidence': confidence,
    if (editedByReader) 'editedByReader': true,
    if (note.isNotEmpty) 'note': note,
    if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
  };

  factory AlignmentUnit.fromJson(Map<String, Object?> json) => AlignmentUnit(
    id: (json['id'] as String? ?? '').trim(),
    granularity:
        AlignmentGranularity.values.asNameMap()[json['granularity'] as String?] ??
        AlignmentGranularity.word,
    sourceSpans: [
      for (final s in (json['source'] as List? ?? const <Object?>[]))
        if (s is Map<String, Object?>) AlignmentSpan.fromJson(s),
    ],
    targetSpans: [
      for (final t in (json['target'] as List? ?? const <Object?>[]))
        if (t is Map<String, Object?>) AlignmentSpan.fromJson(t),
    ],
    origin:
        AlignmentLinkOrigin.values.asNameMap()[json['origin'] as String?] ??
        AlignmentLinkOrigin.automatic,
    confidence: (json['confidence'] as num?)?.toDouble(),
    editedByReader: json['editedByReader'] == true,
    note: (json['note'] as String? ?? '').trim(),
    updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
  );
}

/// Complete provenance header preserved across alignment round trips, merges,
/// and edition reinstalls (`EVD-02`).
class AlignmentExchangeProvenance {
  const AlignmentExchangeProvenance({
    required this.sourceEditionId,
    required this.targetEditionId,
    this.direction = 'source-to-target',
    this.sourceLanguage = '',
    this.targetLanguage = '',
    this.sourceRevision = '',
    this.targetRevision = '',
    this.sourceSha256 = '',
    this.targetSha256 = '',
    this.modelId = '',
    this.modelRevision = '',
    this.segmentation = 'token',
    this.settings = const {},
  });

  final String sourceEditionId;
  final String targetEditionId;
  final String direction;
  final String sourceLanguage;
  final String targetLanguage;
  final String sourceRevision;
  final String targetRevision;
  final String sourceSha256;
  final String targetSha256;
  final String modelId;
  final String modelRevision;
  final String segmentation;
  final Map<String, Object?> settings;

  Map<String, Object?> toJson() => {
    'direction': direction,
    'sourceEditionId': sourceEditionId,
    'targetEditionId': targetEditionId,
    if (sourceLanguage.isNotEmpty) 'sourceLanguage': sourceLanguage,
    if (targetLanguage.isNotEmpty) 'targetLanguage': targetLanguage,
    if (sourceRevision.isNotEmpty) 'sourceRevision': sourceRevision,
    if (targetRevision.isNotEmpty) 'targetRevision': targetRevision,
    if (sourceSha256.isNotEmpty) 'sourceSha256': sourceSha256,
    if (targetSha256.isNotEmpty) 'targetSha256': targetSha256,
    if (modelId.isNotEmpty) 'modelId': modelId,
    if (modelRevision.isNotEmpty) 'modelRevision': modelRevision,
    'segmentation': segmentation,
    if (settings.isNotEmpty) 'settings': settings,
  };

  factory AlignmentExchangeProvenance.fromJson(Map<String, Object?> json) =>
      AlignmentExchangeProvenance(
        direction: (json['direction'] as String? ?? 'source-to-target').trim(),
        sourceEditionId: (json['sourceEditionId'] as String? ?? '').trim(),
        targetEditionId: (json['targetEditionId'] as String? ?? '').trim(),
        sourceLanguage: (json['sourceLanguage'] as String? ?? '').trim(),
        targetLanguage: (json['targetLanguage'] as String? ?? '').trim(),
        sourceRevision: (json['sourceRevision'] as String? ?? '').trim(),
        targetRevision: (json['targetRevision'] as String? ?? '').trim(),
        sourceSha256: (json['sourceSha256'] as String? ?? '').trim(),
        targetSha256: (json['targetSha256'] as String? ?? '').trim(),
        modelId: (json['modelId'] as String? ?? '').trim(),
        modelRevision: (json['modelRevision'] as String? ?? '').trim(),
        segmentation: (json['segmentation'] as String? ?? 'token').trim(),
        settings: Map<String, Object?>.unmodifiable(
          (json['settings'] as Map?)?.cast<String, Object?>() ?? const <String, Object?>{},
        ),
      );
}

/// One conflict recorded when merging two [AlignmentExchangeDocument]s.
class AlignmentMergeConflict {
  const AlignmentMergeConflict({
    required this.anchorKey,
    required this.localUnit,
    required this.incomingUnit,
    required this.kept,
  });

  final String anchorKey;
  final AlignmentUnit localUnit;
  final AlignmentUnit incomingUnit;

  /// `'local'` or `'incoming'`.
  final String kept;

  Map<String, Object?> toJson() => {
    'anchorKey': anchorKey,
    'kept': kept,
    'local': localUnit.toJson(),
    'incoming': incomingUnit.toJson(),
  };
}

/// Result of merging an incoming [AlignmentExchangeDocument] into a local one.
class AlignmentMergeResult {
  const AlignmentMergeResult({required this.document, required this.conflicts});

  final AlignmentExchangeDocument document;
  final List<AlignmentMergeConflict> conflicts;
}

/// Portable JSON-serializable alignment exchange document supporting
/// paragraph, sentence, and word many-to-many and unaligned spans (`EVD-02`).
class AlignmentExchangeDocument {
  const AlignmentExchangeDocument({
    this.schemaVersion = 2,
    required this.provenance,
    required this.units,
  });

  final int schemaVersion;
  final AlignmentExchangeProvenance provenance;
  final List<AlignmentUnit> units;

  int get unalignedCount => units.where((u) => u.isUnaligned).length;
  int get manyToManyCount => units.where((u) => u.isManyToMany).length;
  int get readerEditedCount => units.where((u) => u.editedByReader).length;

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'provenance': provenance.toJson(),
    'units': [for (final u in units) u.toJson()],
  };

  String encodeJson({bool pretty = false}) =>
      pretty ? const JsonEncoder.withIndent('  ').convert(toJson()) : jsonEncode(toJson());

  factory AlignmentExchangeDocument.fromJson(Map<String, Object?> json) {
    final version = (json['schemaVersion'] as num?)?.toInt() ?? 2;
    if (version < 1 || version > 2) {
      throw FormatException('Unsupported alignment exchange schemaVersion: $version');
    }
    final prov = json['provenance'];
    if (prov is! Map<String, Object?>) {
      throw const FormatException('Missing alignment exchange provenance');
    }
    return AlignmentExchangeDocument(
      schemaVersion: version,
      provenance: AlignmentExchangeProvenance.fromJson(prov),
      units: List<AlignmentUnit>.unmodifiable([
        for (final u in (json['units'] as List? ?? const <Object?>[]))
          if (u is Map<String, Object?>) AlignmentUnit.fromJson(u),
      ]),
    );
  }

  factory AlignmentExchangeDocument.decodeJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Alignment exchange root must be a JSON object');
    }
    return AlignmentExchangeDocument.fromJson(decoded);
  }

  /// Extracts word-level many-to-many and unaligned alignment units from
  /// [source] and [target] packs, preserving reader corrections stored in
  /// [correctedLinkLayer] (`EVD-02`).
  static AlignmentExchangeDocument extractWordLinks(
    Pack source,
    Pack target, {
    String modelId = '',
    String modelRevision = '',
    String segmentation = 'token',
    Map<String, Object?> settings = const {},
    bool includeUnaligned = true,
    int? maxPassages,
  }) {
    final correctedLayer = target.layer(correctedLinkLayer(source.info.id));
    final byPeople = linkedByPeople(source, target);
    final units = <AlignmentUnit>[];
    final targetText = target.layer('text')!;
    final sourceText = source.layer('text')!;
    final passageLimit = maxPassages == null
        ? target.passageCount
        : maxPassages.clamp(0, target.passageCount);

    var seq = 0;
    for (var tp = 0; tp < passageLimit; tp++) {
      final tStart = target.start(tp), tEnd = target.end(tp);
      final tRef = target.refs[tp];
      final sourcePassages = alongside(target, tp, source);
      final linkedByTargetToken = <int, List<TextLink>>{};
      for (final sp in sourcePassages) {
        for (final link in linksOf(source, sp, target)) {
          if (link.word >= tStart && link.word < tEnd) {
            (linkedByTargetToken[link.word] ??= []).add(link);
          }
        }
      }

      for (var t = tStart; t < tEnd; t++) {
        final rawCorrection = correctedLayer?.value(t) ?? '';
        final edited = rawCorrection.isNotEmpty;
        final hits = linkedByTargetToken[t] ?? const <TextLink>[];
        if (hits.isEmpty && !edited && !includeUnaligned) continue;

        final targetSpan = AlignmentSpan(
          ref: tRef,
          startToken: t - tStart,
          endToken: t - tStart + 1,
          text: targetText.value(t),
        );
        final sourceSpans = <AlignmentSpan>[];
        var sureAll = true;
        final seenSource = <int>{};
        for (final h in hits) {
          if (!seenSource.add(h.source)) continue;
          if (!h.sure) sureAll = false;
          final sp = source.passageOf(h.source);
          final off = h.source - source.start(sp);
          sourceSpans.add(
            AlignmentSpan(
              ref: source.refs[sp],
              startToken: off,
              endToken: off + 1,
              text: sourceText.value(h.source),
            ),
          );
        }

        final origin = edited
            ? AlignmentLinkOrigin.reviewed
            : byPeople
            ? AlignmentLinkOrigin.editorial
            : AlignmentLinkOrigin.automatic;

        units.add(
          AlignmentUnit(
            id: 'w${++seq}',
            granularity: AlignmentGranularity.word,
            sourceSpans: List<AlignmentSpan>.unmodifiable(sourceSpans),
            targetSpans: [targetSpan],
            origin: origin,
            confidence: edited ? 1.0 : (hits.isEmpty ? null : (sureAll ? 0.9 : 0.5)),
            editedByReader: edited,
          ),
        );
      }
    }

    return AlignmentExchangeDocument(
      provenance: AlignmentExchangeProvenance(
        sourceEditionId: source.info.id,
        targetEditionId: target.info.id,
        sourceLanguage: source.info.language,
        targetLanguage: target.info.language,
        sourceRevision: source.info.revision ?? '',
        targetRevision: target.info.revision ?? '',
        modelId: modelId,
        modelRevision: modelRevision,
        segmentation: segmentation,
        settings: Map<String, Object?>.unmodifiable(settings),
      ),
      units: List<AlignmentUnit>.unmodifiable(units),
    );
  }

  /// Merges [incoming] into this document, preserving reader edits according
  /// to [policy] and reporting all conflicting mappings (`EVD-02`).
  AlignmentMergeResult merge(
    AlignmentExchangeDocument incoming, {
    AlignmentConflictResolution policy = AlignmentConflictResolution.keepReaderEdits,
  }) {
    final byAnchor = <String, AlignmentUnit>{};
    final order = <String>[];
    for (final u in units) {
      if (!byAnchor.containsKey(u.anchorKey)) order.add(u.anchorKey);
      byAnchor[u.anchorKey] = u;
    }

    final conflicts = <AlignmentMergeConflict>[];
    for (final inc in incoming.units) {
      final key = inc.anchorKey;
      final local = byAnchor[key];
      if (local == null) {
        order.add(key);
        byAnchor[key] = inc;
        continue;
      }
      if (local.conflictKey == inc.conflictKey) {
        // Identical correspondence: promote reviewed status if either is reviewed.
        if (inc.editedByReader && !local.editedByReader) {
          byAnchor[key] = inc;
        }
        continue;
      }
      final keepLocal = switch (policy) {
        AlignmentConflictResolution.keepReaderEdits => local.editedByReader || !inc.editedByReader,
        AlignmentConflictResolution.keepIncoming => false,
        AlignmentConflictResolution.reportOnly => true,
      };
      if (!keepLocal) byAnchor[key] = inc;
      conflicts.add(
        AlignmentMergeConflict(
          anchorKey: key,
          localUnit: local,
          incomingUnit: inc,
          kept: keepLocal ? 'local' : 'incoming',
        ),
      );
    }

    return AlignmentMergeResult(
      document: AlignmentExchangeDocument(
        schemaVersion: schemaVersion,
        provenance: provenance,
        units: List<AlignmentUnit>.unmodifiable([for (final k in order) byAnchor[k]!]),
      ),
      conflicts: List<AlignmentMergeConflict>.unmodifiable(conflicts),
    );
  }

  /// Re-applies word-level reader-edited (or all when [onlyReaderEdits] is
  /// false) alignment units to [target] against [source], returning the
  /// resulting `link:=$sourceId` layer values so reader edits survive reinstalls
  /// (`EVD-02`).
  List<String> buildCorrectedLinkLayer(Pack source, Pack target, {bool onlyReaderEdits = true}) {
    final existing = target.layer(correctedLinkLayer(source.info.id));
    final values = [for (var t = 0; t < target.tokenCount; t++) existing?.value(t) ?? ''];

    for (final u in units) {
      if (u.granularity != AlignmentGranularity.word) continue;
      if (onlyReaderEdits && !u.editedByReader) continue;
      if (u.targetSpans.isEmpty) continue;

      for (final tSpan in u.targetSpans) {
        final tPassages = target.find(tSpan.ref);
        if (tPassages.isEmpty || tSpan.startToken == null) continue;
        final tp = tPassages.first;
        final places = linkPlaces(source, target, tp);
        final placePos = <int, int>{for (var i = 0; i < places.length; i++) places[i]: i + 1};

        final resolvedPlaces = <int>[];
        for (final sSpan in u.sourceSpans) {
          final sPassages = source.find(sSpan.ref);
          if (sPassages.isEmpty || sSpan.startToken == null) continue;
          final sp = sPassages.first;
          final sStart = source.start(sp) + sSpan.startToken!;
          final sEnd = source.start(sp) + (sSpan.endToken ?? sSpan.startToken! + 1);
          for (var st = sStart; st < sEnd && st < source.end(sp); st++) {
            final idx = placePos[st];
            if (idx != null && !resolvedPlaces.contains(idx)) resolvedPlaces.add(idx);
          }
        }
        resolvedPlaces.sort();
        final encoded = resolvedPlaces.isEmpty ? '0' : resolvedPlaces.join(' ');
        final tFrom = target.start(tp) + tSpan.startToken!;
        final tTo = target.start(tp) + (tSpan.endToken ?? tSpan.startToken! + 1);
        for (var tt = tFrom; tt < tTo && tt < target.end(tp); tt++) {
          values[tt] = encoded;
        }
      }
    }
    return values;
  }

  /// Converts word-level units in this document to a `Map<int, List<int>?>`
  /// suitable for [withLinks] / [LinkChange] (`EVD-02`).
  ///
  /// Only source tokens inside [linkPlaces] for the corresponding target
  /// passage are retained so stale or re-numbered reinstalls never throw
  /// [ArgumentError]; skipped stale units are omitted safely.
  Map<int, List<int>?> toLinkChanges(Pack source, Pack target, {bool onlyReaderEdits = false}) {
    final changes = <int, List<int>?>{};
    final validPlaces = <int, Set<int>>{};
    for (final u in units) {
      if (u.granularity != AlignmentGranularity.word) continue;
      if (onlyReaderEdits && !u.editedByReader) continue;
      if (u.targetSpans.isEmpty) continue;

      for (final tSpan in u.targetSpans) {
        final tPassages = target.find(tSpan.ref);
        if (tPassages.isEmpty || tSpan.startToken == null) continue;
        final tp = tPassages.first;
        final allowed = validPlaces[tp] ??= linkPlaces(source, target, tp).toSet();

        final resolvedSources = <int>[];
        for (final sSpan in u.sourceSpans) {
          final sPassages = source.find(sSpan.ref);
          if (sPassages.isEmpty || sSpan.startToken == null) continue;
          final sp = sPassages.first;
          final sStart = source.start(sp) + sSpan.startToken!;
          final sEnd = source.start(sp) + (sSpan.endToken ?? sSpan.startToken! + 1);
          for (var st = sStart; st < sEnd && st < source.end(sp); st++) {
            if (allowed.contains(st) && !resolvedSources.contains(st)) {
              resolvedSources.add(st);
            }
          }
        }
        if (u.sourceSpans.isNotEmpty && resolvedSources.isEmpty) continue;
        final tFrom = target.start(tp) + tSpan.startToken!;
        final tTo = target.start(tp) + (tSpan.endToken ?? tSpan.startToken! + 1);
        for (var tt = tFrom; tt < tTo && tt < target.end(tp); tt++) {
          changes[tt] = List<int>.unmodifiable(resolvedSources);
        }
      }
    }
    return changes;
  }
}
