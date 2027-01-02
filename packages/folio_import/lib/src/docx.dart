import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'documents.dart';
import 'report.dart';

const _main = 'word/document.xml';

/// Imports a Word document. Deleted text is left out, inserted text is kept.
(ImportResult Function(PackInfo), About) readDocx(Uint8List bytes) {
  final archive = openArchive(bytes);
  final blocks = [for (final (_, b, _) in _paragraphs(archive, _document(archive))) b];
  final about = <String, String>{};
  if (partOf(archive, 'docProps/core.xml') case final core?) {
    for (final e in parseXml(core, 'This is not a Word document').descendantElements) {
      final value = e.innerText.trim();
      if (value.isEmpty) continue;
      switch (e.localName) {
        case 'title' || 'language':
          about[e.localName] = value;
      }
    }
  }
  return ((info) => importBlocks(blocks, info), about);
}

XmlDocument _document(Archive archive) => parseXml(
  partOf(archive, _main) ?? (throw const FormatException('This is not a Word document')),
  'This is not a Word document',
);

/// The paragraphs of [document] in their order, what they say, and their notes.
List<(XmlElement, Block, List<_NoteMark>)> _paragraphs(Archive archive, XmlDocument document) {
  final headings = <String, int>{};
  if (partOf(archive, 'word/styles.xml') case final styles?) {
    for (final s in elementsNamed(parseXml(styles, 'This is not a Word document'), 'style')) {
      final name = _value(elementsNamed(s, 'name').firstOrNull)?.toLowerCase() ?? '';
      final level = RegExp(r'^heading (\d)$').firstMatch(name)?[1];
      final id = attributeOf(s, 'styleId');
      if (id != null && level != null) headings[id] = int.parse(level) + 1;
      if (id != null && name == 'title') headings[id] = 1;
    }
  }
  Map<String, String> notes(String kind) {
    final part = partOf(archive, 'word/${kind}s.xml');
    return {
      if (part != null)
        for (final n in elementsNamed(parseXml(part, 'This is not a Word document'), kind))
          if (attributeOf(n, 'type') == null)
            attributeOf(n, 'id') ?? '': [
              for (final p in elementsNamed(n, 'p')) _paragraph(p, const {}, const {}).$1,
            ].join(' ').trim(),
    };
  }

  final footnotes = notes('footnote'), endnotes = notes('endnote');
  final out = <(XmlElement, Block, List<_NoteMark>)>[];
  for (final p in elementsNamed(document, 'p')) {
    // Word stores text boxes twice.
    if (p.ancestorElements.any((a) => a.localName == 'Fallback')) continue;
    final marks = <_NoteMark>[];
    final (text, at) = _paragraph(p, footnotes, endnotes, marks: marks);
    final style = _value(elementsNamed(p, 'pStyle').firstOrNull);
    out.add((p, Block(text, level: headings[style] ?? 0, notes: at), marks));
  }
  return out;
}

/// Where the text of a note is.
typedef _NoteMark = ({String kind, String id});

String? _value(XmlElement? e) => e == null ? null : attributeOf(e, 'val');

(String, List<(int, String)>) _paragraph(
  XmlElement p,
  Map<String, String> footnotes,
  Map<String, String> endnotes, {
  List<_NoteMark>? marks,
}) {
  final text = StringBuffer(), notes = <(int, String)>[];
  void walk(XmlElement e) {
    for (final c in e.childElements) {
      switch (c.localName) {
        case 't':
          text.write(c.innerText);
        case 'tab' || 'br' || 'cr':
          text.write(' ');
        case 'noBreakHyphen':
          text.write('\u2011');
        case 'footnoteReference' || 'endnoteReference':
          final foot = c.localName.startsWith('foot'), id = attributeOf(c, 'id');
          if ((foot ? footnotes : endnotes)[id] case final note?) {
            notes.add((text.length, note));
            // Empty notes do not come into the text.
            if (note.isNotEmpty) marks?.add((kind: foot ? 'footnote' : 'endnote', id: id!));
          }
        // Paragraphs in text boxes are passages of their own.
        case 'del' || 'moveFrom' || 'pPr' || 'rPr' || 'p' || 'Fallback':
          break;
        default:
          walk(c);
      }
    }
  }

  walk(p);
  return (text.toString(), notes);
}

