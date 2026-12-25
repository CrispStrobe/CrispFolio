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
/// question mark (`?SERMO`) only is where there are such.
///
/// The columns of Migne become marks, by which `42.819` is found. [volume] is
/// their volume whatever the pages say, one of which is wrong. The part of a page
/// is the number of the largest division it holds.
ImportResult importMigne(
  List<TextPage> pages,
  PackInfo info, {
  required String division,
  String? volume,
}) {
  final reader = _Migne(ImportResult(PackBuilder(info)), division.split(','), volume);
  for (final page in pages) {
    reader.read(page);
  }
  return reader.finish();
}

typedef _Mark = ({int at, String type, Map<String, String> data});

class _Migne {
  _Migne(this.result, List<String> division, this._given)
    : words = [for (final d in division) d.startsWith(RegExp('[-?]')) ? d.substring(1) : d],
      optional = [for (final d in division) d.startsWith('?')],
      cited = [for (final d in division) !d.startsWith('-')],
      numbers = [for (final d in division) d == '*' ? 1 : 0];

  final ImportResult result;

  /// The divisions, whether each is part of the reference, and where we are.
  final List<String> words;
  final List<bool> cited, optional;
  final List<int> numbers;

  /// Numbers of `#` count on over chapters; they are [_shown] once one has come.
  bool _shown = false, _fresh = true;

  /// The volume that is given, or the last that a page named.
  final String? _given;
  String? _named;
  var _ref = '', _before = 0;
  final _text = StringBuffer();

  /// Whether the text ends with a space, or has not begun.
  var _open = true;
  var _marks = <_Mark>[];
  final _passages = <String, ({String text, List<_Mark> marks})>{};
  var _headings = 0;

  late final _signs = RegExp(
    [
      for (final (i, w) in words.indexed)
        if (w == '*')
          // Matches nothing.
          '(?!)(?<n$i>)'
        else if (w == '#')
          '(?<=^|[\\s:—«"()|\\]-])(?<n$i>\\d{1,3})\\.(?=\\s*\$|\\s*(?:\\(\\d{4}\\)|\\d\\d\\.\\d{4}\\||\\[|(?:\\d+a )?[«"“(—-]*\\s*\\p{Lu}))'
        else if (w == '%')
          '(?:^|(?<=[.?!»)]\\s))(?:QUAEST(?:IO)?\\.? )?(?:[IVXLC]+-)?(?<n$i>[IVXLC]+)\\.(?=\\s)'
        else
          '(?<!\\p{L})(?:$w)\\s+(?:ALTERUM\\s+)?:?(?<n$i>[IVXLC]+(?!\\p{L})|\\p{Lu}{4,}(?:\\s+(?:ET\\s+)?\\p{Lu}{4,})?(?!\\p{L}))',
    ].join('|'),
    unicode: true,
    multiLine: true,
  );

  void read(TextPage page) {
    // A page may begin with the end of the last once more.
    _flush();
    _ref = '';
    final (text, begin) = _withoutContents(_plain(page.text));
    _named = _volumeOf.firstMatch(page.text)?[1] ?? _named;
    if (page.part case final part?) _enter(0, int.parse(part));

    var from = 0, level = -1;
    var heading = '';
    for (final m in _signs.allMatches(text)) {
      final next = _levelOf(m), n = _numberIn(m, next);
      if (m.start < begin || !_accepts(next, n, m, text)) continue;
      _add(text.substring(from, m.start), heading, deeper: next > level);
      from = m.end;
      _enter(next, n);
      level = next;
      heading = _isNumber(next) ? '' : m[0]!.replaceAll(_space, ' ').replaceAll(':', '');
    }
    _add(text.substring(from), heading, deeper: false);
  }

