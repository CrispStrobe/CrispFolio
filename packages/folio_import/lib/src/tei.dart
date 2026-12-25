import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// Reads entity declarations such as `<!ENTITY alpha "&#x3B1;">`.
///
/// The table published by the Trier Center for Digital Humanities writes
/// hexadecimal numbers without the `x`, so a four-digit reference without it is
/// read as hexadecimal when [hexWithoutX] is set.
Map<String, String> parseEntities(String source, {bool hexWithoutX = false}) {
  final out = <String, String>{};
  for (final m in RegExp(r'<!ENTITY\s+(\S+)\s+"([^"]*)"').allMatches(source)) {
    out[m[1]!] = m[2]!.replaceAllMapped(RegExp(r'&#(x?)([0-9A-Fa-f]+);'), (r) {
      final hex = r[1]!.isNotEmpty || hexWithoutX;
      final code = int.tryParse(r[2]!, radix: hex ? 16 : 10);
      if (code == null || code < 0 || code > 0x10FFFF || (code >= 0xD800 && code <= 0xDFFF)) {
        return r[0]!;
      }
      return String.fromCharCode(code);
    });
  }
  return out;
}

class _Entities extends XmlDefaultEntityMapping {
  _Entities(Map<String, String> own, this._unknown)
    : super({...const XmlDefaultEntityMapping.html5().entities, ...own});

  final void Function(String) _unknown;

  @override
  String? decodeEntity(String input) {
    final value = super.decodeEntity(input);
    if (value == null) _unknown(input);
    return value;
  }
}

/// Imports a TEI P5 text.
///
/// Numbered divisions and the paragraphs, lines and anonymous blocks in them
/// become passages: `2.3.1`. The printed text is what the source prints:
/// original spelling, abbreviations and errors stay, and the editor's
/// regularisations, expansions, corrections, notes and variant readings are
/// kept beside it as annotations.
///
/// With [cited], the smallest numbered parts of the text are the passages, as in
/// editions with CTS addresses: chapter 1.2 is `1.2`, however many paragraphs
/// it has.
///
/// With [headed], as in the files of Vetera Novis, the `n` of a division only
/// counts what is beside it, so that question 2 of the Summa is `20`. The
/// divisions are then numbered as their headings say, see [_numberByHeading],
/// and a text that has marks for sections or verses is divided at them.
ImportResult importTei(
  String source,
  PackInfo info, {
  Map<String, String> entities = const {},
  bool cited = false,
  bool headed = false,
}) {
  final result = ImportResult(PackBuilder(info));
  final XmlDocument document;
  try {
    document = _parse(source, result, entities);
  } on XmlException catch (e) {
    throw FormatException('Malformed TEI XML: ${e.message}');
  }
  final texts = document.descendantElements.where((e) => e.localName == 'text');
  final outer = [
    for (final t in texts)
      if (!t.ancestorElements.any((a) => a.localName == 'text')) t,
  ];
  if (outer.isEmpty) throw const FormatException('No <text> element: not a TEI document');
  for (final text in outer) {
    if (headed) [text, ...text.descendantElements].forEach(_numberByHeading);
    _TeiWalker(
      result,
      outer.length > 1 ? text.getAttribute('n') : null,
      cited: cited,
      marked: headed,
    ).run(text);
  }
  return result;
}

/// "Caput XII: De fide", "Subsection 2.1", "Fr. 3" or only "IV."
final _headingNumber = RegExp(r'^(?:\S+ ){0,2}([IVXLCDM]+|\d+(?:\.\d+)*)(?=[\s.:,]|$)');

/// "Liber primus", "Lectio secunda. De modo"
final _headingOrdinal = RegExp(r'^\S+ (\p{L}+?)(?:us|a|um)(?=[\s.:,]|$)', unicode: true);
const _ordinals = {
  'prim': 1,
  'secund': 2,
  'terti': 3,
  'quart': 4,
  'quint': 5,
  'sext': 6,
  'septim': 7,
  'octav': 8,
  'non': 9,
  'decim': 10,
  'undecim': 11,
  'duodecim': 12,
};

/// The number in a heading: `12`, `2.1`, or none.
String? _numberIn(XmlElement? heading) {
  final text = heading?.innerText.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
  return _headingNumber.firstMatch(text)?[1] ??
      _ordinals[_headingOrdinal.firstMatch(text)?[1]?.toLowerCase()]?.toString();
}