/// What came of [fillDocx].
typedef FilledDocx = ({
  Uint8List file,

  /// How many paragraphs are translated now.
  int filled,

  /// How many notes are translated now.
  int notes,

  /// References of those that have no translation.
  List<String> missing,

  /// References of those that are not in the text any more as they are in the
  /// document. They stay as they were.
  List<String> changed,
});

/// Puts [translation] in the place of the text of a Word document, from which
/// [source] was imported. The layout stays: styles, tables, pictures, headers,
/// and the marks of notes. The notes themselves are translated where the
/// translation has them, see [noteOf].
///
/// Bold or italic words need links between the two texts, to say which words
/// render them. Without links, a paragraph gets the look that most of it has.
/// The [credits] go to the end of the document.
FilledDocx fillDocx(
  Uint8List original,
  Pack source,
  Pack translation, {
  List<String> credits = const [],
}) {
  final archive = openArchive(original), document = _document(archive);
  final paragraphs = _paragraphs(archive, document);
  final missing = <String>[], changed = <String>[];
  final notes = _NoteTexts(archive, source.info, translation.info);
  var filled = 0;
  for (final b in placeBlocks([for (final (_, b, _) in paragraphs) b])) {
    final passage = source.find(b.ref).where((p) => source.refs[p] == b.ref).firstOrNull;
    if (passage == null || source.passageText(passage).trim() != b.text) {
      changed.add(b.ref);
      continue;
    }
    final there = partBeside(source, passage, translation);
    if (there.isEmpty) {
      missing.add(b.ref);
      continue;
    }
    final (paragraph, _, marks) = paragraphs[b.index];
    _Filling(paragraph, source, passage, translation, there).run();
    for (final at in {for (final s in there) translation.passageOf(s.from)}) {
      for (final a in translation.annotationsOf(at)) {
        final mark = marks.elementAtOrNull(int.tryParse(a.data[noteOf] ?? '') ?? marks.length);
        if (mark != null) notes.fill(mark, a.data['text'] ?? '');
      }
    }
    filled++;
  }
  if (filled + missing.length < changed.length) {
    throw FormatException('"${source.info.title}" was not made from this document');
  }
  if (filled == 0) {
    throw FormatException(
      '"${source.info.id}" and "${translation.info.id}" have no passages in common',
    );
  }
  // Old programs read a second version of text boxes, which is not translated.
  for (final f in [...elementsNamed(document, 'Fallback')]) {
    if (elementsNamed(f, 'p').isNotEmpty) f.remove();
  }
  _credit(document, credits);
  archive.addFile(ArchiveFile.string(_main, document.toXmlString()));
  notes.save();
  return (
    file: Uint8List.fromList(ZipEncoder().encode(archive)),
    filled: filled,
    notes: notes.filled,
    missing: missing,
    changed: changed,
  );
}

/// In a translation, the note that another one renders: its number in the
/// passage of the source, from 0.
const noteOf = 'of';

/// The files of a document that hold its notes.
class _NoteTexts {
  _NoteTexts(this.archive, this.source, this.translation);

  final Archive archive;
  final PackInfo source, translation;
  final _files = <String, XmlDocument>{};
  int filled = 0;

  static String _path(String kind) => 'word/${kind}s.xml';

