import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show arabicDisplayLemma, chainBankId;
import 'package:material_ui/material_ui.dart';

import '../data/arabic_study.dart';
import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'crisp_nlp.dart' show analysisInfo;

/// Transliterate each radical independently. In particular و and ي are
/// consonants in a root, even where an inflected form has a long vowel.
String arabicRootDmg(String root) =>
    camelRoot(root)?.split('').map((r) => transliterate(r, 'ar')!).join('-') ?? '';

typedef _Example = ({String word, String gloss, String source});

// Use the same reviewed root words as the offline Munqidh cards. The gloss
// belongs to a specific family member, not automatically to every derivative.
const _headwords = {
  'نبأ': 'نبي',
  'رسل': 'رسالة',
  'ضلل': 'ضلالة',
  'يقن': 'يقين',
  'حقق': 'حقيقة',
  'برهن': 'برهان',
  'دلل': 'دليل',
};

_Example? _offlineExample(String root) {
  if (root == 'حول') {
    return (
      word: 'حَالَ',
      gloss: tr('to change, to shift'),
      source:
          'Lane, Arabic–English Lexicon · حول · حَالَ، حِيلَة\n'
          'https://www.laneslexicon.com/word/حيلة/n9590',
    );
  }
  final headword = _headwords[root];
  if (headword == null) return null;
  final entry = arabicLexeme(headword);
  if (entry == null || entry.root != root) return null;
  return (
    word: entry.rootWord,
    gloss: trMessage(entry.rootGloss),
    source: 'Lane, Arabic–English Lexicon · $root · ${entry.laneHeadword}',
  );
}

/// A single cited member of the exact root family. Prefer a simple verb
/// to a derived verb or noun, and never surface empty/hypothetical entries.
({String word, String gloss, String source})? chainBankRootExample(
  String root,
  Iterable<CompactLexicalJson> entries,
) {
  _Example? best;
  var score = 0;
  for (final entry in entries) {
    if (entry['root'] != root || entry['lemma'] is! String) continue;
    final definitions = entry['definitions'];
    if (definitions is! List<Object?>) continue;
    final gloss = definitions
        .whereType<CompactLexicalJson>()
        .where((d) => d['language'] == 'en')
        .map((d) => d['text'])
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .firstOrNull;
    if (gloss == null) continue;
    final word = arabicDisplayLemma(entry);
    if (word.isEmpty) continue;
    final rank = entry['pos'] != 'verb'
        ? 1
        : compactLexicalFold('ar', word) == root
        ? 3
        : 2;
    if (rank <= score) continue;
    best = (
      word: word,
      gloss: gloss,
      source: [
        'Arabic ChainBank 1.3 · Camel Morph 1.0 · CC BY 4.0',
        entry['reference'],
        entry['id'],
      ].whereType<String>().join('\n'),
    );
    score = rank;
    if (rank == 3) break;
  }
  return best;
}

/// Compact root and source-bearing family example. Only a matching lemma
/// receives a lexical gloss of its own.
class ArabicRootSummary extends StatelessWidget {
  const ArabicRootSummary({
    super.key,
    required this.root,
    this.lemma,
    this.action,
    this.showFamily = true,
  });

  final String root;
  final String? lemma;
  final Widget? action;
  final bool showFamily;

  @override
  Widget build(BuildContext context) {
    final radicals = camelRoot(root);
    if (radicals == null) return const SizedBox.shrink();
    final known = showFamily ? _offlineExample(radicals) : null;
    final study = known == null && showFamily ? ShelfScope.maybeOf(context)?.arabicStudy : null;
    if (study == null) return _body(context, radicals, known);

    study.load();
    final chain = arabicStudyAssets.firstWhere((a) => a.id == chainBankId);
    return ListenableBuilder(
      listenable: study,
      builder: (context, _) => study.has(chain)
          ? _LocalExample(
              key: ValueKey((study, radicals)),
              study: study,
              root: radicals,
              builder: (example) => _body(context, radicals, example),
            )
          : _body(context, radicals, null),
    );
  }

  Widget _body(BuildContext context, String radicals, _Example? example) {
    final theme = Theme.of(context).textTheme;
    final style = readingStyle(context, 'ar', 16, typed: true);
    Widget arabic(String text) =>
        SelectableText(text, textDirection: TextDirection.rtl, style: style);
    Widget latin(String text) =>
        SelectableText(text, textDirection: TextDirection.ltr, style: theme.bodyMedium);
    Widget line(List<Widget> children) =>
        Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: children);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        line([
          Text(tr('Root'), style: theme.labelMedium),
          arabic(radicals.split('').join(' ')),
          latin(arabicRootDmg(radicals)),
          ?action,
          if (example != null)
            analysisInfo(
              context,
              '${example.source}\n\nDMG · Deutsche Morgenländische Gesellschaft',
              title: tr('Source evidence'),
            ),
        ]),
        if (example != null) ...[
          line([
            arabic(example.word),
            latin(transliterate(example.word, 'ar')!),
            SelectableText(example.gloss, style: theme.bodyMedium),
          ]),
          if (radicals == 'حول' && lemma != null && compactLexicalFold('ar', lemma!) == 'حيلة')
            line([
              arabic('حِيلَة'),
              latin('ḥīla'),
              SelectableText(tr('stratagem, expedient'), style: theme.bodyMedium),
            ]),
        ],
      ],
    );
  }
}

class _LocalExample extends StatefulWidget {
  const _LocalExample({
    required super.key,
    required this.study,
    required this.root,
    required this.builder,
  });

  final ArabicStudy study;
  final String root;
  final Widget Function(_Example?) builder;

  @override
  State<_LocalExample> createState() => _LocalExampleState();
}

class _LocalExampleState extends State<_LocalExample> {
  late final _example = _read(widget.study, widget.root);

  // The compact root index avoids building the full generated-form table.
  Future<_Example?> _read(ArabicStudy study, String root) async {
    final chain = arabicStudyAssets.firstWhere((a) => a.id == chainBankId);
    final pack = await study.store.open(chain);
    final page = await pack.lookupPage(
      'ar',
      root,
      field: CompactLexicalQuery.root,
      fold: false,
      limit: 16,
    );
    return chainBankRootExample(root, page.entries);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Example?>(
    future: _example,
    builder: (context, result) => widget.builder(result.data),
  );
}
