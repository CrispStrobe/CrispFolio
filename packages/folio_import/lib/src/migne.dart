import 'dart:math';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';
import 'web_texts.dart' show TextPage;

/// Imports a work in the edition of Migne from the pages of Latin Wikisource.
///
/// The pages have no markup for books, chapters and paragraphs, only the words
/// that Migne printed: `LIBER PRIMUS.`, `CAPUT II.` and `12.`, often inside a
/// line. [division] names them from the largest to the smallest, separated by
/// commas: `LIBER,CAPUT,#`. `#` are numbers that count up, `%` Roman numbers at
/// the beginning of a line, `A|B` either of two words, `*` parts without a sign
/// of their own, in each of which the next smaller ones begin at 1 again. A word
/// with a minus (`-CAPUT`) gives headings but is not part of the reference,
/// since sermons and letters are cited by paragraph alone, and one with a
/// question mark (`?SERMO`) only is where there are such. The numbers of a word
/// with `^` (`^PSALMUS`) are right as they are, though they do not count up.
///
/// Commentaries on the Bible name its verses, `(Cap. II.--Vers. 3, 4.)`: `CAP`
/// are the chapters of the Bible and `@` the verses, with `^@` also `Vers. 3.` in small
/// letters at the beginning of a line. Where Migne has nothing
/// below the chapter, or numbers with long texts (`#,¶`), `¶` counts paragraphs,
/// long ones in parts, and `/` the lines of a poem. `=` are parts with only a heading of the wiki, `==…==`,
/// and `=#` those below them whose heading is only a number, `====3.====`, `===XI.===` or
/// `=== [03] ===`. `EPISTOLA|%` are letters among
/// which some have only the number before their title, `XVIII. EDICTUM`. `%CONCILIUM` are parts whose
/// number stands before this word at the beginning of a line: `XLVI CONCILIUM TOLETANUM`.
/// `~Vall.` are the page numbers of an earlier edition of this name within the
/// text, which become marks. `!grc` leaves out the paragraphs of a translation into
/// Greek, and `!from WORDS` everything from the last line that begins with these words: what a
/// later editor has added, or the whole text once more. `!again WORDS` ends each page before the
/// first such line that is not its beginning, where the pages go back to what others have too.
/// `!without WORDS` leaves out the part of the wiki whose heading begins like this: a letter to the
/// author, say. `!skip WORDS>WORDS` leaves out what stands between a line that begins with the
/// first words and the next one with the others: a list of chapters, or a preface of the editor.
/// `!heads A|B` makes headings for `=` of the lines in capitals that begin like this, such as the
/// years of a chronicle, and `!lines A|B` of those that begin like this in any letters, such as the
/// titles of hymns; the page of an old edition may stand before them. `!speakers` puts the name of
/// a speaker before the words, not above them.
///
/// The pages have lost most headings with the number `V` and `L`. `+CAPUT V:WORDS` puts one back
/// before the first place that has these words, and before the number of their paragraph.
///
/// The columns of Migne and their parts become marks, by which `42.819` and `42.819B` are found. [volume] is
/// their volume whatever the pages say, one of which is wrong. The part of a page
/// is the number of the largest division it holds.
ImportResult importMigne(
  List<TextPage> pages,
  PackInfo info, {
  required String division,
  String? volume,
}) {
  final levels = division.split(',');
  final added = levels.where((l) => l.startsWith('!from ')).firstOrNull?.substring(6);
  final end = added == null
      ? null
      : RegExp('^(?:\\d{2,3}\\.\\d{4}[A-D]?\\| *)?${RegExp.escape(added)}', multiLine: true);
  final reader = _Migne(
    ImportResult(PackBuilder(info)),
    [
      for (final l in levels)
        if (!l.startsWith(RegExp('[~!+]'))) l,
    ],
    volume,
    levels.where((l) => l.startsWith('~')).firstOrNull?.substring(1),
    withoutGreek: levels.contains('!grc'),
  );
  final lost = [
    for (final l in levels)
      if (l.startsWith('+'))
        if (l.substring(1).split(':') case [final heading, final words])
          (
            heading: heading,
            // Whatever signs stand between them: a comma would end the division here.
            before: RegExp(
              words.split(' ').map(RegExp.escape).join(r'[^\p{L}\p{N}]+'),
              unicode: true,
            ),
          ),
  ];
  final again = [
    for (final l in levels)
      if (l.startsWith('!again ')) RegExp('^${RegExp.escape(l.substring(7))}', multiLine: true),
  ];
  final without = [
    for (final l in levels)
      if (l.startsWith('!without '))
        RegExp('^=*${RegExp.escape(l.substring(9))}[^]*?(?=^==|(?![^]))', multiLine: true),
  ];
  final skipped = [
    for (final l in levels)
      if (l.startsWith('!skip '))
        if (l.substring(6).split('>') case [final first, final last])
          RegExp('^=*${RegExp.escape(first)}[^]*?(?=^=*${RegExp.escape(last)})', multiLine: true),
  ];
  final heads = [
    for (final l in levels)
      if (l.startsWith('!heads '))
        RegExp(
          '^:*(?:(?:\\d+|\\[[CLXVI]+\\]) )?(?=(?:${l.substring(7)})(?!\\p{L})[^\\p{Ll}\\n]*\$)',
          multiLine: true,
          unicode: true,
        )
      else if (l.startsWith('!lines '))
        RegExp(
          '^:*(?:(?:\\d+|\\[[CLXVI]+\\]) )?(?=(?:${l.substring(7)})(?!\\p{L}).{0,150}\$)',
          multiLine: true,
          unicode: true,
        ),
  ];
  for (final page in pages) {
    var text = page.text;
    for (final part in skipped) {
      text = text.replaceAll(part, '');
    }
    for (final head in heads) {
      text = text.replaceAll(head, '==');
    }
    if (levels.contains('!speakers')) {
      text = text.replaceAllMapped(_speaker, (m) => '${m[1]} ');
    }
    for (final part in without) {
      text = text.replaceFirst(part, '');
    }
    for (final words in again) {
      // The title above the text is not part of it.
      final at = text.indexOf(words, min(200, text.length));
      if (at >= 0) text = text.substring(0, at);
    }
    final from = end == null ? -1 : text.lastIndexOf(end);
    if (from >= 0) {
      text = text.substring(0, from).trimRight();
      // The title on a line of its own, where the whole page is given twice.
      final line = text.substring(text.lastIndexOf('\n') + 1);
      if (line.isNotEmpty && added!.startsWith('$line (')) {
        text = text.substring(0, text.length - line.length);
      }
    }
    lost.removeWhere((l) {
      final at = text.indexOf(l.before);
      if (at < 0) return false;
      final near = max(0, at - 80);
      final before = near + text.substring(near, at).indexOf(_beforeWords);
      text = '${text.substring(0, before)}\n\n${l.heading}.\n\n${text.substring(before)}';
      return true;
    });
    reader.read((part: page.part, text: text));
    if (from >= 0) break;
  }
  if (lost.isNotEmpty) reader.result.warn('place of a lost heading not found', lost.length);
  return reader.finish();
}