  /// Puts [text] into the note that [mark] leads to. Its sign and look stay. If
  /// it has several paragraphs, the first gets everything.
  void fill(_NoteMark mark, String text) {
    final file = _files[mark.kind] ??= XmlDocument.parse(partOf(archive, _path(mark.kind))!);
    final note = elementsNamed(file, mark.kind).firstWhere((n) => attributeOf(n, 'id') == mark.id);
    final paragraphs = [
      for (final p in elementsNamed(note, 'p'))
        if (_paragraph(p, const {}, const {}).$1.trim().isNotEmpty) p,
    ];
    if (paragraphs.isEmpty || text.trim().isEmpty) return;
    final first = paragraphs.first, before = _paragraph(first, const {}, const {}).$1;
    final other = _alone(text, translation);
    _Filling(first, _alone(before, source), 0, other, [(from: 0, to: other.tokenCount)]).run();
    if (before.startsWith(RegExp(r'\s'))) {
      final t = elementsNamed(first, 't').first;
      t.innerText = ' ${t.innerText}';
    }
    for (final p in paragraphs.skip(1)) {
      p.remove();
    }
    filled++;
  }

  static Pack _alone(String text, PackInfo info) =>
      Pack.open(importBlocks([Block(text)], info).pack.build());

  void save() {
    for (final MapEntry(key: kind, value: file) in _files.entries) {
      archive.addFile(ArchiveFile.string(_path(kind), file.toXmlString()));
    }
  }
}

void _credit(XmlDocument document, List<String> credits) {
  final body = elementsNamed(document, 'body').first, w = body.name.prefix;
  final paragraphs = [
    for (final c in credits)
      _element(
        w,
        'p',
        children: [
          _element(
            w,
            'r',
            children: [
              _element(w, 'rPr', children: [_element(w, 'sz', value: '16')]),
              _text(w, c),
            ],
          ),
        ],
      ),
  ];
  // The page setup of the last section has to stay at the end.
  final last = body.childElements.lastOrNull;
  final at = last != null && last.localName == 'sectPr'
      ? body.children.indexOf(last)
      : body.children.length;
  body.children.insertAll(at, paragraphs);
}

XmlElement _element(
  String? prefix,
  String name, {
  String? value,
  List<XmlNode> children = const [],
}) => XmlElement(XmlName.parts(name, prefix: prefix), [
  if (value != null) XmlAttribute(XmlName.parts('val', prefix: prefix), value),
], children);

XmlElement _text(String? prefix, String text) => XmlElement(
  XmlName.parts('t', prefix: prefix),
  [XmlAttribute(const XmlName.qualified('xml:space'), 'preserve')],
  [XmlText(text)],
);

/// How a piece of text looks, and the link it is in.
class _Look {
  _Look(this.properties, this.link);

  final XmlElement? properties, link;

  /// What tells looks apart. Word also notes languages and spelling there.
  late final String key = [
    for (final e in properties?.childElements ?? const <XmlElement>[])
      if (!const {'lang', 'noProof', 'rtl', 'cs'}.contains(e.localName)) e.toXmlString(),
  ].join();

  bool like(_Look other) => key == other.key && identical(link, other.link);
}

/// Something in a paragraph that is no text, such as the mark of a note, a
/// picture or a tab, with its place in the text.
class _Thing {
  _Thing(
    this.element,
    this.at,
    this.look, {
    this.inRun = true,
    this.space = false,
    this.length = 0,
  });

  final XmlElement element;
  final int at;
  final _Look look;

  /// Whether it has to stand in a run of text.
  final bool inRun;

  /// Whether it stands for a space.
  final bool space;

  /// How much of the text it holds itself, for formulas.
  final int length;
}

/// Replaces the text of one paragraph.
class _Filling {
  _Filling(this.paragraph, this.source, this.passage, this.translation, this.there)
    : w = paragraph.name.prefix;

  final XmlElement paragraph;
  final Pack source, translation;
  final int passage;
  final List<Stretch> there;
  final String? w;

  /// The text of the paragraph with tidied spaces, and the look of each letter.
  final _letters = StringBuffer();
  final _looks = <_Look>[];
  final _things = <_Thing>[];
  bool _lastSpace = true;

