import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../pages/reader_page.dart';
import '../theme.dart';
import '../words/words.dart';
import 'common.dart';
import 'offers.dart';

/// Shows the place at [ref] of [work] that a dictionary cites as [printed], from
/// the texts of the library, or what there is to download. The dictionary explains
/// words of [language], so texts in that come first.
Future<void> showCitedPlace(
  BuildContext context, {
  required String work,
  required String ref,
  required String printed,
  required String language,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _CitedPlaceSheet(work, ref, printed, language),
);

typedef _Hit = ({PackInfo info, String ref, String text});

/// What was found: places in the texts of the library, whether these have the
/// work at all, and texts to download if there is no place.
typedef _Answer = ({List<_Hit> hits, bool isThere, List<CatalogueEntry> offers});

class _CitedPlaceSheet extends StatefulWidget {
  const _CitedPlaceSheet(this.work, this.ref, this.printed, this.language);

  final String work, ref, printed, language;

  @override
  State<_CitedPlaceSheet> createState() => _CitedPlaceSheetState();
}

class _CitedPlaceSheetState extends State<_CitedPlaceSheet> {
  Future<_Answer>? _answer;
  int? _texts;

  /// Looks again when a text was downloaded.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shelf = ShelfScope.of(context), texts = shelf.packs.length;
    if (texts != _texts) _answer = _find(shelf);
    _texts = texts;
  }

  Future<_Answer> _find(Shelf shelf) async {
    final infos = [
      for (final p in shelf.packs)
        if (holdsWork(p, widget.work) && !Shelf.isMachine(p.id)) p,
    ];
    int rank(PackInfo p) {
      final at = shelf.readers.indexOf(p.language);
      return at < 0 ? shelf.readers.length : at;
    }

    final others = [
      for (final p in infos)
        if (p.language != widget.language) p,
    ]..sort((a, b) => rank(a) - rank(b));
    final hits = <_Hit>[];
    // The text and a translation are enough.
    for (final group in [infos.where((p) => p.language == widget.language), others]) {
      for (final info in group) {
        final Pack pack;
        try {
          pack = await shelf.openTransient(info.id);
        } catch (_) {
          // A broken file does not hide the other editions.
          continue;
        }
        final found = findCitedPlace(pack, widget.work, widget.ref);
        if (found.isEmpty) continue;
        hits.add((info: info, ref: pack.refs[found.first], text: _shown(pack, found, widget.ref)));
        break;
      }
    }
    final offers = hits.isNotEmpty
        ? const <CatalogueEntry>[]
        : await editionsOf(widget.work, widget.language);
    return (
      hits: hits,
      isThere: infos.isNotEmpty,
      offers: [
        for (final e in offers)
          if (!shelf.has(e.info().id) && (!shelf.forStore || e.info().licence.storeSafe)) e,
      ].take(4).toList(),
    );
  }

  static String _shown(Pack pack, List<int> passages, String ref) {
    const most = 700;
    final first = passages.first, start = startOfCitedPlace(pack, first, ref);
    final out = StringBuffer(start > pack.start(first) ? '… ' : '');
    for (final p in passages) {
      out.writeln((p == first ? pack.text(start, pack.end(p)) : pack.passageText(p)).trim());
      if (out.length > most) break;
    }
    final text = '$out'.trim();
    if (text.length <= most) return text;
    final space = text.lastIndexOf(RegExp(r'\s'), most);
    return '${text.substring(0, space > 0 ? space : most)} …';
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(widget.printed, style: Theme.of(context).textTheme.titleLarge),
            ),
            Later(_answer!, _build, explain: explain),
          ],
        ),
      ),
    ),
  );

  Widget _build(_Answer answer) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final h in answer.hits) _Place(h),
      if (answer.hits.isEmpty)
        Message(
          answer.isThere
              ? tr('The editions in your library do not have this place.')
              : answer.offers.isEmpty
              ? tr('This work is not among the texts that CrispFolio offers.')
              : tr('This work is not in your library yet.'),
        ),
      for (final e in answer.offers) OfferTile(e, language: true),
    ],
  );
}

class _Place extends StatelessWidget {
  const _Place(this.hit);

  final _Hit hit;

  @override
  Widget build(BuildContext context) {
    final info = hit.info;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            [?info.author, info.shownTitle, shownRef(hit.ref, info.references)].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          SelectableText(
            hit.text,
            style: readingStyle(context, info.language, ShelfScope.of(context).textSize),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => openReader(context, info.id, ref: hit.ref),
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(tr('Read on')),
            ),
          ),
        ],
      ),
    );
  }
}
