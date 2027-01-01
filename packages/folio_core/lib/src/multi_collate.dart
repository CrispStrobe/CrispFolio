import 'dart:math' as math;

import 'fold.dart';
import 'pack.dart';
import 'similar.dart';

/// Editorial classification of a variation place (Stemmaweb / philological taxonomy).
enum VariantCategory {
  invariant,
  orthographic,
  omission,
  addition,
  transposition,
  grammatical,
  lexical,
  nonsense,
  substantive,
}

/// One witness input for [collateMultipleWitnesses].
class WitnessInput {
  const WitnessInput(this.siglum, this.tokens);

  final String siglum;
  final List<String> tokens;

  /// Creates a [WitnessInput] from a [Pack] (optionally restricted to one [passage]).
  factory WitnessInput.fromPack(String siglum, Pack pack, {int? passage}) {
    final text = pack.layer('text')!;
    final start = passage == null ? 0 : pack.start(passage);
    final end = passage == null ? pack.tokenCount : pack.end(passage);
    return WitnessInput(siglum, [for (var t = start; t < end; t++) text.value(t)]);
  }

  /// Keeps the tokens of the selected witness-local passages in their order.
  factory WitnessInput.fromPassages(String siglum, Pack pack, Iterable<int> passages) {
    final text = pack.layer('text')!;
    return WitnessInput(siglum, [
      for (final p in passages)
        for (var t = pack.start(p); t < pack.end(p); t++) text.value(t),
    ]);
  }
}

/// A detected transposition of tokens in [witness] between two variation segments.
typedef TranspositionLink = ({String witness, int fromSegment, int toSegment, String text});

/// One aligned segment (either invariant or a variation place) across all witnesses.
class CollationSegment {
  CollationSegment({
    required this.index,
    required this.readings,
    required this.normalized,
    required this.isVariant,
    required this.category,
  });

  final int index;

  /// Surface reading text per witness siglum (`''` for omission).
  final Map<String, String> readings;

  /// Normalized reading key per witness siglum (`''` for omission).
  final Map<String, String> normalized;

  final bool isVariant;
  VariantCategory category;

  /// Groups witness sigla by identical surface reading text.
  Map<String, List<String>> get groupedReadings {
    final out = <String, List<String>>{};
    readings.forEach((w, text) => (out[text] ??= []).add(w));
    return out;
  }

  /// Majority (or first-witness) reading text.
  String get majorityReading {
    final groups = groupedReadings.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return groups.isEmpty ? '' : groups.first.key;
  }
}

/// Full $N$-witness collation result (CollateX / Stemmaweb compatible).
class MultiCollation {
  const MultiCollation({
    required this.witnesses,
    required this.segments,
    required this.transpositions,
    required this.language,
  });

  final List<String> witnesses;
  final List<CollationSegment> segments;
  final List<TranspositionLink> transpositions;
  final String language;

  int get variantCount => segments.where((s) => s.isVariant).length;

  /// Returns a new [MultiCollation] with segment [segmentIndex] reclassified
  /// to [category] (Stemmaweb-style editorial variant classification, DH-22).
  MultiCollation withSegmentCategory(int segmentIndex, VariantCategory category) => MultiCollation(
    witnesses: witnesses,
    segments: [
      for (var i = 0; i < segments.length; i++)
        i == segmentIndex
            ? CollationSegment(
                index: segments[i].index,
                readings: Map<String, String>.from(segments[i].readings),
                normalized: Map<String, String>.from(segments[i].normalized),
                isVariant: category != VariantCategory.invariant,
                category: category,
              )
            : segments[i],
    ],
    transpositions: transpositions,
    language: language,
  );

  /// Returns a new [MultiCollation] with [witness]'s normalized reading at
  /// [segmentIndex] updated to [normalizedText], auto-reclassifying the segment
  /// to [VariantCategory.orthographic] when all normalized readings match.
  MultiCollation withNormalizedReading(int segmentIndex, String witness, String normalizedText) =>
      MultiCollation(
        witnesses: witnesses,
        segments: [
          for (var i = 0; i < segments.length; i++)
            if (i == segmentIndex)
              () {
                final nextNorm = Map<String, String>.from(segments[i].normalized)
                  ..[witness] = normalizedText;
                final nextCat = _classifySegment(
                  segments[i].isVariant,
                  segments[i].readings,
                  nextNorm,
                );
                return CollationSegment(
                  index: segments[i].index,
                  readings: Map<String, String>.from(segments[i].readings),
                  normalized: nextNorm,
                  isVariant: segments[i].isVariant,
                  category: nextCat,
                );
              }()
            else
              segments[i],
        ],
        transpositions: transpositions,
        language: language,
      );

