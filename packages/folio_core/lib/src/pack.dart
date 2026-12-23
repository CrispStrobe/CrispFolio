import 'dart:convert';
import 'dart:typed_data';

import 'fold.dart';
import 'licence.dart';
import 'refs.dart';
import 'unicode.dart';

const _magic = 'FOLIO1\n\n';

/// What a pack is, where it came from and on what terms.
class PackInfo {
  PackInfo({
    required this.id,
    required this.title,
    required this.language,
    required this.licence,
    required this.attribution,
    required this.source,
    this.author,
    this.edition,
    this.references = 'plain',
    this.numbering,
    this.revision,
    this.notes = const [],
  });

  /// Short stable id, such as `macula-greek`.
  final String id;
  final String title;
  final String? author;

  /// The edition the text represents, as a reader would cite it.
  final String? edition;

  /// BCP 47 or ISO 639 code of the main language.
  final String language;
  final Licence licence;

  /// The credit line the licence asks for.
  final String attribution;

  /// Address of the source data, with [revision] if it has one.
  final String source;
  String? revision;

  /// Name of the reference system: `bible` (book, chapter, verse), `lexicon`
  /// (one passage per entry), `commentary` (verses or ranges), `forms` (one
  /// passage for the forms of a word) or `plain`.
  final String references;

  /// How biblical verses are counted: `eng`, `lxx` or `vul`, or null for the
  /// numbers of the Hebrew and Greek texts.
  final String? numbering;

  /// What a reader has to know, such as layers left out or known faults.
  final List<String> notes;

  PackInfo withNotes(List<String> notes) => fromJson({...toJson(), 'notes': notes});

  bool get rightToLeft => const {
    'ar',
    'ara',
    'fa',
    'fas',
    'per',
    'hbo',
    'he',
    'heb',
    'arc',
    'syc',
    'syr',
    'ota',
    'ur',
  }.contains(language.split('-').first);

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'author': ?author,
    'edition': ?edition,
    'language': language,
    'licence': licence.id,
    'attribution': attribution,
    'source': source,
    'revision': ?revision,
    'references': references,
    'numbering': ?numbering,
    if (notes.isNotEmpty) 'notes': notes,
  };

  /// Reads the description from the first bytes of a pack file, or returns
  /// null if [start] is too short to hold it.
  static PackInfo? peek(Uint8List start) {
    if (start.length < 12 || latin1.decode(Uint8List.sublistView(start, 0, 8)) != _magic) {
      throw const FormatException('Not a CrispFolio pack');
    }
    final length = ByteData.sublistView(start).getUint32(8, Endian.little);
    if (12 + length > start.length) return null;
    final header = jsonDecode(utf8.decode(Uint8List.sublistView(start, 12, 12 + length)));
    return fromJson((header as Map<String, Object?>)['info'] as Map<String, Object?>);
  }

  static PackInfo fromJson(Map<String, Object?> j) => PackInfo(
    id: j['id'] as String,
    title: j['title'] as String,
    author: j['author'] as String?,
    edition: j['edition'] as String?,
    language: j['language'] as String,
    licence: Licence.parse(j['licence'] as String),
    attribution: j['attribution'] as String,
    source: j['source'] as String,
    revision: j['revision'] as String?,
    references: j['references'] as String? ?? 'plain',
    numbering: j['numbering'] as String?,
    notes: [...?(j['notes'] as List<Object?>?)?.cast<String>()],
  );
}

/// A remark attached to a stretch of text: note, variant reading, page.
class Annotation {
  Annotation(this.type, this.start, this.end, [this.data = const {}]);

  /// `note`, `reading`, `page`, `head`, `alternative`, `deleted` or `added`.
  final String type;

  /// Token positions; [end] is exclusive and equals [start] for a point.
  final int start, end;
  final Map<String, String> data;

  Map<String, Object?> toJson() => {'t': type, 's': start, if (end != start) 'e': end, 'd': data};

