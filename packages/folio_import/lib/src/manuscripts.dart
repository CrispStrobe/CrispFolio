import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tei_states.dart';
import 'tokenise.dart';

/// The New Testament as the Münster service names its books.
const _books = {
  'MAT': 'Matt', 'MRK': 'Mark', 'LUK': 'Luke', 'JHN': 'John', 'ACT': 'Acts', 'ROM': 'Rom', //
  '1CO': '1Cor', '2CO': '2Cor', 'GAL': 'Gal', 'EPH': 'Eph', 'PHP': 'Phil', 'COL': 'Col',
  '1TH': '1Thess', '2TH': '2Thess', '1TI': '1Tim', '2TI': '2Tim', 'TIT': 'Titus',
  'PHM': 'Phlm', 'HEB': 'Heb', 'JAS': 'Jas', '1PE': '1Pet', '2PE': '2Pet', '1JN': '1John',
  '2JN': '2John', '3JN': '3John', 'JUD': 'Jude', 'REV': 'Rev',
};

/// The 27 books of the New Testament in NTVMR BKV order (`B01`..`B27`).
const _bkvBooks = [
  'MAT', 'MRK', 'LUK', 'JHN', 'ACT', 'ROM', '1CO', '2CO', 'GAL', //
  'EPH', 'PHP', 'COL', '1TH', '2TH', '1TI', '2TI', 'TIT', 'PHM',
  'HEB', 'JAS', '1PE', '2PE', '1JN', '2JN', '3JN', 'JUD', 'REV',
];

/// The books for which Münster had readings in December 2026.
const manuscriptBooks = {'MAT': 'Matthew', 'MRK': 'Mark', 'ACT': 'Acts', 'REV': 'Revelation'};

/// Whom to name for what [manuscriptReadings] gives.
const manuscriptCredit =
    'New Testament Virtual Manuscript Room, Institut für Neutestamentliche Textforschung, '
    'Münster, CC BY, https://ntvmr.uni-muenster.de';

/// Where the readings of the manuscripts for a verse such as `MRK.1.1` can be
/// asked for, or null outside of the New Testament.
Uri? manuscriptsAddress(String ref) {
  final m = RegExp(r'^(\w{3})\.(\d+)\.(\d+)$').firstMatch(ref);
  final book = _books[m?[1]];
  return book == null
      ? null
      : Uri.https('ntvmr.uni-muenster.de', '/community/vmr/api/variant/apparatus/get/', {
          'indexContent': '$book.${m![2]}.${m[3]}',
          'includeBaseline': 'ECM',
        });
}

/// Converts a Gregory-Aland witness siglum (such as `01`, `01*`, `03C1`,
/// `P45`, `33`, `L844`) into its NTVMR numeric `docID`, or null if it is not a
/// Greek Gregory-Aland manuscript.
int? manuscriptDocId(String witness) {
  final clean = witness.trim();
  if (clean.isEmpty) return null;
  final papyrus = RegExp(r'^[Pp](\d{1,3})(?:[*CcVvSs]\w*)?$').firstMatch(clean);
  if (papyrus != null) {
    final n = int.parse(papyrus[1]!);
    return n > 0 ? 10000 + n : null;
  }
  final lectionary = RegExp(r'^[Ll](\d{1,4})(?:[*CcVvSs]\w*)?$').firstMatch(clean);
  if (lectionary != null) {
    final n = int.parse(lectionary[1]!);
    return n > 0 ? 40000 + n : null;
  }
  final majuscule = RegExp(r'^0(\d{1,3})(?:[*CcVvSs]\w*)?$').firstMatch(clean);
  if (majuscule != null) {
    final n = int.parse(majuscule[1]!);
    return n > 0 ? 20000 + n : null;
  }
  final minuscule = RegExp(r'^([1-9]\d{0,3})(?:[*CcVvSs]\w*)?$').firstMatch(clean);
  if (minuscule != null) {
    return 30000 + int.parse(minuscule[1]!);
  }
  return null;
}

