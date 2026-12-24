import 'dart:convert';
import 'dart:typed_data';

import 'endings.dart';
import 'fold.dart';
import 'licence.dart';
import 'refs.dart';
import 'unicode.dart';

part 'pack_info.dart';
part 'annotation.dart';
part 'pack_builder.dart';

const _magic = 'FOLIO1\n\n';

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

/// The printed words, each read as [_added] has it if it is there. Terms and
/// positions stay those of the printed words.
class _WordsWithMarks extends Layer {
  _WordsWithMarks(Layer words, this._added, this._read)
    : super._(words.name, words.terms, words._column, words._counts, words._offsets, words._data);

  final Layer _added;
  final String Function(int token, String word)? _read;

  @override
  String value(int token) {
    final added = _added.value(token);
    return added.isEmpty ? super.value(token) : _read?.call(token, added) ?? added;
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

  /// Whether the words are read with the marks that a program added.
  bool get showsAddedMarks => _layers['text'] is _WordsWithMarks;

  /// The same text, read with the marks that a program added: the layer
  /// `marked`. For showing only. Without such marks, the text itself.
  late final Pack withAddedMarks = _marked();

  /// The same without the vowels that the program added at the ends of words, in
  /// a language where they are endings. See [withoutEnding].
  late final Pack withoutAddedEndings = !hasVowelEndings(info.language)
      ? withAddedMarks
      : _marked((token, word) {
          final open = layer('after')!.value(token).isEmpty && token + 1 < tokenCount;
          // The word may go on with the next token.
          if (open && passageOf(token) == passageOf(token + 1)) return word;
          return withoutEnding(word, layer('text')!.value(token));
        });

  /// Whether this is [withoutAddedEndings] of a language that has such endings.
  bool get hidesAddedEndings => switch (_layers['text']) {
    _WordsWithMarks(:final _read) => _read != null,
    _ => false,
  };

  Pack _marked([String Function(int token, String word)? read]) => switch (layer('marked')) {
    final added? when !showsAddedMarks => Pack._(
      info,
      tokenCount,
      layerNames,
      _section,
    ).._layers['text'] = _WordsWithMarks(layer('text')!, added, read),
    _ => this,
  };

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
      if (n != 'after' &&
          n != 'word' &&
          n != 'marking' &&
          !n.endsWith('~') &&
          !n.startsWith('link:'))
        n,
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
    if (parts.length != 2) {
      final marked = _milestone(ref.trim());
      return marked.isNotEmpty ? marked : _milestone(normaliseRef(ref, info.references));
    }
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
