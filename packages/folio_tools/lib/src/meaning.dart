import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry;
import 'package:folio_translate/folio_translate.dart';

import 'library.dart';
import 'machine.dart' show plainForMachine;
import 'meaning_styles.g.dart';
import 'models.dart';
import 'translation.dart' show sameWork;

/// A library that can search by meaning: it holds the models and, for each
/// text, the directions of its passages.
abstract interface class MeaningLibrary implements Library {
  Set<String> get installedModels;
  Future<Encoder> encoder(MeaningSearchModel model);
  Future<Uint8List?> readDirections(String text, String model);
  Future<void> writeDirections(String text, String model, Uint8List bytes);

  /// The file at [address], or null if it is not to be had.
  Future<Uint8List?> finishedDirections(Uri address);
}

/// The texts whose directions we have made, so that nobody needs to wait for
/// them, with their size in MB. `tool/meanings.dart` made them, with the model
/// [finishedModel].
const finishedMeanings = {
  'wlc': 9,
  'lxx-swete': 11,
  'sblgnt': 3,
  'vulgata': 14,
  'luther': 12,
  'kjv': 14,
  'segond': 12,
  'reina-valera': 12,
  'vandyck': 12,
  'nestle1904': 3,
  'elberfelder': 12,
  'kautzsch': 12,
  'ylt': 12,
  'douay': 14,
  'lxx-brenton': 11,
  'brenton': 11,
  'bsb': 12,
  'persian-bible': 12,
};
const finishedModel = 'meaning';

/// Tier A (Public Domain and CC-BY-4.0) texts whose directions have been
/// precomputed with [finishedSemiticModel] (`crispembed-semitic-e5-base-q8_0`),
/// with their size in MB. See `tool/semitic_meanings_receipt.json`.
const finishedSemiticMeanings = {
  'pickthall': 5,
  'rodwell': 5,
  'quran-en-yusuf-ali': 5,
  'quran-en-palmer': 5,
  'quran-en-sale': 5,
  'kjv': 28,
  'vandyck': 24,
  'wlc': 18,
  'sblgnt': 6,
  'vulgata': 27,
  'luther': 24,
  'segond': 24,
  'syriac-aphrahat-demo-1': 1,
  'syriac-aphrahat-demo-3': 1,
  'syriac-aphrahat-demo-17': 1,
  'syriac-aphrahat-demo-22': 1,
  'syriac-narsai-jonah': 1,
  'syriac-narsai-creation-1': 1,
  'syriac-narsai-flood': 1,
  'syriac-narsai-moses': 1,
  'syriac-narsai-david-saul': 1,
  'syriac-narsai-solomon': 1,
  'syriac-narsai-three-children': 1,
  'syriac-peshitta-matthew': 1,
  'syriac-peshitta-luke': 1,
  'syriac-ephrem-nisibis-46': 1,
  'syriac-ephrem-nativity-2': 1,
};
const finishedSemiticModel = 'meaning-semitic';

/// Where they are. A commit of its own, since these files are newer than the packs of
/// [CatalogueEntry.ourFiles].
const _finished =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/482f71be1491c845dd3a7f89375d8bd0422572b1/meaning';

/// Pinned immutable Hugging Face revision for Tier A precomputed
/// `meaning-semitic` direction indexes (independently read-back verified).
const _finishedSemitic =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/13f35a3453222f51cabac3b388d9a708fbb583bf/meaning-semitic';

/// Size in MB of the precomputed direction index for [text] under [model], or
/// null if none is hosted.
int? finishedMeaningMegabytes(String text, [String? model]) {
  final wanted = model ?? finishedModel;
  if (wanted == finishedModel) return finishedMeanings[text];
  if (wanted == finishedSemiticModel) return finishedSemiticMeanings[text];
  return null;
}

Uri? finishedMeaning(String text, [String? model]) {
  final wanted = model ?? finishedModel;
  if (wanted == finishedModel && finishedMeanings.containsKey(text)) {
    return Uri.parse('$_finished/$text.$finishedModel');
  }
  if (wanted == finishedSemiticModel && finishedSemiticMeanings.containsKey(text)) {
    return Uri.parse('$_finishedSemitic/$text.$finishedSemiticModel');
  }
  return null;
}

/// A place that means something similar: tokens [start] to [end], and how
/// close they are, at most 1.
typedef MeaningHit = ({int passage, int start, int end, double score});

/// The directions of a text's passages, as a model sees them. Texts in the same
/// language all point much the same way, so what counts is how a passage
/// differs from the average of its text. That makes languages comparable.
class MeaningIndex {
  MeaningIndex(this.pack, this.model) : pieces = _divide(pack);

