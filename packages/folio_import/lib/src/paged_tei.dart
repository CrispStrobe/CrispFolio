import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tei.dart';
import 'tex.dart';

/// Imports a printed edition in TEI that is cited by its pages, as Fichte,
/// Hegel and Goethe are: `91.2` is the second paragraph, line of verse or
/// heading that begins on page 91. Page 92 is found too if it lies within a
/// paragraph, by the mark where it begins.
///
/// In the base format of the Deutsches Textarchiv, the number of a division
/// says how deep it is, so the divisions give no places.
///
/// Fractions and other simple formulas in TeX are written in a line, as `m/(c + v)`.
ImportResult importPaged(String source, PackInfo info) {
  var absent = 0, difficult = 0;
  final result = importTei(
    source,
    info,
    cited: true,
    prepare: (text) {
      for (final e in text.descendantElements.where((e) => e.localName == 'formula').toList()) {
        final tex = e.innerText;
        if (tex.trim().isEmpty) {
          // It stands only in the picture of the page.
          absent++;
          e.replace(
            XmlElement.tag(
              'gap',
              attributes: [XmlAttribute(XmlName.qualified('reason'), 'formula')],
            ),
          );
        } else if (e.getAttribute('notation') == 'TeX') {
          final plain = plainFormula(tex);
          if (plain == null) {
            difficult++;
          } else {
            e.innerText = plain;
          }
        }
      }
      _byPages(text);
    },
  );
  if (absent > 0) result.warn('Formulas that the source does not have', absent);
  if (difficult > 0) result.warn('Formulas that are shown in TeX', difficult);
  return result;
}

const _wholes = {
  'p', 'l', 'ab', 'head', 'trailer', 'salute', 'signed', 'speaker', 'stage', 'item', 'cell', //
};

void _byPages(XmlElement text) {
  // The titles of the pages stand between the halves of divided words. The
  // second list of contents is made of the headings.
  // Some volumes mark the hyphens of divided words.
  var closed = false;
  for (final e in text.descendantElements.toList()) {
    final hyphen = e.localName == 'pc' && e.getAttribute('force') == 'weak';
    if (hyphen) closed = true;
    if (hyphen || e.localName == 'fw' || e.getAttribute('subtype') == 'toc_headings') e.remove();
  }
  _openFigures(text);
  _joinNotes(text);
  notesBeforeWords(text);
  _joinParagraphs(text, always: closed);

  var page = 'front';
  final counts = <String, int>{};
  void number(XmlElement e, {required bool within}) {
    final name = e.localName;
    if (name == 'pb') {
      // Pages without a printed number have it in brackets, or none.
      // `109[107]` is page 107 with a misprinted number.
      final given = e.getAttribute('n') ?? '';
      final n = (_misprinted.firstMatch(given)?[1] ?? given).replaceAll(RegExp(r'[\[\]\s]'), '');
      if (n.isNotEmpty) {
        page = n;
        e.setAttribute('n', n);
      }
      return;
    }
    // A note at the foot of the page has no place of its own.
    final note = name == 'note', whole = !within && _wholes.contains(name);
    if (note) {
      // It keeps the sign by which the text refers to it.
    } else if (whole && e.innerText.trim().isNotEmpty) {
      e.setAttribute('n', '$page.${counts.update(page, (n) => n + 1, ifAbsent: () => 1)}');
    } else if (name != 'milestone') {
      e.removeAttribute('n');
    }
    for (final c in e.childElements) {
      number(c, within: within || whole || note);
    }
  }

  number(text, within: false);
}

/// Puts paragraphs together that end with a page in the middle of a sentence and
/// go on on the next. A small letter says so, or [always] the lack of a stop, in
/// volumes that end each paragraph with its page.
void _joinParagraphs(XmlElement text, {required bool always}) {
  final stop = RegExp(r'[.!?:;)\]“”»«"’—–*]$'), small = RegExp(r'^\p{Ll}', unicode: true);
  for (final part in text.descendantElements.where((e) => e.localName == 'div').toList()) {
    XmlElement? before;
    var between = <XmlNode>[], turned = false;
    for (final node in part.children.toList()) {
      if (node is! XmlElement) {
        if (before != null) between.add(node);
        continue;
      }
      switch (node.localName) {
        case 'pb':
          turned = true;
          between.add(node);
        case 'lb' || 'cb' || 'note' || 'milestone':
          between.add(node);
        case 'p':
          final first = before, words = node.innerText.trim();
          final end = first == null ? '' : _own(first).trimRight();
          final open = end.isNotEmpty && !stop.hasMatch(end);
          if (first != null && turned && open && (always || small.hasMatch(words))) {
            final more = node.children.toList();
            node.children.clear();
            for (final n in between) {
              n.remove();
            }
            node.remove();
            first.children.addAll([...between, ...more]);
          } else {
            before = node;
          }
          between = [];
          turned = false;
        default:
          before = null;
          between = [];
          turned = false;
      }
    }
  }
}

