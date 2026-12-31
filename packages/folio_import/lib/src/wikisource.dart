import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';
import 'wikisource_greek.dart';
import 'wikisource_latin.dart';

/// The pages of a book in Wikimedia's dump of Hebrew, Arabic, Persian, Latin or Greek Wikisource, in the order for reading.
///
/// The place of such a work is `digest;Name=row:number*pages|…`. The first page of `Genesis=72256:1*22` has the
/// row 72256 and the place `Genesis.1`; the next 21 follow it. A page without a number has only the name, or none if
/// it is the whole book.
///
/// `=3614:14~9.399+19` is a book of Homer in translation: no line has the verses 9 and 399 of the original, and the
/// 19th line belongs to the same verse as the one before.
class WikisourcePages {
  WikisourcePages(String place, {this.language = 'he', this.poems = false})
    : digest = place.split(';').first,
      pages = [
        for (final part in place.split(';').last.split('|'))
          if (_part.firstMatch(part) case final m?)
            for (var i = 0; i < int.parse(m[4] ?? '1'); i++)
              (
                row: int.parse(m[2]!) + i,
                place: [
                  if (m[1]!.isNotEmpty) m[1]!.replaceAll(' ', '-'),
                  if (m[3] case final n?) '${int.parse(n) + i}',
                ],
                absent: _numbers(m[5]),
                twice: _numbers(m[6]),
              ),
      ];

  static final _part = RegExp(r'^(.*)=(\d+)(?::(\d+))?(?:\*(\d+))?(?:~([\d.]*)(?:\+([\d.]+))?)?$');
  static Set<int> _numbers(String? list) => {
    for (final n in (list ?? '').split('.'))
      if (n.isNotEmpty) int.parse(n),
  };

  /// The SHA-256 of the titles and texts, each with a new line after it.
  final String digest;
  final String language;

  /// Whether the pages are poems: in Hebrew pointed ones between notes without points, which are left out.
  final bool poems;
  final List<WikisourcePage> pages;

  /// Where to get them.
  late final List<Uri> addresses = wikisourceAddresses(pages.map((page) => page.row), language);

  /// Imports the pages from the [answers] to [addresses]: a passage for each paragraph.
  ImportResult read(List<String> answers, PackInfo info) {
    final texts = wikisourceTexts(answers);
    final all = StringBuffer();
    for (final page in pages) {
      final (:title, :text) = texts[page.row] ?? (title: '', text: '');
      all.write('$title\n$text\n');
    }
    if (sha256.convert(utf8.encode('$all')).toString() != digest) {
      throw FormatException('The text differs from the verified copy of ${info.title}');
    }
    final result = ImportResult(PackBuilder(info)), pack = result.pack;
    if (language == 'el') {
      readGreek(pages, texts, result);
      return result;
    }
    var above = const <String>[];
    for (final (:row, :place, absent: _, twice: _) in pages) {
      final (:title, :text) = texts[row]!;
      final arabic = language == 'ar' || language == 'fa';
      final latin = language == 'la';
      final series = arabic || latin || poems ? null : _series.firstMatch(title);
      final [book, ...path] = latin
          ? ['', ...title.split('/').skip(1).where((name) => name.contains(_latin))]
          : poems
          ? ['', title]
          : series != null
          ? [series[1]!, series[2]!]
          : title.split(arabic ? RegExp('/| - ') : '/');
      final at = pack.tokenCount, heads = pack.annotations.length;
      final paragraphs = arabic
          ? _arabicParagraphs(text, title, result)
          : latin
          ? latinParagraphs(text, title, poems, result)
          : [
              for (final paragraph
                  in poems ? _verses(text, result) : _paragraphs(text, book, path, result))
                (paragraph, !poems && _place.hasMatch(paragraph)),
            ];
      for (final (i, (paragraph, heading)) in paragraphs.indexed) {
        final first = pack.tokenCount;
        final gap = arabic
            ? _blessing
            : book.startsWith('שיטה מקובצת')
            ? _lostAtStop
            : _lost;
        if (poems || latin ? 0 : gap.allMatches(paragraph).length case final lost when lost > 0) {
          result.warn(
            arabic ? 'blessing that the source lacks' : 'reference that the source lacks',
            lost,
          );
        }
        addPassage(pack, [...place, '${i + 1}'].join('.'), paragraph.replaceAll(_spaces, ' '));
        if (heading) {
          pack.annotations.add(Annotation('head', first, pack.tokenCount));
        }
      }
      if (pack.tokenCount == at) continue;
      // The headings that the page before had not. What it says of the book itself is its title.
      var same = 0;
      while (same < math.min(above.length, path.length) && above[same] == path[same]) {
        same++;
      }
      pack.annotations.insertAll(heads, [
        for (final heading in path.skip(same)) Annotation('head', at, at, {'text': heading.trim()}),
      ]);
      above = path;
    }
    return result;
  }
}