  static Annotation fromJson(Map<String, Object?> j) => Annotation(
    j['t'] as String,
    j['s'] as int,
    j['e'] as int? ?? j['s'] as int,
    (j['d'] as Map<String, Object?>).cast(),
  );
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
      final layer = pack.layer(name)!;
      _columns[name] = [for (var t = 0; t < pack.tokenCount; t++) layer.value(t)];
    }
    annotations.addAll(pack.annotations);
  }

  final PackInfo info;
  final _refs = <String>[];
  final _leads = <String>[];
  final _starts = <int>[];
  final _seen = <String, int>{};
  final _columns = <String, List<String>>{'text': [], 'after': []};
  final annotations = <Annotation>[];

  int get tokenCount => _columns['text']!.length;
  int get passageCount => _refs.length;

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

  void token(String text, {String after = ' ', Map<String, String> layers = const {}}) {
    if (_refs.isEmpty) throw StateError('token before the first passage');
    final at = tokenCount;
    _columns['text']!.add(text);
    _columns['after']!.add(after);
    for (final e in layers.entries) {
      if (e.value.isEmpty) continue;
      final column = _columns.putIfAbsent(e.key, () => []);
      _pad(column, at);
      column.add(e.value);
    }
  }

  /// Adds punctuation after the last token.
  void append(String marks) => _columns['after']!.last += marks;

  /// Sets a whole layer: one value for each token.
  void layer(String name, List<String> values) {
    if (values.length != tokenCount) throw ArgumentError('one value for each token');
    _columns[name] = values;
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

    final folds = <String, String>{};
    // Some dictionaries have a line for a token. Nobody looks for whole lines,
    // and folded copies would double their size.
    final lines = info.references == 'lexicon';
    String folded(String s) => folds[s] ??= lines && s.contains(' ') ? '' : fold(s, info.language);
    final layers = {
      ..._columns,
      'form': [for (final t in _columns['text']!) folded(t)],
      if (_columns['lemma'] case final lemmas?)
        'lemma~': [for (final l in lemmas) fold(l, info.language)],
      for (final name in _english)
        if (_columns[name] case final values?) '$name~': [for (final v in values) fold(v, 'en')],
    };
    final words = _words(layers['form']!);
    if (words != null) layers['word'] = words;
    for (final e in layers.entries) {
      _layer(sections, e.key, e.value, indexed: _isIndexed(e.key));
    }
    sections['annotations'] = utf8.encode(jsonEncode(annotations));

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
    final words = List.filled(forms.length, '');
    var split = false;
    for (var i = 0; i < forms.length;) {
      var end = i;
      while (after[end].isEmpty && !last.contains(end)) {
        end++;
      }
      split |= end > i;
      words[i] = forms.sublist(i, end + 1).join();
      i = end + 1;
    }
    return split ? words : null;
  }
}

/// Layers in English, whatever the language of the text.
const _english = {'gloss', 'sense', 'domain'};

/// Layers whose values are numbers of other words of the text, with spaces:
/// the word a pronoun means, the subject of a verb, who does what to whom, and
/// the word it depends on in the sentence.
const wordLayers = {'refers', 'subject', 'frame', 'head'};

bool _isIndexed(String layer) =>
    layer != 'after' &&
    !_english.contains(layer) &&
    !wordLayers.contains(layer) &&
    !layer.startsWith('link:');

int _align(int n) => (n + 3) & ~3;

Uint8List _u32(List<int> values) => Uint32List.fromList(values).buffer.asUint8List();

void _strings(Map<String, Uint8List> sections, String name, List<String> values) {
  final data = BytesBuilder(copy: false);
  final offsets = Uint32List(values.length + 1);
  for (var i = 0; i < values.length; i++) {
    data.add(utf8.encode(values[i]));
    offsets[i + 1] = data.length;
  }
  sections['$name.o'] = offsets.buffer.asUint8List();
  sections['$name.s'] = data.takeBytes();
}