/// What belongs to the words that follow: the number of the paragraph and the columns.
final _beforeWords = RegExp(
  r'(?:^\W{0,3}\d{1,3}\.\s*)?(?:(?:\d{2,3}\.\d{4}[A-D]?\||\(\d{4}[A-D]?\)|«)\s*)*$(?![^])',
  multiLine: true,
);

typedef _Mark = ({int at, String type, Map<String, String> data});

class _Migne {
  _Migne(
    this.result,
    List<String> division,
    this._given,
    this._edition, {
    required this.withoutGreek,
  }) : words = [for (final d in division) d.startsWith(RegExp('[-?^]')) ? d.substring(1) : d],
       optional = [for (final d in division) d.startsWith('?')],
       _right = [for (final d in division) d.startsWith('^')],
       cited = [for (final d in division) !d.startsWith('-')],
       numbers = [for (final d in division) d == '*' ? 1 : 0];

  final ImportResult result;

  /// Whether the paragraphs in Greek are left out, which Migne prints beside the Latin.
  final bool withoutGreek;

  /// The divisions, whether each is part of the reference, and where we are.
  final List<String> words;
  final List<bool> cited, optional;

  /// Whether the numbers are never misprints.
  final List<bool> _right;
  final List<int> numbers;

  /// Numbers of `#` count on over chapters; they are [_shown] once one has come.
  bool _shown = false, _fresh = true;

  /// The volume that is given, or the last that a page named.
  final String? _given;
  String? _named;

  /// The earlier edition whose page numbers are in the text.
  final String? _edition;
  var _ref = '', _before = 0;
  final _text = StringBuffer();

  /// Whether the text is only a number so far, which came before the first word of a page.
  bool _stray = false;

  /// Whether the text ends with a space, or has not begun.
  var _open = true;
  var _marks = <_Mark>[];
  final _passages = <String, ({String text, List<_Mark> marks})>{};

  /// The references that the present page has given.
  final _onPage = <String>{};
  var _headings = 0;

  late final _signs = RegExp(
    [
      for (final (i, w) in words.indexed)
        if (w == '*' || w == '¶' || w == '/')
          // Matches nothing.
          '(?!)(?<n$i>)'
        else if (w == '=')
          // Where headings with only a number are smaller parts, not these.
          '^\\x01${words.contains('=#') ? r'(?!\s*\[?(?:\d+|[IVXLC]+)\]?\.?\s*$)' : ''}(?<n$i>)'
        else if (w == '=#')
          '^\\x01\\s*\\[?(?<n$i>\\d+|[IVXLC]+)\\]?\\.?\\s*\$'
        else if (w == '@')
          '\\((?:C(?:ap|AP)(?:ut|UT)?\\.? (?<c$i>[IVXLC]+)\\.?\\s*-*\\s*)?V(?:ers|ERS)\\.\\s+(?<n$i>\\d+)[^()]{0,40}\\.\\s?\\)'
              // `CAP. II.--VERS. 1, 2.` as a line, `VERS. 3:--` within one.
              '|(?:^(?:CAP\\. ?(?<d$i>[IVXLC]+)\\.\\s*--\\s*)?(?=VERS)'
              '|(?=VERS\\.\\s*\\d[^()\\n]{0,15}--)${_right[i] ? _verseLine : ''})'
              'V(?:ERS|ers)\\.\\s*(?<h$i>\\d+)\\.?(?:(?:,| et|-)\\s?\\d+)*[.:]?(?:\\s?--|(?=\\s))'
        else if (w == 'CAP' && !words.contains('@'))
          '\\((?:CAP|Cap)(?:UT|ut)?\\.? (?<n$i>[IVXLC]+|\\p{L}{4,})(?<h$i>)\\.?\\)\\.?'
        else if (w == 'CAP')
          '\\((?:CAP|Cap)\\. (?<n$i>[IVXLC]+)\\.?\\)(?=\\s*(?:\\(Cap|\$))|^(?:CAP|Cap)(?:UT|ut)?\\.? (?<h$i>[IVXLC]+|PRIMUM)\\.?[ \\t]*\$'
        else if (w == '#')
          '(?<=^|[\\s:—«"()|\\]-])(?<!\\d-)(?<n$i>\\d{1,3})\\.(?=\\s*\$|\\s*(?:\\(\\d{4}[A-D]?\\)|\\d{2,3}\\.\\d{4}[A-D]?\\||\\[|(?:\\d+a )?[«"“(—-]*\\s*(?!$_books)\\p{Lu}))'
        else if (w == '%')
          '(?:^[ :*]*|(?<=[.?!»)\\]]\\s)|(?<=^(?:\\(\\d{4}[A-D]?\\)\\s*)?)\\d{1,3} |(?<=^\\(\\d{4}[A-D]?\\)\\s*))(?:QUAEST(?:IO)?\\.? )?(?:[IVXLCD]+-)?(?<n$i>[IVXLCD]+)(?: ?\\[ ?[Aa]l(?:ias|\\.) [^\\]\\n]{1,40}\\]\\.|\\.(?=\\s|--))'
        else if (w.startsWith('%'))
          '^[ :*]*(?:\\d+ )?(?:CAP\\. )?(?<n$i>[IVXLCD]+)\\.?\\s+(?=(?:${w.substring(1)})(?!\\p{L}))'
        else
          // With the mark of a heading of the wiki, `== LIBER II ==`, which else is left behind.
          '(?:\\x01[ \\t]*)?(?:(?<!\\p{L})(?:${w.replaceFirst('|%', '')})${w.startsWith('CAPUT') || w.endsWith('EPIST') ? '\\.?' : ''}\\s+(?:ALTERUM\\s+)?:?'
              '${w.endsWith('|%') ? r'|^(?:\d+ )?(?=[IVXLC]+\.?\s+(?:DE |\p{Lu}{4}))' : ''})(?<n$i>[IVXLC]+(?!\\p{L})|\\d+(?=\\.)|\\p{Lu}{4,}(?:\\s+(?:ET\\s+)?\\p{Lu}{4,})?(?!\\p{L}))',
    ].join('|'),
    unicode: true,
    multiLine: true,
  );

