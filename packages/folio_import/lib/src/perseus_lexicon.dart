import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';
import 'package:xml/xml_events.dart';

import 'beta_code.dart';
import 'perseus_places.dart';
import 'report.dart';

/// Reads the great dictionaries of the Perseus Digital Library, Liddell-Scott-Jones
/// and Lewis and Short: one article for each word, one line for each meaning.
///
/// The headword has the first translations as its `gloss`, because long articles
/// begin with forms. Other spellings that an article names lead to it. The places
/// that a line cites are in the layer [placesLayer].
class PerseusLexicon {
  PerseusLexicon(PackInfo info) : result = ImportResult(PackBuilder(info));

  final ImportResult result;
  final _heads = <String>{};
  final _others = <(String, String)>[];
  final _places = PerseusPlaces();

  String get _language => result.pack.info.language;

  /// Greek in the Greek dictionary is in Beta Code, that in the Latin one is not.
  late final _isBeta = _language == 'grc';

  /// Adds the articles of one of the files.
  void add(String source) {
    _places.learn(source);
    for (final m in _entry.allMatches(source)) {
      final Iterable<XmlEvent> events;
      try {
        events = parseEvents(
          _perseusEntities(m[0]!),
          entityMapping: const XmlDefaultEntityMapping.html5(),
        ).toList();
      } on XmlException {
        result.warn('damaged article left out');
        continue;
      }
      _article(events);
    }
  }

  /// Adds the other spellings, when all articles are there.
  ImportResult finish() {
    for (final (spelling, headword) in _others) {
      if (_heads.add(fold(spelling, _language))) _write(spelling, [('→ $headword', const [])], '');
    }
    return result;
  }

