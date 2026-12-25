import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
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
List<ManuscriptTranscript> manuscriptTranscripts(String xml) {
  final XmlElement root;
  try {
    root = XmlDocument.parse(xml).rootElement;
  } on XmlException {
    throw const FormatException('The answer from Münster cannot be read');
  }
  final order = <String>[];
  final texts = <String, List<String>>{};
  final corrections = <String, List<ManuscriptCorrection>>{};

  for (final ab in root.findAllElements('ab')) {
    final ref = _bkvRef(ab.getAttribute('n'));
    if (ref == null) continue;
    final words = texts.putIfAbsent(ref, () {
      order.add(ref);
      return <String>[];
    });
    final corrs = corrections.putIfAbsent(ref, () => <ManuscriptCorrection>[]);
    _collectAb(ab, words, corrs);
  }

  return [
    for (final ref in order)
      if (texts[ref]!.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim() case final text
          when text.isNotEmpty)
        (ref: ref, text: compose(text), corrections: corrections[ref]!),
  ];
}

/// Turns an NTVMR `teiraw` XML transcription of a single manuscript into a
/// Bible-referenced [ImportResult] pack that can stand beside other editions.
ImportResult importManuscriptTranscript(String xml, PackInfo info) {
  final verses = manuscriptTranscripts(xml);
  final pack = PackBuilder(
    info.references == 'bible'
        ? info
        : PackInfo.fromJson({...info.toJson(), 'references': 'bible'}),
  );
  for (final v in verses) {
    final marks = addPassage(pack, v.ref, v.text);
    final start = marks.isEmpty ? pack.tokenCount : marks.first;
    final end = pack.tokenCount;
    for (final c in v.corrections) {
      final label = [
        if (c.orig.isEmpty) '(om.)' else c.orig,
        '→',
        if (c.corr.isEmpty) '(om.)' else c.corr,
        if (c.hand case final h? when h.isNotEmpty) '($h)',
      ].join(' ');
      pack.annotations.add(Annotation('note', start, end, {'series': 'Correction', 'text': label}));
    }
  }
  return ImportResult(pack);
}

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

void _collectAb(XmlElement ab, List<String> words, List<ManuscriptCorrection> corrections) {
  for (final child in ab.children) {
    if (child is! XmlElement) continue;
    switch (child.localName) {
      case 'w':
        final word = _wordText(child);
        if (word.isNotEmpty) words.add(word);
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
        String? origText;
        final corrList = <({String text, String? hand})>[];
        for (final rdg in child.findElements('rdg')) {
          final type = rdg.getAttribute('type') ?? '';
          final text = _rdgText(rdg);
          if (type == 'orig') {
            origText = text;
          } else if (type == 'corr') {
            corrList.add((text: text, hand: rdg.getAttribute('hand')));
          }
        }
        final shown = origText ?? corrList.firstOrNull?.text ?? '';
        if (shown.isNotEmpty) words.add(shown);
        for (final c in corrList) {
          if (c.text != (origText ?? '')) {
            corrections.add((orig: origText ?? '', corr: c.text, hand: c.hand));
          }
        }
      default:
        // Recurse into grouping elements such as <seg> or <supplied> wrapping <w>.
        _collectAb(child, words, corrections);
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
