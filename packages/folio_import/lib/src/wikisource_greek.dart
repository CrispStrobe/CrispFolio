import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';
import 'wikisource.dart';

/// Reads the [pages] of a work of Greek Wikisource: a passage for each paragraph, verse or speech, without what
/// Wikisource has around the text. In plays, [speakerLayer] has at each word who says it.
void readGreek(
  List<WikisourcePage> pages,
  Map<int, ({String title, String text})> texts,
  ImportResult result,
) {
  final pack = result.pack, speakers = <String>[];
  final books = {for (final page in pages) texts[page.row]!.title.split('/').first};
  var names = const <String>[], chapter = 0;
  for (final (:row, :place, :absent, :twice) in pages) {
    final (:title, :text) = texts[row]!;
    final [book, ...path] = title.split('/');
    // The page of the whole book, above those of its parts.
    final isFront = books.length == 1 && path.isEmpty && pages.length > 1;
    final numbered = place.isNotEmpty && int.tryParse(place.last) != null;
    if (numbered) chapter++;
    final lines = _lines(text, title, result);
    if (isFront) names = _takeContents(lines, pages.length - 1, isPlay: _plays.contains(book));
    if (lines.indexWhere((line) => line.trim() == 'ΠΕΡΙΕΧΟΜΕΝΑ') case final at when at >= 0) {
      result.warn('line of a table of contents left out', lines.length - at);
      lines.removeRange(at, lines.length);
    }
    if (_startsWithContents.contains(book)) {
      final count = lines.indexWhere((line) => !_inContents.hasMatch(line) && line.isNotEmpty);
      result.warn('line of a table of contents left out', count);
      lines.removeRange(0, count);
    }
    final isPlay =
        !isFront && _plays.contains(book) && (path.isEmpty || !_remarks.contains(path.last));
    final isCast = path.isNotEmpty && path.last == 'Πρόσωπα';
    final paragraphs = book == 'Ιλιάδα (Πολυλάς)' || book.startsWith('Οδύσσεια')
        ? _verses(lines, absent, twice)
        : [
            for (final (i, line) in _joined(lines, title, isPlay, result).indexed)
              ('${i + 1}', line),
          ];
    if (paragraphs.isEmpty) continue;

    final heading = switch (path) {
      _ when books.length > 1 => title.replaceAll('/', ', '),
      [] => '',
      _ when numbered && chapter <= names.length => names[chapter - 1],
      // The text itself says `ACT ONE`.
      [final part]
          when _heading.hasMatch(paragraphs.first.$2) &&
              !paragraphs.first.$2.startsWith('ΣΚΗΝ') &&
              !part.startsWith('Κεφάλαιο') =>
        '',
      _ => path.last,
    };
    if (heading.isNotEmpty) {
      final at = pack.tokenCount;
      pack.annotations.add(Annotation('head', at, at, {'text': heading}));
    }
    var speaker = '';
    for (final (i, (n, line)) in paragraphs.indexed) {
      final first = pack.tokenCount;
      final isTitle =
          _titled.contains(book) &&
          line.length < 50 &&
          _title.hasMatch(line) &&
          i + 1 < paragraphs.length &&
          paragraphs[i + 1].$2.length > 100;
      final isHead =
          isTitle ||
          _heading.hasMatch(line) ||
          !isPlay && !isCast && !line.contains('(') && _isCapitals(line);
      final said = isPlay && !isHead ? _abbreviated.firstMatch(line)?.group(1) : null;
      final isName = isPlay && !isHead && said == null && _isCapitals(line);
      addPassage(pack, [...place, n].join('.'), line);
      if (isHead) pack.annotations.add(Annotation('head', first, pack.tokenCount));
      if (isHead) speaker = '';
      if (said ?? (isName ? line : null) case final name?) speaker = _nameOf(name);
      final before = isHead || isName || _direction.hasMatch(line)
          ? pack.tokenCount - first
          : said == null
          ? 0
          : wordPattern.allMatches(said).length;
      for (var i = first; i < pack.tokenCount; i++) {
        speakers.add(i < first + before ? '' : speaker);
      }
    }
  }
  if (speakers.any((name) => name.isNotEmpty)) pack.layer(speakerLayer, speakers);
}