  /// `Vers. 3.` at the beginning of a line, perhaps after the column of Migne.
  static const _verseLine = r'|(?<=^(?:\d{2,3}\.\d{4}[A-D]?\|\s*)*)(?=V(?:ERS|ers)\.)';

  void read(TextPage page) {
    // A page may begin with the end of the last once more.
    _flush();
    _ref = '';
    _onPage.clear();
    final plain = _plain(
      withoutGreek ? _latinOf(page.text) : page.text,
      headings: words.contains('=') || words.contains('=#'),
      titled: words.first != '¶',
    );
    final (text, begin) = _withoutContents(words.contains('%') ? _withPoints(plain) : plain);
    if (_edition != null) _pages = _pageNumbers(text);
    _named = _volumeOf.firstMatch(page.text)?[1] ?? _named;
    if (page.part case final part?) {
      numbers.fillRange(0, numbers.length, 0);
      _enter(0, int.parse(part));
    }
    var given = page.part != null;

    var from = 0, level = -1;
    var heading = '';
    final signs = [
      for (final m in _signs.allMatches(text))
        if (m.start >= begin) (m, _levelOf(m), _numberIn(m, _levelOf(m))),
    ];
    for (final (i, (m, next, number)) in signs.indexed) {
      final n = words[next] == '=' || _isMisprint(signs, i, text) ? numbers[next] + 1 : number;
      // Verse 5 after verse 26, and the next heading leaves out a chapter: that one begins here.
      final unnamed =
          words[next] == '@' &&
          _right[next] &&
          next > 0 &&
          n! < numbers[next] &&
          (signs.skip(i + 1).where((s) => s.$2 == next - 1).firstOrNull?.$3 ?? 0) >
              numbers[next - 1] + 1;
      if (!unnamed &&
          !_accepts(next, n, m, text, _isNumber(next) ? _sectionEnd(signs, i, text) : 0)) {
        continue;
      }
      _add(text.substring(from, m.start), heading, deeper: next > level);
      from = m.end;
      if (unnamed) {
        _enter(next - 1, numbers[next - 1] + 1);
        result.warn('chapter without a heading');
      }
      if (words[next] == '@') {
        final chapter = m.namedGroup('c$next') ?? m.namedGroup('d$next');
        if (chapter != null && next > 0) _enter(next - 1, _roman(chapter));
        _inPreface = false;
        // `(Vers. 3, 4.)` stays, since the reference has only the first.
        if (!RegExp(r'\.\s*\d+[.:]?\s*(?:\)|--)?$').hasMatch(m[0]!)) from = m.start;
      }
      final after = _isNumber(next)
          ? null
          : signs.skip(i + 1).where((s) => s.$2 == next && s.$3 != null).firstOrNull;
      // The first heading has the number of the page, however it is printed.
      _enter(next, next == 0 && given && n != null ? numbers[0] : n, after?.$3);
      // Migne may leave out the first number of a book.
      final below = next + 1;
      if (!_isNumber(next) && below == words.indexOf('#') && words.last == '¶') {
        if (signs.skip(i + 1).firstOrNull case (_, final l, 2) when l == below) _enter(below, 1);
      }
      if (!_isNumber(next)) _keepNumber(signs, i);
      if (next == 0) given = false;
      level = next;
      heading = _isNumber(next) || _isBible(next)
          ? ''
          : words[next].startsWith('%')
          ? m[0]!.replaceAll(RegExp(r'^[ :*]*(?:\d+ )?|[.\s]+$'), '')
          : m[0]!.replaceAll(_space, ' ').replaceAll(':', '');
    }
    _add(text.substring(from), heading, deeper: false);
  }

  /// Letters whose number has lost its point: `XVIII Privilegium`, where 17 and 19 have theirs.
  static String _withPoints(String text) {
    final all = _numbered.allMatches(text).toList();
    final numbers = [for (final m in all) _roman(m[1]!)];
    final lost = [
      for (var i = 0; i < all.length; i++)
        if (all[i][2]!.isEmpty && all[i][1]!.length > 1)
          if ((i > 0 && numbers[i - 1] == numbers[i]! - 1 ? 1 : 0) +
                  (i + 1 < all.length && numbers[i + 1] == numbers[i]! + 1 ? 1 : 0) >
              (i == 0 || i + 1 == all.length ? 0 : 1))
            all[i].start + all[i][0]!.length,
    ];
    for (final at in lost.reversed) {
      text = text.replaceRange(at, at, '.');
    }
    return text;
  }

  static final _numbered = RegExp(
    r'(?:^:?|(?<=^:?\(Anno \d+\.\) ?))([IVXLCD]+)(\.?)(?= +[\p{Lu}(«])',
    multiLine: true,
    unicode: true,
  );

