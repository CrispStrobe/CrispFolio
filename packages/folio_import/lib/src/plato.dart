import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports rows of the Plato Reader corpus: a JSON list of `{"ref","text"}`,
/// one row per Stephanus section, with speaker sigla already in the text. The
/// sections stay the passages, because that is how Plato is cited and how a
/// translation finds its place; each speaker begins a line in them, and the layer [speakerLayer]
/// says who it is.
ImportResult importPlato(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final turns = _Turns(info);
  final rows = jsonDecode(source);
  if (rows is! List) throw const FormatException('Plato text is not a list');
  for (final row in rows) {
    if (row is! Map) throw const FormatException('Plato row is not an object');
    final ref = row['ref'];
    final text = row['text'];
    if (ref is! String || text is! String) {
      throw const FormatException('Plato row needs ref and text');
    }
    if (ref.isEmpty || text.trim().isEmpty) continue;
    final lines = _turns(text.replaceAll(RegExp(r'\s+'), ' ').trim());
    turns.read(lines, (marks) => addPassage(result.pack, ref, lines, marks: marks));
  }
  turns.attach(result.pack);
  return result;
}

/// [text] with a line for each speaker's turn.
String _turns(String text) => text.replaceAllMapped(_speaker, (_) => '\n');

/// The space before a speaker: Greek sigla in capitals, of which the younger
/// Socrates has two, `ΝΕ. ΣΩ.` or `Y. Soc.`, and in the English translations the names that
/// they use. `Yes.` and `Certainly.` look the same but are answers, and a name can
/// end a sentence: `is true, Socrates. Socrates. Perhaps.` has one speaker.
final _speaker = RegExp(
  r'(?<!ΝΕ\.) (?=[Α-Ω]{2,5}\. )'
  r'|(?<=[.?!…;:—–"”’'
  "'"
  r')\]])(?<!\bY\.) (?=(?:Alc|An|Ap|Ath|Boy|Call|Ceph|Chaer|Clin|Cl|Cleit|Com|Cratylus|Cri|Crit|Crito|Dem|'
  r'Echecrates|EU|Eud|Euthyphro|Fr|Gorg|Herm|Hermogenes|Hipp|Ion|Lach|Lys|Meg|Mel|Men|Nic|'
  r'Phaedo|Phaedrus|Phi|Pol|Pro|SO|SOC|Soc|Socrates|Str|TERP|THEAET|THEO|The|Theaet|Theo|Tim|'
  r'Y\. Soc)\. ["“”‘’'
  "'"
  r'(\[—–A-Z.…])',
  unicode: true,
);

/// Who says what, by the names that begin the turns. They go on from one section to the next.
///
/// Quick exchanges without names, `Ἔστι ταῦτα; — Ναί.`, are no turns: one person plays both parts
/// there, as Socrates does when Callicles will not answer any more.
class _Turns {
  _Turns(PackInfo info)
    : _names = [
        for (final person
            in (_persons[RegExp(r'^tlg0059\.tlg(\d{3})\.').firstMatch(info.id)?[1]] ?? '').split(
              ' ',
            ))
          if (person.isNotEmpty)
            person.split('|')[info.language == 'grc' ? 0 : 1].replaceAll('_', ' '),
      ];

  final List<String> _names;

  /// Where each begins to speak.
  final _found = <({int at, String speaker})>[];

  /// Reads a section, which [add] adds to the pack and tells at which words the turns begin.
  void read(String text, List<int> Function(List<int> marks) add) {
    final turns = [
      for (final m in _sign.allMatches(text))
        if (_named(m[2]!) case final speaker?)
          // `Socrates.` may as well end a sentence, but not `Soc.`
          if (m[1] == null || !_word.hasMatch(m[1]!) || plainName(m[2]!) != plainName(speaker))
            (at: m.end - m[2]!.length - 1, speaker: speaker),
    ];
    final tokens = add([for (final t in turns) t.at]);
    for (final (i, t) in turns.indexed) {
      _found.add((at: tokens[i], speaker: t.speaker));
    }
  }

  /// The only one in the dialogue whose name begins so: `ΚΡ.` is Crito in one and Cratylus in another.
  String? _named(String sign) {
    final plain = plainName(
      sign == 'ΝΕ. ΣΩ'
          ? 'ΝΕ'
          : sign == 'Y. Soc'
          ? 'Y'
          : sign,
    );
    final all = _names.where((name) => plainName(name).startsWith(plain)).toList();
    return all.length == 1 ? all.single : null;
  }