/// The lines of a page; empty ones are between the paragraphs.
List<String> _lines(String text, String title, ImportResult result) {
  final book = title.split('/').first;
  void leaveOut(RegExp what, String warning, [String instead = '']) {
    final count = what.allMatches(text).length;
    if (count > 0) result.warn(warning, count);
    text = text.replaceAll(what, instead);
  }

  // `== ==` was the end of a line.
  text = text.replaceAll('\u00ad', '').replaceAll('\u00a0', ' ').replaceAll('== ==', ' ');
  leaveOut(_editorial, 'remark of today left out');
  text = text.replaceAll(_tags, '').replaceAll(_table, '').replaceAll('||', ' ');
  leaveOut(_noteNumber, 'number of a note left out');
  if (_numberedVerses.contains(book)) leaveOut(_verseNumber, 'number of a verse left out');
  final lines = [for (final line in text.split('\n')) line.trimRight()];
  final part = title.split('/').last;
  final ends = {..._categories, _plain(book), _plain(part), _plain(part).toUpperCase()};
  var below = 0;
  while (lines.isNotEmpty) {
    final last = lines.last.trim();
    if (last.isNotEmpty) {
      final isLeft =
          _categories.contains(last) ||
          _elsewhere.hasMatch(last) ||
          ends.contains(last) && last == _plain(last);
      if (!isLeft) break;
      below++;
    }
    lines.removeLast();
  }
  if (below > 0) result.warn('category or link to another language left out', below);
  while (lines.isNotEmpty && lines.first.trim().isEmpty) {
    lines.removeAt(0);
  }
  return lines;
}

/// Takes the table of contents out of the [lines] of the page of a book and returns the names of its chapters, if it has any.
List<String> _takeContents(List<String> lines, int parts, {required bool isPlay}) {
  if (isPlay) {
    lines.removeWhere((line) => _partName.hasMatch(line.trim()));
    return const [];
  }
  final names = <String>[];
  final at = lines.indexWhere((line) => line.trim() == 'Περιεχόμενα');
  var kept = at < 0 ? lines : lines.sublist(0, at);
  for (final line in at < 0 ? lines : lines.sublist(at)) {
    if (_chapterName.firstMatch(line.trim()) case final m?) names.add(m[1]!);
  }
  kept = [
    for (final line in kept)
      if (!_partName.hasMatch(line.trim()) && !_chapterName.hasMatch(line.trim())) line,
  ];
  // Names without numbers, after a preface.
  final last = lines.lastIndexWhere((line) => line.isEmpty) + 1;
  if (names.isEmpty && at < 0 && lines.length - last == parts) {
    names.addAll(lines.sublist(last).map((line) => line.trim()));
    kept = lines.sublist(0, last);
  }
  if (kept.every((line) => _isListed.contains(line.trim()))) kept = [];
  if (kept.length != lines.length) lines.replaceRange(0, lines.length, kept);
  return names;
}

/// The lines with the numbers of the verses that they render.
List<(String, String)> _verses(List<String> lines, Set<int> absent, Set<int> twice) {
  final out = <(String, String)>[];
  var n = 0, at = 0;
  for (final line in lines) {
    if (line.trim() case final verse when verse.isNotEmpty) {
      if (twice.contains(++at) && out.isNotEmpty) {
        out.last = (out.last.$1, '${out.last.$2} \u2003$verse');
        continue;
      }
      do {
        n++;
      } while (absent.contains(n));
      out.add(('$n', verse));
    }
  }
  return out;
}