  void run() {
    _read(paragraph, null);
    final text = '$_letters'.trimRight();
    final places = _wordsOf(text);
    final (words, whole) = _translated();
    final main = _mostly(_looks);
    final looks = _render(words, whole, places, main);

    // Formulas are part of the text. Where the translation has them unchanged,
    // they stand there themselves.
    final gone = List.filled(whole.length, false);
    final at = <int>[];
    var last = 0;
    for (final t in _things) {
      var to = math.max(last, _target(t, text, places, words, whole));
      if (t.length > 0) {
        final formula = text.substring(t.at, math.min(text.length, t.at + t.length)).trim();
        final found = formula.isEmpty ? -1 : whole.indexOf(formula, last);
        if (found >= 0) {
          gone.fillRange(found, found + formula.length, true);
          to = found;
        }
      } else if (t.space && to < whole.length && whole[to] == ' ') {
        gone[to] = true;
      }
      at.add(last = to);
    }

    for (final c in [...paragraph.children]) {
      if (c is! XmlElement || c.localName != 'pPr') c.remove();
    }
    _turn();
    _write(whole, looks, gone, at);
  }

  void _add(String text, _Look look) {
    final len = text.length;
    var runStart = -1;
    for (var i = 0; i < len; i++) {
      final cu = text.codeUnitAt(i);
      if (cu == 0x20 || cu == 0x09 || cu == 0x0D || cu == 0x0A || cu == 0xA0) {
        if (runStart >= 0) {
          _letters.write(text.substring(runStart, i));
          runStart = -1;
        }
        if (_lastSpace) continue;
        _letters.write(' ');
        _looks.add(look);
        _lastSpace = true;
      } else {
        if (runStart < 0) runStart = i;
        _looks.add(look);
        _lastSpace = false;
      }
    }
    if (runStart >= 0) {
      _letters.write(runStart == 0 ? text : text.substring(runStart));
    }
  }

  /// Takes in what the paragraph holds, as [_paragraph] reads it.
  void _read(XmlElement parent, XmlElement? link) {
    for (final e in parent.childElements) {
      switch (e.localName) {
        case 'pPr' || 'del' || 'moveFrom' || 'proofErr' || 'sdtPr' || 'sdtEndPr':
        case 'moveFromRangeStart' || 'moveFromRangeEnd' || 'moveToRangeStart' || 'moveToRangeEnd':
          break;
        case 'r':
          _readRun(e, link);
        case 'hyperlink':
          _read(e, e);
        case 'ins' || 'moveTo' || 'smartTag' || 'sdt' || 'sdtContent' || 'customXml':
        case 'fldSimple' || 'dir' || 'bdo':
          _read(e, link);
        case 'oMath' || 'oMathPara':
          final look = _Look(null, link), at = _looks.length;
          _add(_paragraph(e, const {}, const {}).$1, look);
          _things.add(_Thing(e, at, look, inRun: false, length: _looks.length - at));
        default:
          _things.add(_Thing(e, _looks.length, _Look(null, link), inRun: false));
      }
    }
  }

  void _readRun(XmlElement run, XmlElement? link) {
    final look = _Look(run.childElements.where((e) => e.localName == 'rPr').firstOrNull, link);
    for (final e in run.childElements) {
      switch (e.localName) {
        case 'rPr' || 'delText' || 'lastRenderedPageBreak' || 'softHyphen':
          break;
        case 't':
          _add(e.innerText, look);
        case 'noBreakHyphen':
          _add('\u2011', look);
        case 'tab' || 'br' || 'cr':
          _things.add(_Thing(e, _looks.length, look, space: true));
          _add(' ', look);
        default:
          _things.add(_Thing(e, _looks.length, look));
      }
    }
  }

  /// Where the words of the source stand in [text], from the first of the
  /// passage on.
  List<({int from, int to})> _wordsOf(String text) {
    final out = <({int from, int to})>[];
    final forms = source.layer('text')!, after = source.layer('after')!;
    var at = source.lead(passage).length;
    for (var t = source.start(passage); t < source.end(passage); t++) {
      final to = at + forms.value(t).length;
      out.add((from: at, to: to));
      at = to + after.value(t).length;
    }
    return out;
  }

