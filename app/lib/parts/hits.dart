import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../pages/reader_page.dart';
import '../theme.dart';
import '../words/words.dart';
import 'passage_text.dart';

/// Whether a pack is a text to read, not a dictionary or a commentary.
bool isText(PackInfo info) => const {'bible', 'plain'}.contains(info.references);

// What a layer has, as in `gloss:"to kill"`, is no word of the text.
final _otherSpellingsWord = RegExp(
  r'''\p{L}+:"[^"]*"|(?<=^|[\s"-])([\p{L}\p{M}'’]+)(?=$|[\s"])''',
  unicode: true,
);

/// The query [source] with `~` after every plain word, or null if there is
/// nothing to add it to.
String? withOtherSpellings(String source) {
  final trimmed = source.trim();
  final wider = trimmed.replaceAllMapped(
    _otherSpellingsWord,
    (m) => m[1] == null ? m[0]! : '${m[0]}~',
  );
  return wider == trimmed ? null : wider;
}

/// Offers to search again for other spellings.
class OtherSpellings extends StatelessWidget {
  const OtherSpellings({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(onPressed: onPressed, child: Text(tr('Include other spellings'))),
  );
}

/// A passage found by a search, with the words found marked.
class HitTile extends StatelessWidget {
  const HitTile(this.pack, this.hit, this.query, {super.key, this.onTap});

  final Pack pack;
  final Hit hit;
  final Query query;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shelf = ShelfScope.of(context);
    final info = pack.info;
    final rtl = info.rightToLeft;
    final start = pack.start(hit.passage), end = pack.end(hit.passage);
    var from = start, to = end;
    if (end - start > 80) {
      final span = hit.spans.first;
      from = span.start - 20 < start ? start : pack.writtenWord(span.start - 20).$1;
      to = span.end + 20 > end ? end : pack.writtenWord(span.end + 19).$2;
    }
    return InkWell(
      onTap: onTap ?? () => openReader(context, info.id, ref: pack.refs[hit.passage], query: query),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              shownRef(pack.refs[hit.passage], info.references),
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              textAlign: rtl ? TextAlign.right : TextAlign.left,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.tertiary),
            ),
            PassageText(
              pack: pack,
              from: from,
              to: to,
              lead: from > start ? '… ' : pack.lead(hit.passage),
              style: readingStyle(context, info.language, shelf.resultTextSize),
              marked: hit.spans,
            ),
          ],
        ),
      ),
    );
  }
}
