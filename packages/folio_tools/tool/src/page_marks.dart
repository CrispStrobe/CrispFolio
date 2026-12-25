import 'package:folio_core/folio_core.dart';

final _number = RegExp(r'^[\dIl]*\d[\dIlo]*[a-e]?$');

/// The number of a sheet at the foot of a page: `Plat. W. II. Th. I. Bd. [18]`.
final _sheet = RegExp(r'^(P?[Ll]at?|Pla)$'), _dash = RegExp(r'\s*[—–-]+\s*$');

/// [pack] without the numbers of its pages and sheets, which a program read as words of
/// the text. So a word that goes on overleaf is only broken by its hyphen. For texts
/// that write their own numbers in words.
Pack withoutPageMarks(Pack pack) {
  final text = pack.layer('text')!, after = pack.layer('after')!;
  final out = PackBuilder(pack.info);
  for (var p = 0; p < pack.passageCount; p++) {
    final words = <({String word, String after})>[];
    var lead = pack.lead(p);
    final end = pack.end(p);
    for (var t = pack.start(p); t < end; t++) {
      final word = text.value(t);
      var last = t;
      if (_sheet.hasMatch(word) && t + 1 < end && text.value(t + 1).startsWith('W')) {
        // Up to and with the volume, `Bd`, and what stands in brackets after it.
        for (var i = t + 2; i < end && i < t + 8; i++) {
          if (text.value(i).startsWith('Bd')) {
            last = i;
            if (after.value(i).contains(RegExp(r'[\[{(]')) && i + 1 < end) last = i + 1;
            break;
          }
        }
        if (last == t) last = -1;
      } else if (!_number.hasMatch(word)) {
        last = -1;
      }
      if (last < 0) {
        words.add((word: word, after: after.value(t)));
        continue;
      }
      final gone = after.value(last);
      t = last;
      if (words.isEmpty) {
        lead = '';
        continue;
      }
      // `— 17 —` is one mark; a hyphen before it belongs to the word.
      final before = words.removeLast();
      final broken = RegExp(r'^[-=»«]').firstMatch(before.after)?[0];
      final rest = gone.contains(RegExp(r'^\W*[—–-]'))
          ? before.after.replaceFirst(_dash, ' ')
          : before.after;
      words.add((
        word: before.word,
        after: broken != null
            ? '$broken '
            : rest.trim().isEmpty
            ? ' '
            : '${rest.trimRight()} ',
      ));
    }
    if (words.isEmpty) continue;
    out.passage(pack.refs[p], lead: lead);
    for (final w in words) {
      out.token(w.word, after: w.after);
    }
  }
  return Pack.open(out.build());
}