  /// Exports to TEI XML using `parallel-segmentation` (`<app><lem><rdg>`).
  String toTeiParallelSegmentation({String? ref, String? title}) {
    String esc(String s) => s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');

    final out = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<TEI xmlns="http://www.tei-c.org/ns/1.0">')
      ..writeln('  <teiHeader>')
      ..writeln('    <fileDesc>')
      ..writeln(
        '      <titleStmt><title>${esc(title ?? 'Multi-witness Collation')}</title></titleStmt>',
      )
      ..writeln('      <publicationStmt><p>Generated by CrispFolio</p></publicationStmt>')
      ..writeln('      <sourceDesc>')
      ..writeln('        <listWit>');
    for (final w in witnesses) {
      out.writeln('          <witness xml:id="${esc(_xmlId(w))}">${esc(w)}</witness>');
    }
    out
      ..writeln('        </listWit>')
      ..writeln('      </sourceDesc>')
      ..writeln('    </fileDesc>')
      ..writeln('    <encodingDesc>')
      ..writeln('      <variantEncoding method="parallel-segmentation" location="internal"/>')
      ..writeln('    </encodingDesc>')
      ..writeln('  </teiHeader>')
      ..writeln('  <text xml:lang="${esc(language)}">')
      ..writeln('    <body>')
      ..write('      <ab${ref == null ? '' : ' n="${esc(ref)}"'}>');

    var first = true;
    for (final seg in segments) {
      if (!first) out.write(' ');
      first = false;
      if (!seg.isVariant) {
        out.write(esc(seg.majorityReading));
        continue;
      }
      final lemma = seg.majorityReading;
      final groups = seg.groupedReadings;
      out.write('<app type="${seg.category.name}">');
      final lemWits = groups[lemma] ?? const <String>[];
      out.write(
        '<lem wit="${lemWits.map((w) => '#${esc(_xmlId(w))}').join(' ')}">${esc(lemma)}</lem>',
      );
      groups.forEach((rdg, wits) {
        if (rdg == lemma) return;
        out.write(
          '<rdg wit="${wits.map((w) => '#${esc(_xmlId(w))}').join(' ')}">${esc(rdg)}</rdg>',
        );
      });
      out.write('</app>');
    }

    out
      ..writeln('</ab>')
      ..writeln('    </body>')
      ..writeln('  </text>')
      ..writeln('</TEI>');
    return out.toString();
  }

  /// Exports the collated variant graph to Stemmaweb-compatible GraphML.
  String toGraphMl() {
    String esc(String s) => s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');

    final out = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<graphml xmlns="http://graphml.graphdrawing.org/xmlns">')
      ..writeln('  <key id="d0" for="node" attr.name="text" attr.type="string"/>')
      ..writeln('  <key id="d1" for="node" attr.name="rank" attr.type="int"/>')
      ..writeln('  <key id="d2" for="edge" attr.name="witnesses" attr.type="string"/>')
      ..writeln('  <key id="d3" for="node" attr.name="category" attr.type="string"/>')
      ..writeln('  <graph id="collation" edgedefault="directed">')
      ..writeln('    <node id="start"><data key="d0">#start</data><data key="d1">0</data></node>');

    final lastNodeForWitness = {for (final w in witnesses) w: 'start'};
    final edgeWits = <(String, String), List<String>>{};
    var nodeId = 0;

    for (final seg in segments) {
      final rank = seg.index + 1;
      final groups = seg.groupedReadings;
      groups.forEach((reading, wits) {
        if (reading.isEmpty) return; // omission skips straight to next non-empty node
        final id = 'n${++nodeId}';
        out.writeln(
          '    <node id="$id"><data key="d0">${esc(reading)}</data>'
          '<data key="d1">$rank</data><data key="d3">${seg.category.name}</data></node>',
        );
        for (final w in wits) {
          final prev = lastNodeForWitness[w]!;
          (edgeWits[(prev, id)] ??= []).add(w);
          lastNodeForWitness[w] = id;
        }
      });
    }

    final endRank = segments.length + 1;
    out.writeln(
      '    <node id="end"><data key="d0">#end</data><data key="d1">$endRank</data></node>',
    );
    for (final w in witnesses) {
      final prev = lastNodeForWitness[w]!;
      (edgeWits[(prev, 'end')] ??= []).add(w);
    }

    var edgeId = 0;
    edgeWits.forEach((pair, wits) {
      out.writeln(
        '    <edge id="e${++edgeId}" source="${pair.$1}" target="${pair.$2}">'
        '<data key="d2">${esc(wits.join(' '))}</data></edge>',
      );
    });

    out
      ..writeln('  </graph>')
      ..writeln('</graphml>');
    return out.toString();
  }

