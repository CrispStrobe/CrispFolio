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

/// Where they are. A commit of its own, since these files are newer than the packs of
/// [CatalogueEntry.ourFiles].
const _finished =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/482f71be1491c845dd3a7f89375d8bd0422572b1/meaning';

Uri? finishedMeaning(String text, [String? model]) =>
    finishedMeanings.containsKey(text) && (model ?? finishedModel) == finishedModel
    ? Uri.parse('$_finished/$text.$finishedModel')
    : null;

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

  /// Compare prepared passages across languages using one multilingual
  /// model. No reference labels or aligned passage numbers enter the score.
  List<MeaningHit> crossLanguageHits(
    int passage,
    MeaningIndex target, {
    int limit = 5,
    double minimum = 0.60,
  }) {
    if (passage < 0 ||
        passage >= pack.passageCount ||
        limit <= 0 ||
        model != target.model ||
        _size == 0 ||
        _size != target._size ||
        !complete ||
        !target.complete ||
        pack.info.language == target.pack.info.language ||
        !meaningModels.any((m) => m.id == model && m.languages.isEmpty)) {
      return const [];
    }
    final query = direction(pack.start(passage), pack.end(passage));
    if (query == null || !query.any((x) => x != 0)) return const [];
    return target
        .nearest(query, limit: limit)
        .where((h) => h.score.isFinite && h.score >= minimum)
        .toList();
  }

  /// Three views of one retrieval. Related passages omit the inferred counterpart.
  /// Raw scores are preserved so that
  /// evidence from neighbouring passages never changes the similarity cutoff.
  ({
    List<MeaningHit> semantic,
    List<MeaningHit> contextual,
    List<MeaningHit> related,
    int? counterpart,
  })
  crossLanguageRankings(int passage, MeaningIndex target, {int limit = 5, double minimum = 0}) {
    if (limit <= 0) {
      return (semantic: const [], contextual: const [], related: const [], counterpart: null);
    }
    final candidates = crossLanguageHits(passage, target, limit: max(150, limit), minimum: minimum);
    final semantic = candidates.take(limit).toList();
    if (candidates.length < 2) {
      return (
        semantic: semantic,
        contextual: semantic,
        related: const [],
        counterpart: semantic.firstOrNull?.passage,
      );
    }

    // Find a likely counterpart without assuming aligned editions. Allow a
    // one-passage shift on either side for differing paragraph boundaries.
    final support = <int, double>{};
    for (final step in [-1, 1]) {
      final next = passage + step;
      if (next < 0 || next >= pack.passageCount) continue;
      final neighbour = direction(pack.start(next), pack.end(next));
      if (neighbour == null) continue;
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
        support[p] = (support[p] ?? 0) + max(scores[p + step] ?? 0.0, scores[p + 2 * step] ?? 0.0);
      }
    }
    double contextualScore(MeaningHit hit) => hit.score + 0.25 * (support[hit.passage] ?? 0);
    final anchor = candidates.reduce((a, b) => contextualScore(a) >= contextualScore(b) ? a : b);

    // Compare wording within the target language only. Keep the original
    // similarity as the public score and apply the minimum before reranking.
    Set<String> terms(MeaningHit hit) => fold(
      target.pack.text(hit.start, hit.end),
      target.pack.info.language,
    ).split(_echoBreaks).where((w) => w.length >= 4).toSet();
    final base = terms(anchor);
    if (base.isEmpty) {
      return (
        semantic: semantic,
        contextual: semantic,
        related: candidates.where((h) => h.passage != anchor.passage).take(limit).toList(),
        counterpart: anchor.passage,
      );
    }
    double rank(MeaningHit h) {
      final words = terms(h);
      final overlap = 2 * base.intersection(words).length / (1 + base.length + words.length);
      return h.score + 0.6 * overlap;
    }

    final ranks = {for (final h in candidates) h.passage: rank(h)};
    candidates.sort((a, b) {
      final cmp = ranks[b.passage]!.compareTo(ranks[a.passage]!);
      return cmp == 0 ? a.passage.compareTo(b.passage) : cmp;
    });
    final contextual = candidates.take(limit).toList();
    // Expand the shortlist in the target language, then retain only hits
    // that also clear the original query's similarity floor.
    final pivot = target.direction(anchor.start, anchor.end);
    if (pivot == null) {
      return (
        semantic: semantic,
        contextual: contextual,
        related: candidates.where((h) => h.passage != anchor.passage).take(limit).toList(),
        counterpart: anchor.passage,
      );
    }
    final nearby = {for (final h in target.nearest(pivot, limit: 150)) h.passage: h.score};
    final echoes = target._repeatedWording(anchor);
    final extra = {...nearby.keys, ...echoes.keys}..removeAll(candidates.map((h) => h.passage));
    if (extra.isNotEmpty) {
      for (final h in target.nearest(
        direction(pack.start(passage), pack.end(passage))!,
        limit: extra.length,
        where: extra.contains,
      )) {
        if (!h.score.isFinite || h.score < minimum) continue;
        ranks[h.passage] = rank(h);
        candidates.add(h);
      }
    }
    double weight(MeaningHit h) =>
        ranks[h.passage]! + 0.4 * (nearby[h.passage] ?? 0) + (echoes[h.passage] ?? 0);
    candidates.sort((a, b) {
      final cmp = weight(b).compareTo(weight(a));
      return cmp == 0 ? a.passage.compareTo(b.passage) : cmp;
    });
    final others = candidates.where((h) => h.passage != anchor.passage).take(limit).toList();
    return (
      semantic: semantic,
      contextual: contextual,
      related: others,
      counterpart: anchor.passage,
    );
  }

  // Recover embedded fragments even when surrounding prose dominates
  // the passage vector. Postings supply the shortlist without a text scan.
  Map<int, double> _repeatedWording(MeaningHit anchor) {
    final layer = pack.layer('form');
    if (layer == null || !layer.indexed) return const {};
    final votes = <int, double>{};
    final distinct = <int, int>{};
    final ids = {for (var t = anchor.start; t < anchor.end; t++) layer.id(t)};
    final terms =
        ids
            .where(
              (id) =>
                  layer.count(id) > 1 &&
                  layer.count(id) <= min(3000, max(8, pack.tokenCount ~/ 150)) &&
                  layer.terms[id].length >= 3,
            )
            .toList()
          ..sort((a, b) => layer.count(a).compareTo(layer.count(b)));
    for (final id in terms.take(24)) {
      final seen = <int>{};
      final rarity = log(pack.tokenCount / layer.count(id));
      for (final token in layer.firstPositions(id, 3000)) {
        final p = pack.passageOf(token);
        if (p != anchor.passage && seen.add(p)) {
          votes[p] = (votes[p] ?? 0) + rarity;
          distinct[p] = (distinct[p] ?? 0) + 1;
        }
      }
    }
    final best = votes.keys.toList()
      ..sort((a, b) {
        final cmp = votes[b]!.compareTo(votes[a]!);
        return cmp == 0 ? a.compareTo(b) : cmp;
      });
    final pairs = {
      for (var i = anchor.start + 1; i < anchor.end; i++) (layer.id(i - 1), layer.id(i)),
    };
    final result = <int, double>{};
    for (final p in best.take(100)) {
      final start = pack.start(p), end = pack.end(p);
      var run = 0, longest = 0;
      final shared = <(int, int)>{};
      for (var i = start + 1; i < end; i++) {
        final pair = (layer.id(i - 1), layer.id(i));
        if (pairs.contains(pair)) {
          shared.add(pair);
          longest = max(longest, ++run);
        } else {
          run = 0;
        }
      }
      final rare = votes[p]!;
      // A lone rare name plus a reporting verb is not evidence of reuse.
      if ((rare < 10 || distinct[p]! < 2) && shared.length < 2) continue;
      final cue = _attribution[pack.info.language.split('-').first];
      final reuse = cue != null && cue.hasMatch(fold(pack.passageText(p), pack.info.language));
      result[p] =
          min(0.35, rare * 0.008) +
          min(0.32, shared.length * 0.035 + longest * 0.03) +
          (reuse ? 0.36 : 0);
    }
    return result;
  }

  // The cue only modifies a passage with independent wording evidence.
  static final _attribution = {
    'en': RegExp(r'\b(?:written|fulfilled|scripture|prophet)\b'),
    'fr': RegExp(r'\b(?:ecrit|accompli|prophete)\b'),
    'de': RegExp(r'\b(?:geschrieben|erfullt|propheten)\b'),
    'la': RegExp(r'\b(?:scriptum|impleretur|prophetam)\b'),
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
  final own = await openMeaning(library, text, model: model);
  if (own != null && (own.complete || own.model != finishedModel)) return own;
  final address = finishedMeaning(text.info.id, model);
  if (address == null) return own;
  final bytes = await library.finishedDirections(address);
  final finished = MeaningIndex.read(text, finishedModel, bytes);
  if (!finished.complete || finished.stated != await finished.digest()) return own;
  await library.writeDirections(text.info.id, finishedModel, finished.bytes);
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
