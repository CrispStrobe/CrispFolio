import 'quran.dart';

/// One directed link in a classical Arabic *isnād* transmission chain:
/// [receiver] reports from [source] via [verb] (e.g. `حدثنا`, `أخبرنا`, `عن`).
class IsnadEdge {
  const IsnadEdge({
    required this.receiver,
    required this.source,
    required this.verb,
    this.ref = '',
    this.editionId = '',
  });

  /// Later transmitter receiving the report.
  final String receiver;

  /// Earlier authority / teacher transmitting the report.
  final String source;

  /// Exact transmission cue (`حدثنا`, `أخبرنا`, `حدثني`, `أخبرني`, `عن`, `سمعت`).
  final String verb;

  /// Optional passage ref (e.g. `1.1`).
  final String ref;

  /// Optional source pack ID.
  final String editionId;

  /// Coarse transmission mode (`sama` direct audition vs. `anana` `عن`).
  String get mode => verb == 'عن' ? 'anana' : 'sama';

  Map<String, Object?> toJson() => {
    'receiver': receiver,
    'source': source,
    'verb': verb,
    'mode': mode,
    if (ref.isNotEmpty) 'ref': ref,
    if (editionId.isNotEmpty) 'editionId': editionId,
  };
}

/// One ordered *isnād* transmission chain extracted from a classical Arabic
/// tafsīr or hadith passage (from youngest transmitter to earliest authority).
class IsnadChain {
  IsnadChain({
    required List<String> narrators,
    required List<String> verbs,
    this.ref = '',
    this.editionId = '',
  }) : narrators = List.unmodifiable(narrators),
       verbs = List.unmodifiable(verbs);

  final List<String> narrators;
  final List<String> verbs;
  final String ref;
  final String editionId;

  List<IsnadEdge> get edges => [
    for (var i = 0; i + 1 < narrators.length; i++)
      IsnadEdge(
        receiver: narrators[i],
        source: narrators[i + 1],
        verb: i < verbs.length ? verbs[i] : 'عن',
        ref: ref,
        editionId: editionId,
      ),
  ];

  Map<String, Object?> toJson() => {
    'narrators': narrators,
    'verbs': verbs,
    if (ref.isNotEmpty) 'ref': ref,
    if (editionId.isNotEmpty) 'editionId': editionId,
  };
}

final _isnadCue = RegExp(
  r'(?:^|[\s،,:؛])(حدثنا|حدثني|أخبرنا|أخبرني|أنبأنا|سمعت|عن)(?=\s+)',
);
final _chainStop = RegExp(
  r'[.؟!﴿﴾«»{}:\n]|(?:\s+(?:قال|في قوله|في الآية|في السورة|أن النبي|أن رسول))',
);

