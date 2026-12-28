import 'dart:math';

import 'talmud_lines.dart';

/// How the section of a gloss was found.
enum Found {
  /// Its chapter has only one.
  only,

  /// It names the section.
  section,

  /// It names a note of another commentary, whose mark stands in the section.
  note,

  /// It says "there" and nothing else, so it is on what the gloss before it is on.
  there,

  /// It quotes words of the section.
  words,
}

/// A chapter of a code, whose sections have the notes of its commentaries as marks.
class CodeChapter {
  CodeChapter(this.sections, this.notes);

  final List<String> sections;

  /// The section of each note, by the name of the commentary and its number.
  final Map<String, Map<int, int>> notes;
}

/// Glosses on the Shulchan Arukh and its commentaries, such as those of Akiva Eiger, begin with what they
/// explain: "Magen Avraham, note 11", "section 2, in the gloss", "there". See docs/DESIGN.md for how often
/// their places are right.
class Glosses {
  /// If they are on one commentary, [on] is its name in the marks.
  Glosses(this._chapters, {this.on})
    : _lines = TalmudLines([for (final chapter in _chapters) chapter.sections]);

  final List<CodeChapter> _chapters;
  final String? on;
  final TalmudLines _lines;

  /// The section of [chapter] for each of [comments], counted from 1, and how it was found, or null.
  List<({int section, Found how})?> of(int chapter, List<String> comments) {
    final CodeChapter(:sections, :notes) = _chapters[chapter];
    if (sections.length == 1) return [for (final _ in comments) (section: 1, how: Found.only)];
    final out = List<({int section, Found how})?>.filled(comments.length, null);
    final said = [for (final comment in comments) Opening.of(comment)];
    var on = this.on;
    for (final (i, opening) in said.indexed) {
      on = opening.commentary ?? on;
      if (opening.note case final note?) {
        if (_sectionOf(note, notes[on] ?? const {}) case final section?) {
          out[i] = (section: section, how: Found.note);
        }
      } else if (opening.section case final section? when section <= sections.length) {
        out[i] = (section: section, how: Found.section);
      } else if (opening.there && i > 0) {
        if (out[i - 1] case (:final section, how: _)) out[i] = (section: section, how: Found.there);
      }
    }
    // The others are in the order of the sections between those.
    for (var i = 0; i < out.length; i++) {
      if (out[i] != null) continue;
      var end = i;
      while (end < out.length && out[end] == null) {
        end++;
      }
      final before = i == 0 ? 1 : out[i - 1]!.section;
      final after = end == out.length ? sections.length : out[end]!.section;
      final lines = _lines.between(
        chapter,
        [for (final opening in said.sublist(i, end)) opening.quoted],
        min(before, after) - 1,
        max(before, after) - 1,
      );
      for (final (k, line) in lines.indexed) {
        if (line != null) out[i + k] = (section: line + 1, how: Found.words);
      }
      i = end;
    }
    return out;
  }

  /// The section of [note], or that of the notes before and after it, if they have the same.
  static int? _sectionOf(int note, Map<int, int> notes) {
    if (notes[note] case final section?) return section;
    final before = notes.keys.where((n) => n < note), after = notes.keys.where((n) => n > note);
    if (before.isEmpty || after.isEmpty) return null;
    final section = notes[before.reduce(max)];
    return section == notes[after.reduce(min)] ? section : null;
  }
}

/// What a gloss says at its beginning about its place.
class Opening {
  Opening({this.commentary, this.note, this.section, this.there = false, this.quoted = ''});