void _layer(
  Map<String, Uint8List> sections,
  String name,
  List<String> column, {
  required bool indexed,
}) {
  final terms = column.toSet().toList()..sort();
  final ids = {for (var i = 0; i < terms.length; i++) terms[i]: i};
  final col = Uint32List(column.length);
  final counts = Uint32List(terms.length);
  for (var i = 0; i < column.length; i++) {
    counts[col[i] = ids[column[i]]!]++;
  }
  _strings(sections, name, terms);
  sections['$name.c'] = terms.length <= 0x10000
      ? Uint16List.fromList(col).buffer.asUint8List()
      : col.buffer.asUint8List();
  if (!indexed) return;

  // Counting sort groups the positions by term, then each group is written as
  // variable-length differences.
  final fill = Uint32List(terms.length + 1);
  for (var i = 0; i < terms.length; i++) {
    fill[i + 1] = fill[i] + counts[i];
  }
  final next = Uint32List.fromList(fill);
  final positions = Uint32List(column.length);
  for (var i = 0; i < col.length; i++) {
    positions[next[col[i]]++] = i;
  }
  final data = BytesBuilder(copy: false);
  final buffer = Uint8List(5 * 4096);
  final offsets = Uint32List(terms.length + 1);
  for (var t = 0; t < terms.length; t++) {
    var previous = 0, used = 0;
    // The empty string means "no value": it is never looked up.
    for (var i = fill[t]; terms[t].isNotEmpty && i < fill[t + 1]; i++) {
      var delta = positions[i] - previous;
      previous = positions[i];
      while (delta >= 0x80) {
        buffer[used++] = delta & 0x7F | 0x80;
        delta >>= 7;
      }
      buffer[used++] = delta;
      if (used > buffer.length - 5) {
        data.add(Uint8List.fromList(Uint8List.sublistView(buffer, 0, used)));
        used = 0;
      }
    }
    data.add(Uint8List.fromList(Uint8List.sublistView(buffer, 0, used)));
    offsets[t + 1] = data.length;
  }
  sections['$name.n'] = counts.buffer.asUint8List();
  sections['$name.p'] = offsets.buffer.asUint8List();
  sections['$name.d'] = data.takeBytes();
}

/// A read-only table of strings, decoded on demand.
class Strings {
  Strings._(this._offsets, this._data);

  final Uint32List _offsets;
  final Uint8List _data;
  late final List<String?> _cache = List.filled(length, null);

  int get length => _offsets.length - 1;

  String operator [](int i) =>
      _cache[i] ??= utf8.decode(Uint8List.sublistView(_data, _offsets[i], _offsets[i + 1]));

  /// Index of the first entry not before [value]; entries must be sorted.
  int lowerBound(String value) {
    var low = 0, high = length;
    while (low < high) {
      final mid = (low + high) >> 1;
      this[mid].compareTo(value) < 0 ? low = mid + 1 : high = mid;
    }
    return low;
  }
}

/// One column of token values with its index.
class Layer {
  Layer._(this.name, this.terms, this._column, this._counts, this._offsets, this._data);

  final String name;

  /// Distinct values, sorted.
  final Strings terms;
  final List<int> _column;
  final Uint32List? _counts, _offsets;
  final Uint8List? _data;

  bool get indexed => _data != null;

  int id(int token) => _column[token];
  String value(int token) => terms[_column[token]];

  /// Terms that look the same as [value] but are encoded differently, for
  /// example with Hebrew points in another order.
  List<int> equivalents(String value) => _composed[compose(value)] ?? const [];

  late final Map<String, List<int>> _composed = () {
    final out = <String, List<int>>{};
    for (var i = 0; i < terms.length; i++) {
      out.putIfAbsent(compose(terms[i]), () => []).add(i);
    }
    return out;
  }();

  /// Number of tokens with term [id].
  int count(int id) => _counts![id];

  /// Writes the positions of term [id] into [out] and returns the new offset.
  int positions(int id, Uint32List out, int at) {
    final data = _data!;
    var value = 0;
    for (var i = _offsets![id]; i < _offsets[id + 1];) {
      var shift = 0, byte = data[i++], delta = byte & 0x7F;
      while (byte >= 0x80) {
        byte = data[i++];
        delta |= (byte & 0x7F) << (shift += 7);
      }
      out[at++] = value += delta;
    }
    return at;
  }
}

/// A division of a text.
class Section {
  Section(this.name, this.first);

  final String name;

  /// Its first passage.
  final int first;
  final List<Section> sections = [];
}

/// A text opened for reading and searching.
class Pack {
  Pack._(this.info, this.tokenCount, this.layerNames, this._section);

