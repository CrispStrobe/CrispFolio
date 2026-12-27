import 'package:folio_core/folio_core.dart';
import 'package:xml/xml_events.dart';

import 'report.dart';
import 'tokenise.dart';

/// A chapter in a file of the Persian Digital Library: its [code] there, such as `15sohrab`,
/// the [number] by which it is cited here, and its title in Ganjoor, where the text is from.
typedef PersianChapter = ({String code, String number, String title});

/// What the files call the kinds of poems: the word for it in a reference, and the heading.
const _kinds = <String, (String, String)>{
  '2B': ('dobeyti', 'دوبیتی‌ها'),
  'Ab': ('abyat', 'ابیات پراکنده'),
  'Ar': ('arabi', 'اشعار عربی'),
  'Bg': ('qasida', 'قصاید و قطعات'),
  'Gg': ('unfinished', 'مقطعات و غزلیات ناتمام'),
  'Gh': ('ghazal', 'غزلیات'),
  'Gh1': ('ghazal', 'غزلیات'),
  'Gh2': ('ghazal', 'غزلیات'),
  'Ghk': ('ghazal', 'غزلیات'),
  'Go': ('turki', 'غزلیات ترکی'),
  'MTM': ('masnavi', 'مثنویات، تمثیلات و مقطعات'),
  'Ma': ('motayebat', 'مطایبات'),
  'Mat': ('matla', 'مطالع'),
  'Md': ('tarikh', 'ماده تاریخ‌ها'),
  'Mf': ('motafarreq', 'متفرقات'),
  'Mm': ('mosammat', 'مسمطات'),
  'Mn': ('ascribed', 'ابیات منتسب'),
  'Mo': ('mostadrakat', 'مستدرکات'),
  'Mq': ('qita', 'مقطعات'),
  'Ms': ('masnavi', 'مثنویات'),
  'Pk': ('abyat', 'ابیات پراکنده'),
  'Q': ('qasida', 'قصاید'),
  'QQt': ('qasida-qita', 'قصاید و قطعات'),
  'Qt': ('qita', 'قطعات'),
  'R': ('rubai', 'رباعیات'),
  'Tb': ('tarkib', 'ترکیب‌بندها'),
  'Tj': ('tarji', 'ترجیعات'),
  'Tk': ('tarkib', 'ترکیبات'),
  'Tz': ('tazmin', 'تضمین‌ها'),
  'dobeytiha': ('dobeyti', 'دوبیتی‌ها'),
  'ghaside': ('qasida', 'قصاید'),
  'ghete': ('qita', 'قطعات'),
  'ghete-vahi': ('qita', 'قطعات'),
  'masnavi': ('masnavi', 'مثنویات'),
  'mofradat': ('mofrad', 'مفردات'),
  'mot': ('motafarreq', 'متفرقات'),
  'parakandea': ('abyat', 'غزلیات ناتمام و اشعار پراکنده'),
  'robaee': ('rubai', 'رباعیات'),
  'robaee-vahi': ('rubai', 'رباعیات'),
  'robaeev': ('rubai', 'رباعیات'),
  'tarjee': ('tarji', 'ترجیعات'),
  'tarjeeat-vahi': ('tarji', 'ترجیعات'),
};

/// Where a divan uses one of these for something else.
const _otherKinds = <String, Map<String, (String, String)>>{
  'mohtasham.divan': {'Tj': ('tarkib', 'ترکیب‌بندها')},
  'saeb.divan': {'Tk': ('takbeyt', 'تک‌بیتهای برگزیده')},
};

class _Section {
  _Section(this.kind, this.number);

  /// The chapter or the kind of poems that it is in, as the file has it.
  final String? kind;
  final String number;
  final lines = <(String number, String text)>[];
}