  /// Exports the variant graph as Graphviz DOT.
  String toDot() {
    String esc(String s) => s.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
    final out = StringBuffer()
      ..writeln('digraph collation {')
      ..writeln('  rankdir=LR;')
      ..writeln('  start [label="#start", shape=circle];');

    final lastNode = {for (final w in witnesses) w: 'start'};
    final edgeWits = <(String, String), List<String>>{};
    var nodeId = 0;

    for (final seg in segments) {
      seg.groupedReadings.forEach((reading, wits) {
        if (reading.isEmpty) return;
        final id = 'n${++nodeId}';
        out.writeln('  $id [label="${esc(reading)}"];');
        for (final w in wits) {
          (edgeWits[(lastNode[w]!, id)] ??= []).add(w);
          lastNode[w] = id;
        }
      });
    }
    out.writeln('  end [label="#end", shape=doublecircle];');
    for (final w in witnesses) {
      (edgeWits[(lastNode[w]!, 'end')] ??= []).add(w);
    }
    edgeWits.forEach((pair, wits) {
      out.writeln('  ${pair.$1} -> ${pair.$2} [label="${esc(wits.join(', '))}"];');
    });
    out.writeln('}');
    return out.toString();
  }

  /// Exports the CollateX-style alignment table as JSON-compatible map.
  Map<String, Object?> toJson() => {
    'witnesses': witnesses,
    'variant_count': variantCount,
    'table': [
      for (final w in witnesses)
        {
          'witness': w,
          'segments': [for (final s in segments) s.readings[w] ?? ''],
        },
    ],
    'segments': [
      for (final s in segments)
        {
          'index': s.index,
          'variant': s.isVariant,
          'category': s.category.name,
          'majority': s.majorityReading,
          'readings': s.readings,
        },
    ],
    'transpositions': [
      for (final t in transpositions)
        {
          'witness': t.witness,
          'from_segment': t.fromSegment,
          'to_segment': t.toSegment,
          'text': t.text,
        },
    ],
  };

  /// Exports the alignment table as CSV (one row per witness, one column per segment).
  String toCsv() {
    String cell(String s) => (s.contains(',') || s.contains('"') || s.contains('\n'))
        ? '"${s.replaceAll('"', '""')}"'
        : s;
    final lines = <String>[
      ['witness', for (final s in segments) 'seg_${s.index}'].join(','),
      for (final w in witnesses)
        [cell(w), for (final s in segments) cell(s.readings[w] ?? '')].join(','),
    ];
    return lines.join('\n');
  }

