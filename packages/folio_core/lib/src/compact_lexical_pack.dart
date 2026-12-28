import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'licence.dart';

/// Random-access immutable file bytes, in exact independent ranges. A native
/// adapter should serialize seek/read pairs; a browser adapter can use slices.
/// The host authenticates the complete file SHA-256 and retains its notices
/// before opening it. This reader does not download or authenticate data.
typedef LexicalRangeReader = Future<Uint8List> Function(int offset, int length);
typedef CompactLexicalJson = Map<String, Object?>;

enum CompactLexicalQuery { form, lemma, root }

const _maxRecord = 16 * 1024 * 1024;
const _maxString = 1024 * 1024;
const _maxPosts = 1000000;
const _maxSafeInteger = 9007199254740991;
const _header = 160;
const _a = {
  'MIT',
  'BSD-2-Clause',
  'BSD-3-Clause',
  'Apache-2.0',
  'MPL-2.0',
  'CC0-1.0',
  'PDM-1.0',
  'CC-BY-2.0',
  'CC-BY-2.0-FR',
  'CC-BY-3.0',
  'CC-BY-4.0',
};
const _b = {
  'CC-BY-SA-3.0',
  'CC-BY-SA-3.0-US',
  'CC-BY-SA-4.0',
  'CC-BY-NC-3.0',
  'CC-BY-NC-4.0',
  'CC-BY-NC-SA-3.0',
  'CC-BY-NC-SA-4.0',
  'GPL-2.0-only',
  'GPL-2.0-or-later',
  'GPL-3.0-only',
  'GPL-3.0-or-later',
  'LGPL-2.1-only',
  'LGPL-3.0-only',
};

void _check(bool ok, String why) {
  if (!ok) throw FormatException('Compact lexical pack: $why');
}

int _u32(ByteData b, int at) => b.getUint32(at, Endian.little);
int _u64(ByteData b, int at) {
  // Avoid getUint64 / bit shifts unsupported by the JavaScript backend.
  final hi = _u32(b, at + 4);
  _check(hi <= 0x1fffff, 'offset exceeds portable integer range');
  return hi * 4294967296 + _u32(b, at);
}

bool _ident(String s) =>
    s.isNotEmpty &&
    s.length <= 256 &&
    RegExp(r'^[a-zA-Z0-9._:-]+$').hasMatch(s);
bool _url(String s) =>
    s.length > 8 && s.startsWith('https://') && !s.contains(' ');

/// CRLEX2's conservative normalization, *not* [fold] used for corpus search.
/// Only Arabic vowel/selected Qurʾanic marks and tatweel are removed. Hamza
/// seats, maqsura and ta marbuta remain distinct; other languages are exact.
String compactLexicalFold(String language, String word) {
  final out = <int>[];
  for (var i = 0; i < word.length; i++) {
    var c = word.codeUnitAt(i);
    if (c >= 0xd800 && c <= 0xdbff) {
      _check(i + 1 < word.length, 'unpaired surrogate');
      final b = word.codeUnitAt(++i);
      _check(b >= 0xdc00 && b <= 0xdfff, 'unpaired surrogate');
      c = 0x10000 + (c - 0xd800) * 1024 + b - 0xdc00;
    } else {
      _check(c < 0xdc00 || c > 0xdfff, 'unpaired surrogate');
    }
    _check(c >= 32 && c != 127, 'control character');
    if (language == 'ar') {
      if ((c >= 0x0610 && c <= 0x061a) ||
          (c >= 0x064b && c <= 0x0652) ||
          (c >= 0x0656 && c <= 0x065f) ||
          c == 0x0670 ||
          c == 0x0640 ||
          (c >= 0x06d6 && c <= 0x06dc) ||
          (c >= 0x06df && c <= 0x06e4) ||
          (c >= 0x06e7 && c <= 0x06e8) ||
          (c >= 0x06ea && c <= 0x06ed))
        continue;
      if (c == 0x0671) c = 0x0627;
    }
    out.add(c);
  }
  return String.fromCharCodes(out);
}