  void _article(Iterable<XmlEvent> events) {
    final first = events.whereType<XmlStartElementEvent>().first;
    final headword = _headword(_attribute(first, 'key') ?? '');
    if (headword.isEmpty) return result.warn('article without a headword left out');
    final entryId = _attribute(first, 'id')?.trim();
    final senses = <_Sense>[_Sense('', 0)];
    final spellings = <String>[];
    String? rawPos;
    var hasGen = false;
    // With the meaning that they belong to.
    final translations = <(int, String)>[], others = <(int, String)>[];
    // Which elements are open, and whether what they hold is Greek in Beta Code.
    final open = <(String, bool)>[];
    final said = StringBuffer();
    var hidden = 0;
    // The number and the address of the citation that is open, and its text.
    (int, String)? cited;
    final printed = StringBuffer();
    final places = <(String, String)?>[];
    _places.begin();
    // Translations of the word stand before the places, those of the places after.
    var isExplained = false;
    for (final event in events) {
      if (event is XmlStartElementEvent) {
        final name = event.localName;
        if (_hidden.contains(name) && !event.isSelfClosing) hidden++;
        if (event.isSelfClosing) continue;
        if (name == 'cit' || name == 'bibl') isExplained = true;
        if (name == 'bibl' && hidden == 0) {
          senses.last.text.write('$_opens${places.length}$_named');
          cited = (places.length, _attribute(event, 'n') ?? '');
          printed.clear();
          places.add(null);
        }
        if (name == 'etym' && !_isBeta) senses.last.text.write('[');
        if (name == 'sense') {
          isExplained = false;
          senses.add(
            _Sense(
              _attribute(event, 'n') ?? '',
              int.tryParse(_attribute(event, 'level') ?? '') ?? 1,
            ),
          );
        }
        if (name == 'orth' || name == 'pos' || name == 'gen' || _translation(name)) said.clear();
        final language = _attribute(event, 'lang');
        open.add((
          name,
          _isBeta &&
              (language == null
                  ? open.isNotEmpty && open.last.$2 && !_english.contains(name)
                  : language == 'greek'),
        ));
      } else if (event is XmlEndElementEvent && open.isNotEmpty) {
        final (name, _) = open.removeLast();
        if (_hidden.contains(name)) hidden--;
        final text = _line('$said');
        if (name == 'orth') spellings.add(text);
        if (name == 'pos' && rawPos == null && senses.length == 1 && text.isNotEmpty) {
          rawPos = text;
        }
        if (name == 'gen' && senses.length == 1 && text.isNotEmpty) hasGen = true;
        if (cited case (final number, final address) when name == 'bibl' && hidden == 0) {
          places[number] = _places.place(address, _line('$printed'));
          senses.last.text.write(_closes);
          cited = null;
        }
        if (name == 'etym' && !_isBeta) senses.last.text.write(']');
        if (_translation(name) && hidden == 0 && (_isBeta || senses.length > 1)) {
          (isExplained ? others : translations).add((senses.length - 1, text));
        }
      } else if (event is XmlTextEvent || event is XmlCDATAEvent) {
        if (hidden > 0) continue;
        final raw = event is XmlTextEvent ? event.value : (event as XmlCDATAEvent).value;
        final text = open.isNotEmpty && open.last.$2 ? _greek(raw) : raw;
        senses.last.text.write(text);
        said.write(text);
        if (cited != null) printed.write(text);
      }
    }
    final number = _isBeta ? null : _attribute(first, 'n');
    final lines = [for (final l in _lines(senses)) _cited(l, places)];
    if (lines.isEmpty) return result.warn('article without a text left out');
    if (number != null) {
      final (text, found) = lines.first;
      final before = '$number. ';
      lines.first = (before + text, [for (final p in found) _moved(p, before.length)]);
    }
    _heads.add(fold(headword, _language));
    final gloss = _gloss(senses, translations);
    final posSource = rawPos ?? (hasGen ? 'noun' : '');
    final pos = normalizeLexiconPos(posSource);
    final preamble = _cited(_line(senses.first.text.toString()), places).$1.trim();
    final lexicalSenses = <LexicalSenseRecord>[];
    var order = 0;
    for (final sense in senses) {
      if (sense.level == 0) continue;
      final definition = _cited(_line(sense.text.toString()), places).$1.trim();
      if (definition.isEmpty) continue;
      order++;
      lexicalSenses.add(
        LexicalSenseRecord(
          id: entryId != null && entryId.isNotEmpty ? '$entryId.s$order' : '$headword.s$order',
          order: order,
          definition: definition,
          labels: [if (sense.label.trim().isNotEmpty) sense.label.trim()],
        ),
      );
    }
    final notes = <String>[
      if (lexicalSenses.isNotEmpty && preamble.isNotEmpty && preamble != headword) preamble,
    ];
    _write(
      headword,
      lines,
      gloss.isEmpty ? _gloss(senses, others) : gloss,
      entryId: entryId,
      pos: pos,
      partOfSpeech: pos.isNotEmpty ? pos : (rawPos?.isNotEmpty == true ? rawPos : null),
      senses: lexicalSenses,
      notes: notes,
    );
    for (final s in spellings.skip(1)) {
      if (_spelling(s, headword) case final other?) _others.add((other, headword));
    }
  }

  void _write(
    String headword,
    List<(String, List<CitedPlace>)> lines,
    String gloss, {
    String? entryId,
    String pos = '',
    String? partOfSpeech,
    List<LexicalSenseRecord> senses = const [],
    List<String> notes = const [],
  }) {
    final pack = result.pack;
    final start = pack.tokenCount;
    final ref = pack.passage(headword.replaceAll(' ', '_'));
    pack.annotations.add(
      Annotation('head', start, start, {
        'text': headword,
        if (entryId != null && entryId.isNotEmpty) 'entryId': entryId,
      }),
    );
    pack.token(
      headword,
      after: '\n',
      layers: {
        'lemma': headword,
        if (pos.isNotEmpty) 'pos': pos,
        if (gloss.isNotEmpty) 'gloss': gloss,
        if (entryId != null && entryId.isNotEmpty) 'entry-id': entryId,
      },
    );
    for (final (text, places) in lines) {
      pack.token(text, after: '\n', layers: {placesLayer: writePlaces(places)});
    }
    if (senses.isNotEmpty) {
      final record = LexicalEntryRecord(
        id: ref,
        headword: headword,
        language: pack.info.language,
        partOfSpeech: partOfSpeech,
        senses: senses,
        notes: notes,
        structure: 'explicit',
      );
      pack.annotations.add(
        Annotation('lexical', start, pack.tokenCount, {'json': jsonEncode(record.toJson())}),
      );
    }
  }

