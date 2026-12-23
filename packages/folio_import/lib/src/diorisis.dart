import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'beta_code.dart';
import 'report.dart';

/// Imports one text of the Diorisis Ancient Greek Corpus.
///
/// Each sentence is a passage, named `tlg<author>.tlg<work>.<sentence>`, and
/// each word a token with its dictionary form, word class and morphology.
/// Punctuation stays in the printed text. Words are written in Beta Code in
/// the source and in Unicode here.
ImportResult importDiorisis(String source, PackInfo info) {
  final document = XmlDocument.parse(source);
  final pack = PackBuilder(info);
  final warnings = <String, int>{};
  void warn(String problem) => warnings.update(problem, (n) => n + 1, ifAbsent: () => 1);

  String header(String name) => document.findAllElements(name).firstOrNull?.innerText.trim() ?? '';
  final author = header('tlgAuthor'), work = header('tlgId');

  for (final (i, sentence) in document.findAllElements('sentence').indexed) {
    final id = sentence.getAttribute('id') ?? '${i + 1}';
    pack.passage(
      [if (author.isNotEmpty) 'tlg$author', if (work.isNotEmpty) 'tlg$work', id].join('.'),
    );
    final children = sentence.children
        .whereType<XmlElement>()
        .where((e) => e.localName == 'word' || e.localName == 'punct')
        .toList();
    var words = 0;
    for (final (k, child) in children.indexed) {
      if (child.localName == 'punct') {
        final mark = child.getAttribute('mark') ?? '';
        if (mark.isEmpty || words == 0) continue;
        pack.attach('$mark${k == children.length - 1 ? '' : ' '}');
        continue;
      }
      final form = betaCodeToGreek(child.getAttribute('form') ?? '');
      if (form.isEmpty) {
        warn('word without a form');
        continue;
      }
      final lemma = child.getElement('lemma');
      final analyses = [
        for (final a in lemma?.findAllElements('analysis') ?? const <XmlElement>[])
          if (a.getAttribute('morph') case final morph? when morph.isNotEmpty) morph,
      ];
      pack.token(
        form,
        layers: {
          if (lemma?.getAttribute('entry') case final entry? when entry.isNotEmpty) 'lemma': entry,
          if (lemma?.getAttribute('POS') case final pos? when pos.isNotEmpty) 'pos': pos,
          if (analyses.isNotEmpty) 'morph': analyses.join('; '),
        },
      );
      words++;
    }
    if (words == 0) warn('sentence without words');
  }
  return ImportResult(pack, warnings);
}