  /// Roman numbers may also be in a list of what the work contains. Without
  /// that list, or, if it is part of a preface, with the place where the numbers
  /// begin in earnest.
  (String, int) _withoutContents(String text) {
    final level = words.indexOf('%');
    final ones = level < 0
        ? const <int>[]
        : [for (final m in RegExp(r'^I\.\s', multiLine: true).allMatches(text)) m.start];
    if (ones.isEmpty) return (text, 0);
    if (level == 0) return (text, ones.last);
    final parent = text.indexOf(RegExp('^(?:${words[level - 1]})\\s', multiLine: true));
    return (ones.first < parent ? text.replaceRange(ones.first, parent, '') : text, 0);
  }

  bool _isNumber(int level) => level >= 0 && (words[level] == '#' || words[level] == '%');

  int _levelOf(RegExpMatch m) =>
      [for (var i = 0; i < words.length; i++) i].firstWhere((i) => m.namedGroup('n$i') != null);

  int? _numberIn(RegExpMatch m, int level) {
    final s = m.namedGroup('n$level')!;
    return int.tryParse(s) ?? _roman(s) ?? latinOrdinal(s);
  }

  /// Whether a sign counts on, or is part of the text: a year, a verse, the
  /// sermon to the people (`SERMO AD POPULUM`).
  bool _accepts(int level, int? n, RegExpMatch m, String text) {
    if (n == null) return false;
    if (!_isNumber(level)) return true;
    final last = numbers[level];
    if (n == last + 1 || n == 1 && _fresh && words[level] == '#') return true;
    if (n <= last || n > last + 15) return false;
    // Some are missing or misprinted. But if the one that is due still comes,
    // this is another number.
    final due = RegExp('(?:^|[\\s:—-])${last + 1}\\.\\s', multiLine: true);
    final begins = m.start == 0 || text[m.start - 1] == '\n' || text[m.start - 1] == ':';
    if (words[level] == '%') return begins;
    return (_fresh || begins || n <= last + 3) &&
        !due.hasMatch(text.substring(m.end, (m.end + 20000).clamp(0, text.length)));
  }