/// Where the TEI transcription of a single Gregory-Aland [witness] (such as
/// `01`, `03`, `P66`, `33`) for a New Testament verse, chapter, or book [ref]
/// (such as `MRK.1.1`, `MRK.1`, or `MRK`) can be fetched from Münster.
Uri? manuscriptTranscriptAddress(String witness, String ref) {
  final docId = manuscriptDocId(witness);
  if (docId == null) return null;
  final m = RegExp(r'^(\w{3})(?:\.(\d+)(?:\.(\d+))?)?$').firstMatch(ref);
  final book = _books[m?[1]];
  if (book == null) return null;
  final index = [book, ?m?[2], ?m?[3]].join('.');
  return Uri.https('ntvmr.uni-muenster.de', '/community/vmr/api/transcript/get/', {
    'docID': '$docId',
    'indexContent': index,
    'format': 'teiraw',
  });
}

/// A scribal correction recorded inside a single manuscript transcription.
typedef ManuscriptCorrection = ({String orig, String corr, String? hand});

/// One verse from a single manuscript's transcription in Münster.
typedef ManuscriptTranscript = ({String ref, String text, List<ManuscriptCorrection> corrections});

/// Parses an NTVMR `teiraw` XML response from [manuscriptTranscriptAddress]
/// into diplomatic verse transcriptions.
List<ManuscriptTranscript> manuscriptTranscripts(String xml) => [
  for (final v in _verses(_document(xml)))
    if (v.words.isNotEmpty)
      (
        ref: v.ref,
        text: v.words.join(' '),
        corrections: [
          for (final p in v.places)
            for (final c in p.corrections)
              if (c.text != p.orig) (orig: p.orig, corr: c.text, hand: c.hand),
        ],
      ),
];

XmlDocument _document(String xml) {
  try {
    return XmlDocument.parse(xml);
  } on XmlException {
    throw const FormatException('The answer from Münster cannot be read');
  }
}

/// A place where another hand has changed something: which words it is about, what the scribe wrote
/// and who has what instead.
typedef _Corrected = ({
  int from,
  int to,
  String orig,
  String? scribe,
  List<({String text, String? hand})> corrections,
});
typedef _Verse = ({String ref, List<String> words, List<_Corrected> places});

/// The verses of a transcript. One that only a corrector has is without words: in Sinaiticus the
/// scribe left out Mark 1:33.
List<_Verse> _verses(XmlDocument document) {
  final verses = <String, _Verse>{};
  for (final ab in document.findAllElements('ab')) {
    final ref = _bkvRef(ab.getAttribute('n'));
    if (ref == null) continue;
    _collectAb(ab, verses[ref] ??= (ref: ref, words: [], places: []));
  }
  return [
    for (final v in verses.values)
      if (v.words.isNotEmpty || v.places.isNotEmpty) v,
  ];
}

/// Turns an NTVMR `teiraw` XML transcription of a single manuscript into a
/// Bible-referenced [ImportResult] pack that can stand beside other editions. The text is that of the
/// scribe, and each corrector has a state of its own.
ImportResult importManuscriptTranscript(String xml, PackInfo info) {
  final document = _document(xml), verses = _verses(document);
  final pack = PackBuilder(
    info.references == 'bible'
        ? info
        : PackInfo.fromJson({...info.toJson(), 'references': 'bible'}),
  );
  final result = ImportResult(pack), states = TeiStates(document, result), hands = <String>{};
  // Those that the header does not name wrote on what the scribe had written.
  String handOf(String? name, String other) {
    final id = name == null || name.trim().isEmpty
        ? other
        : name.trim().split(RegExp(r'\s+')).join('_');
    hands.add(id);
    return id;
  }

  for (final v in verses) {
    // Where each word begins.
    final at = <int>[0];
    for (final w in v.words) {
      at.add(at.last + w.length + 1);
    }
    final text = v.words.join(' '), first = pack.tokenCount;
    addPassage(pack, v.ref, text);
    final spans = tokenSpans(text);
    for (final (:from, :to, :orig, :scribe, :corrections) in v.places) {
      final place = states.nextPlace();
      for (final (text: reading, :hand, shown: isShown) in [
        (text: orig, hand: handOf(scribe, _scribe), shown: true),
        for (final c in corrections)
          (text: c.text, hand: handOf(c.hand, 'corrector'), shown: false),
      ]) {
        final mark = (
          start: at[from],
          end: to > from ? at[to] - 1 : at[from],
          type: 'reading',
          data: {
            'text': reading,
            'wit': hand,
            'app': place,
            if (isShown) 'shown': 'yes' else 'kind': 'correction',
          },
        );
        pack.annotations.add(exactMark(mark, first, spans, text, v.ref));
      }
    }
  }
  final scribe = hands.contains(_scribe) ? _scribe : hands.firstOrNull;
  states.addHands([
    for (final h in hands) TextState(h, kind: StateKind.hand, base: h == scribe ? null : scribe),
  ]);
  states.addTo(pack, const {});
  return result;
}