  /// Translations are in italics in the Latin dictionary, as are a few other things.
  bool _translation(String name) => name == 'tr' || !_isBeta && name == 'hi';

  /// The key of an article is its headword, with a number if there are several.
  String _headword(String key) {
    final plain = _entities(key).replaceAll(RegExp(r'\d+$|[<>^_]'), '');
    return _line(_isBeta ? _greek(plain) : plain);
  }

  /// What an article calls the word besides [headword], in full, or null if it
  /// gives only an ending. `adc.` beside `acclamo` is `adclamo`.
  String? _spelling(String text, String headword) {
    var other = withoutLengths(text).replaceAll(RegExp('[†*]'), '').trim();
    final short = RegExp(r'^(\p{L}{2,})[.-]$', unicode: true).firstMatch(other)?[1];
    if (short != null) {
      if (short.length >= headword.length ||
          short[0].toLowerCase() != headword[0].toLowerCase() ||
          short[short.length - 1] != headword[short.length - 1]) {
        return null;
      }
      other = '$short${headword.substring(short.length)}';
    }
    if (other.startsWith('-') || other.endsWith('-')) return null;
    other = other.replaceAll('-', '');
    if (!RegExp(r'^[\p{L}\p{M}]{3,}$', unicode: true).hasMatch(other)) return null;
    return fold(other, _language) == fold(headword, _language) ? null : other;
  }
}

/// Imports a single-file Perseus P4 XML lexicon (such as Charlton T. Lewis,
/// *An Elementary Latin Dictionary*, 1890) using [PerseusLexicon].
ImportResult importElementaryLewis(String source, PackInfo info) {
  final lexicon = PerseusLexicon(info)..add(source);
  final result = lexicon.finish();
  if (result.pack.passageCount == 0) {
    throw const FormatException('No dictionary entries found in Perseus XML');
  }
  return result;
}

class _Sense {
  _Sense(this.label, this.level);

  final String label;
  final int level;
  final text = StringBuffer();
}

final _entry = RegExp(r'<(entry(?:Free)?)\b.*?</\1>', dotAll: true);

/// Perseus P4 DTD entities absent from HTML5 (metrical ictus-macron and
/// Roman apostrophus reversed C).
String _perseusEntities(String xml) =>
    xml.replaceAll('&acutemacr;', '\u00AF\u0301').replaceAll('&cj;', '\u2183');

/// What readers do not need: remarks on the file, and misprints that are corrected.
const _hidden = {'note', 'sic', 'figure'};

/// What is not Greek, even within Greek.
const _english = {
  'bibl', 'author', 'title', 'biblScope', 'date', 'tr', 'abbr', 'gram', 'lbl', 'tns', 'mood', //
  'pos', 'number', 'per', 'placeName', 'name', 'hi', 'note',
};

String? _attribute(XmlStartElementEvent e, String name) =>
    e.attributes.where((a) => a.localName == name).firstOrNull?.value;

String _greek(String text) => betaCodeToGreek(text, lengths: true)
    .replaceAll("'", '’')
    // Before these a word is at its end too. Before an apostrophe it is not.
    .replaceAllMapped(RegExp(r'(\p{L}\p{M}*)σ(?=[)\]>"—|])', unicode: true), (m) => '${m[1]}ς');

String _entities(String text) =>
    text.replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&amp;', '&');

/// [text] without the marks of long and short vowels, which no text has.
String withoutLengths(String text) =>
    compose(String.fromCharCodes(decompose(text).where((r) => r != 0x304 && r != 0x306)));

/// Stand around a citation until its line is complete: before and after its
/// number, and at its end.
const _opens = '\uE000', _named = '\uE001', _closes = '\uE002';
final _citation = RegExp('$_opens(\\d+)$_named([^$_opens$_closes]*)$_closes');

/// [line] without the signs around its citations, and those with a known place.
(String, List<CitedPlace>) _cited(String line, List<(String, String)?> places) {
  final text = StringBuffer(), found = <CitedPlace>[];
  var at = 0;
  for (final m in _citation.allMatches(line)) {
    text.write(line.substring(at, m.start));
    final start = text.length;
    text.write(m[2]);
    if (places[int.parse(m[1]!)] case (final work, final ref) when m[2]!.isNotEmpty) {
      found.add((start: start, end: text.length, work: work, ref: ref));
    }
    at = m.end;
  }
  text.write(line.substring(at));
  return ('$text'.replaceAll(RegExp('$_opens\\d+$_named|$_closes'), ''), found);
}