int _compare(String a, String b) {
  // UTF-8 lexical order is scalar order, not UTF-16 code unit order.
  final one = a.runes.iterator, two = b.runes.iterator;
  while (one.moveNext()) {
    if (!two.moveNext()) return 1;
    if (one.current != two.current) return one.current.compareTo(two.current);
  }
  return two.moveNext() ? -1 : 0;
}

class CompactLexicalSource {
  CompactLexicalSource._(List<String> s)
    : id = s[0],
      language = s[1],
      licenceId = s[2],
      url = s[3],
      revision = s[4],
      sha256 = s[5],
      attribution = s[6],
      licenceUrl = s[7];
  final String id,
      language,
      licenceId,
      url,
      revision,
      sha256,
      attribution,
      licenceUrl;
  Licence get licence => Licence.parse(
    licenceId == 'PDM-1.0' ? 'LicenseRef-Public-Domain' : licenceId,
  );
  CompactLexicalJson toJson() => {
    'id': id,
    'language': language,
    'license': licenceId,
    'url': url,
    'revision': revision,
    'sha256': sha256,
    'attribution': attribution,
    'licenseUrl': licenceUrl,
  };
}

typedef _Dir = ({int key, int count, int offset});
typedef _Section = ({int offset, int count});

/// Interoperable native CRLEX2 lexical pack. Preserves native JSON evidence and
/// exact/folded precedence. No retained entry cache or full-file heap load is
/// necessary: it reads accessed directories, postings and records through a
/// bounded LRU page cache (default 512 KiB, configurable up to 4 MiB).
class CompactLexicalPack {
  CompactLexicalPack._(this._read, this.size, this._cachePages);
  static const _pageSize = 4096;
  final int _cachePages;
  final _pages = LinkedHashMap<int, Uint8List>();
  final LexicalRangeReader _read;
  final int size;
  late final int _ns,
      entryCount,
      _sd,
      _ed,
      _stringsBegin,
      _stringsEnd,
      _entriesEnd;
  late final List<_Section> _sections;
  late final CompactLexicalSource source;

  static Future<CompactLexicalPack> open(
    int size,
    LexicalRangeReader read, {
    bool allowTierB = false,
    int cachePages = 128,
  }) async {
    _check(cachePages >= 0 && cachePages <= 1024, 'invalid page cache limit');
    _check(size >= _header && size <= _maxSafeInteger, 'invalid size');
    final p = CompactLexicalPack._(read, size, cachePages);
    await p._open(allowTierB);
    return p;
  }

  /// Convenient adapter for an already resident byte buffer; prefer range
  /// access on memory-constrained native devices.
  static Future<CompactLexicalPack> fromBytes(
    Uint8List bytes, {
    bool allowTierB = false,
  }) => open(
    bytes.length,
    (o, n) async => Uint8List.sublistView(bytes, o, o + n),
    allowTierB: allowTierB,
    cachePages: 0,
  );

  Future<Uint8List> _bytes(int offset, int n) async {
    _check(
      offset >= 0 &&
          n >= 0 &&
          offset <= size &&
          n <= size - offset &&
          n <= _maxRecord,
      'read outside bounds',
    );
    if (n == 0) return Uint8List(0);
    if (_cachePages == 0 || n >= _pageSize) return _direct(offset, n);
    final page = offset ~/ _pageSize, start = offset % _pageSize;
    final first = await _page(page);
    if (start + n <= first.length)
      return Uint8List.sublistView(first, start, start + n);
    final out = Uint8List(n), initial = first.length - start;
    out.setRange(0, initial, first, start);
    out.setRange(initial, n, await _page(page + 1));
    return out;
  }