  void _enter(int level, int? n) {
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
      }
      return;
    }
    _fresh = true;
    // The same again is a second heading, such as `IN PSALMUM ALTERUM IX`.
    if (n == last && last > 0) return;
    final again = n == 1 && last > 1 && level > 0 && words[level - 1] == '*';
    if (again) numbers[level - 1]++;
    final misprinted = !again && (n! < last || last > 0 && n > last + 20);
    if (misprinted) result.warn('heading numbered by its place');
    numbers[level] = misprinted ? last + 1 : n!;
    for (var i = level + 1; i < numbers.length; i++) {
      // Paragraphs count on from chapter to chapter, but not from book to book.
      if (!_isNumber(i) || words[level] != 'CAPUT') numbers[i] = 0;
    }
    if (cited[level]) _shown = false;
  }

  String get _reference {
    final parts = <int>[
      for (var i = 0; i < words.length; i++)
        if (cited[i] && (words[i] == '#' ? _shown : numbers[i] > 0 || !optional[i])) numbers[i],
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
      final trimmed = text.replaceFirst(RegExp(r'^[\s.,;:=—-]+'), '');
      final end = trimmed.indexOf('\n');
      final line = end < 0 ? trimmed : trimmed.substring(0, end);
      final rest = end < 0 ? '' : trimmed.substring(end).trim();
      final short = line.split(_space).length <= 80;
      // All of it, if paragraphs follow: `ENARRATIO. SERMO AD PLEBEM.`
      final all = deeper && short && rest.split(_space).length <= 12;
      final own =
          all ||
          short && line.trim().isNotEmpty && rest.isNotEmpty && !text.trimLeft().startsWith('--');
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
          'text': [
            heading,
            title.replaceAll(_column, ''),
          ].join(title.isEmpty ? '' : '. ').replaceAll('==', '').replaceAll(_space, ' ').trim(),
        },
      ));
      _headings++;
      for (final m in _column.allMatches(title)) {
        _markColumn(m);
      }
    }
    if (body.trim().isEmpty) return;
    if (_reference != '0') {
      _begin(_reference);
      _write(body);
      return;
    }
    // Before the first division, one passage for each paragraph.
    for (final p in body.split(RegExp(r'\n\s*\n'))) {
      if (p.replaceAll(_column, '').trim().isNotEmpty) _begin('0.${++_before}');
      _write(p);
    }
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
    final text = s.replaceAll(_space, ' ');
    final added = _open ? text.trimLeft() : text;
    if (added.isEmpty) return;
    _text.write(added);
    _open = added.endsWith(' ');
  }

  void _markColumn(RegExpMatch m) {
    final volume = _given ?? m[1] ?? _named, column = int.parse(m[2] ?? m[3]!);
    if (volume == null) return;
    _marks.add((at: _text.length, type: 'milestone', data: {'unit': 'PL', 'n': '$volume.$column'}));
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
    var ref = _ref;
    // Pages may overlap, and then the later one has the whole passage.
    bool overlaps(String other) =>
        text.length > 30 && other.startsWith(text.substring(0, 30)) || other == text;
    for (var i = 2; _passages.containsKey(ref) && !overlaps(_passages[ref]!.text); i++) {
      ref = '$_ref/$i';
    }
    if (ref != _ref) result.warn('place given twice');
    if (_passages.containsKey(ref)) result.warn('passage on two pages');
    _passages[ref] = (text: text, marks: _marks);
    _marks = [];
    _text.clear();
    _open = true;
  }

  ImportResult finish() {
    _flush();
    final pack = result.pack;
    for (final MapEntry(key: ref, value: (:text, :marks)) in _passages.entries) {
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

/// `42.0819|` or `(0819)`, where a column begins.
final _column = RegExp(r'(\d\d)\.(\d{4})\|?|\((\d{4})\)');
final _volumeOf = RegExp(r'Patrologia Latina/(\d+)');

/// The text of a page without the markup of the wiki and what it adds.
String _plain(String source) {
  var text = source.replaceAll('\r', '').replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');
  for (var before = ''; before != text;) {
    before = text;
    text = text.replaceAll(RegExp(r'\{\{[^{}]*\}\}'), '');
  }
  return text
      .replaceAll(RegExp(r'\[\[Categoria:[^\]]*\]\]', caseSensitive: false), '')
      .replaceAll(_added, '')
      .replaceAllMapped(RegExp(r'\[\[(?:[^\]|]*\|)?([^\]]*)\]\]'), (m) => m[1]!)
      .replaceAll(RegExp(r'</?[A-Za-z][^<>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll(RegExp(r"''+"), '')
      .replaceAll(RegExp(r'^=+[ \t]*(?:\d+|[IVX]+|a)?[ \t]*=+[ \t]*$', multiLine: true), '')
      .replaceAll(RegExp(r'^=+|=+[ \t]*$', multiLine: true), '')
      .replaceAll(RegExp(r'^[ \t]*[:*]+', multiLine: true), '')
      .replaceAll(RegExp(r'^QUAESTIO PRIMA\.', multiLine: true), 'I.')
      .replaceAll('\\', '');
}

/// Lines that are not Migne's: contents with links, titles, notes on the file.
final _added = RegExp(
  r"^(?:'*\[\[Patrologia Latina/.*|\*+ *\[\[.*| ?- +[A-Z]{2,}.*|"
  r"''[^\n]*Corpus Corporum project[^\n]*|cc_id:.*|(?:[A-Z]+ CLASSIS|CLASSIS [A-Z]+)\b.*(?:\n+Epistolae quas .*)?|.*\(Augustinus Hipponensis\), J\. P\. Migne|"
  r"\d\d\.\d{4}|p\. \d{4}|'''[^'\n]*'''|\(no apparatus\)|\* ?ADMONITIO DE SEQUENTIBUS[^\n]*)[ \t]*$",
  multiLine: true,
);

int? _roman(String s) {
  const values = {'I': 1, 'V': 5, 'X': 10, 'L': 50, 'C': 100};
  var sum = 0;
  for (var i = 0; i < s.length; i++) {
    final v = values[s[i]], next = i + 1 < s.length ? values[s[i + 1]] : 0;
    if (v == null || next == null) return null;
    sum += v < next ? -v : v;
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
