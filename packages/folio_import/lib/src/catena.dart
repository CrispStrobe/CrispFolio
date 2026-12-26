import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tei.dart';

/// Imports a catena, a commentary made of extracts from the Fathers. Each paragraph is a
/// passage, and most begin with the name of the one whose words they are: `Ὠριγένους.`
///
/// The names are recognised although the scanned editions have them in dozens of forms
/// (`Ὠριφένουσ`, `Κυτίλλου`), with titles and works (`Κυρίλλου Ἀλεξανδρείας ἐκ τῶν Θησαυρῶν`),
/// and in parentheses. `Τοῦ αὐτοῦ` is whoever spoke last. A paragraph without a name is a
/// verse of the Bible or an extract that the edition ascribes to nobody: it gets none.
ImportResult importCatena(String source, PackInfo info) {
  final result = importTei(source, info, cited: true, everyParagraph: true);
  markSpeakers(result.pack);
  return result;
}

/// Writes [speakerLayer] for a text whose passages may begin with the name of a Father.
void markSpeakers(PackBuilder pack) {
  final words = pack.words, layer = List.filled(words.length, '');
  String? last;
  for (final MapEntry(key: ref, value: (start, end)) in pack.places.entries) {
    if (ref.split('.').last.startsWith('head')) continue;
    for (final (:who, :from, :to) in speakersNamed(_opening(pack, words, start, end))) {
      final speaker = who == _same ? last : who;
      last = speaker == _nobody ? null : speaker;
      if (last != null) layer.fillRange(start + from, start + to, last);
    }
  }
  if (layer.any((s) => s.isNotEmpty)) pack.layer(speakerLayer, layer);
}

/// The words up to the first stop, or none if that is too far.
List<String> _opening(PackBuilder pack, List<String> words, int start, int end) {
  for (var i = start; i < end && i < start + 16; i++) {
    if (pack.after(i).contains(RegExp('[.·:;]'))) return words.sublist(start, i + 1);
  }
  // `Τοῦ Αὐτοῦ` often has no stop.
  return words.sublist(start, end < start + 3 ? end : start + 3);
}

const _same = '=', _nobody = '-';

/// The authors whom the [opening] words of an extract name, and which of the words do so.
/// Two if it is of both: `Ἀπολιναρίου καὶ Θεοδώρου Ἡρακλείας`.
///
/// `=` is the one who spoke before, and `-` nobody, as `Ἐξ ἀνεπιγράφου`.
List<({String who, int from, int to})> speakersNamed(List<String> opening) {
  final first = _speaker(opening, 0);
  if (first == null || first.who == _same || first.who == _nobody) return [?first];
  final next = first.to + 1;
  if (next >= opening.length || _plain(opening[first.to]) != 'και') return [first];
  return [first, ?_speaker(opening, next)];
}

({String who, int from, int to})? _speaker(List<String> opening, int from) {
  final plain = [for (final w in opening) _plain(w)];
  var at = from;
  // Titles, and letters that refer to notes.
  while (at < plain.length &&
      (_titles.contains(plain[at]) || plain[at].isEmpty && !_digit.hasMatch(opening[at]))) {
    at++;
  }
  if (at == plain.length || _notNames.contains(plain[at])) return null;
  final word = plain[at], rest = plain.sublist(at + 1);
  // `Κυρίγγου.` alone is a name, whatever the scan made of it.
  final first = _like(word, _names.keys, more: opening.length == 1 ? 1 : 0);
  if (first == null) return null;
  if (first == 'αυτου') {
    // `Αὐτοῦ γὰρ` begins a sentence, and `Τοῦ αὐτοῦ` an extract.
    return at == from || plain[at - 1] == 'εξ' ? null : (who: _same, from: from, to: at + 1);
  }
  if (rest.isNotEmpty) {
    // `Σευηριανὸς δέ φησιν`, but not `Ἰωάννης ἐκήρυξε`.
    if (first != 'κλημεντοσ' && _nominative.hasMatch(word)) {
      if (!rest.take(2).any((w) => w.startsWith('φησ')) &&
          _like(rest.first, _places.keys) == null) {
        return null;
      }
    } else if (_particles.contains(rest.first)) {
      return null;
    } else if (opening.length > 3 &&
        rest.first.length > 2 &&
        !_after.any(rest.first.startsWith) &&
        _like(rest.first, _places.keys) == null) {
      return null;
    }
  }
  final own = rest.takeWhile((w) => w != 'και').take(5).toList();
  final place = [for (final w in own) ?_like(w, _places.keys)].firstOrNull;
  return (
    who: _byPlace[first]?[_places[place]] ?? _names[first]!,
    from: from,
    to: place == null ? at + 1 : at + 2 + own.indexWhere((w) => _like(w, _places.keys) == place),
  );
}