CitedPlace _moved(CitedPlace p, int by) =>
    (start: p.start + by, end: p.end + by, work: p.work, ref: p.ref);

String _line(String text) => text
    .replaceAll(RegExp(r'\s+'), ' ')
    // Spaces do not belong to a citation.
    .replaceAllMapped(RegExp('($_opens\\d+$_named) '), (m) => ' ${m[1]}')
    .replaceAll(' $_closes', '$_closes ')
    .replaceAll(RegExp(' +'), ' ')
    // The files have line breaks around their elements.
    .replaceAll(RegExp(r' (?=[,;:)\]](?!\w))|(?<!\.) (?=\.(?! ?[.\d]))'), '')
    .replaceAllMapped(RegExp(r' ([,;:])(?=\p{L})', unicode: true), (m) => '${m[1]} ')
    .replaceAll(RegExp(r'(?<=[(\[]) '), '')
    .trim();

/// One line for each meaning with its number. A number is left out where there is
/// nothing to count, and where the next meaning has the same: then this is what
/// both have in common.
List<String> _lines(List<_Sense> senses) {
  final lines = <String>[];
  var before = '';
  for (final (i, s) in senses.indexed) {
    var label = s.label.trim().replaceAll(RegExp(r'[().]'), '');
    if (label == '0') label = '';
    if (label.isNotEmpty) {
      final next = senses.skip(i + 1).where((o) => o.level <= s.level).firstOrNull;
      final first = label == 'A' || label == 'I' || label == '1';
      if (next?.level == s.level && next!.label == s.label ||
          first && next?.level != s.level && _isFirst(senses, i)) {
        label = '';
      }
    }
    final text = _line('${s.text}');
    final line = [before, if (label.isNotEmpty) '$label.', text].where((t) => t.isNotEmpty);
    before = '';
    if (text.isEmpty) {
      before = line.join(' ');
    } else if (label.isEmpty && lines.length == 1 && i == 1) {
      lines.last = _line('${lines.last} ${line.join(' ')}');
    } else {
      lines.add(line.join(' '));
    }
  }
  return lines;
}

/// Whether no meaning beside that at [at] comes before it.
bool _isFirst(List<_Sense> senses, int at) {
  for (var i = at - 1; i > 0 && senses[i].level >= senses[at].level; i--) {
    if (senses[i].level == senses[at].level) return false;
  }
  return true;
}

/// The first of the [translations] of each main meaning, or the first few of all
/// if there is only one, without grammar in italics such as `gen. plur.`
String _gloss(List<_Sense> senses, List<(int, String)> translations) {
  final found = <(int, String)>[];
  for (final (sense, text) in translations) {
    final plain = text.replaceAll(RegExp(r'^[\s,;:.(]+|[\s,;:)]+$'), '');
    if (plain.length < 2 || plain.endsWith('.') && plain.length < 14) continue;
    if (!RegExp(r'^\p{L}', unicode: true).hasMatch(plain)) continue;
    found.add((sense, plain.length > 60 ? '${plain.substring(0, 58)}…' : plain));
  }
  // The highest level that has several meanings with a translation.
  final main = [
    for (var level = 1; level <= 3; level++)
      <String>{
        for (var i = 1; i < senses.length; i++)
          if (senses[i].level <= level)
            ?found.where((f) => f.$1 >= i && f.$1 < _end(senses, i)).firstOrNull?.$2,
      },
  ].where((m) => m.length > 1).firstOrNull;
  final out = <String>{};
  var length = 0;
  for (final text in {...?main, if ((main?.length ?? 0) < 4) ...found.map((f) => f.$2)}) {
    length += text.length;
    if (out.length >= 6 || out.isNotEmpty && length > 110) break;
    out.add(text);
  }
  return out.join('; ');
}

/// Where the meaning at [at] and those below it end.
int _end(List<_Sense> senses, int at) {
  var end = at + 1;
  while (end < senses.length && senses[end].level > senses[at].level) {
    end++;
  }
  return end;
}