  /// Reads what was stored for this state of [pack], or starts afresh.
  factory MeaningIndex.read(Pack pack, String model, Uint8List? bytes) {
    final index = MeaningIndex(pack, model);
    if (bytes == null || bytes.length < 4) return index;
    final head = ByteData.sublistView(bytes).getUint32(0, Endian.little);
    if (head > bytes.length - 4) return index;
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(Uint8List.sublistView(bytes, 4, 4 + head)));
    } on FormatException {
      return index;
    }
    if (decoded is! Map<String, Object?>) return index;
    final info = decoded;
    if (info['model'] != model ||
        info['words'] != pack.tokenCount ||
        info['pieces'] != index.pieces.length) {
      return index;
    }
    final size = info['size'], done = info['done'];
    if (size is! int ||
        done is! int ||
        size < 0 ||
        done < 0 ||
        done > index.pieces.length ||
        (done > 0 && (size == 0 || done * size > bytes.length - 4 - head))) {
      return index;
    }
    index._size = size;
    if (info['digest'] case final String digest) index.stated = digest;
    for (var i = 0, at = 4 + head; i < done; i++, at += size) {
      index._rows.add(Int8List.sublistView(bytes, at, at + size));
    }
    return index;
  }

  final Pack pack;
  final String model;

  /// Passages, the long ones in parts: from which token to which.
  final List<({int passage, int start, int end})> pieces;
  int _size = 0;

  /// The direction of each piece. Only the direction counts, so every row may
  /// have a scale of its own.
  final _rows = <Int8List>[];
  Float32List? _mean;
  Float32List? _rowScale;
  Float32List? _rowBias;
  _LexicalIndex? _lexical;

  int get done => _rows.length;
  bool get complete => done == pieces.length;

  void add(Float32List direction) {
    _size = direction.length;
    var top = 0.0;
    for (final x in direction) {
      top = max(top, x.abs());
    }
    final by = top == 0 ? 0 : 127 / top, row = Int8List(_size);
    for (var i = 0; i < _size; i++) {
      row[i] = (direction[i] * by).round();
    }
    _rows.add(row);
    _mean = null;
    _rowScale = null;
    _rowBias = null;
  }

  Uint8List get bytes => _bytes(const {});

  /// The same for other devices, with the [digest].
  Future<Uint8List> finished() async => _bytes({'digest': await digest()});

  /// The [digest] of the text for which this was made, if it says so.
  String? stated;

  /// Tells whether another pack has the same words in the same pieces. A page
  /// can stay responsive meanwhile.
  Future<String> digest() async {
    late final Digest digest;
    final sink = sha256.startChunkedConversion(
      ChunkedConversionSink.withCallback((all) => digest = all.single),
    );
    for (var i = 0; i < pieces.length; i++) {
      sink.add(utf8.encode(i == 0 ? textOf(i) : '\n${textOf(i)}'));
      if (i % 200 == 199) await Future<void>.delayed(Duration.zero);
    }
    sink.close();
    return '$digest';
  }

  Uint8List _bytes(Map<String, String> more) {
    final head = utf8.encode(
      jsonEncode({
        ...more,
        'model': model,
        'words': pack.tokenCount,
        'pieces': pieces.length,
        'size': _size,
        'done': done,
      }),
    );
    final out = BytesBuilder(copy: false)
      ..add(Uint8List.sublistView(ByteData(4)..setUint32(0, head.length, Endian.little)))
      ..add(head);
    for (final row in _rows) {
      out.add(Uint8List.sublistView(row));
    }
    return out.takeBytes();
  }

  /// The length of row [i].
  double _length(Int8List row) {
    var sum = 0;
    for (var j = 0; j < row.length; j++) {
      sum += row[j] * row[j];
    }
    return sum == 0 ? 1 : sqrt(sum);
  }

  Float32List get mean => _mean ??= () {
    final sum = Float64List(_size);
    for (final row in _rows) {
      final by = 1 / _length(row);
      for (var j = 0; j < _size; j++) {
        sum[j] += row[j] * by;
      }
    }
    return Float32List.fromList([for (final x in sum) done == 0 ? 0 : x / done]);
  }();

  Float32List _centred(int i) {
    final row = _rows[i], by = 1 / _length(row), mean = this.mean, out = Float32List(_size);
    for (var j = 0; j < _size; j++) {
      out[j] = row[j] * by - mean[j];
    }
    return toLength1(out);
  }

  /// The direction of the tokens [from] to [to], or null if that part has not
  /// been prepared.
  Float32List? direction(int from, int to) {
    final out = Float32List(_size);
    var found = false;
    for (var i = 0; i < pieces.length; i++) {
      if (pieces[i].end <= from || pieces[i].start >= to) continue;
      if (i >= done) return null;
      final row = _centred(i);
      for (var j = 0; j < _size; j++) {
        out[j] += row[j];
      }
      found = true;
    }
    return found ? toLength1(out) : null;
  }

  /// What [passages] have in common: the average of their directions. It is the
  /// shorter, the less they agree. Null if none of them has been prepared.
  Float32List? average(Set<int> passages) {
    final out = Float32List(_size);
    var found = 0;
    for (var i = 0; i < done; i++) {
      if (!passages.contains(pieces[i].passage)) continue;
      final row = _centred(i);
      for (var j = 0; j < _size; j++) {
        out[j] += row[j];
      }
      found++;
    }
    if (found == 0) return null;
    for (var j = 0; j < _size; j++) {
      out[j] /= found;
    }
    return out;
  }

  /// Mean-centered, unit-length piece vectors for cross-lingual semantic reuse (DH-34).
  List<EmbeddedPiece> pieceVectors() => [
    for (var i = 0; i < done; i++)
      (passage: pieces[i].passage, start: pieces[i].start, end: pieces[i].end, vector: _centred(i)),
  ];

  void _prepareRowNorms() {
    if (_rowScale != null) return;
    final mean = this.mean;
    var ownMean = 0.0;
    for (var j = 0; j < _size; j++) {
      ownMean += mean[j] * mean[j];
    }
    final scale = Float32List(done);
    final bias = Float32List(done);
    for (var i = 0; i < done; i++) {
      final row = _rows[i];
      var square = 0, byMean = 0.0;
      for (var j = 0; j < _size; j++) {
        final x = row[j];
        square += x * x;
        byMean += x * mean[j];
      }
      final length = square == 0 ? 1.0 : sqrt(square);
      final apart = (square == 0 ? 0 : 1) - 2 * byMean / length + ownMean;
      if (apart >= 1e-9) {
        final invApart = 1.0 / sqrt(apart);
        scale[i] = square == 0 ? 0.0 : invApart / length;
        bias[i] = -invApart;
      }
    }
    _rowScale = scale;
    _rowBias = bias;
  }

  /// Unit direction of [passage], optionally blended with up to [contextWindow]
  /// same-section neighbouring passages (2x weight on the focal passage) so
  /// short verses carry their narrative pericope across non-parallel corpora.
  Float32List? _windowDirection(int passage, int contextWindow) {
    final center = direction(pack.start(passage), pack.end(passage));
    if (center == null || contextWindow <= 0) return center;
    final ref = pack.refs[passage];
    final dot = ref.indexOf('.');
    final prefix = dot < 0 ? ref : ref.substring(0, dot + 1);
    final out = Float32List(_size);
    for (var j = 0; j < _size; j++) {
      out[j] = 2.0 * center[j];
    }
    for (var step = -contextWindow; step <= contextWindow; step++) {
      if (step == 0) continue;
      final other = passage + step;
      if (other < 0 || other >= pack.passageCount) continue;
      final otherRef = pack.refs[other];
      if (dot < 0 ? otherRef.contains('.') : !otherRef.startsWith(prefix)) continue;
      final dir = direction(pack.start(other), pack.end(other));
      if (dir == null) continue;
      final w = 1.0 / step.abs();
      for (var j = 0; j < _size; j++) {
        out[j] += w * dir[j];
      }
    }
    return toLength1(out);
  }

  /// Compare prepared passages across languages using one multilingual
  /// model. No reference labels or aligned passage numbers enter the score.
  List<MeaningHit> crossLanguageHits(
    int passage,
    MeaningIndex target, {
    int limit = 5,
    double minimum = 0.60,
    bool allowSameLanguage = false,
    int contextWindow = 0,
  }) {
    if (passage < 0 ||
        passage >= pack.passageCount ||
        limit <= 0 ||
        model != target.model ||
        _size == 0 ||
        _size != target._size ||
        !complete ||
        !target.complete ||
        (!allowSameLanguage && pack.info.language == target.pack.info.language) ||
        !meaningModels.any((m) => m.id == model && m.languages.isEmpty)) {
      return const [];
    }
    final query = _windowDirection(passage, contextWindow);
    if (query == null || !query.any((x) => x != 0)) return const [];
    return target
        .nearest(query, limit: limit)
        .where((h) => h.score.isFinite && h.score >= minimum)
        .toList();
  }

  /// Three views of one retrieval. Related passages omit the inferred
  /// counterpart when neighbourhood alignment confirms that [target] contains a
  /// running translation of this work. Raw scores are preserved so that
  /// evidence from neighbouring passages never changes the [minimum] cutoff.
  ({
    List<MeaningHit> semantic,
    List<MeaningHit> contextual,
    List<MeaningHit> related,
    int? counterpart,
  })
  crossLanguageRankings(
    int passage,
    MeaningIndex target, {
    int limit = 5,
    double minimum = 0,
    bool allowSameLanguage = false,
    int contextWindow = 0,
  }) {
    if (limit <= 0) {
      return (semantic: const [], contextual: const [], related: const [], counterpart: null);
    }
    // Keep reader and benchmark shortlists identical through 300 results.
    final depth = max(300, limit);
    final candidates = crossLanguageHits(
      passage,
      target,
      limit: depth,
      minimum: minimum,
      allowSameLanguage: allowSameLanguage,
      contextWindow: contextWindow,
    );
    final semantic = candidates.take(limit).toList();
    if (candidates.isEmpty) {
      return (semantic: const [], contextual: const [], related: const [], counterpart: null);
    }
    final queryDir = _windowDirection(passage, contextWindow);
    if (candidates.length < 2 || queryDir == null) {
      return (semantic: semantic, contextual: semantic, related: semantic, counterpart: null);
    }

    // Find a likely counterpart without assuming aligned editions. Allow a
    // one-passage shift on either side for differing paragraph boundaries.
    final support = <int, double>{};
    final sideHits = <int, int>{};
    final maxSide = <int, double>{};
    var availableSides = 0;
    for (final step in [-1, 1]) {
      final next = passage + step;
      if (next < 0 || next >= pack.passageCount) continue;
      final neighbour = direction(pack.start(next), pack.end(next));
      if (neighbour == null) continue;
      availableSides++;
      final wanted = {
        for (final h in candidates)
          for (final d in [1, 2]) h.passage + d * step,
      };
      final scores = {
        for (final hit in target.nearest(neighbour, limit: wanted.length, where: wanted.contains))
          if (hit.score > 0.22) hit.passage: hit.score,
      };
      for (final h in candidates) {
        final p = h.passage;
        final best = max(scores[p + step] ?? 0.0, scores[p + 2 * step] ?? 0.0);
        if (best > 0) {
          support[p] = (support[p] ?? 0) + best;
          if (best > 0.22) sideHits[p] = (sideHits[p] ?? 0) + 1;
          if (best > (maxSide[p] ?? 0)) maxSide[p] = best;
        }
      }
    }
    // A sustained quotation can match both immediate neighbours. Look
    // farther out to distinguish its source translation from the quotation.
    // These votes only break competing alignments, never confirm one.
    final outer = <int, double>{};
    if (sideHits.length > 1) {
      for (final step in [-3, 3]) {
        final next = passage + step;
        if (next < 0 || next >= pack.passageCount) continue;
        final dir = direction(pack.start(next), pack.end(next));
        if (dir == null) continue;
        final wanted = {for (final p in sideHits.keys) p + step};
        for (final h in target.nearest(dir, limit: wanted.length, where: wanted.contains)) {
          if (h.score < 0.30) continue;
          final p = h.passage - step;
          outer[p] = (outer[p] ?? 0) + h.score;
        }
      }
    }
    double contextualScore(MeaningHit hit) =>
        hit.score + 0.25 * (support[hit.passage] ?? 0) + 0.35 * (outer[hit.passage] ?? 0);
    final anchor = candidates.reduce((a, b) => contextualScore(a) >= contextualScore(b) ? a : b);

    // Gate counterpart suppression on neighbourhood alignment confidence so
    // non-parallel corpora (e.g. OT -> NT-only, Quran <-> Bible) do not delete
    // their best semantic parallel as a hallucinated direct translation.
    // Two independent aligning neighbours (> 0.22 each) confirm an aligned
    // edition even in compressed cross-lingual spaces such as Latin.
    final anchorSupport = support[anchor.passage] ?? 0.0;
    final anchorSides = sideHits[anchor.passage] ?? 0;
    final anchorMaxSide = maxSide[anchor.passage] ?? 0.0;
    final hasCounterpart = switch (availableSides) {
      >= 2 => (anchorSides >= 2 && anchorSupport >= 0.44) || anchorMaxSide >= 0.65,
      1 => anchorSupport >= 0.35,
      _ => false,
    };
    if (!hasCounterpart) {
      // On non-parallel Semitic corpora (e.g. Arabic <-> Hebrew/Syriac), fuse
      // cross-lingual vectors with rare Semitic cognate alignment (suppressing
      // high-parallelomania generic tropes) without deleting the top hit.
      final srcSem = SemiticLanguage.parse(pack.info.language.split('-').first);
      final tgtSem = SemiticLanguage.parse(target.pack.info.language.split('-').first);
      if (srcSem != null && tgtSem != null && srcSem != tgtSem) {
        final srcText = pack.passageText(passage);
        final cogScores = <int, double>{};
        for (final h in candidates) {
          final report = alignSemiticCognates(
            srcText,
            srcSem,
            target.pack.passageText(h.passage),
            tgtSem,
          );
          if (report.distinctiveCount >= 2 &&
              report.parallelomaniaRisk != 'high' &&
              report.distinctiveScore > 0.15) {
            cogScores[h.passage] = report.distinctiveScore;
          }
        }
        if (cogScores.isNotEmpty) {
          final reranked = List<MeaningHit>.of(candidates);
          final byX = {for (final (i, h) in candidates.indexed) h.passage: i + 1};
          final byCogList = [
            for (final h in candidates)
              if (cogScores.containsKey(h.passage)) h,
          ]..sort((a, b) => cogScores[b.passage]!.compareTo(cogScores[a.passage]!));
          final byCog = {for (final (i, h) in byCogList.indexed) h.passage: i + 1};
          double fuseSem(MeaningHit h) {
            var s = 1.0 / (25 + byX[h.passage]!);
            if (byCog[h.passage] case final r?) s += 1.0 / (15 + r);
            return s;
          }

          final scores = {for (final h in reranked) h.passage: fuseSem(h)};
          reranked.sort((a, b) {
            final cmp = scores[b.passage]!.compareTo(scores[a.passage]!);
            return cmp == 0 ? a.passage.compareTo(b.passage) : cmp;
          });
          return (
            semantic: semantic,
            contextual: semantic,
            related: reranked.take(limit).toList(),
            counterpart: null,
          );
        }
      }
      if (allowSameLanguage && pack.info.language == target.pack.info.language) {
        // On non-parallel same-language cross-work pairs (e.g. English Quran <->
        // KJV, Greek LXX <-> Greek NT, Arabic Quran <-> Van Dyck), fuse vector
        // neighbours with IDF-weighted lexical containment without deleting #1.
        final lexical = target._lexicalIndex();
        final srcProfile = lexical.profileOfText(pack.passageText(passage));
        if (!srcProfile.isEmpty) {
          final lexHits = lexical.topMatches(srcProfile, limit: max(150, limit));
          final byPassage = {for (final h in candidates) h.passage: h};
          final extra = lexHits.keys.where((p) => !byPassage.containsKey(p)).toSet();
          if (extra.isNotEmpty) {
            for (final h in target.nearest(queryDir, limit: extra.length, where: extra.contains)) {
              if (!h.score.isFinite || h.score < minimum) continue;
              byPassage[h.passage] = h;
            }
          }
          final pool = byPassage.values.toList();
          final bySem = List<MeaningHit>.of(pool)..sort((a, b) => b.score.compareTo(a.score));
          final semRank = {for (final (i, h) in bySem.indexed) h.passage: i + 1};
          final lexScores = <int, double>{};
          for (final h in pool) {
            final s = lexHits[h.passage] ?? lexical.containment(srcProfile, h.passage);
            if (s >= 0.16) lexScores[h.passage] = s;
          }
          if (lexScores.isNotEmpty) {
            final byLexList = [
              for (final h in pool)
                if (lexScores.containsKey(h.passage)) h,
            ]..sort((a, b) => lexScores[b.passage]!.compareTo(lexScores[a.passage]!));
            final lexRank = {for (final (i, h) in byLexList.indexed) h.passage: i + 1};
            double fuseSame(MeaningHit h) {
              var s = 1.0 / (25 + semRank[h.passage]!);
              if (lexRank[h.passage] case final r?) {
                final lv = lexScores[h.passage] ?? 0.0;
                final strength = min(1.0, lv / 0.36);
                final semSupport = (h.score >= 0.14 || lv >= 0.45) ? 1.0 : 0.45;
                s += (1.2 * strength * semSupport) / (12 + r);
              }
              return s;
            }

            final scores = {for (final h in pool) h.passage: fuseSame(h)};
            pool.sort((a, b) {
              final cmp = scores[b.passage]!.compareTo(scores[a.passage]!);
              return cmp == 0 ? b.score.compareTo(a.score) : cmp;
            });
            return (
              semantic: semantic,
              contextual: semantic,
              related: pool.take(limit).toList(),
              counterpart: null,
            );
          }
        }
      }
      return (semantic: semantic, contextual: semantic, related: semantic, counterpart: null);
    }

    // Suppress the confirmed counterpart and its immediate pericope window
    // (anchor ± 2) in large aligned editions so adjacent verses from the same
    // passage on screen do not crowd out genuine cross-book parallels.
    final excluded = <int>{anchor.passage};
    if (target.pack.passageCount > 30) {
      for (final d in [-2, -1, 1, 2]) {
        final adj = anchor.passage + d;
        if (adj >= 0 && adj < target.pack.passageCount) {
          excluded.add(adj);
        }
      }
    } else if (target.pack.passageCount > 20) {
      final candidateMap = {for (final h in candidates) h.passage: h};
      for (final adj in [anchor.passage - 1, anchor.passage + 1]) {
        final hit = candidateMap[adj];
        if (hit != null &&
            hit.score >= max(0.45, anchor.score * 0.85) &&
            (support[adj] ?? 0.0) >= 0.35) {
          excluded.add(adj);
        }
      }
    }

    // Compare wording within the target language using lazy per-pack IDF
    // weights, stopword filtering, light stemming/lemmatization and asymmetric
    // containment so short embedded quotations are not penalized by verse length.
    final lexical = target._lexicalIndex();
    final anchorProfile = lexical.profile(anchor.passage);

    final contextualPool = List<MeaningHit>.of(candidates);
    final contextualRanks = {
      for (final h in contextualPool)
        h.passage:
            contextualScore(h) +
            (anchorProfile.isEmpty ? 0.0 : 0.50 * lexical.containment(anchorProfile, h.passage)),
    };
    contextualPool.sort((a, b) {
      final cmp = contextualRanks[b.passage]!.compareTo(contextualRanks[a.passage]!);
      return cmp == 0 ? a.passage.compareTo(b.passage) : cmp;
    });
    final contextual = contextualPool.take(limit).toList();

    // Expand the shortlist in the target language via both monolingual vector
    // neighbours of the confirmed counterpart and a rare-term lexical recall
    // pass (rescuing short quotations embedded inside longer verses).
    final pivot = target.direction(anchor.start, anchor.end);
    final nearby = pivot == null
        ? <int, double>{}
        : {for (final h in target.nearest(pivot, limit: depth)) h.passage: h.score};
    final lexicalHits = anchorProfile.isEmpty
        ? <int, double>{}
        : lexical.topMatches(anchorProfile, limit: depth, exclude: excluded);

    // A translated clause can share a passage with the next quotation, or
    // spill into the passage after a strong lexical hit. Recover candidates
    // before applying the normal vector and exclusion filters.
    final bridges = lexical.bridges(anchor.passage, lexicalHits, excluded);
    final byPassage = {for (final h in candidates) h.passage: h};
    final extraIds = <int>{...nearby.keys, ...lexicalHits.keys, ...bridges.keys}
      ..removeAll(byPassage.keys)
      ..removeAll(excluded);
    if (extraIds.isNotEmpty) {
      for (final h in target.nearest(queryDir, limit: extraIds.length, where: extraIds.contains)) {
        if (!h.score.isFinite || h.score < minimum) continue;
        byPassage[h.passage] = h;
      }
    }

    // Score any lexical-only candidates against the monolingual pivot vector so
    // all three modalities are comparable across the unified pool.
    if (pivot != null && lexicalHits.isNotEmpty) {
      final missingPivot = {
        for (final p in lexicalHits.keys)
          if (byPassage.containsKey(p) && !nearby.containsKey(p)) p,
      };
      if (missingPivot.isNotEmpty) {
        for (final h in target.nearest(
          pivot,
          limit: missingPivot.length,
          where: missingPivot.contains,
        )) {
          nearby[h.passage] = h.score;
        }
      }
    }

    final pool = [
      for (final h in byPassage.values)
        if (!excluded.contains(h.passage)) h,
    ];
    if (pool.isEmpty) {
      return (
        semantic: semantic,
        contextual: contextual,
        related: const [],
        counterpart: anchor.passage,
      );
    }
    // Compute IDF-weighted asymmetric containment for all pooled candidates so
    // semantic candidates also get exact lexical corroboration in rank fusion.
    // A reporting cue (e.g. "written", "fulfilled") contributes only when
    // independent multi-term wording evidence is already present.
    // A quotation can continue across a passage break. Compare the preceding
    // and following passages in order, within the confirmed target edition.
    final flanks = {
      for (final step in [-1, 1])
        if (lexical.sameSection(anchor.passage, step)) step: lexical.profile(anchor.passage + step),
    };
    final continuity = <int, double>{};
    final attributed = <int>{};
    final lexScores = <int, double>{};
    final cue = _attribution[target.pack.info.language.split('-').first.toLowerCase()];
    if (!anchorProfile.isEmpty) {
      for (final h in pool) {
        var s = lexicalHits[h.passage] ?? lexical.containment(anchorProfile, h.passage);
        if (s >= 0.16 && anchorProfile.terms.length >= 2) {
          var support = lexical.boundarySupport(anchorProfile, h.passage);
          if (cue != null &&
              s >= 0.25 &&
              lexical.sameSection(h.passage, -1) &&
              lexical.containment(anchorProfile, h.passage - 1) < 0.16 &&
              cue.hasMatch(
                fold(target.pack.passageText(h.passage - 1), target.pack.info.language),
              )) {
            support = max(support, 0.35);
          }
          // When a single source passage is divided in two, reward only
          // complementary wording. A repeated phrase in commentary is weak.
          for (final step in [-1, 1]) {
            if (!lexical.sameSection(h.passage, step)) continue;
            final adjacent = h.passage + step;
            final other = lexical.containment(anchorProfile, adjacent);
            if (other < 0.22 || !lexical.orderedPair(anchorProfile, adjacent)) continue;
            final overlap = lexical.containment(lexical.profile(h.passage), adjacent);
            if (overlap < 0.16) support = max(support, min(other, s));
          }
          for (final entry in flanks.entries) {
            if (entry.value.terms.length < 2 || !lexical.sameSection(h.passage, entry.key)) {
              continue;
            }
            final adjacent = h.passage + entry.key;
            // Require distinct evidence on the other side of the break.
            final aligned = lexical.containment(entry.value, adjacent);
            if (aligned < 0.25) continue;
            final repeated = lexical.containment(entry.value, h.passage);
            support = max(support, aligned - repeated);
          }
          if (support > 0) continuity[h.passage] = min(1.0, support);
        }
        if (s >= 0.16) {
          if (cue != null &&
              s >= 0.22 &&
              cue.hasMatch(fold(target.pack.passageText(h.passage), target.pack.info.language))) {
            attributed.add(h.passage);
            s += 0.18;
          }
          lexScores[h.passage] = s;
        }
      }
    }

    // Model-agnostic Reciprocal Rank Fusion (RRF) across cross-lingual
    // similarity, monolingual pivot similarity and target-language IDF lexical
    // containment.
    final byXling = List<MeaningHit>.of(pool)..sort((a, b) => b.score.compareTo(a.score));
    final xlingRank = {for (final (i, h) in byXling.indexed) h.passage: i + 1};

    final byPivot = [
      for (final h in pool)
        if ((nearby[h.passage] ?? 0.0) > 0.15) h,
    ]..sort((a, b) => nearby[b.passage]!.compareTo(nearby[a.passage]!));
    final pivotRank = {for (final (i, h) in byPivot.indexed) h.passage: i + 1};

    final byLex = [
      for (final h in pool)
        if (lexScores.containsKey(h.passage)) h,
    ]..sort((a, b) => lexScores[b.passage]!.compareTo(lexScores[a.passage]!));
    final lexRank = {for (final (i, h) in byLex.indexed) h.passage: i + 1};

    double rrf(MeaningHit h) {
      final p = h.passage;
      var score = 1.0 / (25 + xlingRank[p]!);
      if (pivotRank[p] case final r?) score += 1.15 / (25 + r);
      if (lexRank[p] case final r?) {
        // Scale lexical RRF smoothly by asymmetric IDF containment and require
        // minimal semantic support unless wording overlap is very strong, so
        // cliché bigrams with near-zero semantic similarity cannot displace
        // genuine parallels or paraphrases.
        final lexVal = lexScores[p] ?? 0.0;
        final strength = min(1.0, lexVal / 0.36);
        final semSupport = (h.score >= 0.14 || (nearby[p] ?? 0.0) >= 0.28 || lexVal >= 0.45)
            ? 1.0
            : 0.45;
        // Strong matches already saturate containment. Preserve attribution
        // evidence even when its lexical rank cannot increase further.
        score += 0.09 * (continuity[p] ?? 0.0) * semSupport;
        if (attributed.contains(p)) score += 0.025 * semSupport;
        score += (1.6 * strength * semSupport) / (10 + r);
      }
      return score + (bridges[p] ?? 0);
    }

    final fused = {for (final h in pool) h.passage: rrf(h)};
    pool.sort((a, b) {
      final cmp = fused[b.passage]!.compareTo(fused[a.passage]!);
      if (cmp != 0) return cmp;
      final raw = b.score.compareTo(a.score);
      return raw == 0 ? a.passage.compareTo(b.passage) : raw;
    });
    final others = pool.take(limit).toList();
    return (
      semantic: semantic,
      contextual: contextual,
      related: others,
      counterpart: anchor.passage,
    );
  }

  _LexicalIndex _lexicalIndex() => _lexical ??= _LexicalIndex(pack);

  // The cue only modifies a passage with independent wording evidence.
  static final _attribution = {
    'es': RegExp(r'\b(?:escrito|cumpliese|profeta|escritura|fue dicho|dice)\b'),
    'en': RegExp(r'\b(?:written|fulfilled|scripture|prophet|it is said|he saith|saith the lord)\b'),
    'fr': RegExp(r'\b(?:ecrit|accompli|prophete|ecriture|il est dit|a dit)\b'),
    'de': RegExp(r'\b(?:geschrieben|erfullt|propheten|schrift|gesagt|spricht)\b'),
    'la': RegExp(r'\b(?:scriptum|impleretur|prophetam|scriptura|dictum est|dicit)\b'),
  };

  static final _echoBreaks = RegExp(r'[^\p{L}]+', unicode: true);

  /// The passages closest to [direction], each at most once.
  List<MeaningHit> nearest(Float32List direction, {int limit = 20, bool Function(int)? where}) {
    _prepareRowNorms();
    final best = <int, MeaningHit>{}, mean = this.mean;
    final rowScale = _rowScale!, rowBias = _rowBias!;
    var ownDirection = 0.0;
    for (var j = 0; j < _size; j++) {
      ownDirection += mean[j] * direction[j];
    }
    for (var i = 0; i < done; i++) {
      final (:passage, :start, :end) = pieces[i];
      if (where != null && !where(passage)) continue;
      // The product of [_centred] and the direction, without making the former.
      final bias = rowBias[i];
      final double score;
      if (bias == 0.0) {
        score = 0.0;
      } else {
        final scale = rowScale[i];
        var byDirection = 0.0;
        if (scale != 0.0) {
          final row = _rows[i];
          for (var j = 0; j < _size; j++) {
            byDirection += row[j] * direction[j];
          }
        }
        score = byDirection * scale + ownDirection * bias;
      }
      if (score > (best[passage]?.score ?? double.negativeInfinity)) {
        best[passage] = (passage: passage, start: start, end: end, score: score);
      }
    }
    final hits = best.values.toList()..sort((a, b) => b.score.compareTo(a.score));
    return hits.take(limit).toList();
  }

  /// What the model reads for a piece.
  String textOf(int piece) =>
      forModel(meaningModel(model), _plain(pack, pieces[piece].start, pieces[piece].end));

  static final _stop = RegExp(r'[.;:!?…·؟؛۔׃]');

  static List<({int passage, int start, int end})> _divide(Pack pack) {
    final after = pack.layer('after')!;
    final out = <({int passage, int start, int end})>[];
    for (var p = 0; p < pack.passageCount; p++) {
      final end = pack.end(p);
      var start = pack.start(p), words = 0;
      if (end - start < 3) continue;
      for (var t = start; t < end; t++) {
        final gap = after.value(t);
        if (gap.isEmpty) continue;
        words++;
        // A short rest stays with the part before it.
        if (end - t < 15) break;
        if (words >= 90 || words >= 45 && _stop.hasMatch(gap)) {
          out.add((passage: p, start: start, end: t + 1));
          start = t + 1;
          words = 0;
        }
      }
      out.add((passage: p, start: start, end: end));
    }
    return out;
  }
}