  /// Materializes this collation as a CrispFolio [PackBuilder] with [TextState]
  /// witnesses and `reading` annotations (ready for `FamilyPage` CBGM & `Phylogeny`).
  PackBuilder toPackBuilder(PackInfo info, {String ref = '1'}) {
    final builder = PackBuilder(info);
    for (final w in witnesses) {
      builder.states.add(TextState(w, collated: true));
    }
    builder.passage(ref);

    for (final seg in segments) {
      final lemma = seg.majorityReading;
      final segStart = builder.tokenCount;
      final words = lemma.isEmpty ? const <String>[] : lemma.split(RegExp(r'\s+'));
      for (var i = 0; i < words.length; i++) {
        builder.token(words[i], after: ' ');
      }
      final segEnd = builder.tokenCount;
      if (!seg.isVariant) continue;
      final groups = seg.groupedReadings;
      // Record the lemma reading first (`shown: '1'`), then all variant readings.
      final lemWits = groups[lemma] ?? const <String>[];
      builder.annotations.add(
        Annotation('reading', segStart, segEnd, {
          'text': lemma,
          'states': lemWits.join(' '),
          'shown': '1',
          'type': seg.category.name,
        }),
      );
      groups.forEach((rdg, wits) {
        if (rdg == lemma) return;
        builder.annotations.add(
          Annotation('reading', segStart, segEnd, {
            'text': rdg,
            'states': wits.join(' '),
            'type': seg.category.name,
          }),
        );
      });
    }
    return builder;
  }

  static String _xmlId(String s) {
    final clean = s.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return RegExp(r'^[0-9.-]').hasMatch(clean) ? 'w$clean' : clean;
  }
}

class _AlignCol {
  _AlignCol(this.surface, this.norm);

  final Map<String, String> surface;
  final Map<String, String> norm;

  Set<String> get normSet => norm.values.where((v) => v.isNotEmpty).toSet();
}