final _digit = RegExp('[0-9]');
final _nominative = RegExp('[οη]σ\$');
const _particles = {'τε', 'δε', 'γαρ', 'μεν', 'ουν'};

/// Words that look like a name.
const _notNames = {'βασιλειαν', 'βασιλεια', 'βασιλειασ', 'βασιλει', 'κληθεντοσ'};

String _plain(String word) =>
    fold(word, 'grc').toLowerCase().replaceAll('ς', 'σ').replaceAll(RegExp('[^α-ω]'), '');

const _titles = {
  'εξ',
  'του',
  'ου', 'υ',
  'το',
  'τοτ',
  'εν',
  'αγιου',
  'αγιοισ',
  'μακαριου',
  'πατροσ',
  'ημων',
  'αββα',
  'οσιου', //
};

/// What may follow the name in a longer opening.
const _after = [
  'αρχιεπισκοπ', 'επισκοπ', 'πρεσβυτ', 'μοναχ', 'μονακ', 'διακον', 'εκ', 'εξ', 'απο', 'κατα', //
  'εισ',
  'προσ',
  'περι',
  'επιστολ',
  'και',
  'ομοιωσ',
  'του',
  'εν',
  'απολογ',
  'ψαλμ',
  'στρωματ',
  'παιδαγωγ',
  'σχολιον', 'θησαυρ', 'ευαγγελ', 'γραφ',
];

const _names = {
  'αυτου': _same,
  'ανεπιγραφου': _nobody,
  'ανεπιγραφον': _nobody,
  'σχολιον': _nobody,
  'αλλοσ': _nobody,
  'αλλωσ': _nobody,
  'χρυσοστομου': 'John Chrysostom',
  'χρυσοστομοσ': 'John Chrysostom',
  // Without a surname only in the catenae on the letters of Paul.
  'ιωαννου': 'John Chrysostom',
  'ιωαλλου': 'John Chrysostom',
  'ιωαννησ': 'John Chrysostom',
  'κυριλλου': 'Cyril of Alexandria',
  'κυριλλοσ': 'Cyril of Alexandria',
  'θεοδωρητου': 'Theodoret of Cyrus',
  'θεοδωριτου': 'Theodoret of Cyrus',
  'θεοδωρητοσ': 'Theodoret of Cyrus',
  'θεοδωρου': 'Theodore of Mopsuestia',
  'θεοδωροσ': 'Theodore of Mopsuestia',
  'αμμωνιου': 'Ammonius of Alexandria',
  'ωριγενουσ': 'Origen',
  'ωριγενησ': 'Origen',
  'σευηριανου': 'Severian of Gabala',
  'σευηριανοσ': 'Severian of Gabala',
  'σευηρου': 'Severus of Antioch',
  'γενναδιου': 'Gennadius of Constantinople',
  'φωτιου': 'Photius',
  'απολιναριου': 'Apollinaris of Laodicea',
  'απολλιναριου': 'Apollinaris of Laodicea',
  'διδυμου': 'Didymus the Blind',
  'οικουμενιου': 'Oecumenius',
  'διοδωρου': 'Diodore of Tarsus',
  'ευσεβιου': 'Eusebius of Caesarea',
  'ευσεβιοσ': 'Eusebius of Caesarea',
  'βασιλειου': 'Basil of Caesarea',
  'ισιδωρου': 'Isidore of Pelusium',
  'τιτου': 'Titus of Bostra',
  'αθανασιου': 'Athanasius of Alexandria',
  'κλημεντοσ': 'Clement of Alexandria',
  'μαξιμου': 'Maximus Confessor',
  'γρηγοριου': 'Gregory',
  'γρηγοριοσ': 'Gregory',
  'ειρηναιου': 'Irenaeus of Lyon',
  'ακακιου': 'Acacius of Caesarea',
  'ησυχιου': 'Hesychius of Jerusalem',
  'μεθοδιου': 'Methodius',
  'διονυσιου': 'Dionysius',
  'επιφανιου': 'Epiphanius',
  'ιουστινου': 'Justin Martyr',
  'θαλασσιου': 'Thalassius',
};

