/// How a text stands on the page.
enum ReadingView {
  /// Only the text.
  text,

  /// The meaning below each word, and a translation below each sentence.
  words,

  /// Each sentence with its translation below it.
  lines,

  /// Text and translation in two columns.
  columns;

  /// What cannot be shown without a second text.
  bool get needsAnother => this == lines || this == columns;
}