/// Progressive $N$-witness collator (Dekker / CollateX style) with configurable
/// historical spelling normalization and transposition detection.
MultiCollation collateMultipleWitnesses(
  List<WitnessInput> inputs, {
  String language = 'la',
  bool normalizeSpelling = true,
  bool detectTranspositions = true,
  int transpositionWindow = 6,
}) {
  if (inputs.isEmpty) {
    return MultiCollation(
      witnesses: const [],
      segments: const [],
      transpositions: const [],
      language: language,
    );
  }

  String normOf(String token) {
    final f = fold(token, language);
    if (f.isEmpty) return '';
    return normalizeSpelling ? spellingKey(f, language) : f;
  }

  final witnesses = [for (final w in inputs) w.siglum];

  // Seed alignment columns from the first witness.
  var cols = <_AlignCol>[
    for (final tok in inputs.first.tokens)
      _AlignCol({inputs.first.siglum: tok}, {inputs.first.siglum: normOf(tok)}),
  ];

  // Progressively align each subsequent witness via Needleman-Wunsch against the column profile.
  for (var wi = 1; wi < inputs.length; wi++) {
    final w = inputs[wi];
    final wTokens = w.tokens;
    final wNorms = [for (final t in wTokens) normOf(t)];
    final m = cols.length, n = wTokens.length;

    const gapPenalty = -2;
    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
    final dir = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0)); // 1=diag, 2=up, 3=left

    for (var i = 1; i <= m; i++) {
      dp[i][0] = i * gapPenalty;
      dir[i][0] = 2;
    }
    for (var j = 1; j <= n; j++) {
      dp[0][j] = j * gapPenalty;
      dir[0][j] = 3;
    }

    final colNormSets = [for (final c in cols) c.normSet];
    for (var i = 1; i <= m; i++) {
      final cSet = colNormSets[i - 1];
      for (var j = 1; j <= n; j++) {
        final wn = wNorms[j - 1];
        int sub;
        if (wn.isNotEmpty && cSet.contains(wn)) {
          sub = 3;
        } else if (wn.length >= 4 && cSet.any((cn) => cn.length >= 4 && within(cn, wn, 1))) {
          sub = 1;
        } else {
          sub = -1;
        }
        final diag = dp[i - 1][j - 1] + sub;
        final up = dp[i - 1][j] + gapPenalty;
        final left = dp[i][j - 1] + gapPenalty;
        var best = diag, d = 1;
        if (up > best) {
          best = up;
          d = 2;
        }
        if (left > best) {
          best = left;
          d = 3;
        }
        dp[i][j] = best;
        dir[i][j] = d;
      }
    }

    final nextCols = <_AlignCol>[];
    var i = m, j = n;
    while (i > 0 || j > 0) {
      final d = dir[i][j];
      if (d == 1) {
        final col = cols[i - 1];
        col.surface[w.siglum] = wTokens[j - 1];
        col.norm[w.siglum] = wNorms[j - 1];
        nextCols.add(col);
        i--;
        j--;
      } else if (d == 2) {
        final col = cols[i - 1];
        col.surface[w.siglum] = '';
        col.norm[w.siglum] = '';
        nextCols.add(col);
        i--;
      } else {
        final surf = <String, String>{
          for (var prev = 0; prev < wi; prev++) inputs[prev].siglum: '',
          w.siglum: wTokens[j - 1],
        };
        final norms = <String, String>{
          for (var prev = 0; prev < wi; prev++) inputs[prev].siglum: '',
          w.siglum: wNorms[j - 1],
        };
        nextCols.add(_AlignCol(surf, norms));
        j--;
      }
    }
    cols = nextCols.reversed.toList();
  }

  // Merge consecutive invariant columns and consecutive variant columns into segments.
  bool isColumnVariant(_AlignCol col) {
    final first = col.surface[witnesses.first] ?? '';
    for (final w in witnesses.skip(1)) {
      if ((col.surface[w] ?? '') != first) return true;
    }
    return false;
  }

  bool hasGap(_AlignCol col) => witnesses.any((w) => (col.surface[w] ?? '').isEmpty);

  final segments = <CollationSegment>[];
  var idx = 0;
  while (idx < cols.length) {
    final variant = isColumnVariant(cols[idx]);
    var end = idx + 1;
    if (!variant) {
      while (end < cols.length && !isColumnVariant(cols[end])) {
        end++;
      }
    } else if (hasGap(cols[idx])) {
      // Merge contiguous gap-bearing variant columns (multi-word omissions/additions).
      while (end < cols.length && isColumnVariant(cols[end]) && hasGap(cols[end])) {
        end++;
      }
    }
    final readings = <String, String>{};
    final norms = <String, String>{};
    for (final w in witnesses) {
      final surfParts = <String>[];
      final normParts = <String>[];
      for (var k = idx; k < end; k++) {
        final s = cols[k].surface[w] ?? '';
        if (s.isNotEmpty) surfParts.add(s);
        final n = cols[k].norm[w] ?? '';
        if (n.isNotEmpty) normParts.add(n);
      }
      readings[w] = surfParts.join(' ');
      norms[w] = normParts.join(' ');
    }

    final category = _classifySegment(variant, readings, norms);
    segments.add(
      CollationSegment(
        index: segments.length,
        readings: readings,
        normalized: norms,
        isVariant: variant,
        category: category,
      ),
    );
    idx = end;
  }

  // Detect transpositions across nearby variant segments.
  final transpositions = <TranspositionLink>[];
  if (detectTranspositions) {
    final used = <(String, int)>{};
    for (var i = 0; i < segments.length; i++) {
      final a = segments[i];
      if (!a.isVariant) continue;
      for (final w in witnesses) {
        if (used.contains((w, i))) continue;
        final wa = a.normalized[w] ?? '';
        final majA =
            a.normalized[a.groupedReadings.entries
                .reduce((x, y) => x.value.length >= y.value.length ? x : y)
                .value
                .first] ??
            '';
        // Look for an omission in `w` at `i` matching an insertion in `w` at `j` (or vice versa).
        if (wa.isEmpty && majA.isNotEmpty) {
          final stop = math.min(segments.length, i + transpositionWindow + 1);
          for (var j = math.max(0, i - transpositionWindow); j < stop; j++) {
            if (j == i || !segments[j].isVariant || used.contains((w, j))) continue;
            final wb = segments[j].normalized[w] ?? '';
            if (wb.isNotEmpty && wb == majA) {
              transpositions.add((
                witness: w,
                fromSegment: i,
                toSegment: j,
                text: segments[j].readings[w] ?? '',
              ));
              a.category = VariantCategory.transposition;
              segments[j].category = VariantCategory.transposition;
              used.add((w, i));
              used.add((w, j));
              break;
            }
          }
        }
      }
    }
  }

  return MultiCollation(
    witnesses: witnesses,
    segments: segments,
    transpositions: transpositions,
    language: language,
  );
}