  /// The translation in one piece, and where its words stand in it.
  (Map<int, ({int from, int to})>, String) _translated() {
    final words = <int, ({int from, int to})>{}, whole = StringBuffer();
    final forms = translation.layer('text')!, after = translation.layer('after')!;
    var endsWithSpace = false;
    void write(String s) {
      if (s.isEmpty) return;
      whole.write(s);
      endsWithSpace = s.codeUnitAt(s.length - 1) == 0x20;
    }

    for (final p in there) {
      if (whole.isNotEmpty && !endsWithSpace) write(' ');
      final lead = leadBefore(translation, p.from);
      write(whole.isEmpty ? lead.trimLeft() : lead);
      for (var t = p.from; t < p.to; t++) {
        final from = whole.length;
        write(forms.value(t));
        words[t] = (from: from, to: whole.length);
        final gap = after.value(t);
        final cut = t + 1 == p.to && p.to < translation.end(translation.passageOf(t));
        write(cut ? closing(gap) : gap);
      }
    }
    return (words, '$whole'.trimRight());
  }

  late final List<TextLink> _links = linksOf(source, passage, translation);

  static _Look _mostly(Iterable<_Look> looks) {
    final counts = <(_Look, int)>[];
    for (final l in looks) {
      final i = counts.indexWhere((c) => c.$1.like(l));
      i < 0 ? counts.add((l, 1)) : counts[i] = (counts[i].$1, counts[i].$2 + 1);
    }
    return counts.reduce((a, b) => b.$2 > a.$2 ? b : a).$1;
  }

  /// The look of each letter of the translation.
  List<_Look> _render(
    Map<int, ({int from, int to})> words,
    String whole,
    List<({int from, int to})> places,
    _Look main,
  ) {
    final out = List.filled(whole.length, main);
    if (_looks.every((l) => l.like(main))) return out;
    final first = source.start(passage), of = <int, _Look>{};
    for (final sure in [false, true]) {
      for (final l in _links) {
        if (l.sure != sure || !words.containsKey(l.word)) continue;
        final place = places[l.source - first];
        of[l.word] = _mostly(_looks.sublist(place.from, place.to));
      }
    }
    final all = words.keys.toList();
    // Small words between two of one look belong to them.
    for (var i = 1; i + 1 < all.length; i++) {
      final before = of[all[i - 1]];
      if (of.containsKey(all[i]) || before == null) continue;
      final after = of[all[i + 1]];
      if (after != null && before.like(after)) of[all[i]] = before;
    }
    for (final (i, t) in all.indexed) {
      final look = of[t];
      if (look == null) continue;
      final next = i + 1 < all.length ? of[all[i + 1]] : null;
      final to = next != null && next.like(look) ? words[all[i + 1]]!.from : words[t]!.to;
      out.fillRange(words[t]!.from, math.min(to, whole.length), look);
    }
    return out;
  }

  static final _end = RegExp(r'[.;:!?·…؟۔׃]+[»”"’)\]]*(?=\s|$)');

  /// Where in the translation [thing] belongs.
  int _target(
    _Thing thing,
    String text,
    List<({int from, int to})> places,
    Map<int, ({int from, int to})> words,
    String whole,
  ) {
    final before = text.substring(0, math.min(thing.at, text.length)).trimRight();
    if (before.isEmpty) return 0;
    if (thing.at >= text.length) return whole.length;
    int gap(int at) {
      final space = whole.indexOf(' ', at);
      return space < 0 ? whole.length : space;
    }

    // After as many sentences as in the source, if both have the same.
    final here = [for (final m in _end.allMatches(text)) m.end];
    final other = [for (final m in _end.allMatches(whole)) m.end];
    final sentence = here.indexOf(before.length);
    if (sentence >= 0 && here.length == other.length) return other[sentence];

    // After the word that renders the one before it.
    final last = places.lastIndexWhere((p) => p.to <= before.length);
    final rendered = [
      for (final l in _links)
        if (l.source - source.start(passage) == last) ?words[l.word]?.to,
    ];
    if (rendered.isNotEmpty) {
      final at = rendered.reduce(math.max);
      // The mark of a note may stand between a word and a comma.
      final note = thing.element.localName.endsWith('noteReference');
      return note && before.length == places[last].to ? at : gap(at);
    }
    return gap(math.min(whole.length, whole.length * before.length ~/ text.length));
  }