/// The [row] and [place] of a page, and how its lines follow the verses of the original: see [WikisourcePages].
typedef WikisourcePage = ({int row, List<String> place, Set<int> absent, Set<int> twice});

/// Where to get the pages with these [rows] of the dump, at most a hundred with each request.
List<Uri> wikisourceAddresses(Iterable<int> rows, [String language = 'he']) {
  final runs = <(int, int)>[];
  for (final row in {...rows}.toList()..sort()) {
    if (runs.lastOrNull case (final first, final last) when row - last <= 20 && row - first < 100) {
      runs.last = (first, row);
    } else {
      runs.add((row, row));
    }
  }
  return [
    for (final (first, last) in runs)
      Uri.https('datasets-server.huggingface.co', '/rows', {
        'dataset': 'wikimedia/wikisource',
        'config': '20231201.$language',
        'split': 'train',
        'offset': '$first',
        'length': '${last - first + 1}',
      }).replace(fragment: '$language-wikisource-$first-$last.json'),
  ];
}

/// The pages in the [answers] by their rows.
Map<int, ({String title, String text})> wikisourceTexts(Iterable<String> answers) => {
  for (final answer in answers)
    if (jsonDecode(answer) case {'rows': final List<Object?> rows})
      for (final row in rows)
        if (row case {
          'row_idx': final int index,
          'row': {'title': final String title, 'text': final String text},
        })
          index: (title: title, text: text),
};

/// The paragraphs of a page, without its own name and what Wikisource has below the text.
List<String> _paragraphs(String text, String book, List<String> path, ImportResult result) {
  // Here the lines are those of the print.
  if (book == 'ספר ברית מנוחה') text = text.replaceAll(_brokenLine, ' ');
  var lines = [
    for (final line in text.replaceAll(_markup, '').replaceAll(_braces, '').split('\n'))
      if (line.trim() case final line when line.isNotEmpty) line,
  ];
  if (lines.indexWhere((line) => line == 'תוכן הספר' || line == 'תוכן עניינים') case final at
      when at >= 0) {
    result.warn('line of a table of contents left out', lines.length - at);
    lines = lines.sublist(0, at);
  }
  String letters(String s) => s.replaceAll(RegExp('[^א-ת]'), '');
  final last = path.isEmpty ? '' : letters(path.last);
  final number = path.isEmpty ? '' : letters(path.last.split(' ').last);
  final inSeries = _seriesNames.contains(book);
  final names = {
    letters(book),
    letters('$book${path.join()}'),
    letters(path.join()),
    last,
    'סימן$last',
    'פרק$last',
    'פרק$number',
  };
  while (lines.isNotEmpty && (lines.first == '../' || names.contains(letters(lines.first)))) {
    lines.removeAt(0);
  }
  bool isBelow(String line) =>
      _below.contains(line) ||
      inSeries && (letters(line) == last || letters(line) == number) ||
      line.startsWith('$book/') ||
      line.startsWith('$book על ');
  // Links to other sites, near the end.
  var kept = lines.indexOf('קישורים חיצוניים', math.max(0, lines.length - 8));
  if (kept < 0) kept = lines.length;
  while (kept > 0 && (lines[kept - 1] == book || isBelow(lines[kept - 1]))) {
    kept--;
  }
  final out = <String>[];
  for (final line in lines.take(kept)) {
    if (line == book || _link.hasMatch(line)) {
      result.warn('category left out');
    } else if (_todayHebrew.hasMatch(line)) {
      result.warn('remark of today left out');
    } else if (!wordPattern.hasMatch(line) ||
        line == '__תוכן__' ||
        line == 'Add Hebrew for Paragraph') {
      result.warn('part without words left out');
    } else {
      out.add(line);
    }
  }
  if (kept < lines.length) result.warn('category left out', lines.length - kept);
  return out;
}