  factory Pack.open(Uint8List bytes) {
    if (Endian.host != Endian.little) throw UnsupportedError('big-endian host');
    if (bytes.length < 12 || latin1.decode(Uint8List.sublistView(bytes, 0, 8)) != _magic) {
      throw const FormatException('Not a CrispFolio pack');
    }
    // Typed views need an aligned start, which a slice may not have.
    final data = bytes.offsetInBytes % 4 == 0 ? bytes : Uint8List.fromList(bytes);
    final length = ByteData.sublistView(data).getUint32(8, Endian.little);
    if (12 + length > data.length) throw const FormatException('Truncated pack');
    final header =
        jsonDecode(utf8.decode(Uint8List.sublistView(data, 12, 12 + length)))
            as Map<String, Object?>;
    final table = header['sections'] as Map<String, Object?>;
    final base = _align(12 + length);
    Uint8List? section(String name) {
      final at = (table[name] as List<Object?>?)?.cast<int>();
      if (at == null) return null;
      if (base + at[0] + at[1] > data.length) throw const FormatException('Truncated pack');
      return Uint8List.sublistView(data, base + at[0], base + at[0] + at[1]);
    }

    return Pack._(
      PackInfo.fromJson(header['info'] as Map<String, Object?>),
      header['tokens'] as int,
      (header['layers'] as List<Object?>).cast<String>(),
      section,
    );
  }

  final PackInfo info;
  final int tokenCount;
  final List<String> layerNames;
  final Uint8List? Function(String) _section;
  final _layers = <String, Layer>{};

  Uint32List _words(String name) => _section(
    name,
  )!.buffer.asUint32List(_section(name)!.offsetInBytes, _section(name)!.length ~/ 4);

  Strings _table(String name) => Strings._(_words('$name.o'), _section('$name.s')!);

  late final Strings refs = _table('refs');
  late final Strings _leads = _table('leads');
  late final Uint32List _starts = _words('starts');
  late final Map<String, int> _refIndex = {for (var i = 0; i < refs.length; i++) refs[i]: i};
  late final List<Annotation> annotations = [
    for (final a in jsonDecode(utf8.decode(_section('annotations')!)) as List<Object?>)
      Annotation.fromJson(a as Map<String, Object?>),
  ];

  int get passageCount => refs.length;

  /// The layer called [name], or null if this pack has none.
  Layer? layer(String name) {
    if (!layerNames.contains(name)) return null;
    return _layers[name] ??= () {
      final column = _section('$name.c')!;
      final indexed = _section('$name.d') != null;
      final terms = _table(name);
      return Layer._(
        name,
        terms,
        terms.length <= 0x10000
            ? column.buffer.asUint16List(column.offsetInBytes, tokenCount)
            : column.buffer.asUint32List(column.offsetInBytes, tokenCount),
        indexed ? _words('$name.n') : null,
        indexed ? _words('$name.p') : null,
        _section('$name.d'),
      );
    }();
  }

  /// Layers a query can name.
  List<String> get searchLayers => [
    for (final n in layerNames)
      if (n != 'after' && n != 'word' && !n.endsWith('~') && !n.startsWith('link:')) n,
  ];

  int start(int passage) => _starts[passage];
  int end(int passage) => _starts[passage + 1];