  Future<Uint8List> _direct(int offset, int n) async {
    final b = await _read(offset, n);
    _check(b.length == n, 'short read');
    return b;
  }

  Future<Uint8List> _page(int page) async {
    final cached = _pages.remove(page);
    if (cached != null) {
      _pages[page] = cached;
      return cached;
    }
    final offset = page * _pageSize;
    final data = await _direct(offset, math.min(_pageSize, size - offset));
    _pages[page] = data;
    while (_pages.length > _cachePages) {
      _pages.remove(_pages.keys.first);
    }
    return data;
  }

  Future<ByteData> _data(int o, int n) async =>
      ByteData.sublistView(await _bytes(o, n));
  Future<String> _str(int id) async {
    _check(id >= 0 && id < _ns, 'invalid string ID');
    final d = await _data(_sd + 8 * id, 16), a = _u64(d, 0), b = _u64(d, 8);
    _check(
      a >= _stringsBegin && b >= a && b <= _stringsEnd && b - a <= _maxString,
      'invalid string range',
    );
    final s = utf8.decode(await _bytes(a, b - a));
    // Strict control / Unicode scalar validation as in native reader.
    compactLexicalFold('', s);
    return s;
  }

  Future<_Dir> _dir(int base, int count, int i) async {
    _check(i >= 0 && i < count, 'invalid directory index');
    final d = await _data(base + 16 * i, 16);
    final r = (key: _u32(d, 0), count: _u32(d, 4), offset: _u64(d, 8));
    _check(r.key < _ns, 'bad directory key');
    return r;
  }

  Future<void> _open(bool allowTierB) async {
    final h = await _data(0, _header);
    _check(
      ascii.decode(h.buffer.asUint8List(h.offsetInBytes, 8)) == 'CRLEX2\r\n' &&
          _u32(h, 8) == 2 &&
          _u32(h, 12) == _header &&
          _u64(h, 16) == size,
      'unsupported format or size mismatch',
    );
    _ns = _u64(h, 24);
    entryCount = _u64(h, 32);
    _sd = _u64(h, 40);
    _ed = _u64(h, 48);
    final so = _u64(h, 56);
    _check(
      _ns > 0 &&
          _ns <= 0xffffffff &&
          entryCount > 0 &&
          entryCount <= 0xffffffff,
      'invalid counts',
    );
    _check(
      so == _header && _sd == so + 32 && _ed == _sd + 8 * (_ns + 1),
      'invalid directory offsets',
    );
    var next = _ed + 16 * entryCount;
    _sections = [
      for (var k = 0; k < 6; k++)
        (offset: _u64(h, 64 + 16 * k), count: _u64(h, 72 + 16 * k)),
    ];
    for (final s in _sections) {
      _check(
        s.count <= 0xffffffff && s.offset == next,
        'invalid index section',
      );
      next += 16 * s.count;
    }
    _check(next <= size, 'truncated directories');
    _stringsBegin = _u64(await _data(_sd, 8), 0);
    _stringsEnd = _u64(await _data(_sd + 8 * _ns, 8), 0);
    _check(
      _stringsBegin == next &&
          _stringsEnd >= _stringsBegin &&
          _stringsEnd <= size,
      'bad string table',
    );
    final first = await _dir(_ed, entryCount, 0),
        last = await _dir(_ed, entryCount, entryCount - 1);
    _check(
      first.offset == _stringsEnd &&
          last.offset >= _stringsEnd &&
          last.offset <= size &&
          last.count >= 40 &&
          last.count <= _maxRecord &&
          last.count <= size - last.offset,
      'invalid entry section',
    );
    _entriesEnd = last.offset + last.count;
    final s = await _data(so, 32);
    source = CompactLexicalSource._([
      for (var i = 0; i < 8; i++) await _str(_u32(s, 4 * i)),
    ]);
    _check(
      _ident(source.id) &&
          _ident(source.language) &&
          _url(source.url) &&
          _url(source.licenceUrl) &&
          source.revision.isNotEmpty &&
          source.attribution.isNotEmpty &&
          RegExp(r'^[0-9a-f]{64}$').hasMatch(source.sha256),
      'bad source metadata',
    );
    _check(
      _a.contains(source.licenceId) ||
          (_b.contains(source.licenceId) && allowTierB && !storeBuild),
      'excluded licence or Tier B opt-in required',
    );
    _check(
      source.licence.openCorpus && (!storeBuild || source.licence.storeSafe),
      'licence policy',
    );
  }

