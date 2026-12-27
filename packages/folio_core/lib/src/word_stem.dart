import 'dart:math' as math;

/// What stays of a Latin or Greek word, in its folded [form], without its ending: `uerb` of `uerbum` and `uerbis`,
/// `λογ` of `λογοσ` and `λογουσ`. No dictionary is needed for it, so it is a guess: some words share what stays of
/// them, and irregular ones, such as `lex` and `legis`, have two. Of others the first six letters are taken.
String pairStem(String form, String language) {
  var word = form;
  final latin = language == 'la';
  if (latin && word.length > 6 && word.endsWith('que')) word = word.substring(0, word.length - 3);
  final endings = latin
      ? _latin
      : language == 'grc'
      ? _greek
      : const <Set<String>>[];
  for (var n = math.min(endings.length, word.length - _least); n > 0; n--) {
    if (endings[n - 1].contains(word.substring(word.length - n))) {
      word = word.substring(0, word.length - n);
      break;
    }
  }
  if (latin) {
    // The nominative of the third declension has less than the other cases: `sermo` and `sermonis`, `uirtus` and
    // `uirtutis`, `corpus` and `corporis`, `sapiens` and `sapientis`.
    if (word.endsWith('ns')) word = '${word.substring(0, word.length - 1)}t';
    for (final (end, less) in _longer) {
      if (word.length - less >= _least && word.endsWith(end)) {
        word = word.substring(0, word.length - less);
        break;
      }
    }
  }
  return word.length > 6 ? word.substring(0, 6) : word;
}

/// So many letters stay at least.
const _least = 3;

const _longer = [('ion', 3), ('on', 2), ('in', 2), ('or', 2), ('er', 2), ('tat', 2), ('tut', 2)];

/// The endings by their length.
List<Set<String>> _byLength(String endings) {
  final all = endings.split(RegExp(r'\s+'));
  return [
    for (var n = 1; n <= all.map((e) => e.length).reduce(math.max); n++)
      {
        for (final e in all)
          if (e.length == n) e,
      },
  ];
}

final _latin = _byLength(
  'orum arum ibus erum ium iae iam ius uum ebus ae am as em es ei ia ii io is os um us a e i o u '
  'abantur ebantur erentur arentur irentur issent abatur ebatur eretur aretur iretur iuntur untur '
  'antur entur erunt isset isse erint erant abant ebant erent arent irent abunt ebunt atur etur itur '
  'imus amus emus atis etis itis abat ebat eret aret iret abit ebit erat erit iunt unt ant ent ere '
  'are ire ari eri iri at et it',
);

final _greek = _byLength(
  'ουσ οισ ουσι ουσιν οιν ων ον οσ ου οι ω ο αισ αι αν ασ α ησ ην η ησι ησιν ασι ασιν εσι εσιν εσ ι '
  'ισ ιν σι σιν εωσ εων εισ ει εα ευσ ευ υσ υν υ ε εν οντοσ οντι οντα οντεσ οντων οντασ αντοσ αντι '
  'αντα αντεσ αντων αντασ εντοσ εντι εντα εντεσ εντων εντασ ουσα ουσησ ουσαν ουση ουσαι ουσων ουσασ '
  'ματοσ ματι ματα ματων μασι μασιν μα ομενοσ ομενου ομενω ομενον ομενοι ομενων ομενοισ ομενουσ '
  'ομενη ομενησ ομενην ομενα ομεναι ομενασ ουμενοσ ουμενον ουμενων ουμενου ομεν ετε ειν ομαι εται '
  'ονται εσθαι ετο οντο εσθε ασθαι ησθαι ουται ειται εισθαι ουσθαι ηται ηναι εναι ησει ηση ησαν ησασ '
  'ησεν ησε ησαι',
);