  factory Opening.of(String comment) {
    final text = comment.replaceAll(_tag, ' ').replaceAll('״', '"').replaceAll('׳', "'");
    String? commentary;
    int? note, section;
    var there = false, code = false, same = false, end = 0;
    final words = _word.allMatches(text).take(12).toList();
    for (var i = 0; i < words.length; i++) {
      final word = words[i][0]!;
      // What comes after the number of a note is a quotation, but "note 4 in Magen Avraham".
      if (note != null && (commentary != null || !_commentaries.containsKey(word.substring(1)))) {
        break;
      }
      final next = i + 1 < words.length ? _value(words[i + 1][0]!) : null;
      if (_there.contains(word)) {
        there = true;
      } else if (_same.contains(word)) {
        same = true;
      } else if (_commentaries[word] ?? _commentaries[word.replaceFirst(_in, '')] case final name?
          when commentary == null) {
        commentary = name;
        // "(Shakh 49)", without the word for note.
        if (next != null && RegExp(r'^(?:\)|\s\s)').hasMatch(text.substring(words[i + 1].end))) {
          note ??= next;
          i++;
        }
      } else if (_code.contains(word) || _code.contains(word.replaceFirst('ב', ''))) {
        code = true;
      } else if (_chapter.contains(word) && next != null) {
        i++;
      } else if (_note.contains(word) && next != null) {
        note ??= next;
        i++;
      } else if (_section.contains(word) && next != null) {
        section ??= next;
        i++;
      } else if (_noteIn.firstMatch(word)?[1] case final number? when _value(number) != null) {
        note ??= _value(number);
      } else if (_sectionIn.firstMatch(word)?[1] case final number? when _value(number) != null) {
        section ??= _value(number);
      } else {
        break;
      }
      end = words[min(i, words.length - 1)].end;
      // The words after the bracket are a quotation.
      if (RegExp(r'^\s*[\])]').hasMatch(text.substring(end))) break;
    }
    return Opening(
      commentary: commentary,
      // The section stands before the note, if both do.
      note: section == null ? note : null,
      section: section,
      // "There, in the gloss" can be another section of the same chapter.
      there: (same || there && !code && commentary == null) && note == null && section == null,
      quoted: commentary != null || note != null ? '' : text.substring(end).split(_ownWords).first,
    );
  }

  /// The commentary, as the marks call it.
  final String? commentary;
  final int? note, section;

  /// Whether it only says "there".
  final bool there;

  /// What it may quote from the code.
  final String quoted;
}

final _tag = RegExp('<[^>]+>');
final _word = RegExp('[\u05D0-\u05EA][\u05D0-\u05EA"\']*');

/// What a gloss says itself comes after "N. B.", "should be", "see" or "etc.".
final _ownWords = RegExp('נ"ב|כצ"ל|כו\'|וכו|[.:]');

const _there = {'שם'}, _same = {'הנ"ל'};

/// "In" or "see".
final _in = RegExp('^[בע]');
const _commentaries = {
  ...{'מג"א': 'Magen Avraham', 'מ"א': 'Magen Avraham', 'המג"א': 'Magen Avraham'},
  ...{'ט"ז': 'Turei Zahav', 'הט"ז': 'Turei Zahav', 'ש"ך': 'Siftei Kohen', 'הש"ך': 'Siftei Kohen'},
  ...{'נה"מ': 'Netivot HaMishpat, Beurim', 'ש"כ': 'Siftei Kohen', 'קצוה"ח': 'Ketzot HaChoshen'},
  ...{'ב"ש': 'Beit Shmuel', 'ח"מ': 'Chelkat Mechokek', 'סמ"ע': "Me'irat Einayim"},
};
const _code = {
  ...{'הג"ה', 'הגה', 'הגה"ה', 'הגהה', 'רמ"א', 'מחבר', 'המחבר', 'שו"ע', 'ש"ע', 'הש"ע', 'השו"ע'},
};
const _chapter = {'סימן', "סי'", 'סמן', "ססי'"};
const _note = {'ס"ק', 'סק', "ס''ק", 'סס"ק', 'רס"ק', 'אות'};
const _section = {'סעיף', "סעי'", "סע'", "ססעי'", "ס'"};
final _noteIn = RegExp('^[סר]?סק(["\u05D0-\u05EA][\u05D0-\u05EA"\']*)\$');
final _sectionIn = RegExp('^סס?((?:["\'][\u05D0-\u05EA]|[\u05D0-\u05EA]"[\u05D0-\u05EA])[\'"]?)\$');

const _values = {
  'א': 1, 'ב': 2, 'ג': 3, 'ד': 4, 'ה': 5, 'ו': 6, 'ז': 7, 'ח': 8, 'ט': 9, 'י': 10, 'כ': 20, //
  'ל': 30, 'מ': 40, 'נ': 50, 'ס': 60, 'ע': 70, 'פ': 80, 'צ': 90, 'ק': 100, 'ר': 200,
};

/// The number that [word] writes with letters, the greatest first.
int? _value(String word) {
  final values = [for (final c in word.replaceAll(RegExp('["\']'), '').split('')) _values[c]];
  if (values.isEmpty || values.length > 3) return null;
  var sum = 0;
  for (final (i, value) in values.indexed) {
    if (value == null || i > 0 && value >= values[i - 1]!) return null;
    sum += value;
  }
  return sum;
}