/// The lines of a poem: those that have vowel points.
List<String> _verses(String text, ImportResult result) {
  final out = <String>[];
  for (final whole in text.replaceAll(_markup, '').split('\n')) {
    final line = whole.trim().replaceFirst(_glued, ':');
    final letters = _hebrew.allMatches(line).length;
    if (letters == 0) continue;
    if (_points.allMatches(line).length > letters * 0.4) {
      out.add(line);
    } else {
      result.warn('note without vowel points left out');
    }
  }
  return out;
}

final _latin = RegExp('[A-Za-z]');
final _hebrew = RegExp('[א-ת]');
final _points = RegExp('[\u05b0-\u05bc\u05c1\u05c2\u05c7]');

/// The heading of the links below a poem, where a template stood between them.
final _glued = RegExp(r':[א-ת ]+$');

/// The paragraphs of an Arabic or Persian page and whether each is a heading, without the marks of the typists, the names of the book and
/// of its categories below the text, and what people of today wrote about the book.
List<(String, bool)> _arabicParagraphs(String text, String title, ImportResult result) {
  final isIbnKathir = title.startsWith('البداية والنهاية/');
  var marks = _pageMark.allMatches(text).length;
  if (isIbnKathir) {
    marks += _pageMarkIbnKathir.allMatches(text).length;
    text = text.replaceAll(_pageMarkIbnKathir, ' ');
  }
  // What a reader of today wrote before al-Kindī's letter.
  final before = text.indexOf(_aboutLetter);
  if (before >= 0) {
    result.warn('remark of today left out');
    text = text.substring(_aboutLetter.matchAsPrefix(text, before)!.end);
  }
  if (_noTranslation.allMatches(text).length case final count when count > 0) {
    result.warn('remark of today left out', count);
    text = text.replaceAll(_noTranslation, '');
  }
  // The editor's last words stand in the line of the author's.
  text = text.replaceFirst('تَمَّ دِرَاسَةُ وَتَحْقِيقُ', '\nتَمَّ دِرَاسَةُ وَتَحْقِيقُ');
  for (final (book, mark) in _pageMarkAtLine) {
    if (!title.startsWith(book)) continue;
    marks += mark.allMatches(text).length;
    text = text.replaceAll(mark, ' ');
  }
  if (marks > 0) {
    result.warn('number of a printed page left out', marks);
  }
  if (_typistMark.allMatches(text).length case final count when count > 0) {
    result.warn('mark of a typist left out', count);
    text = text.replaceAll(_typistMark, ' ');
  }
  final lines = [
    for (final line
        in text
            .replaceAll(_pageMark, ' ')
            .replaceAll(_markup, '')
            .replaceAll(_contents, '')
            .replaceAllMapped(_linkInText, (m) => m[1]!)
            .split('\n'))
      if (line.trim() case final line when line.isNotEmpty) line,
  ];
  final names = {title, ...title.split('/'), ...title.split(' - '), title.split(' (').first};
  bool isName(String line) => names.contains(line) || _belowArabic.contains(line);
  bool isBelow(String line) =>
      isName(line) ||
      line.length == 1 && title.startsWith('تهذيب التهذيب/') ||
      line == 'أبو بكر الصديق' && title == 'فضائل أبي بكر الصديق للعشاري' ||
      isIbnKathir && _belowIbnKathir.contains(line);
  var kept = lines.length;
  while (kept > 0 && (isBelow(lines[kept - 1]) || !_letter.hasMatch(lines[kept - 1]))) {
    kept--;
  }
  if (kept < lines.length) result.warn('category left out', lines.length - kept);
  final out = <(String, bool)>[];
  for (final line in lines.take(kept)) {
    if (out.isEmpty && isName(line)) continue;
    if (_today.hasMatch(line)) {
      result.warn('remark of today left out');
    } else if (title == _decisiveTreatise && line.length < 60 && !_ofAverroes.hasMatch(line)) {
      result.warn('heading of a modern editor left out');
    } else if (!wordPattern.hasMatch(line) || line.startsWith('__')) {
      result.warn('part without words left out');
    } else {
      final words = line.replaceAll(_typing, '').trim().replaceAll(_verse, ' \u2003');
      final plain = words.replaceAll(_vowels, '');
      final marked = _markedHeading.hasMatch(line) && plain.length < 150;
      out.add((words, marked || _heading.hasMatch(plain)));
    }
  }
  for (var i = 1; i < out.length; i++) {
    if (_beforeVerse.hasMatch(out[i - 1].$1) && _beforeVerse.hasMatch(out[i].$1)) {
      result.warn('verse missing in the source');
    }
  }
  return out;
}