/// Sees and surnames, which tell those with one name from each other.
const _places = {
  'καισαρειασ': 'Caesarea',
  'παμφιλου': 'Caesarea',
  'εμισησ': 'Emesa',
  'ηρακλειασ': 'Heraclea',
  'μομψουεστιασ': 'Mopsuestia',
  'μοναχου': 'monk',
  'αλεξανδρειασ': 'Alexandria',
  'αντιοχειασ': 'Antioch',
  'νυσσησ': 'Nyssa',
  'θεολογου': 'Nazianzus',
  'ναζιανζου': 'Nazianzus',
  'δαμασκηνου': 'Damascus',
  'δαμασκεωσ': 'Damascus',
  'αρεοπαγιτου': 'Areopagus',
  'πηλουσιωτου': 'Pelusium',
  'πρεσβυτερου': 'presbyter',
  'γαβαλων': 'Gabala',
  'βοστρων': 'Bostra',
  'ιεροσολυμων': 'Jerusalem',
  'χρυσοστομου': 'golden',
  'χρυσοστομοσ': 'golden',
};

const _byPlace = {
  'θεοδωρου': {'Heraclea': 'Theodore of Heraclea', 'monk': 'Theodore the Monk'},
  'ευσεβιου': {'Emesa': 'Eusebius of Emesa'},
  'ιωαννου': {'Damascus': 'John of Damascus'},
  'κυριλλου': {'Jerusalem': 'Cyril of Jerusalem'},
  'γρηγοριου': {'Nyssa': 'Gregory of Nyssa', 'Nazianzus': 'Gregory of Nazianzus'},
  'διονυσιου': {'Areopagus': 'Pseudo-Dionysius', 'Alexandria': 'Dionysius of Alexandria'},
};

/// The one of [known] that [word] is, with at most two wrong letters if it is long. Of
/// short words nothing is guessed, unless they stand alone, for which [more] is allowed.
String? _like(String word, Iterable<String> known, {int more = 0}) {
  String? best;
  var least = 9;
  for (final name in known) {
    final allowed = switch (name.length) {
      < 6 => 0,
      6 => more,
      < 9 => 1 + more,
      _ => 2 + more,
    };
    if ((name.length - word.length).abs() > allowed) continue;
    final d = _distance(word, name);
    if (d <= allowed && d < least) (best, least) = (name, d);
  }
  return best;
}

int _distance(String a, String b) {
  var row = List.generate(b.length + 1, (i) => i);
  for (var i = 0; i < a.length; i++) {
    final next = [i + 1];
    for (var j = 0; j < b.length; j++) {
      final changed = row[j] + (a[i] == b[j] ? 0 : 1);
      final shorter = row[j + 1] + 1, longer = next[j] + 1;
      next.add([changed, shorter, longer].reduce((x, y) => x < y ? x : y));
    }
    row = next;
  }
  return row.last;
}
