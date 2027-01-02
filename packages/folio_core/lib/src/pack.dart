import 'dart:convert';
import 'dart:math' show max;
import 'dart:typed_data';

import 'fold.dart';
import 'licence.dart';
import 'ocr_quality_score.dart';
import 'places.dart';
import 'quran.dart';
import 'refs.dart';
import 'scholastic_refs.dart';
import 'unicode.dart';

part 'candidate_table.dart';
part 'pack_info.dart';
part 'annotation.dart';
part 'states.dart';
part 'pack_builder.dart';

const _magic = 'FOLIO1\n\n';

/// Token layer holding a deterministically expanded/normalised reading while
/// `text` stays strictly diplomatic.
const editionLayer = 'edition';

/// Layers in English, whatever the language of the text.
const _english = {'gloss', 'sense', 'domain'};

/// Layers whose values are numbers of other words of the text, with spaces:
/// the word a pronoun means, the subject of a verb, who does what to whom, and
/// the word it depends on in the sentence.
const wordLayers = {'refers', 'subject', 'frame', 'head'};

bool _isIndexed(String layer) =>
    layer != 'after' &&
    layer != 'camelCandidates' &&
    !_english.contains(layer) &&
    !wordLayers.contains(layer) &&
    layer != 'mark-score' &&
    layer != 'mt-score' &&
    layer != 'mt-alternative' &&
    !layer.startsWith('alignment-score:') &&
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
  if (name == 'camelCandidates') {
    _candidateTable(sections, name, terms);
  } else {
    _strings(sections, name, terms);
  }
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

  static const _pageShift = 8;
  static const _pageSize = 1 << _pageShift;
  static const _pageMask = _pageSize - 1;
  static const _flatLimit = 4096;

  final Uint32List _offsets;
  final Uint8List _data;
  List<String?>? _flatCache;
  List<List<String?>?>? _pagedCache;

  int get length => _offsets.length - 1;

  String _decode(int i) {
    final start = _offsets[i], end = _offsets[i + 1];
    if (start == end) return '';
    for (var j = start; j < end; j++) {
      if (_data[j] >= 0x80) {
        return utf8.decode(Uint8List.sublistView(_data, start, end));
      }
    }
    return String.fromCharCodes(_data, start, end);
  }

  String operator [](int i) {
    final len = length;
    if (len <= _flatLimit) {
      final cache = _flatCache ??= List<String?>.filled(len, null);
      return cache[i] ??= _decode(i);
    }
    final pages = _pagedCache ??= List<List<String?>?>.filled(
      (len + _pageSize - 1) >> _pageShift,
      null,
    );
    final pageIndex = i >> _pageShift;
    final page = pages[pageIndex] ??= List<String?>.filled(_pageSize, null);
    return page[i & _pageMask] ??= _decode(i);
  }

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
  List<int> equivalents(String value) => _composed[value] ?? _composed[compose(value)] ?? const [];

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
    final end = _offsets![id + 1];
    if (end > data.length) throw const FormatException('Truncated pack');
    var value = 0;
    for (var i = _offsets[id]; i < end;) {
      var shift = 0, byte = data[i++], delta = byte & 0x7F;
      while (byte >= 0x80) {
        if (i >= end || shift >= 28) throw const FormatException('Truncated pack');
        byte = data[i++];
        delta |= (byte & 0x7F) << (shift += 7);
      }
      if (at >= out.length) throw const FormatException('Truncated pack');
      out[at++] = value += delta;
    }
    return at;
  }

  /// Decodes at most [maxCount] token positions of term [id].
  List<int> firstPositions(int id, int maxCount) {
    if (maxCount <= 0) return const [];
    final data = _data!;
    final end = _offsets![id + 1];
    if (end > data.length) throw const FormatException('Truncated pack');
    final out = <int>[];
    var value = 0;
    for (var i = _offsets[id]; i < end && out.length < maxCount;) {
      var shift = 0, byte = data[i++], delta = byte & 0x7F;
      while (byte >= 0x80) {
        if (i >= end || shift >= 28) throw const FormatException('Truncated pack');
        byte = data[i++];
        delta |= (byte & 0x7F) << (shift += 7);
      }
      out.add(value += delta);
    }
    return out;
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
  Pack._(
    this.info,
    this.tokenCount,
    this.layerNames,
    this.bytes,
    this._section,
    this._sectionNames,
  );

  factory Pack.open(Uint8List bytes) {
    if (Endian.host != Endian.little) throw UnsupportedError('big-endian host');
    if (bytes.length < 12 || latin1.decode(Uint8List.sublistView(bytes, 0, 8)) != _magic) {
      throw const FormatException('Not a CrispFolio pack');
    }
    // Typed views need an aligned start, which a slice may not have.
    final data = bytes.offsetInBytes % 4 == 0 ? bytes : Uint8List.fromList(bytes);
    final length = ByteData.sublistView(data).getUint32(8, Endian.little);
    if (12 + length > data.length) throw const FormatException('Truncated pack');
    final header = jsonDecode(utf8.decode(Uint8List.sublistView(data, 12, 12 + length)));
    if (header is! Map<String, Object?>) throw const FormatException('Not a CrispFolio pack');
    final infoJson = header['info'],
        tokens = header['tokens'],
        layersRaw = header['layers'],
        table = header['sections'];
    if (infoJson is! Map<String, Object?> ||
        tokens is! int ||
        tokens < 0 ||
        layersRaw is! List<Object?> ||
        layersRaw.any((l) => l is! String) ||
        table is! Map<String, Object?>) {
      throw const FormatException('Not a CrispFolio pack');
    }
    final base = _align(12 + length);
    if (base > data.length) throw const FormatException('Truncated pack');
    Uint8List? section(String name) {
      final raw = table[name];
      if (raw == null) return null;
      if (raw is! List<Object?> || raw.length != 2 || raw[0] is! int || raw[1] is! int) {
        throw const FormatException('Truncated pack');
      }
      final offset = raw[0]! as int, size = raw[1]! as int;
      if (offset < 0 || size < 0 || offset % 4 != 0 || size > data.length - base - offset) {
        throw const FormatException('Truncated pack');
      }
      return Uint8List.sublistView(data, base + offset, base + offset + size);
    }

    return Pack._(
      PackInfo.fromJson(infoJson),
      tokens,
      layersRaw.cast<String>(),
      data.asUnmodifiableView(),
      section,
      List.unmodifiable(table.keys),
    );
  }

  final PackInfo info;
  final int tokenCount;
  final List<String> layerNames;

  /// Size of the backing pack buffer in bytes.
  int get byteLength => bytes.length;

  /// Read-only encoded pack for content fingerprinting, without a copy.
  final Uint8List bytes;
  final Uint8List? Function(String) _section;
  final List<String> _sectionNames;
  final _layers = <String, Layer>{};
  late final Set<String> _layerNameSet = layerNames.toSet();
  late final Layer? _textLayer = layer('text');
  late final Layer? _afterLayer = layer('after');

  /// Names of all binary sections present in this pack.
  List<String> get sectionNames => _sectionNames;

  /// Read-only view of raw aligned binary section [name], or null if absent.
  Uint8List? rawSection(String name) => _section(name);

  /// Whether this pack contains native `FOLIO1` corpus graph sections.
  bool get hasGraph => _section('graph.meta') != null;

  Uint8List _require(String name) =>
      _section(name) ?? (throw const FormatException('Truncated pack'));

  Uint32List _words(String name) {
    final bytes = _require(name);
    if (bytes.length % 4 != 0) throw const FormatException('Truncated pack');
    return bytes.buffer.asUint32List(bytes.offsetInBytes, bytes.length ~/ 4);
  }

  Strings _table(String name) {
    final offsets = _words('$name.o'), data = _require('$name.s');
    if (name == 'camelCandidates' && _section('$name.fragments.o') != null) {
      return _CandidateStrings(offsets, data, _table('$name.fragments'));
    }
    if (offsets.isEmpty || offsets.last > data.length) {
      throw const FormatException('Truncated pack');
    }
    return Strings._(offsets, data);
  }

  late final Strings refs = _table('refs');
  late final Strings _leads = _table('leads');
  late final Uint32List _starts = _words('starts');
  static int _dots(String ref) {
    var count = 0;
    for (var i = 0; i < ref.length; i++) {
      if (ref.codeUnitAt(i) == 0x2E) count++;
    }
    return count;
  }

  late final ({Map<String, int> exact, int maxDots}) _refsMeta = () {
    final map = <String, int>{};
    var maxDots = 0;
    for (var i = 0; i < refs.length; i++) {
      final r = refs[i];
      map[r] = i;
      final dots = _dots(r);
      if (dots > maxDots) maxDots = dots;
    }
    return (exact: map, maxDots: maxDots);
  }();
  Map<String, int> get _refIndex => _refsMeta.exact;
  late final List<Annotation> annotations = [
    for (final a in jsonDecode(utf8.decode(_require('annotations'))) as List<Object?>)
      Annotation.fromJson(a as Map<String, Object?>),
  ];

  late final ({Uint32List starts, Uint32List ends, Uint32List maxEnd, Strings types, Strings data})?
  _annIndex = () {
    if (_section('ann.starts') == null) return null;
    final starts = _words('ann.starts');
    final ends = _words('ann.ends');
    final maxEnd = _words('ann.maxend');
    if (starts.length != ends.length || starts.length != maxEnd.length) {
      throw const FormatException('Truncated pack');
    }
    return (
      starts: starts,
      ends: ends,
      maxEnd: maxEnd,
      types: _table('ann.types'),
      data: _table('ann.data'),
    );
  }();

  /// Annotations overlapping token range `[start, end)` (or point annotations
  /// with `start <= a.start < end`), using the binary span index when present
  /// to avoid eagerly decoding all JSON annotations.
  List<Annotation> annotationsInRange(int start, int end, {String? type}) {
    final idx = _annIndex;
    if (idx == null) {
      return [
        for (final a in annotations)
          if ((type == null || a.type == type) &&
              (a.start == a.end
                  ? (a.start >= start && a.start < end)
                  : (a.start < end && a.end > start)))
            a,
      ];
    }
    final n = idx.starts.length;
    if (n == 0 || end <= start) return const [];
    // Find upper bound: first index with starts[i] >= end.
    var lo = 0, hi = n;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      idx.starts[mid] < end ? lo = mid + 1 : hi = mid;
    }
    final upper = lo;
    // Find lower bound using prefix maxEnd: first index with maxEnd[i] >= start.
    lo = 0;
    hi = upper;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      idx.maxEnd[mid] < start ? lo = mid + 1 : hi = mid;
    }
    final out = <Annotation>[];
    for (var i = lo; i < upper; i++) {
      final s = idx.starts[i], e = idx.ends[i];
      final overlaps = s == e ? (s >= start && s < end) : (s < end && e > start);
      if (!overlaps) continue;
      final t = idx.types[i];
      if (type != null && t != type) continue;
      final rawData = idx.data[i];
      final map = rawData.isEmpty
          ? const <String, String>{}
          : (jsonDecode(rawData) as Map<String, Object?>).cast<String, String>();
      out.add(Annotation(t, s, e, map));
    }
    return out;
  }

  /// The witnesses, hands and stages that the readings name, with what the edition says about them.
  /// [TextStates.of] has those as well that it only names.
  late final List<TextState> states = [
    if (_section('states') case final bytes?)
      for (final s in jsonDecode(utf8.decode(bytes)) as List<Object?>)
        TextState.fromJson(s! as Map<String, Object?>),
  ];

  int get passageCount => refs.length;

  /// Whether this pack contains a layer named [name].
  bool hasLayer(String name) => _layerNameSet.contains(name);

  /// The layer called [name], or null if this pack has none.
  Layer? layer(String name) {
    final cached = _layers[name];
    if (cached != null) return cached;
    if (!_layerNameSet.contains(name)) return null;
    return _layers[name] = () {
      final column = _require('$name.c');
      final indexed = _section('$name.d') != null;
      final terms = _table(name);
      final wide = terms.length > 0x10000;
      if (column.length < tokenCount * (wide ? 4 : 2)) {
        throw const FormatException('Truncated pack');
      }
      return Layer._(
        name,
        terms,
        wide
            ? column.buffer.asUint32List(column.offsetInBytes, tokenCount)
            : column.buffer.asUint16List(column.offsetInBytes, tokenCount),
        indexed ? _words('$name.n') : null,
        indexed ? _words('$name.p') : null,
        _section('$name.d'),
      );
    }();
  }

  /// Layers a query can name.
  late final List<String> searchLayers = List.unmodifiable([
    for (final n in layerNames)
      if (n != 'camelCandidates' &&
          n != 'after' &&
          n != 'word' &&
          n != 'marks' &&
          !n.endsWith('~') &&
          n != 'mark-score' &&
          n != 'mt-score' &&
          n != 'mt-alternative' &&
          !n.startsWith('alignment-score:') &&
          !n.startsWith('link:'))
        n,
  ]);

  /// Those of [searchLayers] that a query can look into. Others only say something
  /// about a word at its place, such as the number of its subject.
  late final List<String> queryLayers = List.unmodifiable([
    for (final n in searchLayers)
      if (_section('$n.d') != null || (_layerNameSet.contains('$n~') && _section('$n~.d') != null))
        n,
  ]);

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

  late final Map<String, List<int>> _prefixIndex = () {
    final out = <String, List<int>>{};
    for (var i = 0; i < refs.length; i++) {
      final r = refs[i];
      for (var dot = r.indexOf('.'); dot >= 0; dot = r.indexOf('.', dot + 1)) {
        out.putIfAbsent(r.substring(0, dot), () => []).add(i);
      }
    }
    return out;
  }();

  /// The passage with exact reference [ref], or null if there is none.
  int? findExact(String ref) => _refsMeta.exact[ref];

  /// Passages whose reference starts with `[ref].`, in pack order.
  List<int> childrenOf(String ref) =>
      _dots(ref) >= _refsMeta.maxDots ? const [] : (_prefixIndex[ref] ?? const []);

  /// Passages named by [ref]: itself, or everything below it, so `MRK.1`
  /// gives a chapter. Empty if there is none.
  List<int> find(String ref) {
    final meta = _refsMeta;
    final exact = meta.exact[ref];
    if (exact != null) return [exact];
    // A proper prefix of any ref in this pack must have fewer dots than the
    // deepest ref. Skip building [_prefixIndex] when [ref] cannot be a prefix
    // (e.g. a verse omitted by one Bible edition during parallel scrolling).
    if (_dots(ref) >= meta.maxDots) return const [];
    return _prefixIndex[ref] ?? const [];
  }

  /// The passages that have several numbers of a section, by the section: `19.2.38-47` in `19.2`.
  late final Map<String, List<({int from, int to, int passage})>> _spans = () {
    final out = <String, List<({int from, int to, int passage})>>{};
    for (var i = 0; i < refs.length; i++) {
      if (spanOf(refs[i]) case (final section, final from, final to)) {
        (out[section] ??= []).add((from: from, to: to, passage: i));
      }
    }
    return out;
  }();

  /// The passage that has several numbers, among them [ref] or a section that it is in: `19.2.38-47` for `19.2.40`, and
  /// `19.2-4` for `19.3.1`. Null if there is none.
  int? spanning(String ref) {
    if (_spans.isEmpty) return null;
    for (var end = ref.length; end > 0;) {
      final dot = ref.lastIndexOf('.', end - 1);
      if (int.tryParse(ref.substring(dot + 1, end)) case final number?) {
        for (final s in _spans[dot < 0 ? '' : ref.substring(0, dot)] ?? const <Never>[]) {
          if (s.from <= number && number <= s.to) return s.passage;
        }
      }
      end = dot;
    }
    return null;
  }

  static final _span = RegExp(r'^(?:(.*)\.)?(\d+)-(\d+)$');

  /// The section of [ref] and its first and last number, if it has several: `19.2`, 38 and 47 for `19.2.38-47`.
  static (String, int, int)? spanOf(String ref) {
    if (!ref.contains('-')) return null;
    final m = _span.firstMatch(ref);
    final from = int.tryParse(m?[2] ?? ''), to = int.tryParse(m?[3] ?? '');
    return from == null || to == null || to <= from ? null : (m![1] ?? '', from, to);
  }

  /// Passages for a reference as a reader writes it, ranges included:
  /// `Joh 1,1-5`, `Mk 1-2`, `§ 3-7`. Where the text does not have the letter of a
  /// place, as in `PG 3, 585 B`, the number alone leads to it. In the Quran, the
  /// names of chapters and `Juz 30` do, too.
  List<int> resolve(String ref) {
    if (isQuran(this)) ref = quranDigits(ref);
    if (isTafsir(this)) {
      final hits = resolveTafsir(this, ref);
      if (hits != null) return hits;
    }
    final found = _resolve(ref);
    if (found.isNotEmpty || info.references == 'bible') return found;
    if (headingOf(ref) case final part?) {
      final written = normaliseRef(part, info.references);
      final above = written.isEmpty || find(written).isNotEmpty ? written : _named(part) ?? written;
      final heading = RegExp('^${above.isEmpty ? '' : '${RegExp.escape(above)}\\.'}head\\d*\$');
      return [
        for (var i = 0; i < refs.length; i++)
          if (heading.hasMatch(refs[i])) i,
      ];
    }
    // Both ends are there, but the wrong way round.
    if (ref.split(_dash) case [
      final a,
      final b,
    ] when _markedAs(a).isNotEmpty && _markedAs(b, after: a).isNotEmpty) {
      return found;
    }
    final numbers = ref.replaceAll(_quarter, '');
    // Where the parts of a page are marked, `514a` and `514b`, there is no `514c`.
    final (marks, first, _, _, _) = _marks;
    if (first[numbers.trim()] case final at? when marks[at].data['n'] != numbers.trim()) {
      return found;
    }
    final near = numbers == ref ? found : _resolve(numbers);
    if (near.isNotEmpty) return near;
    if (isQuran(this)) return resolveQuran(this, ref);
    return resolveScholasticRef(this, ref).passages;
  }

  /// The part of a reference as this text writes it, `Part 1.5` or `VOL._VI`, for what a reader
  /// writes: `part 1, 5`. Null if there is none.
  String? _named(String ref) => info.references == 'bible' ? null : _names[_plain(ref)];

  late final Map<String, String> _names = {
    for (final ref in _refIndex.keys) _plain(ref): ref,
    for (final part in _prefixIndex.keys) _plain(part): part,
  };

  static final _between = RegExp(r'[\s_,:.§]+');
  static final _dash = RegExp('[-–]');
  static final _placeHead = RegExp(r'^(.*\.)?(\d+)([rv])?');
  static final _placeLeafSuffix = RegExp(r'^(?:[A-D]|[rv][a-e]?)$');
  static final _placeColSuffix = RegExp(r'^[a-e]$');
  static final _nonDigit = RegExp(r'\D');

  static String _plain(String ref) =>
      ref.toLowerCase().split(_between).where((p) => p.isNotEmpty).join('.');

  static final _quarter = RegExp(r'(?<=\d)\s?[A-Da-d]\b');

  List<int> _findNamed(String ref) => switch (_named(ref)) {
    final name? => find(name),
    null => const [],
  };

  List<int> _resolve(String ref) {
    final written = normaliseRef(ref, info.references), single = find(written);
    if (single.isNotEmpty) return single;
    if (spanning(written) case final passage?) return [passage];
    final parts = ref.split(_dash);
    if (parts.length != 2) {
      final found = _markedAs(ref);
      return found.isNotEmpty ? found : _findNamed(ref);
    }
    // A name may have a hyphen of its own.
    final whole = _findNamed(ref);
    if (whole.isNotEmpty) return whole;
    var from = normaliseRef(parts[0], info.references);
    final to = normaliseRef(parts[1], info.references).split('.');
    var first = find(from);
    if (first.isEmpty) {
      first = _markedAs(parts[0]);
      if (first.isEmpty) {
        if (_named(parts[0]) case final name?) first = find(from = name);
      }
    }
    if (first.isEmpty) return const [];
    // `1,1-5` leaves out what both ends share.
    final levels = from.split('.');
    for (var kept = levels.length - to.length; kept >= 0; kept--) {
      final last = find([...levels.take(kept), ...to].join('.'));
      if (last.isNotEmpty) {
        return [for (var i = first.first; i <= last.last; i++) i];
      }
    }
    final endRaw = parts[1].trim();
    var last = _markedAs(endRaw, after: parts[0]);
    if (last.isEmpty) last = _findNamed(endRaw);
    if (last.isNotEmpty) {
      return [for (var i = first.first; i <= last.last; i++) i];
    }
    return const [];
  }

  /// The passages at a mark as a reader writes it. The end of a range may leave out what it shares
  /// with its beginning [after]: `823 B-C`, `12rb-va`.
  List<int> _markedAs(String ref, {String? after}) {
    if (after != null) {
      final from = writtenPlace(after);
      final whole = from == null ? null : _placeHead.firstMatch(from);
      final end = ref.replaceAll(' ', '');
      if (whole != null) {
        final volume = whole[1] ?? '', leaf = '$volume${whole[2]}', side = whole[3];
        for (final n in [
          if (_placeLeafSuffix.hasMatch(end)) '$leaf$end',
          if (side != null && _placeColSuffix.hasMatch(end)) '$leaf$side$end',
          if (volume.isNotEmpty && !end.contains('.')) '$volume${writtenPlace(end) ?? end}',
        ]) {
          final found = marked(n);
          if (found.isNotEmpty) return found;
        }
      }
    }
    for (final n in [ref.trim(), normaliseRef(ref, info.references), ?writtenPlace(ref)]) {
      final found = marked(n);
      if (found.isNotEmpty) return found;
    }
    return const [];
  }

  /// The first and the end token of the written word that [token] is part of.
  (int, int) writtenWord(int token) {
    final after = _afterLayer!;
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
  List<Annotation> annotationsOf(int passage) =>
      annotations.isEmpty ? const [] : (_byPassage[passage] ?? const []);

  /// The passage [ref] if there are no words in it, such as a line in which all was deleted. A
  /// remark on it cannot be found by its words, so it says where it belongs.
  int? emptyPassage(String? ref) => ref == null ? null : _empty[ref];

  late final _empty = {
    for (var p = 0; p < passageCount; p++)
      if (start(p) == end(p)) refs[p]: p,
  };

  late final Map<int, List<Annotation>> _byPassage = () {
    final out = <int, List<Annotation>>{};
    for (final a in annotations) {
      if (a.type == 'page' || a.type == 'tei' || passageCount == 0) continue;
      final empty = a.end > a.start ? null : emptyPassage(a.data['in'] ?? a.data['sourceRef']);
      var first = empty ?? passageOf(a.start < tokenCount ? a.start : tokenCount), last = first;
      if (a.end > a.start) {
        last = passageOf(a.end - 1);
      } else if (empty == null &&
          a.type != 'head' &&
          a.type != 'milestone' &&
          a.data['at'] == null &&
          a.start == start(first)) {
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
      final r = refs[i];
      final dot1 = r.indexOf('.');
      if (dot1 < 0) continue;
      final first = r.substring(0, dot1);
      if (out.isEmpty || out.last.name != first) out.add(Section(first, i));
      final dot2 = r.indexOf('.', dot1 + 1);
      if (dot2 >= 0) {
        final below = out.last.sections;
        final second = r.substring(dot1 + 1, dot2);
        if (below.isEmpty || below.last.name != second) below.add(Section(second, i));
      }
    }
    return out;
  }();

  /// The milestones and pages, and which is the first with each number. A
  /// dictionary may ask for thousands of them.
  late final (
    List<Annotation>,
    Map<String, int>,
    Map<(String?, String?), ({List<Annotation> items, List<int> indices, bool sorted})>,
    Map<String?, List<Annotation>>,
    bool,
  )
  _marks = () {
    final marks = <Annotation>[
      for (final a in annotations)
        if (a.type == 'milestone' || a.type == 'page') a,
    ];
    final prefixCount = marks.length;
    var prefixSorted = true;
    for (var i = 1; i < prefixCount; i++) {
      if (marks[i].start < marks[i - 1].start) {
        prefixSorted = false;
        break;
      }
    }
    marks.addAll(_leaves);
    final first = <String, int>{};
    final byGroupRaw = <(String?, String?), ({List<Annotation> items, List<int> indices})>{};
    final byColumnUnit = <String?, List<Annotation>>{};
    for (final (i, a) in marks.indexed) {
      if (a.data['n'] case final n?) first.putIfAbsent(n, () => i);
      final key = (a.data['unit'], a.data['witness']);
      final entry = byGroupRaw[key] ??= (items: <Annotation>[], indices: <int>[]);
      entry.items.add(a);
      entry.indices.add(i);
      if (i < prefixCount && isColumn(a)) {
        (byColumnUnit[a.data['unit']] ??= []).add(a);
      }
    }
    final byGroup =
        <(String?, String?), ({List<Annotation> items, List<int> indices, bool sorted})>{};
    for (final MapEntry(:key, :value) in byGroupRaw.entries) {
      final items = value.items;
      var sorted = true;
      for (var i = 1; i < items.length; i++) {
        if (items[i].start < items[i - 1].start) {
          sorted = false;
          break;
        }
      }
      byGroup[key] = (items: items, indices: value.indices, sorted: sorted);
    }
    // `12r` finds the leaf whose columns are marked, `S 12r` that of one of several books, and
    // `823B` a part of a column without its volume.
    for (final (i, a) in marks.indexed) {
      final n = a.data['n'];
      if (n == null || n.isEmpty) continue;
      for (final above in placesAbove(n)) {
        first.putIfAbsent(above, () => i);
      }
      if (a.data['witness'] case final book?) {
        first.putIfAbsent('$book $n', () => i);
        for (final above in placesAbove(n)) {
          first.putIfAbsent('$book $above', () => i);
        }
      }
      if (n.contains('.') && (isPlace(a) || isColumn(a))) {
        final short = n.substring(n.indexOf('.') + 1);
        if (short.contains(_nonDigit)) first.putIfAbsent(short, () => i);
      }
    }
    return (marks, first, byGroup, byColumnUnit, prefixSorted);
  }();

  /// Passages from a milestone up to the next of its kind. Plato and Aristotle
  /// are cited this way: `514a` is a mark inside the numbered text.
  ///
  /// A mark may lie in another: `12r` goes on to the end of `12rb`, and `199.823` over the
  /// letters of the column. Where a letter was not found, the part before it has its text.
  List<int> marked(String n) {
    final (marks, first, byGroup, byColumnUnit, prefixSorted) = _marks;
    var at = first[n], whole = n;
    if (at == null) {
      final m = _lettered.firstMatch(n);
      if (m == null) return const [];
      for (var c = m[2]!.codeUnitAt(0) - 1; at == null && c >= 0x41; c--) {
        whole = '${m[1]}${String.fromCharCode(c)}';
        at = first[whole];
      }
      // The first letter stands where the column begins, and often has no mark of its own.
      if (at == null) whole = '${m[1]}A';
      at ??= first[m[1]!];
      if (at == null || !isColumn(marks[at])) return const [];
    }
    final mark = marks[at];
    final unit = mark.data['unit'], start = mark.start;
    final book = mark.data['witness'];
    if (book != null && whole.startsWith('$book ')) whole = whole.substring(book.length + 1);
    // Without its volume, a part is taken as the mark has it.
    if (isColumn(mark) && mark.data['n']!.endsWith('.$whole')) {
      whole = mark.data['n']!;
    }
    var end = tokenCount;
    final group = byGroup[(unit, book)]!;
    final items = group.items;
    var pos = 0;
    if (group.sorted) {
      // Binary search for the first mark in the group with `start > start`.
      var lo = 0, hi = items.length;
      while (lo < hi) {
        final mid = (lo + hi) >> 1;
        items[mid].start <= start ? lo = mid + 1 : hi = mid;
      }
      pos = lo;
    } else {
      // Binary search for the first mark in the group after index `at`.
      final indices = group.indices;
      var lo = 0, hi = indices.length;
      while (lo < hi) {
        final mid = (lo + hi) >> 1;
        indices[mid] <= at ? lo = mid + 1 : hi = mid;
      }
      pos = lo;
    }
    for (var i = pos; i < items.length; i++) {
      final a = items[i];
      if (a.start > start && !isPlaceWithin(a.data['n'] ?? '', whole)) {
        end = a.start;
        break;
      }
    }
    if (start >= end) return const [];
    final found = [for (var p = passageOf(start); p <= passageOf(end - 1); p++) p];
    if (!isColumn(mark)) return found;
    // A column may go on below a heading or notes that run across both.
    int? from;
    final limit = end + _nextColumn;
    if (prefixSorted) {
      final colMarks = byColumnUnit[unit] ?? const <Annotation>[];
      var lo = 0, hi = colMarks.length;
      while (lo < hi) {
        final mid = (lo + hi) >> 1;
        colMarks[mid].start < end ? lo = mid + 1 : hi = mid;
      }
      for (var i = lo; i < colMarks.length; i++) {
        final a = colMarks[i];
        if (a.start >= limit) break;
        if (isPlaceWithin(a.data['n'] ?? '', whole)) {
          from ??= a.start;
        } else if (from != null && a.start > from) {
          for (var p = max(found.last + 1, passageOf(from)); p <= passageOf(a.start - 1); p++) {
            found.add(p);
          }
          from = null;
        }
      }
    } else {
      for (final a in marks.skip(at + 1).takeWhile((a) => a.start < limit)) {
        if (a.start < end || a.data['unit'] != unit) continue;
        if (isPlaceWithin(a.data['n'] ?? '', whole)) {
          from ??= a.start;
        } else if (from != null && a.start > from) {
          for (var p = max(found.last + 1, passageOf(from)); p <= passageOf(a.start - 1); p++) {
            found.add(p);
          }
          from = null;
        }
      }
    }
    return found;
  }

  /// Within so many words, a column goes on after the one beside it.
  static const _nextColumn = 1500;

  static final _lettered = RegExp(r'^(.*\d)([A-D])$');

  late final _leaves = leavesAmong(annotations);

  /// The marks by which a print or a manuscript is cited, in the order of the text, by the siglum
  /// of the book. Of two at the same place, the last one counts.
  late final Map<String, List<Annotation>> places = () {
    final out = <String, List<Annotation>>{};
    for (final a in annotations.followedBy(_leaves)) {
      if (isPlace(a)) (out[a.data['witness'] ?? ''] ??= []).add(a);
    }
    return {
      for (final MapEntry(key: book, value: marks) in out.entries)
        book: [
          for (final (_, a)
              in marks.indexed.toList()
                ..sort((a, b) => a.$2.start != b.$2.start ? a.$2.start - b.$2.start : a.$1 - b.$1))
            a,
        ],
    };
  }();

  /// The source text of tokens [from] up to [to], without trailing space.
  String text(int from, int to) {
    if (from >= to) return '';
    final text = _textLayer!, after = _afterLayer!;
    if (from + 1 == to) {
      final word = text.value(from), gap = after.value(from).trimRight();
      return gap.isEmpty ? word.trimRight() : '$word$gap';
    }
    final out = StringBuffer();
    var next = passageOf(from) + 1;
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
  String partOf(int passage) {
    final ref = refs[passage];
    final dot = ref.indexOf('.');
    return dot < 0 ? ref : ref.substring(0, dot);
  }

  /// Every main part, in the order of the text.
  late final List<String> parts = {for (var p = 0; p < passageCount; p++) partOf(p)}.toList();

  String passageText(int passage) => _leads[passage] + text(start(passage), end(passage));

  /// Every layer value of [token], for word analysis.
  Map<String, String> token(int token) => {
    for (final name in searchLayers)
      // Elided segments can have a grammatical role with no printed letters.
      if (layer(name)!.value(token) case final v when name == 'text' || v.isNotEmpty) name: v,
    if (layer('camelCandidates')?.value(token) case final String raw when raw.isNotEmpty)
      'camelCandidates': raw,
  };

  /// The page [token] is on, if the source marks pages.
  String? page(int token) {
    if (_pages.isEmpty || _pages.first.start > token) return null;
    var low = 0, high = _pages.length - 1;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      _pages[mid].start <= token ? low = mid : high = mid - 1;
    }
    return _pages[low].data['n'];
  }

  /// Source page starts in the half-open token range [from, to).
  Iterable<Annotation> pagesIn(int from, int to) sync* {
    var low = 0, high = _pages.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (_pages[mid].start < from) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    for (var i = low; i < _pages.length && _pages[i].start < to; i++) {
      yield _pages[i];
    }
  }

  late final List<Annotation> _pages = [
    for (final a in annotations)
      if (a.type == 'page') a,
  ]..sort((a, b) => a.start.compareTo(b.start));
}
