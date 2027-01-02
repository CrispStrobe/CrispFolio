import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'ocr.dart' show brokenWords;
import 'report.dart';
import 'tei_spans.dart';
import 'tei_states.dart';
import 'tokenise.dart';
import 'vetera_novis.dart' show isOnlyNumber;

final _entityDecl = RegExp(r'<!ENTITY\s+(\S+)\s+"([^"]*)"');
final _charRef = RegExp(r'&#(x?)([0-9A-Fa-f]+);');
final _folioLeaf = RegExp(r'(?:^|_)0*([0-9]+[rv])$');
final _spaces = RegExp(r'\s+');
final _doctype = RegExp(r'<!DOCTYPE[^\[>]*\[(.*?)\]\s*>', dotAll: true);

/// Reads entity declarations such as `<!ENTITY alpha "&#x3B1;">`.
///
/// The table published by the Trier Center for Digital Humanities writes
/// hexadecimal numbers without the `x`, so a four-digit reference without it is
/// read as hexadecimal when [hexWithoutX] is set.
Map<String, String> parseEntities(String source, {bool hexWithoutX = false}) {
  final out = <String, String>{};
  for (final m in _entityDecl.allMatches(source)) {
    out[m[1]!] = m[2]!.replaceAllMapped(_charRef, (r) {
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

/// A reading boundary in the imported pack. [within] is zero at a token
/// boundary and otherwise the UTF-16 offset inside that token. At the end
/// of the pack [token] equals the token count.
typedef TeiBoundary = ({int token, int within});

/// Opt-in observer for checked source coordinates. It does not create
/// annotations, change passage splitting, or alter the encoded pack.
/// Register exact element identities from [importTei]'s prepare callback.
/// An element omitted by the normal reading importer remains unresolved.
class TeiBoundaryAudit {
  final _elements = Map<XmlElement, String>.identity();
  final _ids = <String>{};
  final _places = <String, TeiBoundary>{};

  void track(XmlElement element, String id) {
    if (!const {'p', 'pb', 'lb', 'milestone'}.contains(element.localName) ||
        id.isEmpty ||
        _elements.containsKey(element) ||
        !_ids.add(id)) {
      throw ArgumentError('Duplicate or unsupported TEI boundary');
    }
    _elements[element] = id;
  }

  Map<String, TeiBoundary> get places => Map.unmodifiable(_places);

  void _report(String id, int token, int within) {
    if (_places.containsKey(id)) throw StateError('Repeated TEI boundary $id');
    _places[id] = (token: token, within: within);
  }
}

/// Imports a TEI P5 text.
///
/// Numbered divisions and the paragraphs, lines and anonymous blocks in them
/// become passages: `2.3.1`. The printed text is what the source prints:
/// original spelling, abbreviations and errors stay, and the editor's
/// regularisations, expansions, corrections, notes and variant readings are
/// kept beside it as annotations. The witnesses and the stages of the text, whether they
/// are in the text or in an apparatus of their own, become [TextStates].
///
/// With [cited], the smallest numbered parts of the text are the passages, as in
/// editions with CTS addresses: chapter 1.2 is `1.2`, however many paragraphs
/// it has, unless it is a whole book of more than 5,000 words. Then each of its
/// paragraphs is one: `1.2.p1`. With [everyParagraph], that is so in every part.
///
/// With [paragraphs], each paragraph is a passage, counted in its numbered
/// part: `1.2.3`. Marks of a unit in [starts] that have a number divide the text
/// instead, wherever there are any: `17a`. [prepare] can change the text first,
/// for sources that number their parts in a way of their own. If there are [writers], they alone
/// say whose words an element has, and not the speakers in it.
///
/// With [headingsAbove], headings stand above the text and have no places of their own, as those of
/// translators, whose original has none.
ImportResult importTei(
  String source,
  PackInfo info, {
  Map<String, String> entities = const {},
  bool cited = false,
  bool everyParagraph = false,
  bool lines = false,
  bool paragraphs = false,
  Set<String> starts = const {},
  void Function(XmlElement text)? prepare,
  Map<XmlElement, String>? writers,
  bool headingsAbove = false,
  TeiBoundaryAudit? boundaryAudit,
}) {
  if (boundaryAudit != null && (!paragraphs || starts.isNotEmpty || cited || lines)) {
    throw ArgumentError('Boundary audit requires ordinary paragraph import');
  }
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
  final states = TeiStates(document, result);
  if (outer.isEmpty &&
      document.descendantElements.any(
        (e) => e.localName == 'sourceDoc' || e.localName == 'surface' && e.parentElement == null,
      )) {
    closeSpans(document, result, transcript: true);
    _readSourceDoc(document, result, states);
    states.addTo(result.pack, _placesOf(result.pack));
    return result;
  }
  if (outer.isEmpty) throw const FormatException('No <text> element: not a TEI document');
  final (:surfaces, :zones) = _parseFacsimile(document);
  final spoken = <_Turn>[];
  for (final text in outer) {
    prepare?.call(text);
    closeSpans(text, result);
    _closeWords(text);
    _joinWords(text, info.language);
    _TeiWalker(
      result,
      outer.length > 1 ? text.getAttribute('n') : null,
      cited: cited,
      everyParagraph: everyParagraph,
      lines: lines,
      paragraphs: paragraphs,
      starts: starts,
      surfaces: surfaces,
      zones: zones,
      spoken: spoken,
      writers: writers,
      states: states,
      headingsAbove: headingsAbove,
      boundaryAudit: boundaryAudit,
    ).run(text);
  }
  states.addTo(result.pack, _placesOf(result.pack));
  _attachEditionLayer(result.pack);
  _attachSpeakers(result.pack, spoken);
  return result;
}

/// Takes the places of elements that [_TeiWalker] has noted out of the remarks.
Map<String, Annotation> _placesOf(PackBuilder pack) {
  final out = {
    for (final a in pack.annotations)
      if (a.type == _namedPlace) a.data['id']!: a,
  };
  if (out.isNotEmpty) pack.annotations.removeWhere((a) => a.type == _namedPlace);
  return out;
}

const _namedPlace = '\u0000place';

/// Read documentary TEI in source order without downloading the referenced images.
/// Leipzig encodes folios on page zones and transcribed words inside numbered lines.
void _readSourceDoc(XmlDocument document, ImportResult result, TeiStates states) {
  final used = <String>{};
  var pageIndex = 0;
  // Some projects have a file for each page.
  final docs = document.rootElement.localName == 'surface'
      ? [document.rootElement]
      : [
          for (final doc in document.descendantElements)
            if (doc.localName == 'sourceDoc')
              ...doc.childElements.where((e) => e.localName == 'surface'),
        ];
  {
    for (final surface in docs) {
      final zones = surface.childElements
          .where((e) => e.localName == 'zone' && e.getAttribute('type') == 'page')
          .toList();
      // A single canvas can contain both leaves of a spread.
      for (final page in zones.isEmpty ? [surface] : zones) {
        pageIndex++;
        final id = page.attributes.where((a) => a.localName == 'id').firstOrNull?.value ?? '';
        final leaf = _folioLeaf.firstMatch(id)?[1];
        final label =
            leaf ?? page.getAttribute('n') ?? surface.getAttribute('n') ?? 'surface$pageIndex';
        final canvas = surface.getAttribute('source');
        int? coordinate(XmlElement e, String name) => int.tryParse(e.getAttribute(name) ?? '');
        final width = coordinate(surface, 'lrx'), height = coordinate(surface, 'lry');
        final image = Uri.tryParse(surface.getAttribute('facs') ?? '');
        final scan =
            image != null &&
            image.scheme == 'https' &&
            image.host.isNotEmpty &&
            width != null &&
            height != null &&
            width > 0 &&
            height > 0 &&
            (coordinate(surface, 'ulx') ?? 0) == 0 &&
            (coordinate(surface, 'uly') ?? 0) == 0;
        final first = result.pack.tokenCount;
        var lineIndex = 0;
        for (final line in page.descendantElements.where((e) => e.localName == 'line')) {
          if (line.ancestorElements.any(_outsideText)) continue;
          lineIndex++;
          final number = line.getAttribute('n') ?? '$lineIndex';
          final base = '$label.$number';
          final buffer = StringBuffer();
          void walk(XmlElement element) {
            if (_outsideText(element)) return;
            if (element.localName == 'w' && buffer.isNotEmpty) buffer.write(' ');
            for (final child in element.children) {
              if (child is XmlElement) {
                walk(child);
              } else if (child is XmlText || child is XmlCDATA) {
                buffer.write(child.value);
              }
            }
          }

          walk(line);
          final value = buffer.toString().replaceAll(_spaces, ' ').trim();
          if (!wordPattern.hasMatch(value)) {
            result.warn('Empty or nonverbal transcription line');
            continue;
          }
          var ref = base;
          for (var n = 2; !used.add(ref); n++) {
            ref = '$base-$n';
          }
          final start = result.pack.tokenCount;
          // Where something was changed, not all words of the line are its text.
          if (line.descendantElements.any((e) => _changes.contains(e.localName))) {
            _TeiWalker(result, null, states: states).line(ref, line);
          } else {
            addPassage(result.pack, ref, value);
          }
          final x = coordinate(line, 'ulx'),
              y = coordinate(line, 'uly'),
              right = coordinate(line, 'lrx'),
              bottom = coordinate(line, 'lry');
          if (scan &&
              x != null &&
              y != null &&
              right != null &&
              bottom != null &&
              x >= 0 &&
              y >= 0 &&
              right > x &&
              bottom > y &&
              right <= width &&
              bottom <= height) {
            result.pack.annotations.add(
              Annotation('line', start, result.pack.tokenCount, {
                'bbox': '$x,$y,${right - x},${bottom - y}',
                if (id.isNotEmpty) 'region': id,
              }),
            );
          }
        }
        if (result.pack.tokenCount == first) {
          result.warn('Surface without transcribed lines');
          continue;
        }
        if (scan) {
          result.pack.annotations.add(
            Annotation('page', first, first, {
              'n': label,
              'image': image.toString(),
              'width': '$width',
              'height': '$height',
            }),
          );
        }
        result.pack.annotations.add(
          Annotation('milestone', first, first, {
            'unit': leaf == null ? 'surface' : leafUnit,
            'n': label,
            'canvas': ?canvas,
            if (id.isNotEmpty) 'zone': id,
          }),
        );
      }
    }
  }
  if (result.pack.tokenCount == 0) {
    throw const FormatException('No readable TEI text or sourceDoc lines');
  }
}

const _changes = {'del', 'add', 'app', 'choice', 'surplus', 'metamark', 'restore', 'undo'};

bool _outsideText(XmlElement e) =>
    e.localName == 'note' ||
    (e.localName == 'zone' && const {'fw', 'figure', 'ornament'}.contains(e.getAttribute('type')));

/// Who says the words from [start] to [end].
typedef _Turn = ({int start, int end, String speaker});

/// The layer [speakerLayer] for plays and dialogues, with the speaker at each word of a turn.
/// Where only one speaks, as who tells the *Republic*, it says nothing. The names stand
/// there as the edition has them, but one person has one spelling: `PSEVDOLVS` is `Pseudolus`.
void _attachSpeakers(PackBuilder pack, List<_Turn> turns) {
  final latin = pack.info.language.startsWith('la');
  final spellings = <String, Map<String, int>>{};
  for (final t in turns) {
    (spellings[plainName(t.speaker)] ??= {}).update(t.speaker, (n) => n + 1, ifAbsent: () => 1);
  }
  spellings.remove('');
  final names = <String, String>{
    for (final MapEntry(:key, :value) in spellings.entries)
      key: _personName(
        // One that is not all in capitals tells more.
        (value.entries.toList()..sort((a, b) {
              final capitals = (_inCapitals(a.key) ? 1 : 0) - (_inCapitals(b.key) ? 1 : 0);
              return capitals != 0 ? capitals : b.value - a.value;
            }))
            .first
            .key,
        latin: latin,
      ),
  };
  // `Clyt.` is whoever has the only name that begins so, if only at the head of a scene.
  final words = {
    for (final name in names.values)
      for (final word in name.split(' '))
        if (!word.endsWith('.')) plainName(word): word,
  };
  final full = {
    for (final n in names.entries)
      if (!n.value.endsWith('.') && !n.value.contains(' ')) n.key: n.value,
  };
  for (final MapEntry(:key, value: name) in names.entries.toList()) {
    if (!name.endsWith('.')) continue;
    var whole = {
      for (final n in full.entries)
        if (n.key.startsWith(key)) n.value,
    };
    if (whole.isEmpty) {
      whole = {
        for (final w in words.entries)
          if (w.key.startsWith(key)) w.value,
      };
    }
    names[key] = whole.length == 1 ? whole.single : name.substring(0, name.length - 1);
  }
  // Seneca's scenes begin with all who are in them, `Clytemestra Nutrix`, and not with who speaks.
  if (latin) {
    final single = {
      for (final name in names.values)
        if (!name.contains(' ')) name,
    };
    names.removeWhere((_, name) {
      final all = name.split(' '), known = all.where(single.contains).length;
      return known > 1 || known == 1 && all.length > 2;
    });
  }
  if (names.values.toSet().length < 2) return;
  final layer = List.filled(pack.tokenCount, '');
  for (final t in turns) {
    layer.fillRange(t.start, t.end, names[plainName(t.speaker)] ?? '');
  }
  pack.layer(speakerLayer, layer);
}

bool _inCapitals(String name) => name == name.toUpperCase();

String _personName(String name, {required bool latin}) {
  var out = name;
  if (_inCapitals(name) && name.length > 1 || name == name.toLowerCase()) {
    out = name
        .toLowerCase()
        .replaceAll(_lastSigma, 'ς')
        .replaceAllMapped(_initial, (m) => m[0]!.toUpperCase());
  }
  // In capitals V is U, and some editions have made `Libanvs` of it.
  return latin ? out.replaceAll('vv', 'vu').replaceAllMapped(_vowelV, (_) => 'u') : out;
}

final _initial = RegExp(r'(?<![\p{L}\p{M}])\p{L}', unicode: true);
final _lastSigma = RegExp(r'σ(?![\p{L}\p{M}])', unicode: true);
final _vowelV = RegExp('v(?![aeiouyæœ])');

/// Populates [editionLayer] from TEI `<choice>` regularisations, corrections,
/// and expansions while keeping the primary `text` layer strictly diplomatic.
void _attachEditionLayer(PackBuilder pack) {
  final overrides = <int, String>{};
  for (final a in pack.annotations) {
    if (a.type != 'alternative' || a.end <= a.start) continue;
    final kind = a.data['kind'];
    if (!const {'reg', 'corr', 'expan'}.contains(kind)) continue;
    final norm = (a.data['text'] ?? '').trim();
    if (norm.isEmpty) continue;
    final spanCount = a.end - a.start;
    if (spanCount == 1) {
      overrides[a.start] = norm;
    } else {
      final words = [for (final m in wordPattern.allMatches(norm)) m[0]!];
      if (words.length == spanCount) {
        for (var i = 0; i < spanCount; i++) {
          overrides[a.start + i] = words[i];
        }
      }
    }
  }
  if (overrides.isEmpty) return;
  final diplomatic = pack.words;
  pack.layer(editionLayer, [
    for (var t = 0; t < pack.tokenCount; t++) overrides[t] ?? diplomatic[t],
  ]);
}

typedef _TeiSurface = ({
  String id,
  String n,
  String image,
  String? width,
  String? height,
  String? canvas,
  String? scan,
  String? printedFolio,
});
typedef _TeiZone = ({String id, String surfaceId, String bbox});

({Map<String, _TeiSurface> surfaces, Map<String, _TeiZone> zones}) _parseFacsimile(
  XmlDocument document,
) {
  final surfaces = <String, _TeiSurface>{};
  final zones = <String, _TeiZone>{};
  for (final fac in document.descendantElements.where((e) => e.localName == 'facsimile')) {
    for (final s in fac.descendantElements.where((e) => e.localName == 'surface')) {
      final sid = (s.getAttribute('xml:id') ?? s.getAttribute('id') ?? '').trim();
      final n = (s.getAttribute('n') ?? '').trim();
      final graphic = s.childElements.where((c) => c.localName == 'graphic').firstOrNull;
      final image = (graphic?.getAttribute('url') ?? '').trim();
      final lrx = int.tryParse(s.getAttribute('lrx') ?? '');
      final lry = int.tryParse(s.getAttribute('lry') ?? '');
      final ulx = int.tryParse(s.getAttribute('ulx') ?? '') ?? 0;
      final uly = int.tryParse(s.getAttribute('uly') ?? '') ?? 0;
      final width = lrx != null && lrx > ulx ? '${lrx - ulx}' : null;
      final height = lry != null && lry > uly ? '${lry - uly}' : null;
      if (sid.isNotEmpty) {
        final descriptions = {
          for (final child in s.childElements)
            if (child.localName == 'desc' && child.innerText.trim().isNotEmpty)
              child.getAttribute('type'): child.innerText.trim(),
        };
        final corresp = s.getAttribute('corresp')?.trim();
        final url = Uri.tryParse(corresp ?? '');
        final canvas =
            url != null && url.hasAuthority && (url.isScheme('https') || url.isScheme('http'))
            ? corresp
            : null;
        surfaces[sid] = (
          id: sid,
          n: n,
          image: image,
          width: width,
          height: height,
          canvas: canvas,
          scan: descriptions['scan'],
          printedFolio: descriptions['printed-folio'],
        );
      }
      for (final z in s.descendantElements.where((e) => e.localName == 'zone')) {
        final zid = (z.getAttribute('xml:id') ?? z.getAttribute('id') ?? '').trim();
        final zx1 = int.tryParse(z.getAttribute('ulx') ?? '');
        final zy1 = int.tryParse(z.getAttribute('uly') ?? '');
        final zx2 = int.tryParse(z.getAttribute('lrx') ?? '');
        final zy2 = int.tryParse(z.getAttribute('lry') ?? '');
        if (zid.isNotEmpty &&
            zx1 != null &&
            zy1 != null &&
            zx2 != null &&
            zy2 != null &&
            zx2 > zx1 &&
            zy2 > zy1) {
          zones[zid] = (id: zid, surfaceId: sid, bbox: '$zx1,$zy1,${zx2 - zx1},${zy2 - zy1}');
        }
      }
    }
  }
  return (surfaces: surfaces, zones: zones);
}

/// Joins the words that end in a hyphen before the end of a line, a column or a page.
void _joinWords(XmlElement text, String language) {
  // The text with a line break for each such place, and where its parts are.
  final all = StringBuffer(), pieces = <({int start, XmlNode node})>[];
  void read(XmlNode node) {
    if (node is XmlText || node is XmlCDATA) {
      pieces.add((start: all.length, node: node));
      all.write(node.value);
    } else if (node is XmlElement && _breaks.contains(node.localName)) {
      pieces.add((start: all.length, node: node));
      all.write('\n');
      // Some digitizations use a page or column break as a container.
      // Its children still belong to the reading and word-break pass.
      node.children.forEach(read);
    } else if (node is XmlElement) {
      // A word does not go on in another paragraph or in a note.
      final within = _inline.contains(node.localName);
      if (!within) all.write('\u0000');
      node.children.forEach(read);
      if (!within) all.write('\u0000');
    }
  }

  read(text);
  final written = '$all';
  final places = brokenWords(written, _wordBreak, language: language).toList();
  var place = 0;
  for (final (:start, :node) in pieces) {
    final end = start + (node is XmlElement ? 1 : node.value!.length);
    // A place may reach over several parts.
    while (place > 0 && places[place - 1].end > start) {
      place--;
    }
    final out = StringBuffer();
    var from = start;
    for (; place < places.length && places[place].start < end; place++) {
      final p = places[place];
      if (p.end <= start || p.between == '- ') continue;
      if (node is XmlElement) {
        node.setAttribute('break', 'no');
        continue;
      }
      if (p.start >= from) out.write('${written.substring(from, p.start)}${p.between}');
      from = p.end < end ? p.end : end;
    }
    if (node is XmlElement) continue;
    out.write(written.substring(from, end));
    final value = '$out'.replaceAll('\u00AD', '');
    if (value == node.value) continue;
    if (node is XmlText) node.value = value;
    if (node is XmlCDATA) node.value = value;
  }
}

/// Whether this is the end of a word that began before.
bool _goesOn(XmlElement word) => const {'M', 'F'}.contains(word.getAttribute('part'));

/// Takes away the blanks before a break within a word. I.Sicily writes `Γλυκέρ`, a new line of the
/// file, and `<lb break="no"/>α`.
void _closeWords(XmlElement text) {
  // The rest of a word on a new page begins where the first part ended.
  for (final word in text.descendantElements.where((e) => e.localName == 'w' && _goesOn(e))) {
    for (var n = word.previousSibling; n != null; n = n.previousSibling) {
      if (n is XmlElement && _breaks.contains(n.localName)) {
        n.setAttribute('break', 'no');
      } else if (n is XmlText && n.value.trim().isEmpty) {
        n.value = '';
      } else {
        break;
      }
    }
  }
  // The text since the last end of a word, and whether a break within the word has come.
  final since = <XmlNode>[];
  var broken = false;
  for (final node in text.descendants) {
    if (node is XmlText || node is XmlCDATA) {
      final blank = node.value!.trim().isEmpty;
      if (broken && !blank) {
        // Without letters there was a gap.
        final begun = since.any((b) => b.value!.trim().isNotEmpty);
        for (final before in begun ? since.reversed : const <XmlNode>[]) {
          final value = before.value!.trimRight();
          if (before is XmlText) before.value = value;
          if (before is XmlCDATA) before.value = value;
          if (value.isNotEmpty) break;
        }
        since.clear();
        broken = false;
      }
      since.add(node);
    } else if (node is XmlElement) {
      if (_breaks.contains(node.localName) && node.getAttribute('break') == 'no') {
        broken = true;
      } else if (_breaks.contains(node.localName) ||
          // Nobody knows how a word goes on in a gap.
          const {'gap', 'space'}.contains(node.localName)) {
        since.clear();
        broken = false;
      }
    }
  }
}

const _breaks = {'lb', 'pb', 'cb', 'gb', 'milestone'};
const _inline = {
  'hi', 'foreign', 'q', 'quote', 'emph', 'title', 'name', 'persName', 'placeName', 'rs', 'seg', //
  's', 'said',
};
final _wordBreak = RegExp(r'[-¬\u00AD]+\s+(?=\p{Ll})', unicode: true);

XmlDocument _parse(String source, ImportResult result, [Map<String, String> entities = const {}]) {
  final doctype = _doctype.firstMatch(source);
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
  var places = 0;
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
    if (edition != null) {
      _closeWords(edition);
      final states = TeiStates(document, result, placesBefore: places);
      _TeiWalker(
        result,
        d.ref.isEmpty ? null : d.ref,
        cited: true,
        lines: true,
        states: states,
      ).whole(edition);
      states.addTo(pack, _placesOf(pack));
      places = states.placeCount;
    }
    if (pack.tokenCount == from) {
      result.warn('document without legible words');
    } else if (d.heading.isNotEmpty) {
      pack.annotations.add(Annotation('head', from, from, {'text': d.heading}));
    }
  }
  _attachEditionLayer(result.pack);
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
const _skipped = {
  'teiHeader',
  'fw',
  'figure',
  'facsimile',
  'standOff',
  'index',
  'listApp',
  'metamark',
};

class _TeiWalker {
  _TeiWalker(
    this._result,
    String? root, {
    this.cited = false,
    this.everyParagraph = false,
    this.lines = false,
    this.paragraphs = false,
    this.starts = const {},
    this.surfaces = const {},
    this.zones = const {},
    this.spoken,
    this.writers,
    required this.states,
    this.headingsAbove = false,
    this.boundaryAudit,
  }) : _path = [?root];

  /// The witnesses, and the apparatus.
  final TeiStates states;

  /// The turns of the speakers in plays and dialogues, if somebody wants to know them.
  final List<_Turn>? spoken;

  /// Who wrote what is in an element, if that is known from elsewhere.
  final Map<XmlElement, String>? writers;

  /// Whether headings are no passages.
  final bool headingsAbove;
  final TeiBoundaryAudit? boundaryAudit;
  final _pendingBoundaries = <({String id, int offset})>[];

  void _boundary(XmlElement element) {
    final id = boundaryAudit?._elements[element];
    if (id != null) _pendingBoundaries.add((id: id, offset: _text.length));
  }

  /// Who speaks now, and from where in the text of the passage somebody else does.
  String _speaker = '';
  final _turns = <({int start, String speaker})>[];
  String _turnsFrom = '';

  /// The tables of contents so far, for each place that has some.
  final _lists = <String, int>{};

  /// Whether the smallest numbered parts are the passages.
  final bool cited;

  /// Whether these are divided into their paragraphs, if there are several, however short they are.
  final bool everyParagraph;

  /// Whether each paragraph is a passage, named by its place in its part.
  final bool paragraphs;

  /// The units of milestones that begin a passage.
  final Set<String> starts;

  /// Parsed `<facsimile>` surfaces and zones keyed by `xml:id`.
  final Map<String, _TeiSurface> surfaces;
  final Map<String, _TeiZone> zones;

  /// The passages that milestones began.
  final _started = <String>{};

  /// Whether the part being read has parts itself, with the same numbers as its paragraphs.
  bool _divided = false;

  /// Whether to keep the numbers of lines.
  final bool lines;

  final ImportResult _result;
  final List<String> _path;
  final _counts = <String, int>{};
  final _text = StringBuffer();
  final _fixed = <FixedToken>[];
  final _marks = <({int start, int end, String type, Map<String, String> data})>[];
  final _openStructures = <_OpenStructure>[];
  final _closingStructures =
      <({int startToken, int endChar, Map<String, String> data, bool hasRefAttr})>[];
  String? _ref;

  /// The reference of the numbered part whose paragraphs are one passage.
  String? _part;
  bool _space = true, _join = false;
  int _unitDepth = 0, _wordDepth = 0;
  int _watchStart = -1;
  bool _watchWasSpace = false;

  /// The name of a speaker that stands above the paragraph it belongs to.
  XmlElement? _name;

  String? _facsId(String? facs) {
    if (facs == null) return null;
    final trimmed = facs.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.startsWith('#') ? trimmed.substring(1) : trimmed;
  }

  void run(XmlElement text) {
    _children(text);
    _flush();
    // A final empty marker is a cut at the end, not a new passage.
    for (final m in _pendingBoundaries) {
      boundaryAudit!._report(m.id, _result.pack.tokenCount, 0);
    }
    _pendingBoundaries.clear();
  }

  /// Reads a document that is itself the smallest part, unless it has others.
  void whole(XmlElement e) {
    if (!_hasParts(e)) _part = _path.join('.');
    run(e);
    _part = null;
  }

  /// Reads one line of a manuscript as the passage [ref].
  void line(String ref, XmlElement e) {
    _ref = ref;
    _children(e);
    _flush();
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
    if (states.places.isNotEmpty) {
      final id = e.attributes.where((a) => a.localName == 'id').firstOrNull?.value.trim();
      if (id != null && states.places.contains(id)) {
        final start = _text.length, before = _result.pack.tokenCount;
        _known(e, name);
        final after = _result.pack.tokenCount;
        if (after > before) {
          // It has whole passages.
          _result.pack.annotations.add(Annotation(_namedPlace, before, after, {'id': id}));
        } else {
          _mark(_namedPlace, start, {'id': id});
        }
        return;
      }
    }
    _known(e, name);
  }

  void _known(XmlElement e, String name) {
    if (_skipped.contains(name)) return;
    if (spoken != null) {
      final speaker = switch (name) {
        _ when writers != null => writers![e] ?? _speaker,
        'sp' || 'said' => _speakerOf(e),
        // What says who speaks, and how, is nobody's words.
        'speaker' || 'stage' => '',
        'label' when e.parentElement?.localName == 'said' => '',
        _ => _speaker,
      };
      if (speaker != _speaker) {
        final before = _speaker;
        _turn(speaker);
        _read(e, name);
        return _turn(before);
      }
    }
    _read(e, name);
  }

  void _turn(String speaker) => _turns.add((start: _text.length, speaker: _speaker = speaker));

  /// The name before the words, or that in `who="#Σωκράτης"`, where the text has `Σω.` at most.
  static String _speakerOf(XmlElement e) {
    final written = e.childElements.where((c) => c.localName == 'speaker').firstOrNull;
    final out = StringBuffer();
    void read(XmlNode node) {
      if (node is XmlElement) {
        if (!const {'note', 'app', 'stage'}.contains(node.localName)) node.children.forEach(read);
      } else if (node is XmlText || node is XmlCDATA) {
        out.write(node.value);
      }
    }

    if (written != null) read(written);
    if (written == null) {
      out.write((e.getAttribute('who') ?? '').replaceAll('#', ' ').replaceAll('_', ' '));
    }
    final name = out.toString().replaceAll(_spaces, ' ').replaceAll(_aroundName, '');
    final bare = _inBrackets.firstMatch(name)?[1] ?? name;
    return _shortNames[bare] ?? bare;
  }

  /// The Melian dialogue has its two sides only so.
  static const _shortNames = {'ΑΘ.': 'Ἀθηναῖοι', 'ΜΗΛ.': 'Μήλιοι'};
  static final _aroundName = RegExp(r'^[\s,:;—-]+|[\s,:;—-]+$');
  static final _inBrackets = RegExp(r'^[(\[<]([^)\]>]*)[)\]>]\.?$');

  void _read(XmlElement e, String name) {
    // A TGN or Perseus label precedes the printed place in some Perseus texts.
    // It is gazetteer metadata, not a second part of the place name.
    if (name == 'name' &&
        e.getAttribute('type') == 'place' &&
        _result.pack.info.id.contains('.perseus-')) {
      final key = e.getAttribute('key');
      final labels = e.findElements('reg').toList();
      if (key != null &&
          (key.startsWith('tgn,') || key.startsWith('perseus,')) &&
          labels.length == 1) {
        final reading = e.children.where((n) => n != labels.single);
        if (reading.any((n) => (n is XmlText ? n.value : n.innerText).trim().isNotEmpty)) {
          final start = _text.length;
          reading.forEach(_node);
          _mark('place', start, {'key': key, 'text': _plain(labels.single)});
          return;
        }
      }
    }
    // Perseus writes "tr" for lines that only the translation has, and "#Χάρων"
    // for a speaker.
    final n = switch (e.getAttribute('n')) {
      'tr' => null,
      final n? when n.startsWith('#') => null,
      final n => n,
    };
    // What a papyrus calls its parts, such as "recto", is not on it.
    if (lines && name == 'head') return;
    if (_divisions.contains(name)) return _division(e, name, n);
    // Perseus has the names of speakers in prose as labels.
    final speaks = name == 'speaker' || name == 'label' && e.parentElement?.localName == 'said';
    if (_part != null && speaks) _line();
    if (_part == null && name == 'label' && speaks && !identical(e, _name)) {
      // `<label>Soc.</label> <p>Yes.</p>` is one paragraph.
      final next = e.nextElementSibling?.localName;
      if ((next == 'p' || next == 'ab') && _unitDepth == 0) {
        _name = e;
        return;
      }
    }
    if (_part != null && name != 'head' && _units.contains(name)) {
      _write(' ');
      _boundary(e);
      _unitDepth++;
      _children(e);
      _unitDepth--;
      return _write(' ');
    }
    if (headingsAbove && name == 'head') return _above(e);
    if (paragraphs && name == 'head') return _heading(e);
    if (_units.contains(name)) {
      // A verse or list inside a paragraph belongs to the paragraph.
      if (_unitDepth > 0) {
        _write(' ');
        _boundary(e);
        _unitDepth++;
        _children(e);
        _unitDepth--;
        return _write(' ');
      }
      _flush();
      _boundary(e);
      _ref = _reference(name, n);
      final unitStart = _text.length;
      final unitFacs = e.getAttribute('facs');
      final unitZone = zones[_facsId(unitFacs)];
      if (_name case final above?) {
        _known(above, 'label');
        _name = null;
        _write(' ');
      }
      _unitDepth++;
      _children(e);
      _unitDepth--;
      if (unitZone != null && _text.length > unitStart) {
        _mark('line', unitStart, {'id': unitZone.id, 'facs': ?unitFacs, 'bbox': unitZone.bbox});
      }
      // A passage that began at a mark goes on in the next paragraph.
      return _part == null ? _flush() : _write(' ');
    }
    switch (name) {
      case 'note' || 'app' || 'choice' || 'del' || 'surplus':
        _editorial(e, name, n);
      case 'seg' when e.getAttribute('type') == struckOut:
        final start = _text.length;
        _children(e);
        _mark('deleted', start, {'kind': surplus, ..._attributes(e)});
      case 'add' || 'supplied' || 'unclear':
        final start = _text.length, about = _attributes(e);
        if (name == 'add') _additions.add(about['change'] ?? about['hand'] ?? '');
        _children(e);
        if (name == 'add') _additions.removeLast();
        _mark(name == 'add' ? 'added' : name, start, about);
      case 'restore' || 'undo':
        // What was deleted here is valid again.
        for (final c in e.children) {
          c is XmlElement && c.localName == 'del' ? _children(c) : _node(c);
        }
      case 'gap':
        _mark('gap', _text.length, _attributes(e));
      case 'pb':
        _boundary(e);
        final facs = e.getAttribute('facs');
        final surface = surfaces[_facsId(facs)];
        final resolvedImage = surface != null && surface.image.isNotEmpty
            ? surface.image
            : (facs != null && (facs.startsWith('https://') || facs.startsWith('http://'))
                  ? facs
                  : null);
        _mark('page', _text.length, {
          'n': n ?? surface?.n ?? '',
          'facs': ?facs,
          'image': ?resolvedImage,
          'width': ?surface?.width,
          'height': ?surface?.height,
          'canvas': ?surface?.canvas,
          'scan': ?surface?.scan,
          'printed_folio': ?surface?.printedFolio,
        });
        _break(e);
        _children(e);
      case 'lb' || 'cb' || 'gb' || 'milestone':
        _boundary(e);
        final unit = e.getAttribute('unit');
        if (name == 'milestone' && n != null && starts.contains(unit)) {
          _start(n);
          return _children(e);
        }
        if (name == 'milestone') {
          _mark('milestone', _text.length, {'unit': unit ?? '', 'n': n ?? ''});
        }
        if (name == 'cb') {
          final facs = e.getAttribute('facs');
          if (n != null || facs != null) {
            _mark('column', _text.length, {'n': n ?? '', 'facs': ?facs});
          }
        }
        if (name == 'lb') {
          final facs = e.getAttribute('facs');
          final zone = zones[_facsId(facs)];
          if (zone != null) {
            _mark('line', _text.length, {'id': zone.id, 'facs': ?facs, 'bbox': zone.bbox, 'n': ?n});
          }
        }
        if (lines && name == 'lb' && n != null) {
          final prefix = _path.isNotEmpty ? _path : [?_ref];
          _mark('milestone', _text.length, {
            'unit': 'line',
            'n': [...prefix, n].join('.'),
            if (e.getAttribute('break') == 'no') 'break': 'no',
          });
        }
        _break(e);
        // Empty milestones behave exactly as before. Nonstandard wrappers
        // (e.g. DCGAS column breaks containing numbered aphorisms) must not
        // silently discard their text, descendants or apparatus anchors.
        _children(e);
      case 'ex':
        final start = _text.length;
        _children(e);
        _mark('supplied', start, const {'reason': 'abbreviation'});
      case 'w':
        // Two words with nothing between them, as in a collation.
        if (!_space &&
            !_join &&
            _fixed.lastOrNull?.end == _text.length &&
            !_goesOn(e) &&
            _wordDepth == 0 &&
            _standsApart(e)) {
          _write(' ');
        }
        final start = _text.length;
        final watch = !_space && !_join;
        final prevWatchStart = _watchStart;
        final prevWatchWasSpace = _watchWasSpace;
        if (watch) {
          _watchStart = start;
          _watchWasSpace = false;
        }
        _wordDepth++;
        _children(e);
        _wordDepth--;
        // The space before a word belongs to the text, not to the word.
        var from = start;
        if (watch) {
          final ledWithSpace = _watchWasSpace;
          _watchStart = prevWatchStart;
          _watchWasSpace = prevWatchWasSpace || (prevWatchStart == start && ledWithSpace);
          if (ledWithSpace && from < _text.length) from++;
        }
        if (_goesOn(e) && _fixed.lastOrNull?.end == from) from = _fixed.last.start;
        final pos = e.getAttribute('pos'), morph = e.getAttribute('msd') ?? e.getAttribute('ana');
        if (_text.length > from) {
          // The parts of a word can be marked as words again.
          // Only the ordered suffix can overlap this word.
          while (_fixed.isNotEmpty && _fixed.last.end > from) {
            _fixed.removeLast();
          }
          _fixed.add((
            start: from,
            end: _text.length,
            layers: {'lemma': ?e.getAttribute('lemma'), 'pos': ?pos, 'morph': ?morph},
          ));
        }
      case _ when teiStructuralTags.contains(name):
        final (:data, :hasRefAttr) = _structureData(e, name);
        final open = _OpenStructure(_text.length, data, hasRefAttr: hasRefAttr);
        _openStructures.add(open);
        _children(e);
        _openStructures.removeLast();
        if (open.startToken == null) {
          if (_text.length > open.startChar || open.hasRefAttr) {
            _mark(teiStructureType, open.startChar, open.data);
          }
        } else if (_text.isEmpty) {
          final endToken = _result.pack.tokenCount;
          if (endToken > open.startToken! || open.hasRefAttr) {
            _result.pack.annotations.add(
              Annotation(teiStructureType, open.startToken!, endToken, open.data),
            );
          }
        } else {
          _closingStructures.add((
            startToken: open.startToken!,
            endChar: _text.length,
            data: open.data,
            hasRefAttr: open.hasRefAttr,
          ));
        }
      default:
        _children(e);
    }
  }

  /// Whether a word that follows another without a blank is one of its own. If the words of the text
  /// have blanks between them, one without is the end of the word before, as in *arma|que*.
  bool _standsApart(XmlElement word) =>
      word.previousElementSibling?.localName != 'w' || !(_blanks ??= _hasBlanks(word));
  bool? _blanks;

  static bool _hasBlanks(XmlElement word) {
    final text = word.ancestorElements.last;
    var spaced = 0, joined = 0;
    for (final w in text.descendantElements.where((d) => d.localName == 'w')) {
      if (w.nextElementSibling?.localName != 'w') continue;
      w.nextSibling is XmlElement ? joined++ : spaced++;
    }
    return spaced > joined;
  }

  /// Begins a passage at a mark such as `17a` or `2:4`.
  void _start(String n) {
    if (_text.toString().trim().isEmpty) _ref = null;
    _flush();
    final named = n.replaceAll(':', '.');
    var ref = named;
    // Letters of Plato end and begin on the same page.
    if (!_started.add(ref)) ref = [..._path, named].join('.');
    for (var again = 2; ref != named && !_started.add(ref); again++) {
      ref = '${[..._path, named].join('.')}-$again';
    }
    _part = ref;
  }

  /// A heading above what follows, with its notes there.
  void _above(XmlElement e) {
    final notes = e.descendantElements.where((d) => d.localName == 'note').toList();
    final text = e.copy();
    for (final note in text.descendantElements.where((d) => d.localName == 'note').toList()) {
      note.remove();
    }
    final heading = _plain(text);
    if (heading.isNotEmpty) _mark('head', _text.length, {'text': heading});
    for (final note in notes) {
      _editorial(note, 'note', note.getAttribute('n'));
    }
  }

  /// A heading that only says which part this is stands above the text. Others,
  /// such as the question of an article, are text.
  void _heading(XmlElement e) {
    _flush();
    final text = _plain(e);
    if (text.isEmpty) return;
    final part = e.parentElement!;
    // Such as "Prologus".
    final kind = text.toLowerCase() == part.getAttribute('type');
    if (kind || isOnlyNumber(text) || _startsBelow(part)) {
      return _mark('head', 0, {'text': text});
    }
    _ref = _reference('head', null);
    _unitDepth++;
    _children(e);
    _unitDepth--;
    _flush();
  }

  bool _startsBelow(XmlElement e) => e.descendantElements.any(
    (d) =>
        d.localName == 'milestone' &&
        d.getAttribute('n') != null &&
        starts.contains(d.getAttribute('unit')),
  );

  void _division(XmlElement e, String name, String? n) {
    _flush();
    // A division named by a CTS address repeats the work, not a level.
    final named = n != null && !n.startsWith('urn:');
    final isEditionDiv = name == 'div' && e.getAttribute('type') == 'edition';
    final numbered = named || (name.startsWith('div') && n == null && !cited && !isEditionDiv);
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
      _path.add(n?.replaceAll(_spaces, '_') ?? '${_next('div')}');
    }
    final part = cited && !paragraphs && named && _part == null && !_hasParts(e) && !_isDivided(e);
    final divided = _divided;
    if (paragraphs) {
      _part = null;
      if (named) _divided = _hasParts(e);
    }
    if (part) _part = _path.join('.');
    _children(e);
    _flush();
    if (part || paragraphs) _part = null;
    _divided = divided;
    if (numbered) _path.removeLast();
  }

  /// Whether something in [e] has a number of its own.
  static bool _hasParts(XmlElement e) => e.descendantElements.any(
    (d) =>
        (d.localName.startsWith('div') || _units.contains(d.localName)) &&
        d.getAttribute('n') != null,
  );

  /// Whether [e] is too much for one passage and is divided into paragraphs. Some editions
  /// number nothing below a book of 200,000 words, such as all fragments of a poet.
  bool _isDivided(XmlElement e) {
    var words = 0, units = 0;
    void read(XmlNode node) {
      if (node is XmlText || node is XmlCDATA) {
        words += _word.allMatches(node.value!).length;
      } else if (node is XmlElement && node.localName != 'note') {
        if (node.localName != 'head' && _units.contains(node.localName)) units++;
        node.children.forEach(read);
      }
    }

    read(e);
    // A heading would be one passage with the only paragraph below it.
    if (everyParagraph) return units > 1 || e.childElements.any((c) => c.localName == 'head');
    return units > 1 && words > 5000;
  }

  static final _word = RegExp(r'\S+');

  int _next(String kind) =>
      _counts.update('${_path.join('.')}/$kind', (v) => v + 1, ifAbsent: () => 1);

  String _reference(String name, String? n) {
    if (paragraphs && name != 'head' && !_divided) return [..._path, '${_next('p')}'].join('.');
    final last = n ?? '$name${_next(name)}';
    return [..._path, last].join('.');
  }

  void _editorial(XmlElement e, String name, String? n) {
    final start = _text.length;
    switch (name) {
      case 'note':
        final facs = e.getAttribute('facs');
        final zone = zones[_facsId(facs)];
        _mark('note', start, {
          'n': ?n,
          'text': _plain(e),
          'by': ?e.getAttribute('resp'),
          'place': ?e.getAttribute('place'),
          'hand': ?e.getAttribute('hand'),
          'kind': ?e.getAttribute('type'),
          'facs': ?facs,
          'bbox': ?zone?.bbox,
        });
      case 'del' || 'surplus':
        final before = TeiStates.wordsOf(e, additions: false, deletions: true);
        final text = TeiStates.wordsOf(e, deletions: true);
        _mark('deleted', start, {
          'text': text,
          if (name == 'surplus') ...{
            'kind': surplus,
            // Who has them is said there.
            if (e.ancestorElements.any((a) => a.localName == 'app')) 'app': '${states.placeCount}',
          },
          // What was added and deleted again was not there at first.
          if (before != text) 'before': before,
          'since': ?_additions.lastOrNull,
          ..._attributes(e),
        });
        _joinable(TeiStates.apartOf(e));
      case 'app':
        // Its words stand in the text already, and it says itself where.
        if (states.isApart(e)) return;
        final (:shown, :readings, :apart, :notes, :edges) = states.readings(e);
        if (shown == null) return;
        _children(shown);
        // Those that are marked as words do not go on in what stands beside them.
        final words = e.descendantElements.any((d) => d.localName == 'w');
        for (final (i, r) in readings.indexed) {
          _mark('reading', start, r);
          if (_text.length == start && !words) _joinable(apart[i]);
        }
        for (final note in notes) {
          _mark('note', _text.length, {'text': note, 'kind': 'apparatus'});
        }
        for (final edge in edges) {
          _mark(TeiStates.edge, start, edge);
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
            _mark('alternative', start, {
              'kind': o.localName,
              'text': _plain(o),
              'resp': ?o.getAttribute('resp'),
              'cert': ?o.getAttribute('cert'),
            });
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
        'change',
        'instant',
      }.contains(a.localName))
        a.localName: const {'hand', 'change', 'resp'}.contains(a.localName)
            ? a.value.replaceAll(_pointers, '')
            : a.value,
  };

  static final _pointers = RegExp(r'(?<!\S)#');

  /// By whom or when the additions were made that we are in.
  final _additions = <String>[];

  /// Marks at one point whose words may belong to the word before or after.
  final _joining = <int>{};

  /// Says of the last mark whether it follows a letter directly. [apart] says whether there are spaces
  /// at the edges of its own words.
  void _joinable((bool, bool) apart) {
    if (_marks.last.start != _text.length) return;
    if (!_space && _text.isNotEmpty && !apart.$1) _marks.last.data['joins'] = '<';
    if (!apart.$2) _joining.add(_marks.length - 1);
  }

  /// The words of [e] in one line. Lines and paragraphs end words, unless the
  /// source says that a word goes on.
  static String _plain(XmlElement e) {
    final out = StringBuffer();
    void read(XmlNode node) {
      if (node is XmlText || node is XmlCDATA) {
        out.write(node.value);
      } else if (node is XmlElement) {
        final apart = _breaks.contains(node.localName)
            ? node.getAttribute('break') != 'no'
            : _units.contains(node.localName);
        if (apart) out.write(' ');
        node.children.forEach(read);
        if (apart) out.write(' ');
      }
    }

    e.children.forEach(read);
    return out.toString().replaceAll(_spaces, ' ').trim();
  }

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

  /// Begins a line inside a passage, for the turn of a speaker.
  void _line() {
    final text = _text.toString();
    if (text.trim().isEmpty) return;
    // The space that ends the text becomes the end of the line, so that what is
    // known by its place stays there.
    _text.clear();
    _text.write('${_space ? text.substring(0, text.length - 1) : text}\n');
    _space = true;
  }

  void _write(String s) {
    if (_ref == null) {
      if (s.trim().isEmpty) return;
      _ref = _part ?? _reference('text', null);
    }
    if (_joining.isNotEmpty && s.isNotEmpty) {
      if (!_blank.hasMatch(s[0])) {
        for (final i in _joining) {
          _marks[i].data.update('joins', (j) => '$j>', ifAbsent: () => '>');
        }
      }
      _joining.clear();
    }
    var runStart = -1;
    final len = s.length;
    for (var i = 0; i < len; i++) {
      final cu = s.codeUnitAt(i);
      if (cu == 0x20 || cu == 0x0A || cu == 0x09 || cu == 0x0D) {
        if (runStart >= 0) {
          _text.write(s.substring(runStart, i));
          runStart = -1;
        }
        if (_space || _join) continue;
        if (_watchStart == _text.length) _watchWasSpace = true;
        _text.write(' ');
        _space = true;
      } else {
        if (runStart < 0) runStart = i;
        _space = _join = false;
      }
    }
    if (runStart >= 0) {
      _text.write(runStart == 0 ? s : s.substring(runStart));
    }
  }

  /// First index in sorted [spans] with `s.end > offset` (equals count with `s.end <= offset`).
  static int _firstEndingAfter(List<FixedToken> spans, int offset) {
    var lo = 0, hi = spans.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (spans[mid].end <= offset) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  /// Last index in `[lo, spans.length)` with `spans[i].start < offset`.
  static int _lastStartingBefore(List<FixedToken> spans, int offset, int lo) {
    var hi = spans.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (spans[mid].start < offset) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo - 1;
  }

  static final _blank = RegExp(r'\s');

  /// Marks from which another state of the text is made, so that commas count, too.
  static const _exact = {'reading', 'deleted', 'added'};

  void _flush() {
    _joining.clear();
    final text = _text.toString().trimRight();
    if (paragraphs && text.isEmpty && _result.pack.tokenCount > 0) {
      // A paragraph that has only a footnote: it belongs to the one before.
      final at = _result.pack.tokenCount;
      for (final m in _marks) {
        if (m.type == 'note') _result.pack.annotations.add(Annotation('note', at, at, m.data));
      }
      _marks.removeWhere((m) => m.type == 'note');
      _ref = null;
    }
    final ref = _ref;
    // Page and column breaks between passages wait for the next one.
    if (ref != null &&
        (text.isNotEmpty ||
            _marks.any(
              (m) => !const {'page', 'column', _namedPlace, teiStructureType}.contains(m.type),
            ))) {
      final pack = _result.pack;
      final fixed = [
        for (final f in _fixed)
          if (f.start < text.length)
            (start: f.start, end: f.end.clamp(0, text.length), layers: f.layers),
      ];
      final first = pack.tokenCount;
      final spans = tokenSpans(text, fixed: fixed);
      addPassage(pack, ref, text, fixed: fixed);
      for (final open in _openStructures) {
        open.startToken ??= first + _firstEndingAfter(spans, open.startChar);
      }
      for (final m in _pendingBoundaries) {
        final lo = _firstEndingAfter(spans, m.offset);
        final within = lo < spans.length && spans[lo].start < m.offset
            ? m.offset - spans[lo].start
            : 0;
        boundaryAudit!._report(m.id, first + lo, within);
      }
      _pendingBoundaries.clear();
      var turn = 0, speaker = _turnsFrom;
      for (final (i, s) in spans.indexed) {
        while (turn < _turns.length && _turns[turn].start <= s.start) {
          speaker = _turns[turn++].speaker;
        }
        if (speaker.isNotEmpty) {
          final at = first + i, last = spoken?.lastOrNull;
          if (last != null && last.end == at && last.speaker == speaker) {
            spoken!.last = (start: last.start, end: at + 1, speaker: speaker);
          } else {
            spoken?.add((start: at, end: at + 1, speaker: speaker));
          }
        }
      }
      for (var m in _marks) {
        if (_exact.contains(m.type)) {
          pack.annotations.add(exactMark(m, first, spans, text, pack.lastRef));
          continue;
        }
        if (m.type == teiStructureType) {
          final lo = _firstEndingAfter(spans, m.start);
          if (m.end > m.start && lo < spans.length && spans[lo].start < m.end) {
            final lastIdx = _lastStartingBefore(spans, m.end, lo);
            pack.annotations.add(
              Annotation(teiStructureType, first + lo, first + lastIdx + 1, m.data),
            );
          } else if (_hasStructureRef(m.data)) {
            final pos = first + lo;
            pack.annotations.add(Annotation(teiStructureType, pos, pos, m.data));
          }
          continue;
        }
        if (m.type == _namedPlace && spans.isNotEmpty) {
          // Variants that point to it need its place among the characters.
          m = (
            start: m.start,
            end: m.end,
            type: m.type,
            data: {
              ...m.data,
              'first': '$first',
              'behind': '${first + spans.length}',
              'lead': '${spans.first.start}',
              'begins': '${m.start}',
              'ends': '${m.end}',
            },
          );
        }
        final lo = _firstEndingAfter(spans, m.start);
        if (m.end > m.start) {
          if (lo < spans.length && spans[lo].start < m.end) {
            final firstIdx = lo;
            final lastIdx = _lastStartingBefore(spans, m.end, firstIdx);
            final baseStart = spans[firstIdx].start;
            final baseEnd = spans[lastIdx].end;
            final relFrom = (m.start - baseStart).clamp(0, baseEnd - baseStart);
            final relTo = (m.end - baseStart).clamp(relFrom, baseEnd - baseStart);
            final data = relFrom > 0 || relTo < baseEnd - baseStart
                ? {...m.data, 'from': '$relFrom', 'to': '$relTo'}
                : m.data;
            pack.annotations.add(Annotation(m.type, first + firstIdx, first + lastIdx + 1, data));
          } else {
            final pos = first + lo;
            pack.annotations.add(Annotation(m.type, pos, pos, m.data));
          }
        } else {
          if (lo < spans.length && spans[lo].start < m.start) {
            final rel = m.start - spans[lo].start;
            pack.annotations.add(
              Annotation(m.type, first + lo, first + lo, {...m.data, 'at': '$rel'}),
            );
          } else {
            final pos = first + lo;
            final atStart =
                m.type == 'gap' && spans.isNotEmpty && pos == first && m.start <= spans.first.start;
            final data = atStart ? {...m.data, 'at': '0'} : m.data;
            pack.annotations.add(Annotation(m.type, pos, pos, data));
          }
        }
      }
      _marks.clear();
      for (final c in _closingStructures) {
        final lastIdx = _lastStartingBefore(spans, c.endChar, 0);
        final endToken = lastIdx >= 0 ? first + lastIdx + 1 : first;
        if (endToken > c.startToken || c.hasRefAttr) {
          pack.annotations.add(Annotation(teiStructureType, c.startToken, endToken, c.data));
        }
      }
      _closingStructures.clear();
    } else {
      for (final open in _openStructures) {
        if (open.startToken == null) open.startChar = 0;
      }
      for (final c in _closingStructures) {
        final endToken = _result.pack.tokenCount;
        if (endToken > c.startToken || c.hasRefAttr) {
          _result.pack.annotations.add(
            Annotation(teiStructureType, c.startToken, endToken, c.data),
          );
        }
      }
      _closingStructures.clear();
      for (var i = 0; i < _pendingBoundaries.length; i++) {
        _pendingBoundaries[i] = (id: _pendingBoundaries[i].id, offset: 0);
      }
      for (var i = 0; i < _marks.length; i++) {
        final m = _marks[i];
        _marks[i] = (start: 0, end: 0, type: m.type, data: m.data);
      }
    }
    _ref = null;
    _turnsFrom = _speaker;
    _turns.clear();
    _text.clear();
    _fixed.clear();
    _space = true;
    _join = false;
    _watchStart = -1;
    _watchWasSpace = false;
  }

  static const _refAttributes = {'corresp', 'target', 'ref', 'key', 'source'};

  static bool _hasStructureRef(Map<String, String> data) => data.keys.any(_refAttributes.contains);

  static ({Map<String, String> data, bool hasRefAttr}) _structureData(XmlElement e, String name) {
    final data = <String, String>{'tag': name};
    var hasRefAttr = false;
    for (final a in e.attributes) {
      final attrName = a.localName;
      if (!teiStructuralAttributes.contains(attrName)) continue;
      final value = a.value.trim();
      if (value.isEmpty) continue;
      data[attrName] = value;
      if (_refAttributes.contains(attrName)) hasRefAttr = true;
    }
    return (data: data, hasRefAttr: hasRefAttr);
  }
}

class _OpenStructure {
  _OpenStructure(this.startChar, this.data, {required this.hasRefAttr});

  int startChar;
  int? startToken;
  final Map<String, String> data;
  final bool hasRefAttr;
}