/// The first hand, as Münster calls it.
const _scribe = 'firsthand';

final _booksByName = {for (final MapEntry(:key, :value) in _books.entries) value: key};

/// The place that `B02K1V1` or `Mark.1.1` names. Münster uses both, depending
/// on the manuscript.
String? _bkvRef(String? n) {
  if (n == null) return null;
  final m = RegExp(r'^(?:B(\d{2})K|(\w+)\.)(\d+)[V.](\d+)$').firstMatch(n.trim());
  if (m == null) return null;
  final book = m[1] == null ? _booksByName[m[2]] : _bkvBooks.asMap()[int.parse(m[1]!) - 1];
  return book == null ? null : '$book.${int.parse(m[3]!)}.${int.parse(m[4]!)}';
}

void _collectAb(XmlElement ab, _Verse verse) {
  final words = verse.words;
  void add(String written) =>
      words.addAll(compose(written).split(RegExp(r'\s+')).where((w) => w.isNotEmpty));
  for (final child in ab.children) {
    if (child is! XmlElement) continue;
    switch (child.localName) {
      case 'w':
        final word = compose(_wordText(child));
        // The end of a word that began on the page before.
        if (words.isNotEmpty && const {'M', 'F'}.contains(child.getAttribute('part'))) {
          words.last += word;
        } else {
          add(word);
        }
      case 'pc':
        final mark = child.innerText.trim();
        if (mark.isNotEmpty) {
          if (words.isNotEmpty) {
            words[words.length - 1] = '${words.last}$mark';
          } else {
            words.add(mark);
          }
        }
      case 'gap':
        words.add('[…]');
      case 'app':
        String? orig, scribe;
        final corrections = <({String text, String? hand})>[];
        for (final rdg in child.findElements('rdg')) {
          final type = rdg.getAttribute('type') ?? '';
          final text = compose(_rdgText(rdg)), hand = rdg.getAttribute('hand');
          if (type == 'orig') {
            orig = text;
            scribe = hand;
          } else if (type == 'corr') {
            corrections.add((text: text, hand: hand));
          }
        }
        final from = words.length;
        add(orig ?? corrections.firstOrNull?.text ?? '');
        if (corrections.isEmpty) continue;
        verse.places.add((
          from: from,
          to: words.length,
          orig: orig ?? '',
          scribe: scribe,
          corrections: corrections,
        ));
      default:
        // Recurse into grouping elements such as <seg> or <supplied> wrapping <w>.
        _collectAb(child, verse);
    }
  }
}

String _rdgText(XmlElement rdg) {
  final parts = <String>[];
  void collect(XmlElement e) {
    for (final child in e.children) {
      if (child is XmlText) {
        parts.add(child.value);
      } else if (child is XmlElement) {
        if (child.localName == 'gap') {
          parts.add('[…]');
        } else if (child.localName != 'w' && child.descendantElements.any(_isWord)) {
          collect(child);
        } else {
          parts.add(_wordText(child));
        }
      }
    }
  }

  collect(rdg);
  return parts.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
}

bool _isWord(XmlElement e) => e.localName == 'w';

String _wordText(XmlElement element) {
  final out = StringBuffer();
  void walk(XmlNode node) {
    if (node is XmlText) {
      out.write(node.value.replaceAll(RegExp(r'\s+'), ''));
      return;
    }
    if (node is! XmlElement) return;
    switch (node.localName) {
      case 'lb' || 'cb' || 'pb' || 'note':
        return;
      case 'gap':
        out.write('[…]');
        return;
      case 'supplied':
        out.write('[');
        for (final c in node.children) {
          walk(c);
        }
        out.write(']');
        return;
      default:
        for (final c in node.children) {
          walk(c);
        }
    }
  }

  for (final c in element.children) {
    walk(c);
  }
  return out.toString();
}

/// What a group of witnesses has at a place.
enum ReadingKind {
  reading,