/// The paragraphs: where the lines are those of a print, put together again.
List<String> _joined(List<String> lines, String title, bool isPlay, ImportResult result) {
  final [book, ...path] = title.split('/');
  final isVerse = _poems.contains(book) || isPlay && book != _bourgeois;
  final out = <String>[], widths = [for (final line in lines) line.length]..sort();
  final width = widths.isEmpty ? 0 : widths[widths.length * 9 ~/ 10];
  // Lines of a print go on with a small letter.
  var goingOn = 0;
  for (var i = 1; i < lines.length; i++) {
    if (lines[i - 1].length > 60 && _small.hasMatch(lines[i])) goingOn++;
  }
  final printed =
      !isVerse &&
      (goingOn > 8 || _printed.contains(book) || path.isNotEmpty && _remarks.contains(path.last));
  var notes = false, words = 0;
  for (final (i, line) in lines.indexed) {
    final now = line.trim(), before = i == 0 ? '' : lines[i - 1];
    if (now.isEmpty) continue;
    if (now.startsWith('ΣΗΜΕΙΩΣΕΙΣ')) notes = true;
    final last = before.trim();
    final splitWord =
        _splitWord.hasMatch(last) &&
        _small.hasMatch(now) &&
        (!last.endsWith(' -') || book == 'Ο Βασιλιάς Ανήλιαγος');
    final goesOn =
        last.isNotEmpty &&
        out.isNotEmpty &&
        !_heading.hasMatch(last) &&
        !_isCapitals(last) &&
        switch (book) {
          _ when notes || printed =>
            _small.hasMatch(now) ||
                !_newParagraph.hasMatch(now) &&
                    !(_stop.hasMatch(last) && before.length < width * 0.85),
          // A speech stands in from the margin, below the name.
          _bourgeois => line.startsWith(' ') && before.startsWith(' '),
          _ => splitWord || !isVerse && before.length > 60 && _small.hasMatch(now),
        };
    if (!goesOn) {
      out.add(now);
      continue;
    }
    final next = now.replaceFirst(_quoteAtLine, '');
    if (splitWord) {
      words++;
      out.last = out.last.replaceFirst(_splitWord, '') + next;
    } else {
      out.last = '${out.last} $next';
    }
  }
  if (words > 0) result.warn('word over two lines joined', words);
  return [
    for (final paragraph in out)
      if (paragraph.replaceAll('\t', ' \u2003').replaceAll(_spaces, ' ').trim() case final one
          when wordPattern.hasMatch(one))
        one,
  ];
}

String _nameOf(String line) =>
    line.replaceAll(_inBrackets, '').replaceAll(_spaces, ' ').replaceAll(_aroundName, '').trim();

/// Whether all letters are capitals, but for what stands in brackets.
bool _isCapitals(String line) {
  final letters = line.replaceAll(_inBrackets, '').replaceAll(_notLetters, '');
  return line.length < 120 && letters.length > 2 && letters == letters.toUpperCase();
}

/// As Wikisource writes a title for its categories.
String _plain(String title) {
  final out = StringBuffer();
  for (final char in title.split('')) {
    final at = _accented.indexOf(char);
    out.write(at < 0 ? char : _unaccented[at]);
  }
  return '$out';
}

const _accented = 'άέήίόύώΆΈΉΊΌΎΏ', _unaccented = 'αεηιουωΑΕΗΙΟΥΩ';

const _bourgeois = 'Ο αρχοντοχωριάτης';
const _plays = {
  ...{'Αγαμέμνων (μετάφραση Γρυπάρη)', 'Ευμενίδες (μετάφραση Γρυπάρη)'},
  ...{'Προμηθεύς Δεσμώτης (μετάφραση Ζερβού)', 'Αμλέτος', 'Μάκβεθ', 'Ρωμαίος και Ιουλιέτα'},
  ...{_bourgeois, 'Βαβυλωνία', 'Ο Βασιλιάς Ανήλιαγος'},
};
const _poems = {'Γεωργικά', 'Ο Φασουλής φιλόσοφος', 'Η φλογέρα του Βασιλιά'};

/// The pages beside a play that are not of it.
const _remarks = {
  ...{'Εισαγωγή', 'Μελέτη εις τον Αμλέτον', 'Σημειώσεις', 'Ο μύθος του Αμλέτου'},
  ...{'Αποσπάσματα κριτικών', 'Πρόσωπα'},
};
const _printed = {'Η Νέα Διαθήκη κατά το Βατικανό χειρόγραφο', 'Στρατός και άλλα'};

/// Parts in a table of contents that have no number.
const _isListed = {'', 'Προλεγόμενα', 'Σημείωμα του συγγραφέα'};

/// Where a line without a full stop before a long paragraph is a title.
const _titled = {'Φυλλάδες του Γεροδήμου', 'Τα άγρια και τα ήμερα του βουνού και του λόγγου'};
const _numberedVerses = {'Η φλογέρα του Βασιλιά'};
const _startsWithContents = {'Φθινόπωρο (Χατζόπουλος)', 'Το ταξίδι μου'};

final _tags = RegExp(
  r'</?(?:div|poem|ref|references|br|span|center|small|big|i|b|sup|sub)\b[^>\n]*>',
);

/// What somebody of today says about the edition.
final _editorial = RegExp(r'<ref>Στην έκδοση[^<]*</ref>');
final _table = RegExp(r'^(?:\{\||\|-|\|\}|\|)[ \t]*', multiLine: true);
final _noteNumber = RegExp(r'\{\{refN\|\d+\}\}');
final _verseNumber = RegExp(r'[ \t]+(?:\[\d+\]|\d+)[ \t]*$', multiLine: true);