/// Gives the divisions in [parent] the numbers that their headings have.
///
/// The kind that most of them are gets the number alone: `3` for "Caput III"
/// between a `prologus` and an `epilogus`. If there are about as many of
/// another kind, both are named: `meter1`, `prose1`. If the chapters begin
/// anew with each book beside them, they get its number as well: `2.1`.
/// Without such numbers, or if they do not tell the divisions apart, they are
/// counted from one where the source counts from zero or gives several the same
/// number.
void _numberByHeading(XmlElement parent) {
  final parts = [
    for (final e in parent.childElements)
      if (e.localName == 'div' && e.getAttribute('n') != null) e,
  ];
  if (parts.isEmpty) return;
  final types = [for (final e in parts) e.getAttribute('type') ?? 'div'];
  final written = [
    for (final e in parts)
      _numberIn(e.childElements.where((c) => c.localName == 'head').firstOrNull),
  ];

  /// The numbers of a kind, for its places in [parts], if all its parts have one.
  Map<int, String>? numbers(String type) {
    final all = {
      for (var i = 0; i < parts.length; i++)
        if (types[i] == type) i: written[i],
    };
    if (all.values.any((n) => n == null)) return null;
    final last = {
      for (final MapEntry(:key, :value) in all.entries)
        key: '${romanNumber(value!) ?? value.split('.').last}',
    };
    return last.values.toSet().length < last.length &&
            all.values.toSet().length == all.length &&
            all.values.every((n) => n!.contains('.'))
        ? {for (final MapEntry(:key, :value) in all.entries) key: value!}
        : last;
  }

  final kinds = {for (final t in types) t: ?numbers(t)};
  final order = kinds.keys.toList()..sort((a, b) => kinds[b]!.length.compareTo(kinds[a]!.length));
  final names = <int, String>{};
  if (order.isNotEmpty) {
    final most = kinds[order.first]!;
    bool distinct(Iterable<String> all) => all.toSet().length == all.length;
    if (distinct(most.values)) {
      if (order.length < 2 || most.length >= 2 * kinds[order[1]]!.length) names.addAll(most);
    } else {
      for (final above in order.skip(1).map((k) => kinds[k]!)) {
        if (!distinct(above.values) || above.keys.first > most.keys.first) continue;
        final inside = {
          for (final MapEntry(:key, :value) in most.entries)
            key: '${above[above.keys.lastWhere((k) => k < key)]}.$value',
        };
        if (!distinct(inside.values)) continue;
        names
          ..addAll(above)
          ..addAll(inside);
        break;
      }
      if (names.isEmpty) return _countFromOne(parts);
    }
  } else {
    return _countFromOne(parts);
  }
  final used = names.values.toSet();
  for (var i = 0; i < parts.length; i++) {
    var name = names[i];
    if (name == null) {
      final named = '${types[i]}${kinds[types[i]]?[i] ?? ''}'.replaceAll(RegExp(r'\s+'), '_');
      name = named;
      for (var n = 2; !used.add(name!); n++) {
        name = '$named-$n';
      }
    }
    parts[i].setAttribute('n', name);
  }
}

void _countFromOne(List<XmlElement> parts) {
  final given = [for (final e in parts) e.getAttribute('n')!];
  if (given.first != '0' && given.toSet().length == given.length) return;
  for (var i = 0; i < parts.length; i++) {
    parts[i].setAttribute('n', '${i + 1}');
  }
}

/// The value of a Roman number in capitals.
int? romanNumber(String s) {
  const values = {'I': 1, 'V': 5, 'X': 10, 'L': 50, 'C': 100, 'D': 500, 'M': 1000};
  var sum = 0, last = 0;
  for (final c in s.split('').reversed) {
    final v = values[c];
    if (v == null) return null;
    sum += v < last ? -v : v;
    if (v > last) last = v;
  }
  return sum == 0 ? null : sum;
}