  void _write(String whole, List<_Look> looks, List<bool> gone, List<int> at) {
    XmlElement? link;
    XmlElement? open;
    void put(XmlElement e, _Look look) {
      if (look.link == null) {
        link = open = null;
        paragraph.children.add(e);
        return;
      }
      if (!identical(link, look.link) || open == null) {
        link = look.link;
        open = XmlElement(link!.name, [for (final a in link!.attributes) a.copy()]);
        paragraph.children.add(open!);
      }
      open!.children.add(e);
    }

    XmlElement run(_Look look, XmlElement content) =>
        _element(w, 'r', children: [?_properties(look), content]);

    var thing = 0;
    void things(int upTo) {
      for (; thing < _things.length && at[thing] <= upTo; thing++) {
        final t = _things[thing];
        if (t.element.parent != null) t.element.remove();
        put(t.inRun ? run(t.look, t.element) : t.element, t.look);
      }
    }

    things(0);
    for (var i = 0; i < whole.length;) {
      var to = i + 1;
      final next = thing < at.length ? at[thing] : whole.length;
      while (to < whole.length && to < next && gone[to] == gone[i] && looks[to].like(looks[i])) {
        to++;
      }
      if (!gone[i]) put(run(looks[i], _text(w, whole.substring(i, to))), looks[i]);
      things(i = to);
    }
    things(whole.length);
  }

  bool get _turned => source.info.rightToLeft != translation.info.rightToLeft;

  /// The direction of the paragraph, if the languages differ in it.
  void _turn() {
    if (!_turned) return;
    var properties = paragraph.childElements.where((e) => e.localName == 'pPr').firstOrNull;
    if (properties == null) {
      properties = _element(w, 'pPr');
      paragraph.children.insert(0, properties);
    }
    _set(properties, 'bidi', translation.info.rightToLeft ? '1' : '0', const {
      'adjustRightInd', 'snapToGrid', 'spacing', 'ind', 'contextualSpacing', 'mirrorIndents', //
      'suppressOverlap', 'jc', 'textDirection', 'textAlignment', 'textboxTightWrap', 'outlineLvl',
      'divId', 'cnfStyle', 'rPr', 'sectPr', 'pPrChange',
    });
  }

  /// The properties of a run for the language of the translation.
  XmlElement? _properties(_Look look) {
    final properties = look.properties?.copy() ?? _element(w, 'rPr');
    const last = {'eastAsianLayout', 'specVanish', 'oMath', 'rPrChange'};
    if (_turned) {
      properties.children.removeWhere((e) => e is XmlElement && e.localName == 'cs');
      _set(properties, 'rtl', translation.info.rightToLeft ? '1' : '0', {'em', 'lang', ...last});
    }
    _language(properties, last);
    return properties;
  }

  void _language(XmlElement properties, Set<String> before) {
    final right = translation.info.rightToLeft;
    _set(properties, 'lang', translation.info.language, before, attribute: right ? 'bidi' : 'val');
  }

  /// Sets the property [name], which has to stand in front of those [before].
  void _set(
    XmlElement properties,
    String name,
    String value,
    Set<String> before, {
    String attribute = 'val',
  }) {
    properties.children.removeWhere((e) => e is XmlElement && e.localName == name);
    final at = properties.children.indexWhere(
      (e) => e is XmlElement && before.contains(e.localName),
    );
    properties.children.insert(
      at < 0 ? properties.children.length : at,
      XmlElement(XmlName.parts(name, prefix: w), [
        XmlAttribute(XmlName.parts(attribute, prefix: w), value),
      ]),
    );
  }
}