  /// Roman numbers may also be in a list of what the work contains. Without
  /// that list, or, if it is part of a preface, with the place where the numbers
  /// begin in earnest.
  (String, int) _withoutContents(String text) {
    final level = words.indexOf('%');
    final ones = level < 0
        ? const <int>[]
        : [for (final m in RegExp(r'^:?I\.(?:\s|--)', multiLine: true).allMatches(text)) m.start];
    if (ones.isEmpty) return (text, 0);
    // Numbers that are right as they are may have a list within one of the parts.
    if (level == 0) return (text, _right.first ? 0 : ones.last);
    text = _withoutLists(text, RegExp('^=*(?:${words[level - 1]})\\s', multiLine: true));
    final parent = text.indexOf(RegExp('^(?:${words[level - 1]})\\s', multiLine: true));
    if (ones.first >= parent) return (text, 0);
    // A letter before the first book may be divided too, but not into single lines.
    final list = text.substring(ones.first, parent);
    final items = RegExp(r'^[IVXLC]+\.\s', multiLine: true).allMatches(list).length;
    if (list.split(_space).length > 60 * items) return (text, 0);
    return (text.replaceRange(ones.first, parent, ''), 0);
  }

  /// Without the list of its chapters that may stand at the beginning of each [book].
  static String _withoutLists(String text, RegExp book) {
    final begins = [for (final m in book.allMatches(text)) m.end, text.length];
    final kept = StringBuffer(text.substring(0, begins.first));
    for (var i = 0; i + 1 < begins.length; i++) {
      final part = text.substring(begins[i], begins[i + 1]);
      final items = _items.allMatches(part).toList();
      final numbers = [for (final m in items) _roman(m[1]!) ?? 0];
      // The chapters begin where the numbers do so for the last time.
      final first = [
        for (var k = 3; k < items.length; k++)
          if (numbers[k] <= 2 && numbers[k] < numbers[k - 1]) k,
      ].lastOrNull;
      final end = first == null ? -1 : part.indexOf('\n', items[first - 1].end);
      final list = end < 0 ? '' : part.substring(items.first.start, end);
      if (end < 0 || list.split(_space).length > 30 * first!) {
        kept.write(part);
        continue;
      }
      kept.write(part.substring(0, items.first.start));
      // The first may have lost its number.
      if (numbers[first] == 2) kept.write('\n\nI.\n');
      kept.write(part.substring(end));
    }
    return '$kept';
  }

  static final _items = RegExp(
    r'^(?:\(\d{4}[A-D]?\)[ \t]*)?(?:\d{1,3} )?([IVXLC]+)\.\s',
    multiLine: true,
  );

  bool _isNumber(int level) => level >= 0 && (words[level] == '#' || words[level] == '%');

  /// A chapter may begin within a paragraph, whose number counts on: *De Trinitate* 5.4.6 and
  /// 5.5.6. If the next number leaves one out, it is that of the beginning of this chapter.
  /// Not in Ambrose and Jerome, of whom we have the pages of an earlier edition: before the first
  /// number of a chapter they have the editor's summary.
  void _keepNumber(List<(RegExpMatch, int, int?)> signs, int i) {
    final level = signs[i].$2, count = words.length - 1;
    if (words[count] != '#' || _edition != null || !cited[level] || numbers[count] == 0) return;
    final here = signs.skip(i + 1).takeWhile((s) => s.$2 >= level);
    final next = here.where((s) => s.$2 == count).firstOrNull?.$3 ?? 0;
    final due = numbers[count] + 1;
    if (next == due) {
      _shown = true;
    } else if (next == due + 1 && !here.takeWhile((s) => s.$2 == count).any((s) => s.$3 == due)) {
      numbers[count] = due;
      _shown = true;
    }
  }

  /// Whether a Roman number at the beginning of a line is another than the one due, but the
  /// next goes on as if it were that one: `XXI`, `XII`, `XXIII`.
  bool _isMisprint(List<(RegExpMatch, int, int?)> signs, int i, String text) {
    final (m, level, n) = signs[i];
    if (words[level] != '%' || n == null || !_begins(m, text)) return false;
    final last = numbers[level];
    if (last == 0 || n == last + 1) return false;
    final next = signs
        .skip(i + 1)
        .takeWhile((s) => s.$2 >= level)
        .where((s) => s.$2 == level && _begins(s.$1, text))
        .firstOrNull;
    return next?.$3 == last + 2;
  }

  static bool _begins(RegExpMatch m, String text) =>
      m.start == 0 || text[m.start - 1] == '\n' || text[m.start - 1] == ':';

  /// Whether we are in the preface to a book, before its first verse.
  bool _inPreface = false;

  /// The wrong number of the last heading, which may be given a second time.
  int? _misprint;

  /// Chapters that divide a book of which the paragraphs are counted.
  bool _isCaput(int level) => words[level].startsWith('CAPUT');

  bool _isBible(int level) => words[level] == '@' || words[level] == 'CAP';

  /// The page numbers among the numbers in [text]: the longest row that counts up, and other long
  /// ones, as a page of the wiki may have a part twice.
  Set<String> _pageNumbers(String text) {
    final all = [for (final m in _page.allMatches(text)) (m[1]!, int.parse(m[1]!))];
    final found = <String>{};
    for (var least = 3; ; least = 15) {
      final row = _longestRow(all);
      if (row.length < least) return found;
      for (final i in row) {
        found.add(all.removeAt(i).$1);
      }
    }
  }

  /// The places of the numbers in the longest row that counts up, the last one first.
  static List<int> _longestRow(List<(String, int)> all) {
    final length = List.filled(all.length, 1), before = List.filled(all.length, -1);
    final ends = <int, int>{};
    var last = -1;
    for (final (i, (_, n)) in all.indexed) {
      for (var d = 1; d <= 8; d++) {
        final j = ends[n - d];
        if (j != null && length[j] >= length[i]) {
          length[i] = length[j] + 1;
          before[i] = j;
        }
      }
      if (length[i] >= length[ends[n] ?? i]) ends[n] = i;
      if (last < 0 || length[i] > length[last]) last = i;
    }
    return [for (; last >= 0; last = before[last]) last];
  }

  Set<String>? _pages;

  String _withoutPages(String s) =>
      _pages == null ? s : s.replaceAllMapped(_page, (m) => _pages!.contains(m[1]) ? '' : m[0]!);

  /// The letters within a column (`0307A`, `0307B`) are not marked.
  String? _lastColumn;

  /// The letter of the last part of a column.
  String _lastPart = 'A';