  /// The same words as a reading, spelled in another way.
  spelling,

  /// A slip of the pen.
  slip,

  /// The witness could stand for several readings.
  unclear,

  /// The page is lost or cannot be read.
  missing,
}

/// One reading of a place. [label] is its letter in the edition, and [text] is
/// empty where the witnesses leave the words out. The witness `..` stands for
/// all that are not named elsewhere at the place.
typedef ManuscriptReading = ({ReadingKind kind, String label, String text, List<String> witnesses});

/// A place in a verse where manuscripts differ, with the word [after] which it
/// stands, and its readings. The first is that of the edition.
typedef ManuscriptPlace = ({String? after, List<ManuscriptReading> readings});

/// Reads an answer from [manuscriptsAddress]. Places where all agree are left
/// out.
List<ManuscriptPlace> manuscriptReadings(String xml) {
  final XmlElement root;
  try {
    root = XmlDocument.parse(xml).rootElement;
  } on XmlException {
    throw const FormatException('The answer from Münster cannot be read');
  }
  String tidy(String? s) =>
      compose((s ?? '').replaceAll('&gt;', '>').replaceAll(RegExp(r'\s+'), ' ').trim());
  final words = tidy(root.getAttribute('baselineReading')).split('|');
  return [
    for (final place in root.findAllElements('segment'))
      if ([
            for (final r in place.findAllElements('segmentReading'))
              if (tidy(r.getAttribute('label')) case final label)
                (
                  kind: _kindOf(label),
                  label: label,
                  text: switch (tidy(r.getAttribute('reading'))) {
                    'om.' || 'om' => '',
                    final text => text,
                  },
                  witnesses: tidy(
                    r.getAttribute('witnesses'),
                  ).split(' ').where((w) => w.isNotEmpty).toList(),
                ),
          ]
          case final readings when readings.where((r) => r.kind != ReadingKind.missing).length > 1)
        (after: _wordBefore(place.getAttribute('wordsegs'), words), readings: readings),
  ];
}

/// The state in [manuscriptVerse] for all the manuscripts that the edition does not name in the verse.
const otherManuscripts = 'others';