VariantCategory _classifySegment(
  bool isVariant,
  Map<String, String> readings,
  Map<String, String> norms,
) {
  if (!isVariant) return VariantCategory.invariant;
  final distinctNorms = norms.values.toSet();
  if (distinctNorms.length == 1) return VariantCategory.orthographic;
  final emptyCount = readings.values.where((v) => v.isEmpty).length;
  if (emptyCount > 0 && distinctNorms.length == 2) {
    return emptyCount * 2 <= readings.length ? VariantCategory.omission : VariantCategory.addition;
  }
  return VariantCategory.substantive;
}

/// Parses a CollateX or Stemmaweb GraphML variant graph into a [MultiCollation]
/// (DH-22). Supports both CrispFolio's [MultiCollation.toGraphMl] output and
/// external CollateX/Stemmaweb GraphML (`text`/`t`, `rank`, `category`, and
/// `witnesses`/`witness`/`w` data keys).
MultiCollation parseCollateGraphMl(String graphMl, {String language = 'und'}) {
  String unesc(String s) => s
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');

  // 1. Discover GraphML <key> bindings by attr.name.
  final keyNames = <String, String>{};
  for (final m in _gmlKeyRe.allMatches(graphMl)) {
    final attrs = m.group(1) ?? '';
    final id = _gmlAttr(attrs, 'id');
    final name = _gmlAttr(attrs, 'attr.name') ?? _gmlAttr(attrs, 'name');
    if (id != null && name != null) {
      keyNames[id] = name.toLowerCase();
    }
  }

  // 2. Parse nodes.
  final nodeText = <String, String>{};
  final nodeRank = <String, int>{};
  final nodeCategory = <String, VariantCategory>{};
  final nodeOrder = <String>[];

  for (final m in _gmlNodeRe.allMatches(graphMl)) {
    final id = _gmlAttr(m.group(1) ?? '', 'id');
    if (id == null || id.isEmpty) continue;
    nodeOrder.add(id);
    final body = m.group(2) ?? '';
    for (final dm in _gmlDataRe.allMatches(body)) {
      final k = _gmlAttr(dm.group(1) ?? '', 'key') ?? '';
      final val = unesc(dm.group(2) ?? '').trim();
      final name = keyNames[k] ?? k.toLowerCase();
      if (name == 'text' || name == 't' || name == 'label' || name == 'd0') {
        nodeText[id] = val;
      } else if (name == 'rank' || name == 'd1') {
        final parsed = int.tryParse(val);
        if (parsed != null) nodeRank[id] = parsed;
      } else if (name == 'category' || name == 'd3') {
        for (final c in VariantCategory.values) {
          if (c.name == val) {
            nodeCategory[id] = c;
            break;
          }
        }
      }
    }
  }

  if (nodeOrder.isEmpty) {
    throw const FormatException('GraphML contains no <node> elements');
  }

  // 3. Parse edges and collect witnesses + incoming/outgoing structure.
  final witnesses = <String>[];
  final witnessSet = <String>{};
  final witnessNodes = <String, List<String>>{};
  final outgoing = <String, List<String>>{};
  final inDegree = <String, int>{for (final id in nodeOrder) id: 0};

  for (final m in _gmlEdgeRe.allMatches(graphMl)) {
    final attrs = m.group(1) ?? '';
    final src = _gmlAttr(attrs, 'source');
    final dst = _gmlAttr(attrs, 'target');
    if (src == null || dst == null) continue;
    (outgoing[src] ??= []).add(dst);
    inDegree[dst] = (inDegree[dst] ?? 0) + 1;

    final body = m.group(2) ?? '';
    final edgeWits = <String>[];
    for (final dm in _gmlDataRe.allMatches(body)) {
      final k = _gmlAttr(dm.group(1) ?? '', 'key') ?? '';
      final val = unesc(dm.group(2) ?? '').trim();
      final name = keyNames[k] ?? k.toLowerCase();
      if (name == 'witnesses' ||
          name == 'witness' ||
          name == 'w' ||
          name == 'sigla' ||
          name == 'd2') {
        for (final w in val.split(RegExp(r'[\s,]+'))) {
          if (w.isNotEmpty) edgeWits.add(w);
        }
      }
    }
    for (final w in edgeWits) {
      if (witnessSet.add(w)) witnesses.add(w);
      (witnessNodes[w] ??= []).add(dst);
    }
  }

  bool isSentinel(String id) {
    final txt = (nodeText[id] ?? '').toLowerCase();
    return id == 'start' || id == 'end' || txt == '#start' || txt == '#end';
  }

  // 4. Compute longest-path topological ranks if any non-sentinel node lacks a rank.
  final needsTopo = nodeOrder.any((id) => !isSentinel(id) && !nodeRank.containsKey(id));
  if (needsTopo) {
    final deg = Map<String, int>.from(inDegree);
    final queue = <String>[
      for (final id in nodeOrder)
        if ((deg[id] ?? 0) == 0) id,
    ];
    final topoRank = <String, int>{for (final id in queue) id: 0};
    var head = 0;
    while (head < queue.length) {
      final u = queue[head++];
      final ru = topoRank[u] ?? 0;
      for (final v in outgoing[u] ?? const <String>[]) {
        final cand = ru + 1;
        if ((topoRank[v] ?? 0) < cand) topoRank[v] = cand;
        deg[v] = (deg[v] ?? 1) - 1;
        if (deg[v] == 0) queue.add(v);
      }
    }
    for (final id in nodeOrder) {
      if (!isSentinel(id)) {
        nodeRank.putIfAbsent(id, () => topoRank[id] ?? 1);
      }
    }
  }

  // 5. Group witness readings by rank into CollationSegments.
  final allRanks = <int>{
    for (final id in nodeOrder)
      if (!isSentinel(id) && nodeRank.containsKey(id)) nodeRank[id]!,
  }.toList()..sort();

  final witnessReadingAtRank = <int, Map<String, String>>{
    for (final r in allRanks) r: {for (final w in witnesses) w: ''},
  };
  final rankCategory = <int, VariantCategory>{};

  for (final w in witnesses) {
    for (final nodeId in witnessNodes[w] ?? const <String>[]) {
      if (isSentinel(nodeId)) continue;
      final r = nodeRank[nodeId];
      if (r == null) continue;
      final txt = nodeText[nodeId] ?? '';
      final prev = witnessReadingAtRank[r]![w] ?? '';
      witnessReadingAtRank[r]![w] = prev.isEmpty ? txt : '$prev $txt';
      if (nodeCategory.containsKey(nodeId)) {
        rankCategory.putIfAbsent(r, () => nodeCategory[nodeId]!);
      }
    }
  }

  final segments = <CollationSegment>[];
  for (final r in allRanks) {
    final readings = witnessReadingAtRank[r]!;
    final norms = <String, String>{
      for (final w in witnesses) w: readings[w]!.isEmpty ? '' : fold(readings[w]!, language),
    };
    final isVariant = readings.values.toSet().length > 1;
    final explicitCat = rankCategory[r];
    final cat = explicitCat ?? _classifySegment(isVariant, readings, norms);
    segments.add(
      CollationSegment(
        index: segments.length,
        readings: readings,
        normalized: norms,
        isVariant: cat != VariantCategory.invariant && isVariant,
        category: cat,
      ),
    );
  }

  return MultiCollation(
    witnesses: witnesses,
    segments: segments,
    transpositions: const [],
    language: language,
  );
}

final _gmlKeyRe = RegExp(r'<key\b([^>]*)/?>', caseSensitive: false);
final _gmlNodeRe = RegExp(r'<node\b([^>]*)>(.*?)</node>', caseSensitive: false, dotAll: true);
final _gmlEdgeRe = RegExp(r'<edge\b([^>]*)>(.*?)</edge>', caseSensitive: false, dotAll: true);
final _gmlDataRe = RegExp(r'<data\b([^>]*)>(.*?)</data>', caseSensitive: false, dotAll: true);

String? _gmlAttr(String attrs, String name) {
  final m = RegExp('$name\\s*=\\s*"([^"]*)"', caseSensitive: false).firstMatch(attrs);
  if (m != null) return m.group(1);
  final s = RegExp("$name\\s*=\\s*'([^']*)'", caseSensitive: false).firstMatch(attrs);
  return s?.group(1);
}