  int _levelOf(RegExpMatch m) => [
    for (var i = 0; i < words.length; i++) i,
  ].firstWhere((i) => m.namedGroup('n$i') != null || _isBible(i) && m.namedGroup('h$i') != null);

  int? _numberIn(RegExpMatch m, int level) {
    final s = m.namedGroup('n$level') ?? m.namedGroup('h$level')!;
    return int.tryParse(s) ?? _roman(s) ?? latinOrdinal(s);
  }

  /// Where the numbers after the sign [i] may begin again, at most 20,000 letters on.
  int _sectionEnd(List<(RegExpMatch, int, int?)> signs, int i, String text) {
    final far = (signs[i].$1.end + 20000).clamp(0, text.length);
    for (final (m, level, _) in signs.skip(i + 1).takeWhile((s) => s.$1.start < far)) {
      if (!_isNumber(level) && cited[level] && !_isCaput(level)) return m.start;
    }
    return far;
  }

  /// Whether a sign counts on, or is part of the text: a year, a verse, the
  /// sermon to the people (`SERMO AD POPULUM`).
  bool _accepts(int level, int? n, RegExpMatch m, String text, int sectionEnd) {
    if (n == null) return false;
    // A verse before the last is quoted from elsewhere.
    if (words[level] == '@') {
      return m.namedGroup('c$level') != null ||
          m.namedGroup('d$level') != null ||
          n >= numbers[level];
    }
    if (words[level] == 'CAP') return n == numbers[level] + 1 || words.contains('@');
    if (!_isNumber(level)) return true;
    final last = numbers[level];
    if (n == last + 1 || n == 1 && _fresh && words[level] == '#') return true;
    // A whole page of letters may be missing.
    if (n <= last || n > last + (_right[level] ? 75 : 15)) return false;
    // Some are missing or misprinted. But if the one that is due still comes,
    // this is another number.
    final due = RegExp('(?:^|[\\s:—-])${last + 1}\\.\\s', multiLine: true);
    final begins = _begins(m, text);
    if (words[level] == '%') {
      return begins ||
          n == last + 2 && _afterWord(m, text) && !_comes(last + 1, text.substring(m.end));
    }
    return (_fresh || begins || n <= last + 3) && !due.hasMatch(text.substring(m.end, sectionEnd));
  }

  /// Whether a sentence ends before the number: `plena. XL.`, not `Psal. XL.`
  static bool _afterWord(RegExpMatch m, String text) => RegExp(
    r'(?:\p{Ll}{5,}[.?!»)]+|\])\s$',
    unicode: true,
  ).hasMatch(text.substring(max(0, m.start - 20), m.start));

  static bool _comes(int n, String text) => RegExp(
    r'(?:^:?|[.?!»)\]]\s)([IVXLCD]+)\.\s',
    multiLine: true,
  ).allMatches(text).any((m) => _roman(m[1]!) == n);

  /// Goes to the division [n] of a [level], where the [next] such heading has a
  /// number too.
  void _enter(int level, int? n, [int? next]) {
    final last = numbers[level];
    if (_isNumber(level)) {
      if (words[level] == '%') {
        numbers.fillRange(level + 1, numbers.length, 0);
        _shown = false;
        _fresh = true;
      }
      if (n! > last + 1) result.warn('number missing before a paragraph', n - last - 1);
      numbers[level] = n;
      if (words[level] == '#') {
        _shown = true;
        _fresh = false;
        if (words.last == '¶') numbers.last = 0;
      }
      return;
    }
    if (words[level] == '@') {
      numbers[level] = n!;
      return;
    }
    _fresh = true;
    // The same again is a second heading, such as `IN PSALMUM ALTERUM IX`. But `LXV`, `LXV`,
    // `LXVII` are three psalms.
    if (last > 0 && n == last && next == last + 2 && n != _misprint && !_right[level]) {
      n = last + 1;
      result.warn('heading numbered by its place');
    }
    if (last > 0 && (n == last || n == _misprint)) return;
    final again = n == 1 && last > 1 && level > 0 && words[level - 1] == '*';
    if (again) numbers[level - 1]++;
    // The headings may be right to leave some out or to begin again, if they go on
    // from there. `XXVIII` before `VIII` is not.
    final early = !_right[level] && !again && next != null && next < n! && next > last + 1;
    // A book may begin with an earlier chapter of the Bible than the last ended with.
    final starts = _inPreface && words[level] == 'CAP';
    final misprinted =
        !starts &&
        !_right[level] &&
        (early || !again && next != n! + 1 && (n < last || last > 0 && n > last + 20));
    _misprint = misprinted ? n : null;
    if (misprinted) result.warn('heading numbered by its place');
    numbers[level] = early
        ? next - 1
        : misprinted
        ? last + 1
        : n!;
    _inPreface = words.contains('@') && !_isBible(level);
    for (var i = level + 1; i < numbers.length; i++) {
      // A chapter of the Bible may go on in the next book of the commentary.
      if (words[i] == 'CAP') continue;
      // Paragraphs count on from chapter to chapter, but not from book to book.
      if (!_isNumber(i) || !_isCaput(level)) numbers[i] = 0;
    }
    if (cited[level]) _shown = false;
  }

  String get _reference {
    final parts = <int>[
      for (var i = 0; i < words.length; i++)
        if (cited[i] &&
            !(_inPreface && _isBible(i)) &&
            (words[i] == '#' ? _shown : numbers[i] > 0 || !optional[i]))
          numbers[i],
    ];
    while (parts.isNotEmpty && parts.last == 0) {
      parts.removeLast();
    }
    return parts.isEmpty ? '0' : parts.join('.');
  }