/// The words of [e] without those of its notes.
String _own(XmlElement e) => [
  for (final n in e.children)
    if (n is XmlElement) ...[if (n.localName != 'note') _own(n)] else n.value ?? '',
].join();

final _misprinted = RegExp(r'^[^\[]+\[(\d+|[IVXLCDM]+)\]$', caseSensitive: false);

/// Puts the words in a picture, and the page that begins in it, among those around it, and its
/// title within a paragraph in a note.
void _openFigures(XmlElement text) {
  for (final figure in text.descendantElements.where((e) => e.localName == 'figure').toList()) {
    if (figure.innerText.trim().isEmpty) continue;
    final block = const {'div', 'body', 'front', 'back'}.contains(figure.parentElement?.localName);
    final inner = figure.children.toList();
    figure.children.clear();
    figure.replace(
      XmlElement.tag(
        block ? 'div' : 'note',
        attributes: [XmlAttribute(XmlName.qualified('type'), 'figure')],
        children: [
          for (final n in inner)
            if (n is XmlElement && n.localName == 'head')
              XmlElement.tag(block ? 'p' : 'hi', children: [for (final c in n.children) c.copy()])
            else
              n,
        ],
      ),
    );
  }
}

/// Puts a note that stands within a word before it: the printer had it in the margin beside a line that
/// ends in a hyphen, and the word goes on after it.
void notesBeforeWords(XmlElement text) {
  bool blank(XmlNode n) =>
      n is XmlText && n.value.trim().isEmpty || n is XmlElement && n.localName == 'lb';
  for (final note in text.descendantElements.where((e) => e.localName == 'note').toList()) {
    final all = note.parent!.children;
    var from = all.indexOf(note);
    final at = from;
    while (from > 0 && (blank(all[from - 1]) || _isNote(all[from - 1]))) {
      from--;
    }
    var to = at + 1;
    while (to < all.length && (blank(all[to]) || _isNote(all[to]))) {
      to++;
    }
    if (from == 0 || to == all.length || all[from - 1] is! XmlText) continue;
    final word = all[from - 1] as XmlText;
    final begun = _begunWord.firstMatch(word.value);
    if (begun == null || !_small.hasMatch(_written(all[to]))) continue;
    // It is a line of its own only if a line ends there.
    if (!all.getRange(from, to).any((n) => n is XmlElement && n.localName == 'lb')) continue;
    final part = word.value.substring(begun.start);
    word.value = word.value.substring(0, begun.start);
    note.remove();
    all.insertAll(from, [note, XmlText(part)]);
  }
}

bool _isNote(XmlNode n) => n is XmlElement && n.localName == 'note';
String _written(XmlNode n) => (n is XmlElement ? n.innerText : n.value ?? '').trimLeft();
final _begunWord = RegExp(r'\p{L}[\p{L}\p{M}]*[-¬]\s*$', unicode: true);
final _small = RegExp(r'^\p{Ll}', unicode: true);

/// Puts notes together that go on at the foot of the next page.
void _joinNotes(XmlElement text) {
  final notes = <String, XmlElement>{};
  for (final e in text.descendantElements.where((e) => e.localName == 'note').toList()) {
    final id = e.getAttribute('xml:id');
    final before = notes[e.getAttribute('prev')?.replaceFirst('#', '')];
    if (before == null) {
      if (id != null) notes[id] = e;
      continue;
    }
    final more = e.children.toList();
    e.children.clear();
    // The end of the page is the end of a line.
    before.children.addAll([XmlElement.tag('lb'), ...more]);
    e.remove();
    if (id != null) notes[id] = before;
  }
}