/// The text of a verse with the readings of all manuscripts that Münster's answer to [manuscriptsAddress]
/// names, so that [TextStates] can say what each of them has. Null if there are none for the verse.
Pack? manuscriptVerse(String ref, String xml) {
  final XmlElement root;
  try {
    root = XmlDocument.parse(xml).rootElement;
  } on XmlException {
    throw const FormatException('The answer from Münster cannot be read');
  }
  String tidy(String? s) => compose((s ?? '').replaceAll('&gt;', '>').trim());
  final words = [
    for (final w in tidy(root.getAttribute('baselineReading')).split('|'))
      if (w.isNotEmpty) w,
  ];
  final segments = root.findAllElements('segment').toList();
  if (words.isEmpty || segments.isEmpty) return null;
  final pack = PackBuilder(
    PackInfo(
      id: 'muenster',
      title: ref,
      language: 'grc',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: manuscriptCredit,
      source: '${manuscriptsAddress(ref) ?? 'https://ntvmr.uni-muenster.de'}',
      references: 'bible',
    ),
  )..passage(ref);
  final bare = <String>[];
  for (final w in words) {
    // Marks are not part of the readings, so they are not part of the word.
    final mark = RegExp(r'[.,;·:]*$').firstMatch(w)!.start;
    bare.add(w.substring(0, mark));
    pack.token(bare.last, after: '${w.substring(mark)} ');
  }
  final all = <String>{},
      places =
          <
            ({
              int from,
              int to,
              List<(Map<String, String>, Set<String>)> readings,
              Set<String> elsewhere,
            })
          >[];
  for (final s in segments) {
    final numbers = [
      ...RegExp(r'\d+').allMatches(s.getAttribute('wordsegs') ?? '').map((m) => int.parse(m[0]!)),
    ];
    if (numbers.isEmpty) continue;
    // Words have even numbers, and the gaps between them odd ones. Also a place can begin or end with a gap.
    final from = (numbers.first - 1) ~/ 2;
    final to = numbers.last.isEven ? numbers.last ~/ 2 : (numbers.last - 1) ~/ 2;
    // Readings of other words than these would give a text that nobody has.
    if (from > words.length || to > words.length || to < from) return null;
    final here = bare.sublist(from, to).join(' ');
    final readings = <(Map<String, String>, Set<String>)>[], elsewhere = <String>{};
    for (final r in s.findAllElements('segmentReading')) {
      final label = tidy(r.getAttribute('label')), kind = _kindOf(label);
      final read = tidy(r.getAttribute('reading')).replaceFirst(_parallel, '').trim();
      final text = kind == ReadingKind.missing || _omitted.hasMatch(read) ? '' : read;
      final witnesses = {
        for (final w in tidy(r.getAttribute('witnesses')).split(RegExp(r'\s+')))
          // In a long place, `…` says that the places within it name them.
          if (w.isNotEmpty && w != '…') _siglum(w.replaceAll(RegExp(r'[\[\]]'), '')),
      };
      // Where a longer place says what they have, the places within it do not.
      if (label == 'zu') {
        elsewhere.addAll(witnesses);
        continue;
      }
      all.addAll(witnesses);
      readings.add((
        {
          'text': text,
          if (kind == ReadingKind.missing) 'kind': NoReading.missing,
          if (kind == ReadingKind.unclear) 'kind': NoReading.unclear,
          if (kind == ReadingKind.reading && text == here) 'shown': 'true',
        },
        witnesses,
      ));
    }
    if (readings.isEmpty) continue;
    places.add((from: from, to: to, readings: readings, elsewhere: elsewhere));
  }
  all.remove(TextStates.rest);
  for (final (i, place) in places.indexed) {
    final named = {...place.elsewhere, for (final (_, w) in place.readings) ...w};
    for (final (data, witnesses) in place.readings) {
      pack.annotations.add(
        Annotation('reading', place.from, place.to, {
          ...data,
          'app': '$i',
          'wit': [
            for (final w in witnesses)
              if (w != TextStates.rest) w,
            // All the other manuscripts, but not Fathers and versions. Of a corrector, it is his scribe.
            if (witnesses.contains(TextStates.rest)) otherManuscripts,
            if (witnesses.contains(TextStates.rest))
              for (final w in all)
                if (!named.contains(w) && _greek.hasMatch(w) && !named.contains(_scribeOf(w))) w,
          ].join(' '),
        }),
      );
    }
  }
  pack.states.addAll([
    for (final w in all)
      if (_scribeOf(w) case final scribe when scribe != w) TextState(w, base: scribe),
  ]);
  return Pack.open(pack.build());
}

/// The verse from which a reading may come, as in `χριστου [Mt 1,1]`, and what a longer reading says of shorter ones.
final _parallel = RegExp(r'\s*(?:\[.*\]|\(cf\..*\))\s*$'), _omitted = RegExp(r'^om\.?$');

/// A manuscript in Greek, such as `P45`, `01`, `1739S`, `L844`, and its first hand or a corrector.
final _greek = RegExp(r'^((?:P|L|0)?\d+S?\d?)(?:C\d?|A|K|T)?$');

/// The siglum without what the edition says of the reading: `V` that it seems to be there, `r` and `f` that it is spelled in
/// another way or wrong. The first hand (`*`) has the text of the manuscript.
String _siglum(String written) => written.replaceFirstMapped(_remarks, (m) => m[1]!);
final _remarks = RegExp(r'^((?:P|L|0)?\d+S?\d?(?:C\d?|A|K|T)?)(?:\(?\*\)?)?[rfV]*$');

String _scribeOf(String siglum) => _greek.firstMatch(siglum)?[1] ?? siglum;

ReadingKind _kindOf(String label) => switch (label) {
  'zz' => ReadingKind.missing,
  _ when label.startsWith('z') => ReadingKind.unclear,
  _ when RegExp(r'^[a-y]+o\d*n?\d*$').hasMatch(label) => ReadingKind.spelling,
  _ when RegExp(r'^[a-y]+n\d*$').hasMatch(label) => ReadingKind.slip,
  _ => ReadingKind.reading,
};

/// Words have even numbers, and the gaps between them odd ones.
String? _wordBefore(String? numbers, List<String> words) {
  final first = int.tryParse(numbers?.split(RegExp(r'\D')).first ?? '');
  final at = first == null ? 0 : (first - 1) ~/ 2;
  return at < 1 || at > words.length ? null : words[at - 1];
}
