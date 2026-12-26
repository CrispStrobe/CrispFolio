import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

import '../words/words.dart';

/// A place that the reader marked, perhaps with a note. It names the text too,
/// so it can be read when the text is no longer here.
class Mark {
  const Mark({
    required this.text,
    required this.title,
    required this.references,
    required this.ref,
    required this.words,
    this.note = '',
  });

  /// A mark at [passage] of [pack].
  factory Mark.at(Pack pack, int passage, [String note = '']) {
    return Mark(
      text: pack.info.id,
      title: pack.info.title,
      references: pack.info.references,
      ref: pack.refs[passage],
      words: openingWords(pack, passage),
      note: note,
    );
  }

  factory Mark.fromJson(Json j) => Mark(
    text: j['text'] as String,
    title: j['title'] as String,
    references: j['references'] as String,
    ref: j['ref'] as String,
    words: j['words'] as String,
    note: j['note'] as String? ?? '',
  );

  final String text, title, references, ref;

  /// The opening words of the passage.
  final String words;
  final String note;

  String get place => shownRef(ref, references);

  /// This mark at another place of its text.
  Mark movedTo(String ref) =>
      Mark(text: text, title: title, references: references, ref: ref, words: words, note: note);

  Json toJson() => {
    'text': text,
    'title': title,
    'references': references,
    'ref': ref,
    'words': words,
    if (note.isNotEmpty) 'note': note,
  };
}

/// The words by which a mark knows [passage] of [pack].
String openingWords(Pack pack, int passage) {
  final text = pack.passageText(passage).trim();
  return text.length <= 80
      ? text
      : '${text.substring(0, text.lastIndexOf(' ', 80).clamp(1, 80))} …';
}

/// The places of [marks] of one text in [pack], a newer edition of that text, where passages may
/// have other numbers. A passage is known by its opening words. A mark stays where it is if
/// they still stand there, or stand nowhere else or more than once.
List<Mark> marksIn(Pack pack, List<Mark> marks) {
  final at = {for (var i = 0; i < pack.passageCount; i++) pack.refs[i]: i};
  bool stays(Mark m) => switch (at[m.ref]) {
    final i? => openingWords(pack, i) == m.words,
    null => false,
  };
  final lost = {
    for (final m in marks)
      if (m.words.isNotEmpty && !stays(m)) m.words,
  };
  if (lost.isEmpty) return marks;
  final found = <String, List<int>>{};
  for (var i = 0; i < pack.passageCount; i++) {
    final words = openingWords(pack, i);
    if (lost.contains(words)) (found[words] ??= []).add(i);
  }
  final moved = [
    for (final m in marks)
      if (!stays(m) && found[m.words]?.length == 1)
        m.movedTo(pack.refs[found[m.words]!.single])
      else
        m,
  ];
  // Two marks cannot be at one place, so then all stay as they were.
  if (moved.map((m) => m.ref).toSet().length < moved.length) return marks;
  return moved..sort((a, b) => (at[a.ref] ?? at.length).compareTo(at[b.ref] ?? at.length));
}

/// The readings that the user chose for words that a program marked, by text, as
/// [choicesToJson] writes them.
typedef Choices = Map<String, List<Object?>>;

/// A portable backup of bookmarks, notes, last reading places, and chosen readings.
typedef MarksBackup = ({List<Mark> marks, Map<String, String> places, Choices choices});

/// All [marks], [places] and [choices] as a versioned JSON backup.
String marksAsJson(
  Iterable<Mark> marks, {
  Map<String, String> places = const {},
  Choices choices = const {},
}) =>
    '${const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'marks': [for (final m in marks) m.toJson()],
      if (places.isNotEmpty) 'places': places,
      if (choices.isNotEmpty) 'choices': choices,
    })}\n';

/// Reads a JSON backup written by [marksAsJson].
MarksBackup marksFromJson(String source) {
  final Object? decoded;
  try {
    decoded = jsonDecode(source);
  } on FormatException catch (e) {
    throw FormatException('Backup is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Backup must be a JSON object');
  }
  final version = decoded['version'];
  if (version != null && version != 1) {
    throw FormatException('Unsupported backup version: $version');
  }
  final rawMarks = decoded['marks'] ?? const <Object?>[];
  if (rawMarks is! List<Object?>) {
    throw const FormatException('Backup "marks" must be a list');
  }
  final marks = <Mark>[];
  for (final item in rawMarks) {
    if (item is! Map<String, Object?>) {
      throw const FormatException('Each bookmark must be a JSON object');
    }
    final text = item['text'], title = item['title'], references = item['references'];
    final ref = item['ref'], words = item['words'], note = item['note'];
    if (text is! String ||
        title is! String ||
        references is! String ||
        ref is! String ||
        words is! String ||
        note is! String?) {
      throw const FormatException('Bookmark is missing required text fields');
    }
    marks.add(
      Mark(
        text: text,
        title: title,
        references: references,
        ref: ref,
        words: words,
        note: note ?? '',
      ),
    );
  }
  final rawPlaces = decoded['places'] ?? const <String, Object?>{};
  if (rawPlaces is! Map<String, Object?>) {
    throw const FormatException('Backup "places" must be an object');
  }
  final places = <String, String>{};
  for (final entry in rawPlaces.entries) {
    final value = entry.value;
    if (value is! String) {
      throw const FormatException('Each reading place must be a string');
    }
    places[entry.key] = value;
  }
  final rawChoices = decoded['choices'] ?? const <String, Object?>{};
  if (rawChoices is! Map<String, Object?>) {
    throw const FormatException('Backup "choices" must be an object');
  }
  final choices = <String, List<Object?>>{};
  for (final MapEntry(:key, :value) in rawChoices.entries) {
    bool complete(Object? choice) => switch (choice) {
      [String _, String _, int _, String _] => true,
      _ => false,
    };
    if (value is! List<Object?> || !value.every(complete)) {
      throw const FormatException('Each chosen reading needs its place, word, number and marks');
    }
    choices[key] = value;
  }
  return (marks: marks, places: places, choices: choices);
}

/// All [marks] as Markdown, text by text, to keep or to work with elsewhere.
String marksAsMarkdown(Iterable<Mark> marks) {
  final byText = <String, List<Mark>>{};
  for (final m in marks) {
    (byText[m.title] ??= []).add(m);
  }
  return [
    for (final MapEntry(key: title, value: some) in byText.entries) ...[
      '# $title',
      '',
      for (final m in some) ...[
        '**${m.place}** ${m.words}',
        '',
        if (m.note.isNotEmpty) ...[m.note, ''],
      ],
    ],
  ].join('\n');
}