const _categories = {
  ...{'Διηγήματα', 'Υποσελίδες', 'Μυθιστορήματα', 'Μεταφράσεις αρχαιοελληνικών κειμένων'},
  ...{
    'Μεταφράσεις',
    'Κείμενα',
    'Ιστορία',
    'Δοκίμια',
    'Ψυχολογία',
    'Φιλοσοφία',
    'Κωμωδίες',
    'Δράμα',
  },
  ...{'Αρχαία και Κλασική γραμματεία', 'Τραγωδίες', 'Νεοελληνικός διαφωτισμός', 'Οικονομία'},
  ...{'Προκηρύξεις', 'Συλλογές διηγημάτων', 'Ποίηση', 'Καινή Διαθήκη', 'Οδυσσεια', 'Ιλιαδα'},
};
final _elsewhere = RegExp(r'^[a-z]{2,3}:\S.*$');

final _chapterName = RegExp(r"^(?:Κεφάλαιο |Ραψωδία )?[Α-Ωα-ωA-Z]{1,5}['΄]?[.:] (\S.*)$");
final _partName = RegExp(r'^(?:--> )?(?:Πράξις|ΠΡΑΞΙΣ) \S+(?: και Σημειώσεις)?$|^/Σημειώσεις/');

/// `XXX`, `VI -`, and `B' Παρίσι`.
final _inContents = RegExp(
  r"^(?:[IVX]+(?: -)?|[Α-ΩA-Z]{1,2}' .{1,40}|Πρόλογος της δέφτερης έκδοσης|Δυο λόγια)$",
);

final _small = RegExp(r"^\s*[(«»'’]*\s*\p{Ll}", unicode: true);
final _stop = RegExp(r'[.;:!»…)·]$');
final _splitWord = RegExp(r'(?<=\p{L}) ?-$', unicode: true);
final _quoteAtLine = RegExp(r'^[»«] ?(?=\S)');
final _newParagraph = RegExp(r'^(?:[—―–-]|\(?\d+[.)]|\*)');
final _spaces = RegExp(r'[^\S\u2003]+');
final _inBrackets = RegExp(r'[(\[][^()\[\]]*[)\]]?');
final _notLetters = RegExp(r'\P{L}', unicode: true);
final _aroundName = RegExp(r'^[\s,.:;—-]+|[\s,.:;—-]+$');

/// `ΑΝΑΤ.` and the words after a tab.
final _abbreviated = RegExp('^([Α-ΩΆΈΉΊΌΎΏ .]{2,14}) \u2003');

final _title = RegExp(r'^[Α-ΩΆΈΉΊΌΎΏ].*[^.;!:,…·–—-]$');

/// What somebody does, not says.
final _direction = RegExp(r'^[(\[][^)\]]*[)\]]?\.?$');

/// `ACT ONE`, `CHAPTER TWO: …`, a number in Greek or Roman letters.
final _heading = RegExp(
  '^(?:(?:ΠΡΑΞ[ΙΕ]Σ|ΣΚΗΝ[ΗΉ]|ΚΕΦΑΛΑΙΟΝ?|ΜΕΡΟΣ|ΒΙΒΛΙΟΝ|ΠΡΟΛΟΓΟΣ|ΕΠΙΛΟΓΟΣ|ΥΠΟΘΕΣΙΣ|ΣΗΜΕΙΩΣΕΙΣ|ΣΗΜΕΙΩΣΗ|ΠΡΟΣΩΠΑ|ΕΙΣΑΓΩΓΗ|'
  'ΠΑΡΟΔΟΣ|(?:ΠΡΩΤΟ |ΔΕΥΤΕΡΟ |ΤΡΙΤΟ |ΤΕΤΑΡΤΟ )?ΣΤΑΣΙΜΟ|ΣΤΡΟΦΗ|ΑΝΤΙΣΤΡΟΦΗ|ΕΠΩΔΟΣ|ΕΞΟΔΟΣ|ΕΠΕΙΣΟΔΙΟ|ΚΟΜΜΟΣ|ΤΕΛΟΣ|Κεφάλαιο[νΝ]?|Πρόλογος|Επίλογος|Σημειώσεις)(?!\\p{Ll}).{0,110}|'
  "[Α-Ω]{1,3}[΄'’´]\\.?|[IVX]{1,6}\\.?|\\d{1,3}\\.?|[Α-Ω]{1,3}['’][.•] .{1,60})\$",
  unicode: true,
);