String _plain(Pack pack, int from, int to) =>
    plainForMachine(pack.text(from, to), pack.info.language);

/// What [model] is to read for [text].
String forModel(MeaningSearchModel model, String text) => '${model.prompt}${text.trim()}';

final _styles = <(String, int), List<Float32List>>{};

/// Takes from [direction] what it says of the language and the kind of text
/// rather than of its meaning. The texts to search lose this with their
/// average, but a single sentence or word has none. So it loses the directions
/// that words, everyday sentences and verses of several languages have in
/// common, as `tool/meaning_styles.dart` found them.
Float32List withoutStyle(String model, Float32List direction) {
  final size = direction.length;
  final styles = _styles[(model, size)] ??= () {
    final known = meaningStyles[model];
    if (known == null || known.size != size) return const <Float32List>[];
    final bytes = base64.decode(known.data);
    return <Float32List>[
      for (var at = 0; at < bytes.length; at += size)
        toLength1(
          Float32List.fromList([for (var i = 0; i < size; i++) bytes[at + i].toSigned(8) / 1]),
        ),
    ];
  }();
  final out = Float32List.fromList(direction);
  for (final style in styles) {
    var share = 0.0;
    for (var i = 0; i < size; i++) {
      share += out[i] * style[i];
    }
    for (var i = 0; i < size; i++) {
      out[i] -= share * style[i];
    }
  }
  return toLength1(out);
}

