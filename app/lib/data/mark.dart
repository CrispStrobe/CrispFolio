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
    final text = pack.passageText(passage).trim();
    return Mark(
      text: pack.info.id,
      title: pack.info.title,
      references: pack.info.references,
      ref: pack.refs[passage],
      words: text.length <= 80
          ? text
          : '${text.substring(0, text.lastIndexOf(' ', 80).clamp(1, 80))} …',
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

  Json toJson() => {
    'text': text,
    'title': title,
    'references': references,
    'ref': ref,
    'words': words,
    if (note.isNotEmpty) 'note': note,
  };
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
