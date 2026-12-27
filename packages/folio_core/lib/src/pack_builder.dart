part of 'pack.dart';

/// Keeps equal strings only once. The words of a text have the same few values
/// in most layers, and in browsers a piece cut out of a line keeps the line.
class SharedStrings {
  final _known = <String, String>{};

  String operator [](String text) => text.isEmpty ? '' : _known[text] ?? _add(apart(text));

  String _add(String text) => _known[text] = text;

  /// A copy of [text] that keeps nothing it was cut from.
  static String apart(String text) => String.fromCharCodes(text.codeUnits);
}

/// Collects a text passage by passage and writes a pack.
///
/// Layers are named columns over the tokens. `text` is the printed form and
/// `after` whatever follows it, so joining both gives back the source text.
class PackBuilder {
  PackBuilder(this.info);

  /// A copy of [pack], to add something to it.
  PackBuilder.from(Pack pack, {PackInfo? info}) : info = info ?? pack.info {
    for (var p = 0; p < pack.passageCount; p++) {
      _seen[pack.refs[p]] = 1;
      _refs.add(pack.refs[p]);
      _leads.add(pack.lead(p));
      _starts.add(pack.start(p));
    }
    for (final name in pack.layerNames) {
      if (name == 'form' || name == 'word' || name.endsWith('~')) continue;
      if (name == 'camelCandidates') {
        copyArabicReadings(pack);
        continue;
      }
      final layer = pack.layer(name)!;
      _columns[name] = [for (var t = 0; t < pack.tokenCount; t++) layer.value(t)];
    }
    annotations.addAll(pack.annotations);
    states.addAll(pack.states);
  }

  final PackInfo info;
  final _refs = <String>[];
  final _leads = <String>[];
  final _starts = <int>[];
  final _seen = <String, int>{};
  final _columns = <String, List<String>>{'text': [], 'after': []};
  Pack? _encodedReadings;
  final annotations = <Annotation>[];

  /// The witnesses, hands and stages that the readings name.
  final states = <TextState>[];
  final _shared = SharedStrings();

  int get tokenCount => _columns['text']!.length;
  int get passageCount => _refs.length;

  /// The passage that was begun last.
  String get lastRef => _refs.last;

  /// The words so far.
  List<String> get words => List.unmodifiable(_columns['text']!);

  /// What stands after [token]: a space, a stop.
  String after(int token) => _columns['after']![token];

  /// Where the words of each passage so far begin and end.
  Map<String, (int, int)> get places => {
    for (final (i, ref) in _refs.indexed)
      ref: (_starts[i], i + 1 < _starts.length ? _starts[i + 1] : tokenCount),
  };

  /// Starts a passage. [lead] is punctuation before the first token. A
  /// reference used before gets a suffix, and the final reference is returned.
  String passage(String ref, {String lead = ''}) {
    final n = _seen.update(ref, (v) => v + 1, ifAbsent: () => 1);
    final unique = n == 1 ? ref : '$ref~$n';
    _refs.add(unique);
    _leads.add(lead);
    _starts.add(tokenCount);
    return unique;
  }

  /// Gives every passage so far the reference that [name] makes of its own.
  void rename(String Function(String ref) name) {
    final old = [..._refs];
    _seen.clear();
    for (final (i, ref) in old.indexed) {
      final n = _seen.update(name(ref), (v) => v + 1, ifAbsent: () => 1);
      _refs[i] = n == 1 ? name(ref) : '${name(ref)}~$n';
    }
  }

  void token(String text, {String after = ' ', Map<String, String> layers = const {}}) {
    if (_refs.isEmpty) throw StateError('token before the first passage');
    // An appended token changes the candidate column's length.
    if (_encodedReadings case final source?) {
      final column = source.layer('camelCandidates')!;
      layer('camelCandidates', List.generate(tokenCount, column.value));
    }
    final at = tokenCount;
    _columns['text']!.add(_shared[text]);
    _columns['after']!.add(_shared[after]);
    for (final e in layers.entries) {
      if (e.value.isEmpty) continue;
      final column = _columns.putIfAbsent(e.key, () => []);
      _pad(column, at);
      column.add(_shared[e.value]);
    }
  }

  /// Adds punctuation after the last token.
  void append(String marks) => _columns['after']!.last += marks;

  /// Adds [marks] directly after the last token, without the space between.
  void attach(String marks) =>
      _columns['after']!.last = _columns['after']!.last.trimRight() + marks;

  /// What stands between the last token and the next one.
  String get lastGap => _columns['after']!.last;
  set lastGap(String gap) => _columns['after']!.last = gap;