XmlDocument _parse(String source, ImportResult result, [Map<String, String> entities = const {}]) {
  final doctype = RegExp(r'<!DOCTYPE[^\[>]*\[(.*?)\]\s*>', dotAll: true).firstMatch(source);
  final own = {...entities, if (doctype != null) ...parseEntities(doctype[1]!)};
  final mapping = _Entities(own, (name) => result.warn('unknown entity &$name;'));
  try {
    return XmlDocument.parse(source, entityMapping: mapping);
  } on XmlException {
    // Some files have the end of the document twice.
    final end = source.indexOf('</TEI>');
    if (end < 0 || source.substring(end + 6).trim().isEmpty) rethrow;
    return XmlDocument.parse(source.substring(0, end + 6), entityMapping: mapping);
  }
}

/// A document among several, such as a papyrus or an inscription: what it is
/// cited by, its file, and what is known about it.
typedef TeiDocument = ({String ref, String source, String heading});

/// Imports short documents in EpiDoc as one text. Each becomes a passage, or
/// several if it has numbered parts, such as front and back. The number of
/// each line is kept as a mark: `2222.5` is line 5 of document 2222.
ImportResult importEpidoc(Iterable<TeiDocument> documents, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  for (final d in documents) {
    final XmlDocument document;
    try {
      document = _parse(d.source, result);
    } on XmlException {
      result.warn('document that is not well-formed XML left out');
      continue;
    }
    // Some editions come again, transliterated or as a list of lemmas.
    final edition = document.descendantElements
        .where(
          (e) =>
              e.localName == 'div' &&
              e.getAttribute('type') == 'edition' &&
              const {null, '', 'primary'}.contains(e.getAttribute('subtype')),
        )
        .firstOrNull;
    final pack = result.pack, from = pack.tokenCount;
    if (edition != null) _TeiWalker(result, d.ref, cited: true, lines: true).whole(edition);
    if (pack.tokenCount == from) {
      result.warn('document without legible words');
    } else if (d.heading.isNotEmpty) {
      pack.annotations.add(Annotation('head', from, from, {'text': d.heading}));
    }
  }
  return result;
}

const _units = {
  'p',
  'l',
  'ab',
  'head',
  'trailer',
  'salute',
  'signed',
  'speaker',
  'stage',
  'item',
  'cell',
};
const _divisions = {
  'div',
  'div1',
  'div2',
  'div3',
  'div4',
  'div5',
  'div6',
  'div7',
  'text',
  'body',
  'front',
  'back',
  'group',
};
const _skipped = {'teiHeader', 'fw', 'figure', 'facsimile', 'standOff', 'index'};

class _TeiWalker {
  _TeiWalker(
    this._result,
    String? root, {
    this.cited = false,
    this.lines = false,
    this.marked = false,
  }) : _path = [?root];

  /// The tables of contents so far, for each place that has some.
  final _lists = <String, int>{};

  /// Whether the smallest numbered parts are the passages.
  final bool cited;

  /// Whether to keep the numbers of lines.
  final bool lines;

  /// Whether marks for sections and verses, such as `17a` or `1:2`, begin
  /// passages of their own.
  final bool marked;

  final ImportResult _result;
  final List<String> _path;
  final _counts = <String, int>{};
  final _text = StringBuffer();
  final _fixed = <FixedToken>[];
  final _marks = <({int start, int end, String type, Map<String, String> data})>[];
  String? _ref;

  /// The reference of the numbered part whose paragraphs are one passage.
  String? _part;
  bool _space = true, _join = false;

  void run(XmlElement text) {
    _children(text);
    _flush();
  }

  /// Reads a document that is itself the smallest part, unless it has others.
  void whole(XmlElement e) {
    if (!_hasParts(e)) _part = _path.join('.');
    run(e);
    _part = null;
  }

  void _children(XmlElement e) => e.children.forEach(_node);

  void _node(XmlNode node) {
    if (node is XmlText || node is XmlCDATA) {
      _write(node.value ?? '');
    } else if (node is XmlElement) {
      _element(node);
    }
  }