  void attach(PackBuilder pack) {
    if (_found.isEmpty) return;
    final layer = List.filled(pack.tokenCount, '');
    for (final (i, t) in _found.indexed) {
      final end = i + 1 < _found.length ? _found[i + 1].at : layer.length;
      layer.fillRange(t.at, end, t.speaker);
    }
    pack.layer(speakerLayer, layer);
  }
}

final _word = RegExp(r'[\p{L},]', unicode: true);

/// A name with a full stop: at the beginning of a line or after a dash, or, with something before it, elsewhere.
final _sign = RegExp(
  r'(?:^|(?<=\n)|[—–] ?|([^\s—–]) +)<?'
  r'((?:ΝΕ\. |Y\. )?(?:[A-Z][A-Za-z]{1,11}|[Α-Ω]{2,5}))\.(?=[\s>])',
  unicode: true,
);

/// The persons of each dialogue by its number, in Greek and in English. The *Republic* and others are told by one.
const _persons = {
  '001': 'Σωκράτης|Socrates Εὐθύφρων|Euthyphro',
  '003': 'Σωκράτης|Socrates Κρίτων|Crito',
  '004': 'Φαίδων|Phaedo Ἐχεκράτης|Echecrates',
  '005': 'Σωκράτης|Socrates Ἑρμογένης|Hermogenes Κρατύλος|Cratylus',
  '006':
      'Σωκράτης|Socrates Θεαίτητος|Theaetetus Θεόδωρος|Theodorus Εὐκλείδης|Eucleides Τερψίων|Terpsion',
  '007': 'Ξένος|Stranger Θεαίτητος|Theaetetus Θεόδωρος|Theodorus Σωκράτης|Socrates',
  '008': 'Ξένος|Stranger Νεώτερος_Σωκράτης|Younger_Socrates Θεόδωρος|Theodorus Σωκράτης|Socrates',
  '009': 'Ἀπολλόδωρος|Apollodorus Ἑταῖρος|Companion',
  '011': 'Σωκράτης|Socrates Πρώταρχος|Protarchus Φίληβος|Philebus',
  '012': 'Σωκράτης|Socrates Φαῖδρος|Phaedrus',
  '013': 'Σωκράτης|Socrates Ἀλκιβιάδης|Alcibiades',
  '014': 'Σωκράτης|Socrates Ἀλκιβιάδης|Alcibiades',
  '015': 'Σωκράτης|Socrates Ἑταῖρος|Friend',
  '017': 'Σωκράτης|Socrates Θεάγης|Theages Δημόδοκος|Demodocus',
  '019':
      'Σωκράτης|Socrates Λάχης|Laches Νικίας|Nicias Λυσίμαχος|Lysimachus Μελησίας|Melesias Παῖδες|Sons',
  '021': 'Σωκράτης|Socrates Κρίτων|Crito',
  '022': 'Σωκράτης|Socrates Ἑταῖρος|Friend',
  '023': 'Σωκράτης|Socrates Καλλικλῆς|Callicles Πῶλος|Polus Γοργίας|Gorgias Χαιρεφῶν|Chaerephon',
  '024': 'Σωκράτης|Socrates Μένων|Meno Παῖς|Boy Ἄνυτος|Anytus',
  '025': 'Σωκράτης|Socrates Ἱππίας|Hippias',
  '026': 'Σωκράτης|Socrates Ἱππίας|Hippias Εὔδικος|Eudicus',
  '027': 'Σωκράτης|Socrates Ἴων|Ion',
  '028': 'Σωκράτης|Socrates Μενέξενος|Menexenus',
  '029': 'Σωκράτης|Socrates Κλειτοφῶν|Cleitophon',
  '031': 'Σωκράτης|Socrates Τίμαιος|Timaeus Κριτίας|Critias Ἑρμοκράτης|Hermocrates',
  '032': 'Σωκράτης|Socrates Τίμαιος|Timaeus Κριτίας|Critias Ἑρμοκράτης|Hermocrates',
  '033': 'Σωκράτης|Socrates Ἑταῖρος|Companion',
  '034': 'Ἀθηναῖος|Athenian Κλεινίας|Clinias Μέγιλλος|Megillus',
  '035': 'Ἀθηναῖος|Athenian Κλεινίας|Clinias',
};
