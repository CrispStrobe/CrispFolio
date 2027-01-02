import 'fold.dart';
import 'latin_tables_vm.dart' if (dart.library.js_interop) 'latin_tables_web.dart' as latin_tables;
import 'pack.dart';

/// Experimental keys for lexical alignment, separate from edition annotations.
Map<String, String> alignmentForms(Pack pack) {
  final terms = pack.layer('form')!.terms;
  final forms = {for (var i = 0; i < terms.length; i++) terms[i]};
  return switch (familyOf(pack.info.language)) {
    'latin' => latinAlignmentForms(forms),
    'german' => germanAlignmentForms(forms),
    _ => const {},
  };
}

/// Alignment keys only. Never assign a sense, resolve a homograph or
/// change how an edition displays the original token.
Map<String, String> latinAlignmentForms(Iterable<String> forms) {
  final known = <String, String>{};
  for (final form in forms) {
    final lemmas = {for (final r in latin_tables.sharedLookupLatin(form)) fold(r.lemma, 'la')};
    if (lemmas.length == 1 && lemmas.single.isNotEmpty) known[form] = lemmas.single;
  }
  return known;
}

Map<String, String> germanAlignmentForms(Set<String> forms) {
  // Require a visible base and multiple attested family members.
  // Never pick between competing analyses of the same form.
  final candidates = <String, Set<String>>{};
  void add(String base, Iterable<String> family) {
    final observed = family.where(forms.contains).toSet();
    if (observed.length < 3) return;
    for (final word in observed) {
      (candidates[word] ??= <String>{}).add(base);
    }
  }

  for (final base in forms) {
    if (base.length < 4) continue;
    if (base.endsWith('en') && base.length >= 6) {
      final root = base.substring(0, base.length - 2);
      add(base, [
        for (final suffix in ['en', 'e', 'st', 't', 'te', 'ten', 'test', 'tet', 'end'])
          '$root$suffix',
        'ge${root}t',
      ]);
    }
    add(base, [
      base,
      for (final suffix in ['e', 'es', 'er', 'em', 'en', 's', 'ern']) '$base$suffix',
    ]);
  }
  return {
    for (final entry in candidates.entries)
      if (entry.value.length == 1) entry.key: entry.value.single,
  };
}