  /// The [text] after a sign. After the word for a division it begins with the
  /// heading, if that has a line of its own or paragraphs follow it.
  void _add(String text, String heading, {required bool deeper}) {
    var body = text.replaceFirst(_dashes, ' ');
    if (heading.isNotEmpty) {
      final counts = words.last == '¶' || words.last == '/';
      final trimmed = text.replaceFirst(RegExp(r'^[\s.,;:=—-]+'), '');
      // Lines and paragraphs that count begin after the heading's own line.
      final end = counts && text.startsWith(RegExp(r'[ \t.,;:=—-]*\n')) ? 0 : trimmed.indexOf('\n');
      final line = end < 0 ? trimmed : trimmed.substring(0, end);
      final rest = end < 0 ? '' : trimmed.substring(end).trim();
      final short = line.split(_space).length <= 80;
      // All of it, if paragraphs follow: `ENARRATIO. SERMO AD PLEBEM.`
      final all = !counts && deeper && short && rest.split(_space).length <= 12;
      final own =
          all ||
          short &&
              line.trim().isNotEmpty &&
              (rest.isNotEmpty || counts && deeper) &&
              !text.trimLeft().startsWith('--');
      final title = all
          ? trimmed
          : own
          ? line
          : '';
      body = all
          ? ''
          : own
          ? rest
          : trimmed;
      _begin(_reference);
      _marks.add((
        at: _text.length,
        type: 'head',
        data: {
          'text':
              [
                    if (heading != '\x01') heading.replaceFirst(RegExp('^\x01[ \\t]*'), ''),
                    _withoutPages(title).replaceAll(_column, '').replaceAll('\x01', ''),
                  ]
                  .join(title.isEmpty ? '' : '. ')
                  .replaceAll('==', '')
                  .replaceAll(_space, ' ')
                  .trim()
                  .replaceFirstMapped(RegExp(r'^\[0*(\d+)\]$'), (m) => m[1]!),
        },
      ));
      _headings++;
      for (final m in _column.allMatches(title)) {
        _markColumn(m);
      }
    }
    if (body.trim().isEmpty) return;
    final counted = words.last == '¶'
        ? RegExp(r'\n\s*\n')
        : words.last == '/'
        ? '\n'
        : null;
    if (counted != null && (words.length == 1 || numbers.any((n) => n > 0))) {
      for (final p
          in words.last == '¶' ? body.split(counted).expand(_inParts) : body.split(counted)) {
        if (p.replaceAll(_column, '').contains(_letter)) {
          numbers.last++;
          _begin(_reference);
        }
        _write(p);
      }
      return;
    }
    if (_reference != '0') {
      _begin(_reference);
      _write(body);
      return;
    }
    // Before the first division, one passage for each paragraph.
    for (final p in body.split(RegExp(r'\n\s*\n'))) {
      if (p.replaceAll(_column, '').trim().isEmpty) {
        _write(p);
        continue;
      }
      // A whole book may be printed as one.
      for (final part in p.split(_space).length > 1500 ? _inParts(p) : [p]) {
        _begin('0.${++_before}');
        _write(part);
      }
    }
  }

  /// A paragraph of more than 500 words, in parts of at least 200 whole sentences'
  /// words, so that each can be read, found and cited.
  Iterable<String> _inParts(String paragraph) sync* {
    if (paragraph.split(_space).length <= 500) {
      yield paragraph;
      return;
    }
    var from = 0, words = 0, at = 0;
    for (final m in _sentence.allMatches(paragraph)) {
      words += paragraph.substring(at, m.end).trim().split(_space).length;
      at = m.end;
      if (words < 200 || paragraph.substring(at).split(_space).length < 100) continue;
      yield paragraph.substring(from, at);
      from = at;
      words = 0;
    }
    yield paragraph.substring(from);
  }

  void _write(String s) {
    var from = 0;
    for (final m in _column.allMatches(s)) {
      _append(s.substring(from, m.start));
      _markColumn(m);
      from = m.end;
    }
    _append(s.substring(from));
  }

  void _append(String s) {
    final pages = _pages;
    if (pages == null) return _put(s);
    var from = 0;
    for (final m in _page.allMatches(s)) {
      if (!pages.contains(m[1])) continue;
      _put(s.substring(from, m.start));
      _marks.add((at: _text.length, type: 'milestone', data: {'unit': _edition!, 'n': m[1]!}));
      from = m.end;
    }
    _put(s.substring(from));
  }

  void _put(String s) {
    // The mark of a heading of the wiki that is no division is not text.
    final text = s.replaceAll('\x01', '').replaceAll(_space, ' ');
    final added = _open ? text.trimLeft() : text;
    if (added.isEmpty) return;
    _text.write(added);
    _open = added.endsWith(' ');
  }

  void _markColumn(RegExpMatch m) {
    final volume = _given ?? m[1] ?? _named, column = int.parse(m[2] ?? m[3] ?? m[4]!);
    if (volume == null) return;
    final whole = '$volume.$column', letter = _part.firstMatch(m[0]!)?[1] ?? 'A';
    for (final n in [
      if (whole != _lastColumn) whole,
      // The first letter stands where the column begins.
      if ((whole, letter) != (_lastColumn, _lastPart) && letter != 'A') '$whole$letter',
    ]) {
      _marks.add((at: _text.length, type: 'milestone', data: {'unit': 'PL', 'n': n}));
    }
    _lastColumn = whole;
    _lastPart = letter;
  }

  void _begin(String ref) {
    if (ref == _ref) return;
    _flush();
    _ref = ref;
  }

  void _flush() {
    final text = '$_text'.trimRight();
    // Headings and columns without text of their own belong to what follows.
    if (text.isEmpty) return;
    // Nor does a number before the first word of a page.
    if ((_ref.isEmpty || _stray) && !text.contains(_letter)) {
      _stray = true;
      return;
    }
    _stray = false;
    var ref = _ref;
    // Pages may overlap, and then the later one has the whole passage. On one page a second
    // explanation of the same verse may begin alike.
    bool overlaps(String ref) {
      final other = _passages[ref]!.text;
      if (other == text) return true;
      final least = _onPage.contains(ref) ? min(text.length, other.length) ~/ 2 : 30;
      return text.length > 30 && other.startsWith(text.substring(0, max(30, least)));
    }

    for (var i = 2; _passages.containsKey(ref) && !overlaps(ref); i++) {
      ref = '$_ref/$i';
    }
    if (ref != _ref) result.warn('place given twice');
    if (_passages.containsKey(ref)) result.warn('passage on two pages');
    _passages[ref] = (text: text, marks: _marks);
    _onPage.add(ref);
    _marks = [];
    _text.clear();
    _open = true;
  }