  Future<_Dir?> _search(int base, int count, String key) async {
    var lo = 0, hi = count;
    while (lo < hi) {
      final m = lo + (hi - lo) ~/ 2, d = await _dir(base, count, m);
      if (_compare(await _str(d.key), key) < 0) {
        lo = m + 1;
      } else {
        hi = m;
      }
    }
    if (lo == count) return null;
    final d = await _dir(base, count, lo);
    return await _str(d.key) == key ? d : null;
  }

  void _entryExtent(_Dir d) => _check(
    d.offset >= _stringsEnd &&
        d.offset <= _entriesEnd &&
        d.count >= 40 &&
        d.count <= _maxRecord &&
        d.count <= _entriesEnd - d.offset,
    'bad entry extent',
  );
  List<int> _counts(ByteData raw, _Dir d) {
    final counts = [for (var i = 0; i < 4; i++) _u32(raw, 4 * i)];
    final [nf, nd, nr, nx] = counts;
    _check(
      40 + 20 * nf + 16 * nd + 12 * nr + 16 * nx == d.count &&
          counts.every((n) => n <= _maxPosts),
      'bad entry counts',
    );
    return counts;
  }

  Future<({String lemma, String pos})> _head(String id) async {
    final d = await _search(_ed, entryCount, id);
    _check(d != null, 'dangling relation');
    _entryExtent(d!);
    final raw = await _data(d.offset, 40);
    _counts(raw, d);
    _check(await _str(_u32(raw, 16)) == id, 'bad record identity');
    return (lemma: await _str(_u32(raw, 20)), pos: await _str(_u32(raw, 28)));
  }

  Future<CompactLexicalJson> _entry(
    _Dir d,
    String match,
    Map<String, ({String lemma, String pos})> heads,
  ) async {
    _entryExtent(d);
    final raw = await _data(d.offset, d.count), counts = _counts(raw, d);
    var at = 16;
    Future<String> next() {
      final id = _u32(raw, at);
      at += 4;
      return _str(id);
    }

    final id = await next(),
        lemma = await next(),
        root = await next(),
        pos = await next(),
        pattern = await next(),
        ref = await next();
    _check(
      id == await _str(d.key) &&
          _ident(id) &&
          lemma.isNotEmpty &&
          pos.isNotEmpty &&
          ref.isNotEmpty,
      'bad record identity',
    );
    final forms = <CompactLexicalJson>[],
        defs = <CompactLexicalJson>[],
        relations = <CompactLexicalJson>[],
        examples = <CompactLexicalJson>[];
    for (var i = 0; i < counts[0]; i++) {
      forms.add({
        'kind': await next(),
        'surface': await next(),
        'features': await next(),
        'evidence': await next(),
        'reference': await next(),
      });
    }
    for (var i = 0; i < counts[1]; i++) {
      defs.add({
        'language': await next(),
        'text': await next(),
        'evidence': await next(),
        'reference': await next(),
      });
    }
    for (var i = 0; i < counts[2]; i++) {
      final kind = await next(),
          target = await next(),
          reference = await next();
      final h = heads[target] ?? await _head(target);
      if (heads.length < 4096) heads[target] = h;
      relations.add({
        'kind': kind,
        'target': target,
        'targetLemma': h.lemma,
        'targetPos': h.pos,
        'reference': reference,
      });
    }
    for (var i = 0; i < counts[3]; i++) {
      examples.add({
        'text': await next(),
        'reference': await next(),
        'translation': await next(),
        'translationLanguage': await next(),
      });
    }
    return {
      'id': id,
      'lemma': lemma,
      'root': root,
      'pos': pos,
      'pattern': pattern,
      'reference': ref,
      'match': match,
      'source': source.toJson(),
      'forms': forms,
      'definitions': defs,
      'relations': relations,
      'examples': examples,
    };
  }