  /// Sets a whole layer: one value for each token.
  void layer(String name, List<String> values) {
    if (values.length != tokenCount) throw ArgumentError('one value for each token');
    if (name == 'camelCandidates') _encodedReadings = null;
    _columns[name] = values;
  }

  /// Copies the readings of an edition with the same tokens in the same order.
  /// A choice changes the marks, leaving the compressed candidate table intact.
  void copyArabicReadings(Pack source) {
    final column = source.layer('camelCandidates');
    if (column == null || tokenCount != source.tokenCount) {
      throw ArgumentError('Expected Arabic readings for each token');
    }
    if (column.terms is _CandidateStrings) {
      _columns.remove('camelCandidates');
      _encodedReadings = source;
    } else {
      // Convert older JSON layers to compact storage on the next save.
      layer('camelCandidates', List.generate(tokenCount, column.value));
    }
  }

  static void _pad(List<String> column, int length) {
    while (column.length < length) {
      column.add('');
    }
  }

  Uint8List build() {
    final n = tokenCount;
    for (final c in _columns.values) {
      _pad(c, n);
    }
    final sections = <String, Uint8List>{};
    _strings(sections, 'refs', _refs);
    _strings(sections, 'leads', _leads);
    sections['starts'] = _u32([..._starts, n]);

    final folds = <String, String>{}, lemmaFolds = <String, String>{};
    final englishFolds = <String, String>{};
    // Some dictionaries have a line for a token. Nobody looks for whole lines,
    // and folded copies would double their size.
    final lines = info.references == 'lexicon';
    String folded(String s) => folds[s] ??= lines && s.contains(' ') ? '' : fold(s, info.language);
    final layers = {
      ..._columns,
      if (_encodedReadings != null) 'camelCandidates': const <String>[],
      'form': [for (final t in _columns['text']!) folded(t)],
      if (_columns['lemma'] case final lemmas?)
        'lemma~': [for (final l in lemmas) lemmaFolds[l] ??= fold(l, info.language)],
      // Only where the edition has another word, so that a search finds both.
      if (_columns[editionLayer] case final edition?)
        '$editionLayer~': [
          for (final (t, word) in edition.indexed)
            if (folded(word) case final f when f != folded(_columns['text']![t])) f else '',
        ],
      for (final name in _english)
        if (_columns[name] case final values?)
          '$name~': [for (final v in values) englishFolds[v] ??= fold(v, 'en')],
    };
    final words = _words(layers['form']!);
    if (words != null) layers['word'] = words;
    for (final e in layers.entries) {
      final source = _encodedReadings;
      if (source != null && e.key == 'camelCandidates') {
        for (final suffix in ['fragments.o', 'fragments.s', 'o', 's', 'c']) {
          final name = 'camelCandidates.$suffix';
          sections[name] = source._require(name);
        }
      } else {
        _layer(sections, e.key, e.value, indexed: _isIndexed(e.key));
      }
    }
    sections['annotations'] = utf8.encode(jsonEncode(annotations));
    if (states.isNotEmpty) sections['states'] = utf8.encode(jsonEncode(states));

    final table = <String, List<int>>{};
    var offset = 0;
    for (final e in sections.entries) {
      table[e.key] = [offset, e.value.length];
      offset = _align(offset + e.value.length);
    }
    final header = utf8.encode(
      jsonEncode({
        'info': info,
        'tokens': n,
        'layers': [...layers.keys],
        'sections': table,
      }),
    );
    final base = _align(_magic.length + 4 + header.length);
    final out = Uint8List(base + offset);
    out.setAll(0, ascii.encode(_magic));
    ByteData.sublistView(out).setUint32(_magic.length, header.length, Endian.little);
    out.setAll(_magic.length + 4, header);
    for (final e in sections.entries) {
      out.setAll(base + table[e.key]![0], e.value);
    }
    return out;
  }

  /// In Hebrew data a token can be part of a written word. The `word` layer
  /// then holds the whole word on its first token. Null if no word is split.
  List<String>? _words(List<String> forms) {
    final after = _columns['after']!;
    final last = {..._starts.map((s) => s - 1), tokenCount - 1};
    final words = List.filled(forms.length, ''), shared = SharedStrings();
    var split = false;
    for (var i = 0; i < forms.length;) {
      var end = i;
      while (after[end].isEmpty && !last.contains(end)) {
        end++;
      }
      split |= end > i;
      words[i] = end > i ? shared[forms.sublist(i, end + 1).join()] : forms[i];
      i = end + 1;
    }
    return split ? words : null;
  }
}