MeaningSearchModel meaningModel(String id) => meaningModels.firstWhere(
  (m) => m.id == id,
  orElse: () => throw UserError(
    'There is no model "$id" for the search by meaning. There are: '
    '${meaningModels.map((m) => m.id).join(', ')}',
  ),
);

/// The state of [text] for [model]. Without it, one of the models for nearly
/// all languages: one for which the text has been prepared, or else the best
/// that is installed.
Future<MeaningIndex?> openMeaning(MeaningLibrary library, Pack text, {String? model}) async {
  MeaningIndex? best;
  if (model != null && !meaningModel(model).fits(text.info.language)) {
    throw UserError('"$model" does not know the language of ${text.info.id}');
  }
  for (final m in meaningModels) {
    if (model == null ? m.languages.isNotEmpty : m.id != model) continue;
    final stored = await library.readDirections(text.info.id, m.id);
    if (stored == null && !library.installedModels.contains(m.id)) continue;
    final index = MeaningIndex.read(text, m.id, stored);
    if (index.complete) return index;
    if (best == null || index.done > best.done) best = index;
  }
  return best;
}

/// The state of [text] to go on from with [prepareMeaning]. If we have made its
/// directions, they are fetched, which needs no model.
Future<MeaningIndex?> beginMeaning(MeaningLibrary library, Pack text, {String? model}) async {
  final wanted = model ?? finishedModel;
  final own = await openMeaning(library, text, model: model);
  if (own != null && (own.complete || own.model != wanted)) return own;
  final address = finishedMeaning(text.info.id, wanted);
  if (address == null) return own;
  final bytes = await library.finishedDirections(address);
  final finished = MeaningIndex.read(text, wanted, bytes);
  if (!finished.complete || finished.stated != await finished.digest()) return own;
  await library.writeDirections(text.info.id, wanted, finished.bytes);
  return finished;
}

