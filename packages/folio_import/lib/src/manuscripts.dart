import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

/// The New Testament as the Münster service names its books.
const _books = {
  'MAT': 'Matt', 'MRK': 'Mark', 'LUK': 'Luke', 'JHN': 'John', 'ACT': 'Acts', 'ROM': 'Rom', //
  '1CO': '1Cor', '2CO': '2Cor', 'GAL': 'Gal', 'EPH': 'Eph', 'PHP': 'Phil', 'COL': 'Col',
  '1TH': '1Thess', '2TH': '2Thess', '1TI': '1Tim', '2TI': '2Tim', 'TIT': 'Titus',
  'PHM': 'Phlm', 'HEB': 'Heb', 'JAS': 'Jas', '1PE': '1Pet', '2PE': '2Pet', '1JN': '1John',
  '2JN': '2John', '3JN': '3John', 'JUD': 'Jude', 'REV': 'Rev',
};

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