/// Imports a work from the TEI of the Persian Digital Library. A couplet is a passage, its halves
/// with ` / ` between them; in prose a paragraph.
///
/// The poems of a divan are counted within their kind, as readers cite them: `ghazal.22.3`. If
/// there are [chapters], a place is chapter, section and couplet, or [through] the chapter only
/// the chapter and the couplet, as the Masnavi is cited.
ImportResult importPersian(
  String source,
  PackInfo info, {
  List<PersianChapter> chapters = const [],
  bool through = false,
}) {
  final result = ImportResult(PackBuilder(info));
  final sections = _inOrder(_read(source), chapters, result);
  final byCode = {for (final c in chapters) c.code: c};
  final others = _otherKinds[info.id.split('.').skip(1).join('.')] ?? const {};
  final words = <String?, String?>{};
  String? before;
  var poem = 0, couplet = 0;
  for (final (i, section) in sections.indexed) {
    final kind = section.kind;
    final starts = i == 0 || kind != before;
    if (starts) poem = couplet = 0;
    before = kind;
    poem++;
    String? heading;
    if (kind == null) {
      words[null] = null;
    } else if (byCode[kind] case final chapter?) {
      words[kind] = chapter.number;
      heading = chapter.title;
    } else {
      final known = others[kind] ?? _kinds[kind];
      heading = known?.$2;
      // Two groups of ghazals in the same divan are counted apart.
      if (!words.containsKey(kind)) {
        final word = known?.$1 ?? kind.toLowerCase();
        final same = words.values.where((w) => w == word || (w?.startsWith('$word-g') ?? false));
        words[kind] = same.isEmpty ? word : '$word-g${same.length + 1}';
      }
    }
    if (starts && heading != null) {
      final at = result.pack.tokenCount;
      result.pack.annotations.add(Annotation('head', at, at, {'text': heading}));
    }
    final number = kind != null && !byCode.containsKey(kind) ? '$poem' : section.number;
    for (final (line, text) in section.lines) {
      final place = through ? ['${++couplet}'] : [if (number.isNotEmpty) number, line];
      addPassage(result.pack, [?words[kind], ...place].join('.'), text);
    }
  }
  return result;
}

/// The sections of the file, each with its couplets or paragraphs.
List<_Section> _read(String source) {
  final out = <_Section>[], open = <_Division>[];
  final halves = <String>[], text = StringBuffer();
  _Division? current;
  var inside = false, line = '';

  void close(String number) {
    final loose = text.toString().trim();
    text.clear();
    final whole = [...halves, if (loose.isNotEmpty) loose].join(' / ');
    halves.clear();
    if (whole.isEmpty) return;
    // In prose, poems and paragraphs are the passages of a section.
    _Division? within(String level) => open.where((d) => d.level == level).firstOrNull;
    final section = within('page') ?? within('poem');
    if (out.isEmpty || !identical(section, current)) {
      current = section;
      final group = within('chapter') ?? within('genre');
      out.add(_Section(section?.kind ?? group?.number, section?.number ?? ''));
    }
    out.last.lines.add((number, whole));
  }

  for (final event in parseEvents(source)) {
    if (event is XmlStartElementEvent && !event.isSelfClosing) {
      String? named(String name) =>
          event.attributes.where((a) => a.localName == name).firstOrNull?.value;
      switch (event.localName) {
        case 'body':
          inside = true;
        case 'div' when inside:
          text.clear();
          open.add(_Division(named('subtype'), named('n') ?? '', named('genre')));
        case 'l' when inside:
          text.clear();
          line = named('n') ?? '';
      }
    } else if (event is XmlEndElementEvent && inside) {
      switch (event.localName) {
        case 'body':
          inside = false;
        case 'seg':
          final half = text.toString().trim();
          if (half.isNotEmpty) halves.add(half);
          text.clear();
        case 'l':
          close(line);
        case 'div':
          close(open.last.number);
          open.removeLast();
      }
    } else if (inside && event is XmlTextEvent) {
      text.write(event.value);
    }
  }
  return out;
}

class _Division {
  _Division(this.level, this.number, this.kind);
  final String? level, kind;
  final String number;
}

/// The files of the prose works have their sections in the order of the alphabet, 1, 10, 11, 2,
/// one of them its chapters too, and some sections twice.
List<_Section> _inOrder(
  List<_Section> sections,
  List<PersianChapter> chapters,
  ImportResult result,
) {
  final order = {for (final (i, c) in chapters.indexed) c.code: i};
  final once = <_Section>[], seen = <(String?, String, String)>{};
  for (final s in sections) {
    if (seen.add((s.kind, s.number, s.lines.join()))) {
      once.add(s);
    } else {
      result.warn('section twice in the source');
    }
  }
  final places = {for (final (i, s) in once.indexed) s: i};
  int compare(_Section a, _Section b) {
    final chapter = (order[a.kind] ?? 0).compareTo(order[b.kind] ?? 0);
    if (chapter != 0) return chapter;
    final numbers = a.kind == b.kind ? (int.tryParse(a.number), int.tryParse(b.number)) : null;
    if (numbers case (final x?, final y?) when x != y) return x.compareTo(y);
    return places[a]!.compareTo(places[b]!);
  }

  return once..sort(compare);
}