  void _element(XmlElement e) {
    final name = e.localName;
    // Perseus writes "tr" for lines that only the translation has, and "#Χάρων"
    // for a speaker.
    final n = switch (e.getAttribute('n')) {
      'tr' => null,
      final n? when n.startsWith('#') => null,
      final n => n,
    };
    if (_skipped.contains(name)) return;
    // What a papyrus calls its parts, such as "recto", is not on it.
    if (lines && name == 'head') return;
    if (_divisions.contains(name)) return _division(e, name, n);
    if (_part != null && name != 'head' && _units.contains(name)) {
      _write(' ');
      _children(e);
      return _write(' ');
    }
    if (_units.contains(name)) {
      // A verse or list inside a paragraph belongs to the paragraph.
      if (_insideUnit(e)) {
        _write(' ');
        _children(e);
        return _write(' ');
      }
      _flush();
      _ref = _reference(name, n);
      _children(e);
      return _flush();
    }
    switch (name) {
      case 'note' || 'app' || 'choice' || 'del' || 'surplus':
        _editorial(e, name, n);
      case 'add' || 'supplied' || 'unclear':
        final start = _text.length;
        _children(e);
        _mark(name == 'add' ? 'added' : name, start, _attributes(e));
      case 'gap':
        _mark('gap', _text.length, _attributes(e));
      case 'pb':
        _mark('page', _text.length, {'n': n ?? '', 'facs': ?e.getAttribute('facs')});
        _break(e);
      case 'lb' || 'cb' || 'gb' || 'milestone':
        if (name == 'milestone') {
          if (marked && n != null && _part != null && _dividing(e)) {
            _flush();
            _part = n.replaceAll(':', '.');
          }
          _mark('milestone', _text.length, {'unit': e.getAttribute('unit') ?? '', 'n': n ?? ''});
        }
        if (lines && name == 'lb' && n != null) {
          _mark('milestone', _text.length, {
            'unit': 'line',
            'n': [..._path, n].join('.'),
          });
        }
        _break(e);
      case 'ex' when lines:
        final start = _text.length;
        _children(e);
        _mark('supplied', start, const {'reason': 'abbreviation'});
      case 'w':
        final start = _text.length;
        _children(e);
        // The space before a word belongs to the text, not to the word.
        var from = start;
        final written = _text.toString();
        while (from < written.length && written[from] == ' ') {
          from++;
        }
        final pos = e.getAttribute('pos'), morph = e.getAttribute('msd') ?? e.getAttribute('ana');
        if (written.length > from) {
          // The parts of a word can be marked as words again.
          _fixed.removeWhere((f) => f.end > from);
          _fixed.add((
            start: from,
            end: written.length,
            layers: {'lemma': ?e.getAttribute('lemma'), 'pos': ?pos, 'morph': ?morph},
          ));
        }
      default:
        _children(e);
    }
  }

  /// Whether a mark can end a passage. Inside a note or an addition it cannot.
  static bool _dividing(XmlElement mark) =>
      const {'section', 'verse'}.contains(mark.getAttribute('unit')) &&
      mark.ancestorElements
          .takeWhile((a) => !_divisions.contains(a.localName))
          .every(
            (a) =>
                _units.contains(a.localName) ||
                const {'quote', 'said', 'q', 'lg'}.contains(a.localName),
          );

  static bool _insideUnit(XmlElement e) =>
      e.ancestorElements.any((a) => _units.contains(a.localName));

  void _division(XmlElement e, String name, String? n) {
    _flush();
    // A division named by a CTS address repeats the work, not a level.
    final named = n != null && !n.startsWith('urn:');
    final numbered = named || (name.startsWith('div') && n == null && !cited);
    if (cited && n == null && const {'toc', 'MSS'}.contains(e.getAttribute('subtype'))) {
      // Its chapters have the numbers of those in the text.
      final place = _path.join('.');
      final count = _lists[place] = (_lists[place] ?? 0) + 1;
      _path.add('${e.getAttribute('subtype')!.toLowerCase()}${count == 1 ? '' : count}');
      _children(e);
      _flush();
      _path.removeLast();
      return;
    }
    if (numbered) {
      _path.add(n?.replaceAll(RegExp(r'\s+'), '_') ?? '${_next('div')}');
    }
    final part = cited && named && _part == null && !_hasParts(e) && !(marked && _tooLong(e));
    if (part) _part = _path.join('.');
    _children(e);
    _flush();
    if (part) _part = null;
    if (numbered) _path.removeLast();
  }

  /// Whether [e] is a chapter of some fifty printed pages, as scholastics write
  /// them. Its paragraphs are passages then: `2.3.p14`.
  static bool _tooLong(XmlElement e) =>
      e.descendantElements.where((d) => d.localName == 'p').length > 1 &&
      !e.descendantElements.any((d) => d.localName == 'milestone' && _dividing(d)) &&
      e.innerText.length > 40000;