  Future<List<int>> _posts(int k, String key) async {
    final s = _sections[k], d = await _search(s.offset, s.count, key);
    if (d == null) return [];
    _check(
      d.count > 0 &&
          d.count <= _maxPosts &&
          d.offset >= _entriesEnd &&
          d.offset <= size &&
          4 * d.count <= size - d.offset,
      'bad posting extent',
    );
    final raw = await _data(d.offset, 4 * d.count), posts = <int>[];
    for (var i = 0; i < d.count; i++) {
      final ordinal = _u32(raw, 4 * i);
      _check(
        ordinal < entryCount && (posts.isEmpty || ordinal > posts.last),
        'invalid or unsorted posting',
      );
      posts.add(ordinal);
    }
    return posts;
  }

  /// Native-compatible query JSON. Exact matches precede folded matches; each
  /// is ordered by stable source-local entry ID. The caller can present root
  /// families separately from precise lemma and form matches.
  Future<List<CompactLexicalJson>> lookup(
    String language,
    String word, {
    CompactLexicalQuery field = CompactLexicalQuery.form,
    bool fold = true,
  }) async => (await _lookup(language, word, field, fold, 0, null)).entries;

  /// Paginated lookup for interactive readers. Only the requested entries
  /// (and their referenced relation heads) are decoded; the validated posting
  /// lists still determine the exact total and native-compatible ordering.
  Future<CompactLexicalPage> lookupPage(
    String language,
    String word, {
    CompactLexicalQuery field = CompactLexicalQuery.form,
    bool fold = true,
    int offset = 0,
    int limit = 50,
  }) {
    if (offset < 0 || limit < 1 || limit > 1000) {
      throw ArgumentError('Expected offset >= 0 and limit in 1..1000');
    }
    return _lookup(language, word, field, fold, offset, limit);
  }

  Future<CompactLexicalPage> _lookup(
    String language,
    String word,
    CompactLexicalQuery field,
    bool fold,
    int offset,
    int? limit,
  ) async {
    final normalized = compactLexicalFold(language, word);
    if (language != source.language || normalized.isEmpty) {
      return CompactLexicalPage([], 0, offset);
    }
    final exact = await _posts(field.index, word), seen = exact.toSet();
    final folded = fold
        ? (await _posts(field.index + 3, normalized)).where(seen.add).toList()
        : <int>[];
    final total = exact.length + folded.length;
    final start = math.min(offset, total);
    final end = limit == null ? total : start + math.min(limit, total - start);
    final heads = <String, ({String lemma, String pos})>{};
    final entries = <CompactLexicalJson>[];
    for (var i = start; i < end; i++) {
      final isExact = i < exact.length;
      final ordinal = isExact ? exact[i] : folded[i - exact.length];
      entries.add(
        await _entry(
          await _dir(_ed, entryCount, ordinal),
          isExact ? 'exact' : 'folded',
          heads,
        ),
      );
    }
    return CompactLexicalPage(entries, total, offset);
  }
}

/// One page of one source's results. Offsets refer to an immutable pack and
/// a fixed (language, word, field, fold) query, never to a global rank.
class CompactLexicalPage {
  CompactLexicalPage(List<CompactLexicalJson> entries, this.total, this.offset)
    : entries = List.unmodifiable(entries);
  final List<CompactLexicalJson> entries;
  final int total, offset;
  bool get hasMore => offset + entries.length < total;
}