/// The words before a verse. Where the same follow at once, the verse was in a template, which the dump does not have.
final _beforeVerse = RegExp(r'(?:وقال آخر|وقال الآخر|قال الشاعر|وقال أيضاً|وأنشدوا|وأنشد)\s*:$');

/// "Translation […]", which someone put after the Arabic quotations in a Persian book.
final _noTranslation = RegExp(r' ?ترجمه \[\.\.\.\]');

final _aboutLetter = RegExp(r'نبذة عن الرسالة[^\n]*\n[\s\S]{0,300}?\nنص الرسالة[^\n]*\n');

/// Averroes' treatise has 28 headings of a modern editor: the short lines without a stop, but for these.
const _decisiveTreatise = 'فصل المقال فيما بين الحكمة والشريعة من الاتصال';
final _ofAverroes = RegExp(r'[.،:؛]$|^(?:بسم الله|يوماً يمان|المسألة التي|والسلام)');

final _belowArabic = {
  ...'لغة|قصص|معاجم الألفاظ|تحميل مختار الصحاح|حواش|الحواشي|المبرد|ابن الجوزي|ابن السكيت|الشافعي'
      .split('|'),
  ...'الخطيب البغدادي|أبو العرب التميمي|البيروني|كتاب سيبويه|نزهة المشتاق|تجارب الأمم|(يتبع...)'
      .split('|'),
  ...'بداية المجتهد ونهاية المقتصد|[بداية المجتهد وكفاية المقتصد]|الكامل في اللغة والأدب'.split(
    '|',
  ),
  ...'المزهر في علوم اللغة وأنواعها|<الكامل في اللغة|الكتــاب'.split('|'),
  ...'نحو|شعر|فلسفة|رسائل فلسفية|نصوص فلسفية|ابن رشد|الفارابي|أبو بكر الرازي|المرزوقي|البتاني'
      .split('|'),
  ...'ابن حجر العسقلاني|عبد الله بن عبد الحكم المصري|زاد المعاد في هدي خير العباد|رسائل'.split('|'),
  ...'رسائل الكندي الفلسفية|<رسائل الكندي الفلسفية|العقيدة|الغزالي|ابن أبي الدنيا|الجاحظ|ابن حزم'
      .split('|'),
  ...'ابن قدامة|ابن تيمية|ابن الأكفاني|إفحام اليهود|تاريخ إسلامي|القدس|كتب الحديث'.split('|'),
  ...'رحلات|ابن فضلان|محمد بن ناماور الخونجي|صحيفة همام بن منبه'.split('|'),
  ...'القانون فى الطب|مقدمة لسان الميزان|وضوء|صلاة|إمامة الصلاة|جمعة|صيام|زكاة|مناسك'.split('|'),
};