/// Prepares a text for the search by meaning, from where [index] stops. Gives
/// the number of pieces done. The result is stored every now and then.
Stream<int> prepareMeaning(MeaningLibrary library, MeaningIndex index) async* {
  if (index.complete) return;
  final encoder = await library.encoder(meaningModel(index.model));
  Future<void> save() => library.writeDirections(index.pack.info.id, index.model, index.bytes);
  final clock = Stopwatch()..start();
  try {
    final rest = [for (var i = index.done; i < index.pieces.length; i++) index.textOf(i)];
    await for (final direction in encoder.encode(rest)) {
      index.add(direction);
      if (clock.elapsed.inSeconds >= 30) {
        await save();
        clock.reset();
      }
      yield index.done;
    }
  } finally {
    // Also when the listener has heard enough.
    if (index.done > 0) await save();
  }
}

/// What to look for: words of the user, or a place in a text.
class Meaning {
  Meaning.words(String words)
    : _text = words.replaceAllMapped(_pointed, (m) => plainForMachine(m[0]!, 'ar')),
      pack = null,
      from = 0,
      to = 0;

  Meaning.place(Pack this.pack, this.from, this.to) : _text = _plain(pack, from, to);

  final Pack? pack;
  final int from, to;
  final String _text;
  final _directions = <String, Float32List>{};

  /// The passages that have all the words typed, by text.
  final _having = <String, (Pack, List<int>)?>{};
  final _averages = <(String, String), Float32List?>{};

  /// Where to look in [index]. A word or two tell the model little, but the
  /// passages that have them tell more. So their average is added: in a text of
  /// the same work, that of the same passages, or else that of the passages
  /// where the words stand. With such passages, no model is needed.
  Future<Float32List> directionIn(MeaningLibrary library, MeaningIndex index) async {
    final words = pack == null
        ? [for (final m in _word.allMatches(_text)) m[0]!]
        : const <String>[];
    if (words.isEmpty || words.length > _fewWords) return direction(library, index.model);
    final kind = meaningModel(index.model);
    final reads = kind.languages.isEmpty || _hebrew.hasMatch(_text);
    final own = reads && library.installedModels.contains(index.model)
        ? await direction(library, index.model)
        : null;
    final example = await _example(library, index, words, own);
    if (example == null) return own ?? await direction(library, index.model);
    if (own == null) return toLength1(example);
    return toLength1(
      Float32List.fromList([for (var i = 0; i < own.length; i++) own[i] + 4 * example[i]]),
    );
  }

  static const _fewWords = 3, _mostLanguages = 6, _mostPassages = 400;
  static final _word = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);

  /// The same word may mean something else in another language: `Gift` is
  /// poison in German. So the texts of each language are asked, and the language
  /// that fits the model's [own] idea of the words best is taken. Without that,
  /// the one whose passages agree most.
  Future<Float32List?> _example(
    MeaningLibrary library,
    MeaningIndex index,
    List<String> words,
    Float32List? own,
  ) async {
    final target = index.pack.info;
    Float32List? best;
    var most = double.negativeInfinity;
    void offer(Float32List? average) {
      if (average == null) return;
      var fit = 0.0;
      for (var i = 0; i < average.length; i++) {
        fit += average[i] * (own ?? average)[i];
      }
      if (fit > most) (best, most) = (average, fit);
    }

    // Two of each, for one may hold only a part of the work.
    final same = <String, List<PackInfo>>{};
    for (final info in [
      target,
      ...library.packs.where((p) => p.id != target.id && sameWork(p, target)),
    ]) {
      if (same.length == _mostLanguages && !same.containsKey(info.language)) continue;
      final list = same[info.language] ??= [];
      if (list.length < 2) list.add(info);
    }
    for (final texts in same.values) {
      final there = <int>{};
      for (final info in texts) {
        if (await _look(library, info, words) case (final source, final passages)) {
          info.id == target.id
              ? there.addAll(passages)
              : there.addAll(passages.expand((p) => alongside(source, p, index.pack)));
        }
      }
      offer(index.average(there));
    }
    if (best != null) return best;
    // Other works, as far as they have been prepared.
    final languages = <String>{};
    for (final info in library.packs) {
      if (languages.length >= _mostLanguages || sameWork(info, target)) continue;
      final key = (info.id, index.model);
      if (!_averages.containsKey(key)) {
        final stored = await library.readDirections(info.id, index.model);
        if (stored == null || !languages.add(info.language)) continue;
        final found = await _look(library, info, words);
        _averages[key] = found == null
            ? null
            : MeaningIndex.read(found.$1, index.model, stored).average(found.$2.toSet());
      } else {
        languages.add(info.language);
      }
      offer(_averages[key]);
    }
    return best;
  }

  /// The passages of a text with all the [words], whose endings may differ.
  /// Null if there are none, or too many to say anything.
  Future<(Pack, List<int>)?> _look(
    MeaningLibrary library,
    PackInfo info,
    List<String> words,
  ) async {
    if (_having.containsKey(info.id)) return _having[info.id];
    final pack = await library.open(info.id);
    final found = {
      for (final query in [
        words.map((w) => w.length < 4 ? w : '$w|$w?|$w??|$w???').join(' '),
        if (pack.layerNames.contains('lemma')) words.map((w) => 'lemma:$w').join(' '),
      ])
        for (final hit in Query.parse(query).run(pack)) hit.passage,
    };
    final all = found.toList()..sort(), step = max(1, (all.length / _mostPassages).ceil());
    return _having[info.id] = all.isEmpty || all.length * 10 > pack.passageCount
        ? null
        : (pack, [for (var i = 0; i < all.length; i += step) all[i]]);
  }

  static final _hebrew = RegExp('[\u05D0-\u05EA]');

  /// Hebrew and Arabic, which the model reads without vowel signs.
  static final _pointed = RegExp('[\u0590-\u06FF\u0750-\u077F\uFB1D-\uFDFF\uFE70-\uFEFC]+');

  /// The direction for [model]. A place in a prepared text needs no model.
  Future<Float32List> direction(MeaningLibrary library, String model) async =>
      _directions[model] ??= await () async {
        if (pack case final pack?) {
          final stored = await library.readDirections(pack.info.id, model);
          final known = MeaningIndex.read(pack, model, stored).direction(from, to);
          if (known != null) return known;
        }
        if (!library.installedModels.contains(model)) {
          throw UserError('This needs the model for the search by meaning');
        }
        final kind = meaningModel(model), language = pack?.info.language;
        if (language == null
            ? kind.languages.isNotEmpty && !_hebrew.hasMatch(_text)
            : !kind.fits(language)) {
          throw UserError('"$model" can only look for Hebrew');
        }
        return withoutStyle(
          model,
          await (await library.encoder(kind)).encode([forModel(kind, _text)]).first,
        );
      }();
}