  /// The passage that contains [token].
  int passageOf(int token) {
    var low = 0, high = passageCount - 1;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      _starts[mid] <= token ? low = mid : high = mid - 1;
    }
    return low;
  }

  /// Passages named by [ref]: itself, or everything below it, so `MRK.1`
  /// gives a chapter. Empty if there is none.
  List<int> find(String ref) {
    final exact = _refIndex[ref];
    if (exact != null) return [exact];
    final prefix = '$ref.';
    return [
      for (var i = 0; i < refs.length; i++)
        if (refs[i].startsWith(prefix)) i,
    ];
  }

  /// Passages for a reference as a reader writes it, ranges included:
  /// `Joh 1,1-5`, `Mk 1-2`, `§ 3-7`.
  List<int> resolve(String ref) {
    final single = find(normaliseRef(ref, info.references));
    if (single.isNotEmpty) return single;
    final parts = ref.split(RegExp('[-–]'));
    if (parts.length != 2) return _milestone(ref.trim());
    final from = normaliseRef(parts[0], info.references);
    final to = normaliseRef(parts[1], info.references).split('.');
    final first = find(from);
    // `1,1-5` leaves out what both ends share.
    final levels = from.split('.');
    for (var kept = levels.length - to.length; first.isNotEmpty && kept >= 0; kept--) {
      final last = find([...levels.take(kept), ...to].join('.'));
      if (last.isNotEmpty) {
        return [for (var i = first.first; i <= last.last; i++) i];
      }
    }
    return const [];
  }

  /// The first and the end token of the written word that [token] is part of.
  (int, int) writtenWord(int token) {
    final after = layer('after')!;
    final passage = passageOf(token);
    var from = token, to = token + 1;
    while (from > start(passage) && after.value(from - 1).isEmpty) {
      from--;
    }
    while (to < end(passage) && after.value(to - 1).isEmpty) {
      to++;
    }
    return (from, to);
  }

  /// Notes, readings and marks that belong to [passage]. Page breaks are not
  /// among them; see [page].
  List<Annotation> annotationsOf(int passage) => _byPassage[passage] ?? const [];

  late final Map<int, List<Annotation>> _byPassage = () {
    final out = <int, List<Annotation>>{};
    for (final a in annotations) {
      if (a.type == 'page' || passageCount == 0) continue;
      var first = passageOf(a.start < tokenCount ? a.start : tokenCount), last = first;
      if (a.end > a.start) {
        last = passageOf(a.end - 1);
      } else if (a.type != 'head' && a.start == start(first)) {
        // Between two passages, a point belongs to the end of the earlier one.
        while (first > 0 && start(first) == a.start) {
          first--;
        }
        last = first;
      }
      for (var p = first; p <= last; p++) {
        out.putIfAbsent(p, () => []).add(a);
      }
    }
    return out;
  }();

  /// Top divisions of the text with those below them, two levels at most, not
  /// counting single passages: books and chapters of the Bible.
  late final List<Section> outline = () {
    final out = <Section>[];
    for (var i = 0; i < refs.length; i++) {
      final levels = refs[i].split('.');
      if (levels.length < 2) continue;
      if (out.isEmpty || out.last.name != levels[0]) out.add(Section(levels[0], i));
      final below = out.last.sections;
      if (levels.length > 2 && (below.isEmpty || below.last.name != levels[1])) {
        below.add(Section(levels[1], i));
      }
    }
    return out;
  }();

  /// Passages from a milestone up to the next of its kind. Plato and Aristotle
  /// are cited this way: `514a` is a mark inside the numbered text.
  List<int> _milestone(String n) {
    final marks = [
      for (final a in annotations)
        if (a.type == 'milestone' || a.type == 'page') a,
    ];
    final at = marks.indexWhere((a) => a.data['n'] == n);
    if (at < 0) return const [];
    final unit = marks[at].data['unit'], start = marks[at].start;
    final next = marks.skip(at + 1).where((a) => a.data['unit'] == unit && a.start > start);
    final end = next.isEmpty ? tokenCount : next.first.start;
    if (start >= end) return const [];
    return [for (var p = passageOf(start); p <= passageOf(end - 1); p++) p];
  }

  /// The source text of tokens [from] up to [to], without trailing space.
  String text(int from, int to) {
    final text = layer('text')!, after = layer('after')!;
    final out = StringBuffer();
    var next = from < to ? passageOf(from) + 1 : passageCount;
    for (var i = from; i < to; i++) {
      final gap = after.value(i);
      out
        ..write(text.value(i))
        ..write(gap);
      // Passages may end without a space.
      if (next < passageCount && i + 1 == start(next)) {
        if (!gap.endsWith(' ') && !gap.endsWith('\n')) out.write(' ');
        while (next < passageCount && start(next) <= i + 1) {
          next++;
        }
      }
    }
    return out.toString().trimRight();
  }

  /// Punctuation before the first word of [passage].
  String lead(int passage) => _leads[passage];

  /// The main part a passage is in, such as the biblical book.
  String partOf(int passage) => refs[passage].split('.').first;

  /// Every main part, in the order of the text.
  late final List<String> parts = {for (var p = 0; p < passageCount; p++) partOf(p)}.toList();

  String passageText(int passage) => _leads[passage] + text(start(passage), end(passage));

  /// Every layer value of [token], for word analysis.
  Map<String, String> token(int token) => {
    for (final name in searchLayers)
      if (layer(name)!.value(token) case final v when v.isNotEmpty) name: v,
  };

  /// The page [token] is on, if the source marks pages.
  String? page(int token) {
    String? page;
    for (final a in _pages) {
      if (a.start > token) break;
      page = a.data['n'];
    }
    return page;
  }

  late final List<Annotation> _pages = [
    for (final a in annotations)
      if (a.type == 'page') a,
  ]..sort((a, b) => a.start.compareTo(b.start));
}