/// Categories below pages of Ibn Kathīr's history. In other books these names can be part of the text.
final _belowIbnKathir = {
  'كتاب الفتن والملاحم وأشراط الساعة والأمور العظام يوم القيامة',
  ...'أبو بكر الصديق|عمر بن الخطاب|عقيل بن أبي طالب|يوم الغدير|دلائل النبوة|مراجع|ملاحظات'.split(
    '|',
  ),
};

/// The beginnings of what the typists or an editor wrote about a book, not its author.
final _today = RegExp(
  '^(?:الرجوع إلى فهرس الكتاب\$|تَمَّ دِرَاسَةُ وَتَحْقِيقُ|\\(الباعث الحثيث\\)|يقول الدكتور الطبيب الأستاذ: سلمان قطاية|نبذة: جاء أبواب|تأليف أبو بشر عمرو بن عثمان بن قنبر الملقب|'
  'كتاب يظهر موضوعه من عنوانه|وهذا الكتاب هو أحد أصول علم الأدب واركانه)',
);

final _letter = RegExp('[\u0621-\u064a]');
final _vowels = RegExp('[\u064b-\u065f\u0670]');

/// Marks for headings and paragraphs, `== … ==`, `3*` and `@-`.
final _typing = RegExp(r'^(?:=+|\d\*|@-)|=+$');
final _markedHeading = RegExp(r'^(?:==|\d\*)');

/// Between the halves of a verse.
final _verse = RegExp(r' *\t[\t ]*');

/// The number of a volume and page of the print, `(1/204)`, on a line of its own.
final _pageMark = RegExp(r'^ *(?:\(\d+/\d+\)|<ص \d+>) *$', multiLine: true);

/// The number of a printed page in Ibn Kathīr's history. Elsewhere, and after these two verses, it is a citation of sura 38, Ṣād.
final _pageMarkIbnKathir = RegExp(r'(?<!من فواق *|من المتكلفين\. *)\[ *ص *: *\d+ *\]');

/// Other numbers of printed pages. In the first two books, which have next to no paragraphs of their own, a new passage begins
/// there.
final _pageMarkAtLine = [
  ('مبسوط السرخسي - ', RegExp(r'^\s*\[ \d+ \]\s*?$', multiLine: true)),
  ('موافقات الشاطبي - ', RegExp(r'^\d+\t', multiLine: true)),
  ('كتاب المرض والكفارات', _pageMarkInText),
  ('كتاب الورع', _pageMarkInText),
];
final _pageMarkInText = RegExp(r'\[ ص \d+ \](?: \d+ *$)?', multiLine: true);

/// A typist's mark before the words of a tradition.
final _typistMark = RegExp(r'(?<!\S)Y(?!\S)');

/// A short line such as "The second chapter on…", without a stop at its end, and not a verse.
final _heading = RegExp(
  '^(?=.{1,90}\$)(?!.*(?:\\.\\.|\\*\\*|\u2003))(?:(?:ال)?(?:باب|فصل|مقدمة|خاتمة)|ثم دخلت سنة .*|هذا باب .*|'
  '(?:ال)?(?:باب|فصل|ذكر|سنة|مقالة|طبقة|خلافة|قسم|كتاب|مسألة|فن|مقدمة|خاتمة|بيان|قول(?! الله)|صفة|نوع|کید|مقصد(?= [اد]و[لم]))(?: .*[^.،؛:!؟"]|:.*))\$',
);