typedef _LexTerm = ({String exact, String? stem, double exactIdf, double stemIdf});

class _PassageProfile {
  const _PassageProfile(this.terms, this.sequence, this.totalIdf);
  final List<_LexTerm> terms;
  final List<String> sequence;
  final double totalIdf;
  bool get isEmpty => terms.isEmpty;
}

/// Lazy per-pack lexical index for IDF-weighted asymmetric containment and
/// target-language rare-term candidate recall across inflected languages.
class _LexicalIndex {
  _LexicalIndex(this.pack) {
    final lang = pack.info.language.split('-').first.toLowerCase();
    _lang = lang;
    _stops = _stopwords[lang] ?? const {};
    final lemmaLayer = pack.layer('lemma');
    final textLayer = pack.layer('text');
    final n = pack.passageCount;

    _exactPerPassage = List<Set<String>>.filled(n, const {});
    _stemPerPassage = List<Set<String>>.filled(n, const {});
    _seqPerPassage = List<List<String>>.filled(n, const []);
    final exactDf = <String, int>{};
    final stemDf = <String, int>{};

    for (var p = 0; p < n; p++) {
      final words = _wordsFor(p, lemmaLayer, textLayer);
      if (words.isEmpty) continue;
      final exacts = <String>{};
      final stems = <String>{};
      final seq = <String>[];
      for (final w in words) {
        if (exacts.add(w)) {
          exactDf[w] = (exactDf[w] ?? 0) + 1;
        }
        String key = w;
        if (lemmaLayer == null) {
          final st = _stem(w, lang);
          if (st != null && st != w) {
            key = st;
            if (stems.add(st)) {
              stemDf[st] = (stemDf[st] ?? 0) + 1;
            }
          }
        }
        seq.add(key);
      }
      _exactPerPassage[p] = exacts;
      _stemPerPassage[p] = stems;
      _seqPerPassage[p] = seq;
    }

    _exactIdf = {for (final e in exactDf.entries) e.key: log((n + 1.0) / (e.value + 1.0))};
    _stemIdf = {for (final e in stemDf.entries) e.key: log((n + 1.0) / (e.value + 1.0))};

    // Build inverted postings for distinctive terms (<= 8% of corpus) so core
    // quotation words (e.g. father, mother, hear, see) remain recallable while
    // ultra-high-frequency vocabulary cannot flood candidate generation.
    final maxDf = max(80, n ~/ 12);
    _exactPostings = <String, List<int>>{};
    _stemPostings = <String, List<int>>{};
    _totalIdfPerPassage = Float64List(n);

    for (var p = 0; p < n; p++) {
      var total = 0.0;
      for (final w in _exactPerPassage[p]) {
        total += _exactIdf[w] ?? 0.0;
        final df = exactDf[w] ?? 0;
        if (df >= 2 && df <= maxDf) {
          (_exactPostings[w] ??= <int>[]).add(p);
        }
      }
      _totalIdfPerPassage[p] = total;
      for (final st in _stemPerPassage[p]) {
        final df = stemDf[st] ?? 0;
        if (df >= 2 && df <= maxDf) {
          (_stemPostings[st] ??= <int>[]).add(p);
        }
      }
    }
  }

  final Pack pack;
  late final String _lang;
  late final Set<String> _stops;
  late final List<Set<String>> _exactPerPassage;
  late final List<Set<String>> _stemPerPassage;
  late final List<List<String>> _seqPerPassage;
  late final Map<String, double> _exactIdf;
  late final Map<String, double> _stemIdf;
  late final Map<String, List<int>> _exactPostings;
  late final Map<String, List<int>> _stemPostings;
  late final Float64List _totalIdfPerPassage;

  List<String> _wordsFor(int p, Layer? lemmaLayer, Layer? textLayer) {
    final raw = <String>[];
    if (lemmaLayer != null && textLayer != null) {
      final from = pack.start(p), to = pack.end(p);
      for (var i = from; i < to; i++) {
        final lem = lemmaLayer.value(i);
        final piece = lem.isEmpty ? textLayer.value(i) : lem;
        raw.addAll(fold(piece, pack.info.language).split(MeaningIndex._echoBreaks));
      }
    } else {
      raw.addAll(fold(pack.passageText(p), pack.info.language).split(MeaningIndex._echoBreaks));
    }
    return [
      for (final w in raw)
        if (w.length >= 3 && !_stops.contains(w)) w,
    ];
  }

  Map<int, double> bridges(int anchor, Map<int, double> hits, Set<int> excluded) {
    Set<ReceptionConcept> concepts(int p) => ReceptionConcept.inText(pack.passageText(p), _lang);
    final original = concepts(anchor);
    if (original.isEmpty) return const {};
    final result = <int, double>{};
    for (final step in [-1, 1]) {
      if (!sameSection(anchor, step)) continue;
      final neighbour = profile(anchor + step);
      final other = concepts(anchor + step);
      final distinctive = original.difference(other);
      if (other.length < 2 || distinctive.isEmpty || neighbour.terms.length < 2) continue;
      // Merged passage: wording from the neighbour plus a concept unique
      // to the current passage. Avoid promoting mere repeats of that neighbour.
      for (final hit in topMatches(neighbour, limit: 300, exclude: excluded).entries) {
        final evidence = concepts(hit.key);
        if (evidence.intersection(distinctive).isEmpty || evidence.intersection(other).length < 2) {
          continue;
        }
        result[hit.key] = max(result[hit.key] ?? 0, 0.18 + 0.08 * min(hit.value, 1.0));
      }
    }
    if (original.length >= 2) {
      // Split passage: two independent concepts in the continuation plus
      // a well-matched first half. Neither cue alone introduces a result.
      for (final hit in hits.entries.take(24)) {
        if (hit.value < 0.38) continue;
        for (final step in [-1, 1]) {
          final p = hit.key + step;
          if (excluded.contains(p) || !sameSection(hit.key, step)) continue;
          final shared = concepts(p).intersection(original);
          if (shared.length < 2 || shared.difference(concepts(hit.key)).isEmpty) continue;
          result[p] = max(result[p] ?? 0, 0.11 + 0.035 * min(3, shared.length));
        }
      }
    }
    return result;
  }

  // Require two distinct stems in source order, allowing intervening words.
  bool orderedPair(_PassageProfile anchor, int passage) {
    var earliest = anchor.sequence.length;
    for (final word in _seqPerPassage[passage]) {
      final i = anchor.sequence.indexOf(word);
      if (i < 0) continue;
      if (i > earliest) return true;
      earliest = i;
    }
    return false;
  }

  // An ordered phrase can straddle two target passages. At least two
  // distinct content words must belong to the result itself, and the other
  // side must add a word missing from it. Ignore repeated formula endings.
  double boundarySupport(_PassageProfile anchor, int passage) {
    final words = _seqPerPassage[passage];
    if (words.length < 2 || anchor.sequence.length < 3) return 0;
    for (final step in [-1, 1]) {
      if (!sameSection(passage, step)) continue;
      final neighbour = _seqPerPassage[passage + step];
      if (neighbour.isEmpty) continue;
      final extra = step < 0 ? neighbour.last : neighbour.first;
      if (words.contains(extra)) continue;
      final a = step < 0 ? extra : words[words.length - 2];
      final b = step < 0 ? words.first : words.last;
      final c = step < 0 ? words[1] : extra;
      if (a == b || b == c) continue;
      final seq = anchor.sequence;
      for (var i = 2; i < seq.length; i++) {
        if (seq[i - 2] == a && seq[i - 1] == b && seq[i] == c) return 0.65;
      }
    }
    return 0;
  }

