import 'package:folio_core/folio_core.dart';

import 'beta_code.dart';
import 'report.dart';
import 'running_text.dart';

/// Reads a text of the Diorisis corpus (Vatri and McGillivray). Its words are in
/// Beta Code. Its places are those of the edition, such as 1.2.3 for a book, chapter
/// and section. Where a program could not decide between analyses, all are kept.
ImportResult importDiorisis(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info)), line = RunningText(result.pack);
  final step = RegExp(
    r'<sentence\b([^>]*)>|<word\b([^>]*?)(/>|>([\s\S]*?)</word>)|<punct\b([^>]*)/?>',
  );
  for (final m in step.allMatches(source)) {
    if (m[1] != null) {
      final location = attributesOf(m[1]!)['location']?.trim() ?? '';
      if (location.isNotEmpty) line.at(location.replaceAll(RegExp(r'\s+'), '_'));
    } else if (m[5] != null) {
      line.sign(attributesOf(m[5]!)['mark'] ?? '');
    } else {
      final form = betaCodeToGreek(attributesOf(m[2]!)['form'] ?? '');
      if (form.isEmpty) {
        result.warn('word without a form');
        continue;
      }
      final inner = m[4] ?? '';
      final lemma = attributesOf(RegExp(r'<lemma\b([^>]*)>').firstMatch(inner)?[1] ?? '');
      final forms = {
        for (final a in RegExp(r'<analysis\b([^>]*)>').allMatches(inner))
          ?attributesOf(a[1]!)['morph'],
      };
      line.word(form, {
        'lemma': compose(lemma['entry'] ?? ''),
        'pos': _diorisisClasses[lemma['POS']] ?? lemma['POS'] ?? '',
        'morph': forms.join('; '),
      });
    }
  }
  return result;
}

const _diorisisClasses = {
  'adjective': 'adj', 'adverb': 'adv', 'article': 'det', 'conjunction': 'conj', //
  'interjection': 'intj', 'numeral': 'num', 'particle': 'ptcl', 'preposition': 'prep',
  'pronoun': 'pron', 'proper': 'name', 'irregular': '', 'exclam': 'intj',
};