  ImportResult finish() {
    _flush();
    final pack = result.pack;
    // The pages of a work may follow another order than its numbers.
    // One of them may begin with a part of another, whose passages may then not be divided.
    final long = <String, String>{}, short = <(String, String)>{};
    var again = false, before = '';
    bool isNew(String text) {
      // A short one may well be there twice, but not after the same long one.
      if (text.length < 300) {
        final known = !short.add((before, text));
        return !(known && again);
      }
      before = text;
      for (var rest = text; rest.isNotEmpty;) {
        final known = rest.length < 100 ? null : long[rest.substring(0, 100)];
        if (known == null || !rest.startsWith(known)) {
          long[text.substring(0, 100)] = text;
          again = false;
          return true;
        }
        rest = rest.substring(known.length).trimLeft();
      }
      again = true;
      return false;
    }

    final passages = [
      for (final p in _passages.entries)
        if (isNew(p.value.text)) p,
    ];
    for (var i = passages.length; i < _passages.length; i++) {
      result.warn('passage given twice');
    }
    final leading = <int>[];
    for (final p in passages) {
      final n = int.parse(p.key.split(RegExp('[./]')).first);
      // The preface to a later book stays before it.
      leading.add(n == 0 && leading.isNotEmpty ? leading.last : n);
    }
    final order = [for (var i = 0; i < passages.length; i++) i]
      ..sort((a, b) => leading[a] != leading[b] ? leading[a] - leading[b] : a - b);
    for (final i in order) {
      final MapEntry(key: ref, value: (:text, :marks)) = passages[i];
      final first = pack.tokenCount;
      final at = addPassage(
        pack,
        ref,
        text,
        marks: [for (final m in marks) m.at > text.length ? text.length : m.at],
      );
      for (final (i, m) in marks.indexed) {
        final token = at[i] < first ? first : at[i];
        pack.annotations.add(Annotation(m.type, token, token, m.data));
      }
    }
    if (_headings == 0 && words.any((w) => w != '#' && w != '%')) {
      result.warn('no headings found');
    }
    return result;
  }
}

final _space = RegExp(r'\s+');
final _dashes = RegExp(r'^[\s—-]+');

/// `42.0819|`, `p. 0819|`, `(0819)` or `[819A]`, where a column begins.
final _column = RegExp(
  r'(\d{2,3})\.(\d{4}|\d{3}(?=[A-D]\|))[A-D]?\|?|p\. (\d{4})[A-D]?\||[(\[](\d{4}|(?<=\[)\d{3}(?=[A-D]\]))[A-D]?[)\]]',
);

/// The letter of a part of a column: `42.0819B|`.
final _part = RegExp(r'\d([A-D])');

/// The end of a sentence, not of an abbreviation as in `(Galat. II)`.
final _sentence = RegExp(
  r'\p{Ll}{4,}[.?!]\s+(?=(?:\(\d{4}[A-D]?\)\s*)?(?![IVXLC]+\b)\p{Lu})',
  unicode: true,
);
final _letter = RegExp(r'\p{L}', unicode: true);

/// A number by itself, which may be that of a page, but not a verse (`Psal. XXXVIII, 2 et seq.`)
/// or a year.
final _page = RegExp(
  r'(?<=^|\s)(?<!Vers\.\s|Cap\.\s|Ibid\.\s|\banno\s|\d,?\svel\s)(\d{1,4})(?:-\d{1,4})?'
  r'(?!(?<=[IVXLC],\s\d+)\s*(?:et\b|ac\b|seq|usque|\)))(?=\s+(?:[^\s\d]|\d{1,3}\.\s)|\s*$)',
  multiLine: true,
);

/// Books of the Bible, before which a number is not that of a paragraph: `1. Cor.`
const _books = r'(?:Cor|Tim|Thess?|Reg|Petr?|Joann?|Par|Paral|Mach|Esdr?|Sam)\b';
final _division = RegExp(r'^=+\s*(?:Caput|Liber)\s+\p{L}+', multiLine: true, unicode: true);
final _title = RegExp(r'\|\s*OperaeTitulus *=([^|\n}]*)');
final _volumeOf = RegExp(r'Patrologia Latina/(\d+)');

final _greek = RegExp(r'\p{Script=Greek}', unicode: true);

/// A line with only the name of who speaks.
final _speaker = RegExp(
  r'^(\p{Lu}[\p{Lu} ,]{2,40}\.)[ \t]*\n\s*(?=[^=\s])',
  multiLine: true,
  unicode: true,
);

/// The paragraphs that are not in Greek.
String _latinOf(String text) => text
    .split('\n')
    .where((l) => _greek.allMatches(l).length * 2 <= _letter.allMatches(l).length)
    .join('\n');