  bool sameSection(int passage, int step) {
    final other = passage + step;
    if (other < 0 || other >= pack.passageCount) return false;
    final ref = pack.refs[passage];
    final end = ref.lastIndexOf('.');
    if (end < 0) return !pack.refs[other].contains('.');
    return pack.refs[other].startsWith(ref.substring(0, end + 1));
  }

  _PassageProfile profile(int passage) {
    if (passage < 0 || passage >= pack.passageCount) {
      return const _PassageProfile([], [], 0);
    }
    final exacts = _exactPerPassage[passage];
    if (exacts.isEmpty) return const _PassageProfile([], [], 0);
    final terms = <_LexTerm>[];
    var total = 0.0;
    for (final w in exacts) {
      final eIdf = _exactIdf[w] ?? 0.0;
      final st = _stemPerPassage[passage].isEmpty ? null : _stem(w, _lang);
      final validStem = st != null && st != w ? st : null;
      final sIdf = validStem == null ? 0.0 : (_stemIdf[validStem] ?? 0.0);
      terms.add((exact: w, stem: validStem, exactIdf: eIdf, stemIdf: sIdf));
      total += eIdf;
    }
    return _PassageProfile(terms, _seqPerPassage[passage], total);
  }

  /// Builds a lexical profile for external same-language text weighted by this
  /// target pack's IDF table (used for non-parallel cross-work retrieval).
  _PassageProfile profileOfText(String text) {
    final raw = fold(text, pack.info.language).split(MeaningIndex._echoBreaks);
    final words = [
      for (final w in raw)
        if (w.length >= 3 && !_stops.contains(w)) w,
    ];
    if (words.isEmpty) return const _PassageProfile([], [], 0);
    final seen = <String>{};
    final terms = <_LexTerm>[];
    final seq = <String>[];
    var total = 0.0;
    for (final w in words) {
      final st = _stem(w, _lang);
      final validStem = st != null && st != w ? st : null;
      seq.add(validStem ?? w);
      if (!seen.add(w)) continue;
      final eIdf = _exactIdf[w] ?? 0.0;
      final sIdf = validStem == null ? 0.0 : (_stemIdf[validStem] ?? 0.0);
      if (eIdf <= 0.0 && sIdf <= 0.0) continue;
      terms.add((exact: w, stem: validStem, exactIdf: eIdf, stemIdf: sIdf));
      total += eIdf > 0 ? eIdf : sIdf;
    }
    return _PassageProfile(terms, seq, total);
  }

  /// IDF-weighted asymmetric containment blending recall against the anchor
  /// with overlap against the shorter side plus an ordered-bigram phrase bonus
  /// so contiguous embedded quotations outrank scattered word coincidences.
  double containment(_PassageProfile anchor, int candidate) {
    if (anchor.isEmpty || candidate < 0 || candidate >= pack.passageCount) return 0.0;
    final candExact = _exactPerPassage[candidate];
    if (candExact.isEmpty) return 0.0;
    final candStems = _stemPerPassage[candidate];

    var matchedIdf = 0.0;
    var matchedCount = 0;
    for (final t in anchor.terms) {
      if (candExact.contains(t.exact)) {
        matchedIdf += t.exactIdf;
        matchedCount++;
      } else if (candStems.contains(t.exact)) {
        // Bare anchor root matches inflected candidate form (e.g. Vater <-> Vaters).
        matchedIdf += 0.80 * t.exactIdf;
        matchedCount++;
      } else if (t.stem != null && (candStems.contains(t.stem) || candExact.contains(t.stem))) {
        // Inflected anchor matches inflected or bare candidate (e.g. ehren <-> ehre, Vaters <-> Vater).
        matchedIdf += 0.75 * max(t.stemIdf, _exactIdf[t.stem!] ?? 0.0);
        matchedCount++;
      }
    }
    if (matchedCount == 0) return 0.0;
    if (anchor.terms.length >= 2 && matchedCount < 2) return 0.0;

    final candTotal = _totalIdfPerPassage[candidate];
    final byAnchor = matchedIdf / (anchor.totalIdf + 3.0);
    final byShorter = matchedIdf / (min(anchor.totalIdf, candTotal) + 3.0);
    var score = 0.5 * byAnchor + 0.5 * byShorter;

    // Reward contiguous phrase order (adjacent content stems in anchor that
    // appear in the same relative order within a 3-token window in candidate).
    final aSeq = anchor.sequence;
    final cSeq = _seqPerPassage[candidate];
    if (aSeq.length >= 2 && cSeq.length >= 2) {
      final positions = <String, List<int>>{};
      for (var i = 0; i < cSeq.length; i++) {
        (positions[cSeq[i]] ??= <int>[]).add(i);
      }
      var orderedPairs = 0;
      for (var i = 0; i + 1 < aSeq.length; i++) {
        final p1 = positions[aSeq[i]];
        final p2 = positions[aSeq[i + 1]];
        if (p1 == null || p2 == null) continue;
        var found = false;
        for (final x in p1) {
          for (final y in p2) {
            if (y > x && y - x <= 3) {
              found = true;
              break;
            }
          }
          if (found) break;
        }
        if (found) orderedPairs++;
      }
      if (orderedPairs > 0) {
        score += min(0.24, 0.08 * orderedPairs);
      }
    }
    return score;
  }

