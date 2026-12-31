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
  PackBuilder(this.info) : _columns = {'text': [], 'after': []} {
    _layerOrder.addAll(const ['text', 'after']);
  }

  // Legacy editions may supply a folded index without its original column.
  // Regenerate it only when the corresponding base values are available.
  static bool _derived(String name, bool Function(String) has) => switch (name) {
    'form' || 'word' => true,
    'lemma~' ||
    '$editionLayer~' ||
    'gloss~' ||
    'sense~' ||
    'domain~' => has(name.substring(0, name.length - 1)),
    _ => false,
  };

  /// A copy of [pack], to add something to it.
  PackBuilder.from(Pack pack, {PackInfo? info})
    : info = info ?? pack.info,
      _source = pack,
      _tokenCount = pack.tokenCount,
      _columns = {} {
    for (var p = 0; p < pack.passageCount; p++) {
      _seen[pack.refs[p]] = 1;
      _refs.add(pack.refs[p]);
      _leads.add(pack.lead(p));
      _starts.add(pack.start(p));
    }
    _layerOrder.addAll(const ['text', 'after']);
    for (final name in pack.layerNames) {
      if (_derived(name, pack.hasLayer)) continue;
      if (name == 'camelCandidates') {
        copyArabicReadings(pack);
        continue;
      }
      _sourceLayers.add(name);
      if (name != 'text' && name != 'after') _layerOrder.add(name);
    }
    annotations.addAll(pack.annotations);
    states.addAll(pack.states);
    for (final name in pack.sectionNames) {
      if (name.startsWith('graph.')) {
        if (pack.rawSection(name) case final bytes?) {
          extraSections[name] = bytes;
        }
      }
    }
  }

  final PackInfo info;
  final _refs = <String>[];
  final _leads = <String>[];
  final _starts = <int>[];
  final _seen = <String, int>{};
  final Map<String, List<String>> _columns;
  final _layerOrder = <String>[];
  final _sourceLayers = <String>{};
  final _modified = <String>{};
  Pack? _source;
  int _tokenCount = 0;
  bool _startsModified = false;
  Pack? _encodedReadings;
  final annotations = <Annotation>[];

  /// Optional aligned binary sections (e.g. `graph.*`) embedded in `FOLIO1`.
  final extraSections = <String, Uint8List>{};

  /// The witnesses, hands and stages that the readings name.
  final states = <TextState>[];
  final _shared = SharedStrings();

  int get tokenCount => _columns['text']?.length ?? _tokenCount;
  int get passageCount => _refs.length;

  /// The passage that was begun last.
  String get lastRef => _refs.last;

  List<String> _materialize(String name) {
    final existing = _columns[name];
    if (existing != null) return existing;
    final layer = _source!.layer(name)!;
    final list = [for (var t = 0; t < _source!.tokenCount; t++) layer.value(t)];
    _columns[name] = list;
    _sourceLayers.remove(name);
    return list;
  }

  void _materializeAll() {
    if (_sourceLayers.isEmpty) return;
    for (final name in [..._sourceLayers]) {
      _materialize(name);
    }
  }

  /// The words so far.
  List<String> get words => List.unmodifiable(_materialize('text'));

  /// What stands after [token]: a space, a stop.
  String after(int token) => _columns['after']?[token] ?? _source!.layer('after')!.value(token);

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
    _startsModified = true;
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
    _materializeAll();
    _source = null;
    // An appended token changes the candidate column's length.
    if (_encodedReadings case final source?) {
      final column = source.layer('camelCandidates')!;
      layer('camelCandidates', List.generate(tokenCount, column.value));
    }
    final at = tokenCount;
    _columns['text']!.add(_shared[text]);
    _columns['after']!.add(_shared[after]);
    _tokenCount = at + 1;
    for (final e in layers.entries) {
      if (e.value.isEmpty) continue;
      final column = _columns.putIfAbsent(e.key, () {
        if (!_layerOrder.contains(e.key)) _layerOrder.add(e.key);
        return [];
      });
      _pad(column, at);
      column.add(_shared[e.value]);
    }
  }

  /// Adds punctuation after the last token.
  void append(String marks) {
    _modified.add('after');
    _materialize('after').last += marks;
  }

  /// Adds [marks] directly after the last token, without the space between.
  void attach(String marks) {
    _modified.add('after');
    final col = _materialize('after');
    col.last = col.last.trimRight() + marks;
  }

  /// What stands between the last token and the next one.
  String get lastGap => _columns['after']?.last ?? _source!.layer('after')!.value(tokenCount - 1);
  set lastGap(String gap) {
    _modified.add('after');
    _materialize('after').last = gap;
  }

  /// Sets a whole layer: one value for each token.
  void layer(String name, List<String> values) {
    if (values.length != tokenCount) throw ArgumentError('one value for each token');
    if (name == 'camelCandidates') _encodedReadings = null;
    _sourceLayers.remove(name);
    _modified.add(name);
    if (!_columns.containsKey(name) && !_layerOrder.contains(name)) _layerOrder.add(name);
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
      _sourceLayers.remove('camelCandidates');
      _layerOrder.remove('camelCandidates');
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

  bool _hasBaseLayer(String name) => _columns.containsKey(name) || _sourceLayers.contains(name);

  Uint8List build() {
    final n = tokenCount;
    for (final c in _columns.values) {
      _pad(c, n);
    }
    final sections = <String, Uint8List>{};
    _strings(sections, 'refs', _refs);
    _strings(sections, 'leads', _leads);
    sections['starts'] = _u32([..._starts, n]);

    final src = _source != null && n == _source!.tokenCount ? _source : null;
    final sameLanguage = src != null && info.language == src.info.language;
    final sameLexicon =
        src != null && (info.references == 'lexicon') == (src.info.references == 'lexicon');
    bool matchesIndexing(Pack source, String name) =>
        (source._section('$name.d') != null) == _isIndexed(name);

    void copyRaw(Pack source, String name, {required bool indexed}) {
      sections['$name.o'] = source._require('$name.o');
      sections['$name.s'] = source._require('$name.s');
      sections['$name.c'] = source._require('$name.c');
      if (indexed) {
        sections['$name.n'] = source._require('$name.n');
        sections['$name.p'] = source._require('$name.p');
        sections['$name.d'] = source._require('$name.d');
      }
    }

    final layerNames = <String>[];
    final seenNames = <String>{};
    void addName(String name) {
      if (seenNames.add(name)) layerNames.add(name);
    }

    // Write base layers in original order, copying raw sections verbatim for
    // unmodified source layers.
    for (final name in _layerOrder) {
      if (!_hasBaseLayer(name)) continue;
      if (_encodedReadings != null && name == 'camelCandidates') continue;
      // Derived layers are written below if a caller somehow overwrote one.
      if (_derived(name, _hasBaseLayer)) continue;
      addName(name);
      final indexed = _isIndexed(name);
      if (src != null &&
          _sourceLayers.contains(name) &&
          !_modified.contains(name) &&
          matchesIndexing(src, name)) {
        copyRaw(src, name, indexed: indexed);
      } else {
        final col = _materialize(name);
        _pad(col, n);
        _layer(sections, name, col, indexed: indexed);
      }
    }

    if (_encodedReadings case final readingsSource?) {
      addName('camelCandidates');
      for (final suffix in ['fragments.o', 'fragments.s', 'o', 's', 'c']) {
        final name = 'camelCandidates.$suffix';
        sections[name] = readingsSource._require(name);
      }
    }

    final folds = <String, String>{}, lemmaFolds = <String, String>{};
    final englishFolds = <String, String>{};
    // Some dictionaries have a line for a token. Nobody looks for whole lines,
    // and folded copies would double their size.
    final lines = info.references == 'lexicon';
    String folded(String s) => folds[s] ??= lines && s.contains(' ') ? '' : fold(s, info.language);

    // Derived layer: `form`.
    List<String>? computedForms;
    addName('form');
    if (src != null &&
        sameLanguage &&
        sameLexicon &&
        !_modified.contains('text') &&
        src.hasLayer('form') &&
        matchesIndexing(src, 'form')) {
      copyRaw(src, 'form', indexed: _isIndexed('form'));
    } else {
      final textCol = _materialize('text');
      _pad(textCol, n);
      computedForms = [for (final t in textCol) folded(t)];
      _layer(sections, 'form', computedForms, indexed: _isIndexed('form'));
    }

    // Derived layer: `lemma~`.
    if (_hasBaseLayer('lemma')) {
      addName('lemma~');
      if (src != null &&
          sameLanguage &&
          !_modified.contains('lemma') &&
          src.hasLayer('lemma~') &&
          matchesIndexing(src, 'lemma~')) {
        copyRaw(src, 'lemma~', indexed: _isIndexed('lemma~'));
      } else {
        final lemmas = _materialize('lemma');
        _pad(lemmas, n);
        _layer(sections, 'lemma~', [
          for (final l in lemmas) lemmaFolds[l] ??= fold(l, info.language),
        ], indexed: _isIndexed('lemma~'));
      }
    }

    // Derived layer: `edition~`.
    // Only where the edition has another word, so that a search finds both.
    if (_hasBaseLayer(editionLayer)) {
      const derived = '$editionLayer~';
      addName(derived);
      if (src != null &&
          sameLanguage &&
          sameLexicon &&
          !_modified.contains(editionLayer) &&
          !_modified.contains('text') &&
          src.hasLayer(derived) &&
          matchesIndexing(src, derived)) {
        copyRaw(src, derived, indexed: _isIndexed(derived));
      } else {
        final edition = _materialize(editionLayer);
        final textCol = _materialize('text');
        _pad(edition, n);
        _pad(textCol, n);
        _layer(sections, derived, [
          for (final (t, word) in edition.indexed)
            if (folded(word) case final f when f != folded(textCol[t])) f else '',
        ], indexed: _isIndexed(derived));
      }
    }

    // Derived layers for English columns: `gloss~`, `sense~`, `domain~`.
    for (final name in _english) {
      if (!_hasBaseLayer(name)) continue;
      final derived = '$name~';
      addName(derived);
      if (src != null &&
          !_modified.contains(name) &&
          src.hasLayer(derived) &&
          matchesIndexing(src, derived)) {
        copyRaw(src, derived, indexed: _isIndexed(derived));
      } else {
        final values = _materialize(name);
        _pad(values, n);
        _layer(sections, derived, [
          for (final v in values) englishFolds[v] ??= fold(v, 'en'),
        ], indexed: _isIndexed(derived));
      }
    }

    // Derived layer: `word`.
    var wordHandled = false;
    if (src != null &&
        sameLanguage &&
        sameLexicon &&
        !_modified.contains('text') &&
        !_modified.contains('after') &&
        !_startsModified) {
      if (src.hasLayer('word')) {
        if (matchesIndexing(src, 'word')) {
          addName('word');
          copyRaw(src, 'word', indexed: _isIndexed('word'));
          wordHandled = true;
        }
      } else {
        final afterLayer = src.layer('after')!;
        if (afterLayer.terms.length == 0 || afterLayer.terms[0].isNotEmpty) {
          wordHandled = true;
        } else {
          final last = {..._starts.map((s) => s - 1), n - 1};
          var split = false;
          for (var i = 0; i < n; i++) {
            if (afterLayer.id(i) == 0 && !last.contains(i)) {
              split = true;
              break;
            }
          }
          if (!split) wordHandled = true;
        }
      }
    }
    if (!wordHandled) {
      final forms = computedForms ?? [for (var t = 0; t < n; t++) src!.layer('form')!.value(t)];
      final words = _words(forms);
      if (words != null) {
        addName('word');
        _layer(sections, 'word', words, indexed: _isIndexed('word'));
      }
    }

    sections['annotations'] = utf8.encode(jsonEncode(annotations));
    if (annotations.isNotEmpty) {
      final sorted = [...annotations]
        ..sort((a, b) => a.start != b.start ? a.start.compareTo(b.start) : a.end.compareTo(b.end));
      final starts = Uint32List(sorted.length);
      final ends = Uint32List(sorted.length);
      final maxEnd = Uint32List(sorted.length);
      final types = <String>[];
      final data = <String>[];
      var runningMax = 0;
      for (var i = 0; i < sorted.length; i++) {
        final a = sorted[i];
        starts[i] = a.start < 0 ? 0 : a.start;
        final e = a.end < a.start ? a.start : a.end;
        ends[i] = e;
        if (e > runningMax) runningMax = e;
        maxEnd[i] = runningMax;
        types.add(a.type);
        data.add(a.data.isEmpty ? '' : jsonEncode(a.data));
      }
      sections['ann.starts'] = starts.buffer.asUint8List();
      sections['ann.ends'] = ends.buffer.asUint8List();
      sections['ann.maxend'] = maxEnd.buffer.asUint8List();
      _strings(sections, 'ann.types', types);
      _strings(sections, 'ann.data', data);
    }
    if (states.isNotEmpty) sections['states'] = utf8.encode(jsonEncode(states));
    sections.addAll(extraSections);

    final table = <String, List<int>>{};
    var offset = 0;
    for (final e in sections.entries) {
      table[e.key] = [offset, e.value.length];
      offset = _align(offset + e.value.length);
    }
    final header = utf8.encode(
      jsonEncode({'info': info, 'tokens': n, 'layers': layerNames, 'sections': table}),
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
    final after = _materialize('after');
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