/// The text of a page without the markup of the wiki and what it adds.
/// The [headings] of the wiki begin with a sign of their own if they are asked for.
/// A text not [titled] is without the title that stands once more before it, which would
/// count as a paragraph.
String _plain(String source, {bool headings = false, bool titled = true}) {
  // U+FFFD is what is left of a character that was lost; the words around it are whole.
  var text = source
      .replaceAll(RegExp('[\r\uFFFD]'), '')
      .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');
  final title = _title.firstMatch(text)?[1]!.trim() ?? '';
  for (var before = ''; before != text;) {
    before = text;
    text = text.replaceAll(RegExp(r'\{\{(?:[^{}]|\{(?!\{)|\}(?!\}))*\}\}'), '');
  }
  if (!titled && title.isNotEmpty) {
    text = text.replaceFirst(RegExp('^${RegExp.escape(title)}\\s*\\n', multiLine: true), '');
  }
  // The note on the file may stand in one line with the first heading.
  text = text.replaceAll(
    RegExp(
      r'^[^\n]*Corpus Corporum project[^\n]* orthography latin +(?=[A-Z]{5})',
      multiLine: true,
    ),
    '',
  );
  // The title once more, before and after a line that names the edition.
  text = text.replaceFirstMapped(
    RegExp(
      r"^([^\n:]{5,80})\n+\1 \([^\n]*, J\. P\. Migne\n(?:\d{2,3}\.\d{4}[A-D]?\n)?\s*(?=\1\n)",
      multiLine: true,
    ),
    (_) => '',
  );
  // A Greek iota as a Roman number: `Liber Ι`.
  text = text.replaceAllMapped(RegExp(r'^(=+ *Liber )Ι(?=\.)', multiLine: true), (m) => '${m[1]}I');
  // So many asterisks refer to notes that the page does not have. A few may be those of Origen.
  final stars = RegExp(r'(?<=[\p{L},]) \*(?= \p{L})', unicode: true);
  if (stars.allMatches(text).length > 100) text = text.replaceAll(stars, '');
  // An editor's note to the title may stand after the end.
  final note = text.lastIndexOf(RegExp(r'^1 MONITUM ', multiLine: true));
  if (note > text.length ~/ 2) text = text.substring(0, note);
  return text
      .replaceAll(RegExp(r'\[\[Categoria:[^\]]*\]\]', caseSensitive: false), '')
      .replaceAll(_added, '')
      // At the end of a page often cut off: `(no app`, or even `(n`.
      .replaceAll(RegExp(r'\(no ap(?:paratus\)|[a-z]*\s*$)|\n\(no?\s*$'), '')
      // A link to another version of the work.
      .replaceAll(RegExp(r"^''\(cf\. [^\n]*\]\)''$", multiLine: true), '')
      // A column of Migne named with its volume: `(PL 74 0015A)`.
      .replaceAllMapped(RegExp(r'\(PL \d{1,3} (\d{4}[A-D]?)\)'), (m) => '(${m[1]})')
      .replaceAll(RegExp(r'\[https?:[^\]\n]*\]'), '')
      .replaceAllMapped(RegExp(r'\[\[(?:[^\]|]*\|)?([^\]]*)\]\]'), (m) => m[1]!)
      .replaceAll(RegExp(r'</?[A-Za-z][^<>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAllMapped(
        RegExp(r'^:?(\( ?Anno \d+\.\))(?=[IVXLCD]+\b)', multiLine: true),
        (m) => '${m[1]} ',
      )
      // `===Caput primum.===` is `CAPUT PRIMUM.`
      .replaceAllMapped(_division, (m) => m[0]!.toUpperCase())
      .replaceAll(RegExp('__[A-Z]+__'), '')
      .replaceAll(RegExp(r"''+"), '')
      .replaceAll(RegExp(r'^=+[ \t]*(?:\d+|[IVX]+|a)?[ \t]*=+[ \t]*$', multiLine: true), '')
      .replaceAllMapped(
        RegExp(r'^=+[ \t]*((?:Liber|Caput) +\p{L}+)', multiLine: true, unicode: true),
        (m) => m[1]!.toUpperCase(),
      )
      .replaceAllMapped(RegExp(r'^=+[ \t]*(\d+\. )', multiLine: true), (m) => 'CAPUT ${m[1]}')
      .replaceAll(RegExp(r'^=+(?=[ \t]*(?:PROLOG|PRAEF))', multiLine: true), '')
      .replaceAll(RegExp(r'^=+', multiLine: true), headings ? '\x01' : '')
      .replaceAll(RegExp(r'=+[ \t]*$', multiLine: true), '')
      .replaceAll(RegExp(r'^[ \t]*[:*#]+', multiLine: true), '')
      .replaceAll(RegExp(r'^QUAESTIO PRIMA\.', multiLine: true), 'I.')
      .replaceAll('\\', '');
}

/// Lines that are not Migne's: contents with links, titles, notes on the file.
final _added = RegExp(
  r"^(?:'*\[\[Patrologia Latina/.*|\*+ *\[\[.*| ?- +(?:[A-Z]{2}|[IVXLCD]\.? ).*|"
  r"[^\n]*Corpus Corporum project[^\n]*|cc_id:.*|(?:[A-Z]+ CLASSIS|CLASSIS [A-Z]+)\b.*(?:\n+(?:Epistolae quas|COMPLECTENS) .*)?|.*\((?:[^()\n]|\([^()\n]*\))*\), J\. P\. Migne|J\. P\. Migne|'''[^'\n]*'*,'*|"
  r"\d{2,3}\.\d{4}[A-D]?|p\. \d{4}[A-D]?|Quotation analysis|[1c¶]|'''[^'\n]*'''|\(no apparatus\)|\* ?ADMONITIO DE SEQUENTIBUS[^\n]*)[ \t]*$",
  multiLine: true,
);

int? _roman(String s) {
  const values = {'I': 1, 'V': 5, 'X': 10, 'L': 50, 'C': 100, 'D': 500};
  var sum = 0;
  for (var i = 0; i < s.length; i++) {
    final v = values[s[i]];
    if (v == null) return null;
    // `XXC` is 80.
    sum += s.substring(i + 1).split('').any((l) => (values[l] ?? 0) > v) ? -v : v;
  }
  return sum == 0 ? null : sum;
}

/// The number that a Latin ordinal stands for, in any case and gender:
/// `VIGESIMUS SECUNDUS`, `TERTIUM DECIMUM`, `UNDEVIGESIMI`.
int? latinOrdinal(String words) {
  const stems = {
    'un': 1, 'prim': 1, 'secund': 2, 'alter': 2, 'terti': 3, 'quart': 4, 'quint': 5, 'sext': 6, //
    'septim': 7, 'octav': 8, 'non': 9, 'decim': 10, 'undecim': 11, 'duodecim': 12, //
    'duodevigesim': 18, 'duodevicesim': 18, 'undevigesim': 19, 'undevicesim': 19, //
    'vigesim': 20, 'vicesim': 20, 'trigesim': 30, 'tricesim': 30, 'quadragesim': 40,
  };
  var sum = 0;
  for (final word in words.toLowerCase().split(_space)) {
    if (word == 'et') continue;
    final n = stems[word.replaceFirst(RegExp(r'(?:us|um|i|a|ae|o|am|is)$'), '')];
    if (n == null) return sum == 0 ? null : sum;
    sum += n;
  }
  return sum;
}