/// The names of categories, and headings of lists that the dump lacks, if they are the last lines of a page.
final _below = {
  ...'הערות|הערות:|הערות ויקיעורך:|שיטה מקובצת'.split('|'),
  ...'הערות שוליים|מראי מקומות|טקסטים מנוקדים|תניא|קבלה|הקדמות|מחלוקות ביהדות'.split('|'),
  ...'האר"י|כיבוד אב ואם|אבלות|קדיש|ארץ ישראל|קבורה|נכרי|ברכות הראיה|ברכות|עבודת אלילים|כישוף|שכירות'
      .split('|'),
  ...'עדויות|שחיטה|מס|דיני תערובות|מאכלות אסורות|חלומות|נישואין|בגדים|נדרים|ברית מילה|סת"ם'.split(
    '|',
  ),
  ...'ספר תורה|רופאים|שבועה|י"ג מידות של רחמים|עשר ספירות|מידת החסד|ספירות הנצח וההוד'.split('|'),
  ...'מוסר|דיינים|קללה|שבת הלבשה|משה רבנו|אדם הראשון|ארבע גלויות|קושיית הבית יוסף לחנוכה|נרות חנוכה'
      .split('|'),
  ...'חג חנוכה|אוטוביוגרפיה|הקדמות למקרא|יום-טוב ליפמן הלר|פירוש לוית חן|דרך אמת'.split('|'),
  ...'הכנסת אורחים|הלבשה|רעש|שם טוב בן יוסף אבן פלקירה'.split('|'),
  'אימרות בשם: רבי יחיאל מיכל מזלוטשוב',
  for (final one in 'הכתר|החכמה|הבינה|החסד|הגבורה|התפארת|היסוד|המלכות'.split('|')) 'ספירת $one',
};
final _link = RegExp(r'^/.*/$');

/// The books whose pages have no path: `תוכחת חיים פרשת נח`, not `תוכחת חיים/פרשת נח`.
final _series = RegExp('^(${_seriesNames.join('|')})(?: על)? (.+)\$');
const _seriesNames = {
  ...{'אברבנאל', 'תוכחת חיים', 'דרשות הר"ן', 'מועד לכל חי', 'עשרה מאמרות', 'ספר ברית מנוחה'},
  ...{'יושר דברי אמת', 'נר מצוה'},
};

/// The end of a line within a paragraph.
final _brokenLine = RegExp(r'(?<=\S)[ \t]*\n(?![ \t]*\n)');

/// What is left of a template.
final _braces = RegExp(r'\{\{(?:דה מפרש\||קטן|רמז בילקוט שמעוני\|\$1\|רמז \|רמז \$2\|)?|\}\}');

/// A chapter, verse or leaf on a line of its own.
final _place = RegExp(
  '^(?:פרק|פסוק|סימן|דף) [א-ת]{1,3}(?:["\'][א-ת])?(?: עמוד [אב]| ע"[אב])?[:.]?\$',
);

/// The beginnings of what Wikisource says about the author of a book.
final _todayHebrew = RegExp(
  '^(?:דפוס הענא תעו, דפוס פראג|רבי +חי ופעל רוב ימיו בטולדו|שיטתו התאולוגית כוללת מושגים קבליים)',
);
final _markup = RegExp(r'<[a-zA-Z/][^>\n]*>|[\u200e\u200f\u202a-\u202e\ufeff]');

/// A link that was left in an Arabic page, with its words, and a table of contents.
final _linkInText = RegExp(r'\[\[(?:[^\[\]|\n]*\|)?([^\[\]|\n]*)\]\]');
final _contents = RegExp(r'\{\{فهرس[^{}]*\}\}');
final _spaces = RegExp(r'[^\S\u2003]+');

/// Where Wikisource has a template, such as the page of the Talmud, the dump has only the blanks around it.
final _lost = RegExp(r'\S  \S|\S [:.,)]|\( ?\)');

/// The same where the typist often put two blanks between words.
final _lostAtStop = RegExp(r'\S [:.,)]|\( ?\)');

/// Arabic Wikisource has templates for the blessings after the names of the Prophet and his companions.
final _blessing = RegExp(r'\S  \S|(?:الله|النبي|رسوله|نبيه) (?:[:،؛)]|\.(?!\.))');