  /// Fast inverted-index recall of target passages sharing at least two
  /// distinctive terms/stems with [anchor].
  Map<int, double> topMatches(
    _PassageProfile anchor, {
    int limit = 150,
    Set<int> exclude = const {},
  }) {
    if (anchor.isEmpty || limit <= 0) return const {};
    final seenCount = <int, int>{};
    final roughScore = <int, double>{};

    for (final t in anchor.terms) {
      final matchedHere = <int>{};
      for (final posts in [_exactPostings[t.exact], _stemPostings[t.exact]]) {
        if (posts == null) continue;
        for (final p in posts) {
          if (exclude.contains(p)) continue;
          if (matchedHere.add(p)) {
            seenCount[p] = (seenCount[p] ?? 0) + 1;
            roughScore[p] = (roughScore[p] ?? 0.0) + t.exactIdf;
          }
        }
      }
      if (t.stem case final st?) {
        final w = 0.75 * max(t.stemIdf, _exactIdf[st] ?? 0.0);
        for (final posts in [_stemPostings[st], _exactPostings[st]]) {
          if (posts == null) continue;
          for (final p in posts) {
            if (exclude.contains(p)) continue;
            if (matchedHere.add(p)) {
              seenCount[p] = (seenCount[p] ?? 0) + 1;
              roughScore[p] = (roughScore[p] ?? 0.0) + w;
            }
          }
        }
      }
    }

    final minMatches = anchor.terms.length >= 2 ? 2 : 1;
    final shortlisted = [
      for (final e in seenCount.entries)
        if (e.value >= minMatches) e.key,
    ]..sort((a, b) => roughScore[b]!.compareTo(roughScore[a]!));

    final scored = <(int, double)>[];
    for (final p in shortlisted.take(max(limit * 3, 400))) {
      final s = containment(anchor, p);
      if (s > 0.14) scored.add((p, s));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return {for (final (p, s) in scored.take(limit)) p: s};
  }

  /// Lightweight inflection stemmer to recover German, Latin, French, Greek,
  /// English, Spanish and Semitic morphological variants without external NLP.
  static String? _stem(String w, String lang) {
    if (w.length < 4) return null;
    if (lang == 'ar') {
      if (w.startsWith('ال') && w.length >= 5) return w.substring(2);
      if (w.length >= 4 && 'وفبل'.contains(w[0])) return w.substring(1);
      return null;
    }
    if (lang == 'he' || lang == 'hbo') {
      if (w.length >= 4 && 'ובלכהמ'.contains(w[0])) return w.substring(1);
      return null;
    }
    final suffixes = switch (lang) {
      'de' => const [
        'ungen',
        'lichen',
        'ische',
        'esten',
        'sten',
        'ern',
        'est',
        'ten',
        'end',
        'en',
        'er',
        'es',
        'et',
        'st',
        'te',
        'e',
        'n',
        's',
      ],
      'la' => const [
        'orum',
        'arum',
        'ibus',
        'untur',
        'antur',
        'entur',
        'tatem',
        'tates',
        'tatis',
        'abit',
        'ebit',
        'avit',
        'erit',
        'em',
        'am',
        'um',
        'is',
        'os',
        'as',
        'us',
        'es',
        'ae',
        'ei',
        'it',
        'at',
        'et',
        'nt',
        'ns',
        'ur',
        'i',
        'o',
        'a',
        'e',
      ],
      'fr' => const [
        'ement',
        'aient',
        'ions',
        'erez',
        'ent',
        'ant',
        'ais',
        'ait',
        'ees',
        'es',
        'ez',
        'er',
        'ir',
        're',
        's',
        'e',
        'x',
      ],
      'grc' => const [
        'οντες',
        'ονται',
        'ουσιν',
        'εσθαι',
        'ομεν',
        'ειν',
        'ων',
        'ον',
        'ος',
        'ου',
        'οι',
        'αι',
        'ας',
        'ης',
        'ην',
        'ει',
        'εν',
        'ες',
        'α',
        'η',
        'ω',
        'ν',
        'ς',
      ],
      'es' => const [
        'mente',
        'ieron',
        'ando',
        'iendo',
        'ados',
        'adas',
        'es',
        'os',
        'as',
        'ar',
        'er',
        'ir',
        's',
        'o',
        'a',
        'e',
      ],
      _ => const [
        'ingly',
        'ation',
        'ness',
        'ment',
        'eth',
        'est',
        'ing',
        'ied',
        'ies',
        'ed',
        'es',
        'ly',
        'er',
        's',
      ],
    };
    for (final suf in suffixes) {
      if (w.endsWith(suf) && w.length - suf.length >= 3) {
        return w.substring(0, w.length - suf.length);
      }
    }
    return null;
  }

  static final Map<String, Set<String>> _stopwords = {
    'en': {
      'the',
      'and',
      'for',
      'not',
      'but',
      'his',
      'her',
      'him',
      'was',
      'are',
      'you',
      'all',
      'thy',
      'who',
      'out',
      'now',
      'let',
      'she',
      'our',
      'had',
      'has',
      'did',
      'may',
      'can',
      'yet',
      'nor',
      'that',
      'this',
      'with',
      'from',
      'have',
      'were',
      'they',
      'their',
      'which',
      'what',
      'there',
      'will',
      'shall',
      'your',
      'them',
      'into',
      'when',
      'then',
      'also',
      'unto',
      'thee',
      'thou',
      'thine',
      'hath',
      'hast',
      'shalt',
      'wilt',
      'upon',
      'over',
      'very',
      'more',
      'most',
      'much',
      'some',
      'such',
      'only',
      'even',
      'than',
      'whom',
      'whose',
      'been',
      'being',
      'said',
      'came',
    },
    'de': {
      'der',
      'die',
      'das',
      'und',
      'den',
      'dem',
      'des',
      'ein',
      'von',
      'mit',
      'auf',
      'fur',
      'aus',
      'bei',
      'ist',
      'war',
      'hat',
      'wir',
      'ihr',
      'sie',
      'als',
      'wie',
      'ich',
      'bis',
      'vor',
      'nur',
      'aber',
      'sprach',
      'nicht',
      'sich',
      'euch',
      'wird',
      'ihnen',
      'denn',
      'auch',
      'werden',
      'wenn',
      'sein',
      'eine',
      'dass',
      'oder',
      'seid',
      'eure',
      'soll',
      'sollt',
      'waren',
      'haben',
      'dieser',
      'mich',
      'dich',
      'eurem',
      'einem',
      'einen',
      'einer',
      'eines',
      'seinem',
      'seinen',
      'seiner',
      'diesem',
      'diesen',
      'durch',
      'nach',
      'uber',
      'unter',
      'noch',
      'schon',
      'sehr',
      'mehr',
      'mein',
      'dein',
      'unser',
      'euer',
      'weil',
      'damit',
      'sondern',
      'hatte',
      'kann',
    },
    'fr': {
      'les',
      'des',
      'une',
      'que',
      'qui',
      'est',
      'pas',
      'par',
      'sur',
      'aux',
      'ces',
      'ses',
      'mon',
      'ton',
      'son',
      'nos',
      'vos',
      'ils',
      'ont',
      'ete',
      'car',
      'donc',
      'mais',
      'avec',
      'pour',
      'vous',
      'dans',
      'leur',
      'point',
      'etait',
      'nous',
      'comme',
      'celui',
      'cette',
      'tous',
      'sont',
      'tout',
      'dit',
      'alors',
      'aussi',
      'votre',
      'sera',
      'ceux',
      'fait',
      'peut',
      'etre',
      'elle',
      'elles',
      'lui',
      'eux',
      'meme',
      'memes',
      'dont',
      'sans',
      'sous',
      'vers',
      'chez',
      'apres',
      'avant',
      'entre',
      'encore',
      'plus',
      'tres',
      'bien',
      'ainsi',
      'afin',
      'parce',
      'leurs',
    },
    'la': {
      'non',
      'est',
      'sed',
      'cum',
      'per',
      'pro',
      'sub',
      'nec',
      'aut',
      'vel',
      'tam',
      'iam',
      'hoc',
      'his',
      'qui',
      'quae',
      'quod',
      'autem',
      'dixit',
      'quia',
      'ejus',
      'vobis',
      'illi',
      'illis',
      'illum',
      'sunt',
      'erat',
      'fuit',
      'enim',
      'quis',
      'eius',
      'ipse',
      'mihi',
      'vestri',
      'ergo',
      'dicit',
      'dico',
      'dicens',
      'sicut',
      'vero',
      'igitur',
      'itaque',
      'tamen',
      'etiam',
      'super',
      'contra',
      'inter',
      'apud',
      'propter',
      'sine',
      'nisi',
      'quasi',
      'eum',
      'eos',
      'eis',
      'nos',
    },
    'grc': {
      'και',
      'του',
      'την',
      'των',
      'τοις',
      'τας',
      'της',
      'τον',
      'γαρ',
      'ουν',
      'δια',
      'εις',
      'απο',
      'επι',
      'υπο',
      'οτι',
      'αυτου',
      'αυτω',
      'προς',
      'ειπε',
      'αυτον',
      'τους',
      'αυτων',
      'υμιν',
      'ειπεν',
      'αυτοις',
      'αυτος',
      'αυτοι',
      'εγενετο',
      'υμων',
      'λεγω',
      'λεγει',
      'υμας',
      'τουτο',
      'αλλα',
      'τοτε',
      'εκεινος',
      'καθως',
      'αυτην',
      'κατα',
      'μετα',
      'περι',
      'παρα',
      'ουκ',
      'ουχ',
    },
    'es': {
      'los',
      'las',
      'una',
      'uno',
      'que',
      'por',
      'con',
      'sin',
      'del',
      'mas',
      'sus',
      'mis',
      'tus',
      'pero',
      'dijo',
      'porque',
      'para',
      'como',
      'esta',
      'este',
      'estos',
      'estas',
      'ellos',
      'ellas',
      'nosotros',
      'vosotros',
      'tambien',
      'sobre',
      'entre',
      'desde',
      'hasta',
      'donde',
      'cuando',
      'quien',
      'cual',
      'todo',
      'toda',
      'todos',
      'todas',
      'eran',
      'fueron',
      'sera',
      'sido',
    },
    'ar': {
      'من',
      'في',
      'علي',
      'الي',
      'عن',
      'هذا',
      'هذه',
      'ذلك',
      'تلك',
      'الذي',
      'التي',
      'الذين',
      'اللاتي',
      'كان',
      'كانت',
      'كانوا',
      'يكون',
      'تكون',
      'ليس',
      'فيه',
      'فيها',
      'منهم',
      'اليهم',
      'عليهم',
      'عند',
      'حتي',
      'كما',
      'لكن',
      'بين',
      'قبل',
      'بعد',
      'فوق',
      'تحت',
      'غير',
      'قال',
    },
    'he': {
      'אשר',
      'הזה',
      'הזאת',
      'אלה',
      'היה',
      'היתה',
      'יהיו',
      'לאמר',
      'אליו',
      'עליו',
      'ממנו',
      'אתם',
      'אותם',
      'להם',
      'בהם',
      'ויאמר',
      'כי',
      'אם',
      'על',
      'אל',
      'מן',
      'את',
      'כל',
    },
    'hbo': {
      'אשר',
      'הזה',
      'הזאת',
      'אלה',
      'היה',
      'היתה',
      'יהיו',
      'לאמר',
      'אליו',
      'עליו',
      'ממנו',
      'אתם',
      'אותם',
      'להם',
      'בהם',
      'ויאמר',
      'כי',
      'אם',
      'על',
      'אל',
      'מן',
      'את',
      'כל',
    },
  };
}