  /// Whether something in [e] has a number of its own.
  static bool _hasParts(XmlElement e) => e.descendantElements.any(
    (d) =>
        (d.localName.startsWith('div') || _units.contains(d.localName)) &&
        d.getAttribute('n') != null,
  );

  int _next(String kind) =>
      _counts.update('${_path.join('.')}/$kind', (v) => v + 1, ifAbsent: () => 1);

  String _reference(String name, String? n) {
    final last = n ?? '$name${_next(name)}';
    return [..._path, last].join('.');
  }

  void _editorial(XmlElement e, String name, String? n) {
    final start = _text.length;
    switch (name) {
      case 'note':
        _mark('note', start, {'n': ?n, 'text': _plain(e), 'by': ?e.getAttribute('resp')});
      case 'del' || 'surplus':
        _mark('deleted', start, {'text': _plain(e), ..._attributes(e)});
      case 'app':
        final readings = [
          for (final c in e.childElements)
            if (c.localName == 'lem' || c.localName == 'rdg') c,
        ];
        final shown =
            readings.where((r) => r.localName == 'lem').firstOrNull ?? readings.firstOrNull;
        if (shown == null) return;
        _children(shown);
        for (final r in readings) {
          _mark('reading', start, {
            'text': _plain(r),
            'wit': ?r.getAttribute('wit'),
            if (identical(r, shown)) 'shown': 'yes',
          });
        }
      case 'choice':
        const printed = ['orig', 'sic', 'abbr'];
        final options = e.childElements.toList();
        final shown =
            options.where((o) => printed.contains(o.localName)).firstOrNull ?? options.firstOrNull;
        if (shown == null) return;
        _children(shown);
        for (final o in options) {
          if (!identical(o, shown)) {
            _mark('alternative', start, {'kind': o.localName, 'text': _plain(o)});
          }
        }
    }
  }

  static Map<String, String> _attributes(XmlElement e) => {
    for (final a in e.attributes)
      if (const {
        'reason',
        'hand',
        'resp',
        'cert',
        'extent',
        'quantity',
        'unit',
        'place',
      }.contains(a.localName))
        a.localName: a.value,
  };

  static String _plain(XmlElement e) => e.innerText.replaceAll(RegExp(r'\s+'), ' ').trim();

  void _mark(String type, int start, Map<String, String> data) =>
      _marks.add((start: start, end: _text.length, type: type, data: data));

  /// A line or page break is a space unless the source says the word goes on.
  void _break(XmlElement e) {
    if (e.getAttribute('break') == 'no') {
      _join = true;
    } else {
      _write(' ');
    }
  }

  void _write(String s) {
    if (_ref == null) {
      if (s.trim().isEmpty) return;
      _ref = _part ?? _reference('text', null);
    }
    final written = StringBuffer();
    for (final c in s.split('')) {
      if (c == ' ' || c == '\n' || c == '\t' || c == '\r') {
        if (_space || _join) continue;
        written.write(' ');
        _space = true;
      } else {
        written.write(c);
        _space = _join = false;
      }
    }
    _text.write(written);
  }

  void _flush() {
    final ref = _ref;
    final text = _text.toString().trimRight();
    // Page breaks between passages wait for the next one.
    if (ref != null && (text.isNotEmpty || _marks.any((m) => m.type != 'page'))) {
      final pack = _result.pack;
      final at = addPassage(
        pack,
        ref,
        text,
        // A word can end in the space that trimming took away.
        fixed: [
          for (final f in _fixed)
            if (f.start < text.length)
              (start: f.start, end: f.end.clamp(0, text.length), layers: f.layers),
        ],
        marks: [
          for (final m in _marks) ...[m.start, m.end],
        ],
      );
      for (var i = 0; i < _marks.length; i++) {
        final m = _marks[i];
        final start = at[2 * i];
        final end = at[2 * i + 1];
        pack.annotations.add(Annotation(m.type, start, end < start ? start : end, m.data));
      }
      _marks.clear();
    } else {
      for (var i = 0; i < _marks.length; i++) {
        final m = _marks[i];
        _marks[i] = (start: 0, end: 0, type: m.type, data: m.data);
      }
    }
    _ref = null;
    _text.clear();
    _fixed.clear();
    _space = true;
    _join = false;
  }
}
