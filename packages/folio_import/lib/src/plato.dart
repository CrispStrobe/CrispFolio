import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports rows of the Plato Reader corpus: a JSON list of `{"ref","text"}`,
/// one row per Stephanus section, with speaker sigla already in the text. The
/// sections stay the passages, because that is how Plato is cited and how a
/// translation finds its place; each speaker begins a line in them.
ImportResult importPlato(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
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
    addPassage(result.pack, ref, _turns(text.replaceAll(RegExp(r'\s+'), ' ').trim()));
  }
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
