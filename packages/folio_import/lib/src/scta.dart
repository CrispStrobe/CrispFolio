import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// Stands where a word goes on after the end of a line.
const _joined = '\u0000';

/// Stands where a page or a column of one of the books begins.
const _place = '\u0001';
final _between = RegExp('[\\s$_joined$_place]+');
final _blank = RegExp(r'\s');

/// `12-r`, `94va`, `12 v`, `100`, and `a` for a column.
final _leaf = RegExp(r'^(\d{1,4})(?:[-\s]?([rv]))?([a-d])?$');
final _column = RegExp(r'^[a-d]$');

String _idOf(XmlElement e) =>
    e.attributes
        .where((a) => a.localName == 'id')
        .map((a) => a.value)
        .firstOrNull
        ?.replaceAll(RegExp(r'\s+'), '_') ??
    '';

/// [text] without the signs for places, and where each of them stood.
(String, List<int>) _withoutPlaces(String text) {
  final parts = text.split(_place), at = <int>[];
  var length = 0;
  for (final part in parts.take(parts.length - 1)) {
    at.add(length += part.length);
  }
  return (parts.join().trimRight(), at);
}

/// Imports the TEI of a work from the Scholastic Commentaries and Texts
/// Archive (SCTA). Each paragraph becomes a passage named by the `xml:id` of
/// its `<p>`, which is the identifier SCTA uses for citations. Headings are
/// kept as passages of their own.
///
/// Where the leaves, sides and columns of a manuscript or a print begin (`<pb ed="#S" n="12-r"/>`,
/// `<cb ed="#S" n="b"/>`), marks stand, so that `12rb` can be found; the notes name the books.
ImportResult importScta(String source, PackInfo info) {
  final document = XmlDocument.parse(source);
  final books = <String, String>{
    for (final e in document.descendantElements)
      if (e.localName == 'witness' && _idOf(e).isNotEmpty)
        _idOf(e): e.innerText.replaceAll(RegExp(r'\s+'), ' ').trim(),
  };
  final cited = {
    for (final e in document.descendantElements)
      if (const {'pb', 'cb'}.contains(e.localName) &&
          _leaf.hasMatch((e.getAttribute('n') ?? '').trim()))
        if ((e.getAttribute('ed') ?? '').replaceFirst('#', '').trim() case final book
            when book.isNotEmpty)
          book,
  };
  final result = ImportResult(
    PackBuilder(
      cited.isEmpty
          ? info
          : info.withNotes([
              ...info.notes,
              'Pages and leaves are those of ${[for (final b in cited) (books[b] ?? '').isEmpty ? b : '${books[b]} ($b)'].join(', ')}.',
            ]),
    ),
  );
  final texts = document.descendantElements
      .where((e) => e.localName == 'text')
      .where((e) => !e.ancestorElements.any((a) => a.localName == 'text'))
      .toList();
  final used = <String>{};
  var doc = 0;
  // The page or side where each book is, and the places that wait for a word.
  final sides = <String, String>{};
  final places = <({String book, String n})>[];
  bool place(XmlElement e) {
    final book = (e.getAttribute('ed') ?? '').replaceFirst('#', '').trim();
    final n = _leaf.firstMatch((e.getAttribute('n') ?? '').trim());
    final String found;
    if (n != null) {
      found = '${n[1]}${n[2] ?? ''}${n[3] ?? ''}';
      sides[book] = '${n[1]}${n[2] ?? ''}';
    } else if (e.localName == 'cb' && _column.hasMatch(e.getAttribute('n') ?? '')) {
      final side = sides[book];
      if (side == null) return false;
      found = '$side${e.getAttribute('n')}';
    } else {
      // Not a number: the columns after it are of an unknown side.
      if (e.localName == 'pb') sides.remove(book);
      return false;
    }
    places.add((book: book, n: found));
    return true;
  }

  String unique(String wanted, String fallback) {
    final base = wanted.isNotEmpty ? wanted : fallback;
    var ref = base;
    for (var n = 2; !used.add(ref); n++) {
      ref = '$base-$n';
    }
    return ref;
  }

  String read(XmlElement e) {
    final out = StringBuffer();
    void walk(XmlNode node) {
      if (node is XmlText || node is XmlCDATA) {
        out.write(node.value ?? '');
      } else if (node is XmlElement) {
        final name = node.localName;
        if (const {'note', 'figure', 'table', 'teiHeader', 'del', 'surplus'}.contains(name)) {
          return;
        }
        // Where a line or page ends between words, the source has a space, too.
        if (const {'lb', 'pb', 'cb', 'milestone'}.contains(name)) {
          if (node.getAttribute('break') == 'no') out.write(_joined);
          if (name != 'lb' && name != 'milestone' && place(node)) {
            out.write(_place);
          }
          return;
        }
        // The text the editors chose, or the first reading if they chose none.
        if (name == 'app') {
          final readings = node.childElements;
          final shown =
              readings.where((c) => c.localName == 'lem').firstOrNull ??
              readings.where((c) => c.localName == 'rdg').firstOrNull;
          if (shown != null) walk(shown);
          return;
        }
        if (name == 'choice') {
          final shown =
              node.childElements
                  .where((c) => const {'orig', 'sic', 'abbr'}.contains(c.localName))
                  .firstOrNull ??
              node.childElements.firstOrNull;
          if (shown != null) walk(shown);
          return;
        }
        for (final child in node.children) {
          walk(child);
        }
      }
    }

    walk(e);
    return out.toString().replaceAllMapped(_between, (m) {
      final between = m[0]!;
      final isWord = between.contains(_joined) || !between.contains(_blank);
      return '${isWord ? '' : ' '}${between.replaceAll(RegExp('[^$_place]'), '')}';
    }).trim();
  }

  for (final text in texts) {
    doc++;
    var heads = 0, paragraphs = 0;
    void walk(XmlElement e) {
      final name = e.localName;
      if (name == 'teiHeader' || name == 'note' || name == 'app' || name == 'figure') return;
      if (name == 'head' || name == 'p') {
        final (written, at) = _withoutPlaces(read(e));
        if (!wordPattern.hasMatch(written)) return;
        final isHead = name == 'head';
        final fallback = 'd$doc.${isHead ? 'h' : 'p'}${isHead ? ++heads : ++paragraphs}';
        final ref = unique(_idOf(e), fallback);
        final first = result.pack.tokenCount;
        final tokens = addPassage(result.pack, ref, written, marks: at);
        // Places that wait from before the passage come first.
        final missing = places.length - at.length;
        for (final (i, (:book, :n)) in places.indexed) {
          final token = i < missing ? first : tokens[i - missing], marks = result.pack.annotations;
          // `12ra` says more than `12r`.
          marks.removeWhere(
            (a) =>
                a.start == token &&
                a.type == 'milestone' &&
                (a.data['witness'] ?? '') == book &&
                isPlaceWithin(n, a.data['n']!),
          );
          marks.add(
            Annotation('milestone', token, token, {
              'unit': leafUnit,
              'n': n,
              if (book.isNotEmpty) 'witness': book,
            }),
          );
        }
        places.clear();
        if (isHead) {
          result.pack.annotations.add(
            Annotation('head', first, result.pack.tokenCount, {'text': written}),
          );
        }
        return;
      }
      if (name == 'pb' || name == 'cb') {
        place(e);
        return;
      }
      for (final child in e.childElements) {
        walk(child);
      }
    }

    if (text.descendantElements.where((e) => e.localName == 'body').firstOrNull case final body?) {
      walk(body);
    } else {
      walk(text);
    }
  }
  return result;
}