String _cleanNarrator(String raw) {
  var s = stripQuranicMarks(raw)
      .replaceAll(RegExp(r'^[\s،,:؛]+|[\s،,:؛]+$'), '')
      .replaceFirst(RegExp(r'^(?:قال|قالت|ثنا|أنا|نا)\s+'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  // Cap runaway prose clauses that are not personal names (> 6 words).
  final words = s.split(' ');
  if (words.length > 6) s = words.take(6).join(' ');
  return s;
}

/// Extracts ordered *isnād* transmission chains from classical Arabic prose.
///
/// Only links consecutive explicitly cued transmitters (`حدثنا`/`أخبرنا`/`عن`)
/// within the same sentence boundary; never fabricates edges across prose.
List<IsnadChain> parseIsnadChains(String text, {String ref = '', String editionId = ''}) {
  final clean = stripQuranicMarks(text);
  final matches = _isnadCue.allMatches(clean).toList(growable: false);
  if (matches.length < 2) return const [];

  final chains = <IsnadChain>[];
  var currentNarrators = <String>[];
  var currentVerbs = <String>[];

  void flush() {
    if (currentNarrators.length >= 2) {
      chains.add(
        IsnadChain(
          narrators: currentNarrators,
          verbs: currentVerbs,
          ref: ref,
          editionId: editionId,
        ),
      );
    }
    currentNarrators = <String>[];
    currentVerbs = <String>[];
  }

  for (var i = 0; i < matches.length; i++) {
    final m = matches[i];
    final verb = m[1]!;
    final spanStart = m.end;
    final spanEnd = i + 1 < matches.length ? matches[i + 1].start : clean.length;
    final rawSeg = clean.substring(spanStart, spanEnd);
    final stop = _chainStop.firstMatch(rawSeg);
    final seg = stop == null ? rawSeg : rawSeg.substring(0, stop.start);
    final name = _cleanNarrator(seg);
    if (name.isEmpty) {
      flush();
      continue;
    }
    if (currentNarrators.isNotEmpty) {
      currentVerbs.add(verb);
    }
    currentNarrators.add(name);
    if (stop != null) {
      flush();
    }
  }
  flush();
  return List.unmodifiable(chains);
}

/// Aggregated directed narrator genealogy network (*isnād* graph) with
/// common-link (*madār*) ranking, path finding, and GraphML/DOT/Markdown export.
class IsnadGraph {
  IsnadGraph(Iterable<IsnadChain> chains) : chains = List.unmodifiable(chains) {
    for (final c in this.chains) {
      for (final n in c.narrators) {
        _nodes.add(n);
      }
      for (final e in c.edges) {
        _edges.add(e);
        final key = '${e.receiver}\u0000${e.source}';
        _edgeWeights[key] = (_edgeWeights[key] ?? 0) + 1;
        (_out[e.receiver] ??= {}).add(e.source);
        (_in[e.source] ??= {}).add(e.receiver);
      }
    }
  }

  final List<IsnadChain> chains;
  final Set<String> _nodes = {};
  final List<IsnadEdge> _edges = [];
  final Map<String, int> _edgeWeights = {};
  final Map<String, Set<String>> _out = {};
  final Map<String, Set<String>> _in = {};

  List<String> get narrators => _nodes.toList()..sort();
  List<IsnadEdge> get edges => List.unmodifiable(_edges);

  /// Ranks narrators by *madār* (common-link) prominence: distinct receivers
  /// (students) transmitting from them + distinct teachers they transmit from.
  List<({String narrator, int students, int teachers, int degree})> commonLinks({int limit = 20}) {
    final rows = [
      for (final n in _nodes)
        (
          narrator: n,
          students: _in[n]?.length ?? 0,
          teachers: _out[n]?.length ?? 0,
          degree: (_in[n]?.length ?? 0) + (_out[n]?.length ?? 0),
        ),
    ];
    rows.sort((a, b) {
      final s = b.students.compareTo(a.students);
      if (s != 0) return s;
      final d = b.degree.compareTo(a.degree);
      return d != 0 ? d : a.narrator.compareTo(b.narrator);
    });
    return rows.take(limit).toList(growable: false);
  }

  /// Shortest directed transmission path from [from] (student) to [to] (teacher),
  /// or empty if no path exists.
  List<String> shortestPath(String from, String to) {
    if (!_nodes.contains(from) || !_nodes.contains(to)) return const [];
    if (from == to) return [from];
    final queue = <List<String>>[
      [from],
    ];
    final seen = <String>{from};
    while (queue.isNotEmpty) {
      final path = queue.removeAt(0);
      final cur = path.last;
      for (final next in _out[cur] ?? const <String>{}) {
        if (next == to) return [...path, next];
        if (seen.add(next)) queue.add([...path, next]);
      }
    }
    return const [];
  }

  /// Exports the narrator network as Graphviz DOT.
  String toDot() {
    final out = StringBuffer('digraph IsnadGraph {\n  rankdir=RL;\n');
    for (final e in _edgeWeights.entries) {
      final parts = e.key.split('\u0000');
      final a = parts[0].replaceAll('"', '\\"');
      final b = parts[1].replaceAll('"', '\\"');
      out.writeln('  "$a" -> "$b" [weight=${e.value}, label="${e.value}"];');
    }
    out.writeln('}');
    return out.toString();
  }

  /// Exports the narrator network as Gephi-compatible GraphML.
  String toGraphMl() {
    final ids = <String, String>{};
    var idx = 0;
    for (final n in narrators) {
      ids[n] = 'n${++idx}';
    }
    final out = StringBuffer(
      '<?xml version="1.0" encoding="UTF-8"?>\n'
      '<graphml xmlns="http://graphml.graphdrawing.org/xmlns">\n'
      '  <key id="label" for="node" attr.name="label" attr.type="string"/>\n'
      '  <key id="weight" for="edge" attr.name="weight" attr.type="int"/>\n'
      '  <graph id="isnad" edgedefault="directed">\n',
    );
    for (final n in narrators) {
      out.writeln(
        '    <node id="${ids[n]}"><data key="label">${_escXml(n)}</data></node>',
      );
    }
    var ei = 0;
    for (final e in _edgeWeights.entries) {
      final parts = e.key.split('\u0000');
      out.writeln(
        '    <edge id="e${++ei}" source="${ids[parts[0]]}" target="${ids[parts[1]]}">'
        '<data key="weight">${e.value}</data></edge>',
      );
    }
    out.writeln('  </graph>\n</graphml>');
    return out.toString();
  }

  Map<String, Object?> toJson() => {
    'chainsCount': chains.length,
    'narratorsCount': _nodes.length,
    'edgesCount': _edges.length,
    'commonLinks': [
      for (final c in commonLinks())
        {
          'narrator': c.narrator,
          'students': c.students,
          'teachers': c.teachers,
          'degree': c.degree,
        },
    ],
    'chains': [for (final c in chains) c.toJson()],
  };
}

String _escXml(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
