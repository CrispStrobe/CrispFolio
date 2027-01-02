import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../words/words.dart';

/// Asks for a place in the text and returns its passage.
Future<int?> showGoTo(BuildContext context, Pack pack, int current) async =>
    (await showGoToRange(context, pack, current))?.start;

/// Asks for a place or range (e.g. `Ps 51:3-5`) in the text and returns its
/// inclusive `(start, end)` passage indices.
Future<({int start, int end})?> showGoToRange(BuildContext context, Pack pack, int current) async {
  final target = await showGoToTarget(context, pack, current);
  return target == null ? null : (start: target.start, end: target.end);
}

typedef GoToTarget = ({int start, int end, int? token});

/// A chapter may have a recorded line anchor inside its containing passage.
Future<GoToTarget?> showGoToTarget(BuildContext context, Pack pack, int current) =>
    showDialog<GoToTarget>(
      context: context,
      builder: (_) => _GoTo(pack: pack, current: current),
    );

class _GoTo extends StatefulWidget {
  const _GoTo({required this.pack, required this.current});

  final Pack pack;
  final int current;

  @override
  State<_GoTo> createState() => _GoToState();
}

class _GoToState extends State<_GoTo> {
  late Section? _open = () {
    // Its chapters come in several orders to choose from.
    if (_quran) return null;
    final outline = widget.pack.outline;
    final here = outline.where((s) => s.first <= widget.current).lastOrNull;
    return here == null || here.sections.isEmpty ? null : here;
  }();
  String? _error;

  /// Where the text is now, in the print or the manuscript.
  late final String? _place = () {
    final pack = widget.pack, at = pack.start(widget.current);
    return pack.places.length == 1 ? citedPlace(pack, at, at + 1) : null;
  }();
  late final bool _quran = isQuran(widget.pack);
  _Order _order = _Order.chapters;

  late final _aristotle = aristotleChapters(widget.pack);
  late final _chapterBooks = _aristotle.map((c) => c.book).toSet().toList();
  late int? _chapterBook =
      _aristotle.where((c) => c.passage != null && c.passage! <= widget.current).lastOrNull?.book ??
      _chapterBooks.firstOrNull;

  String _query = '';
  Sura? _selected;

  void _submit(String ref) {
    if (ref.trim().isEmpty) return;
    final found = widget.pack.resolve(ref);
    if (found.isEmpty) {
      setState(() => _error = tr('"{0}" is not in this text', [ref]));
    } else {
      final explicitRange = _quran
          ? RegExp(r'\d\s*[-–]\s*\d').hasMatch(quranDigits(ref))
          : ref.contains('-') || ref.contains('–');
      Navigator.pop<GoToTarget>(context, (
        start: found.first,
        end: explicitRange && found.length > 1 ? found.last : found.first,
        token: null,
      ));
    }
  }

  Widget _ayahs(Sura s) => Column(
    children: [
      Row(
        children: [
          IconButton(
            tooltip: tr('Suras'),
            icon: const Icon(Icons.arrow_back),
            onPressed: () => setState(() => _selected = null),
          ),
          Expanded(child: Text('${s.number}  ${s.name} · ${s.arabic}')),
        ],
      ),
      Expanded(
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 76,
            mainAxisExtent: 48,
          ),
          itemCount: s.verses,
          itemBuilder: (_, i) {
            final ref = '${s.number}.${i + 1}';
            return TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: widget.pack.refs[widget.current] == ref
                    ? Theme.of(context).colorScheme.secondaryContainer
                    : null,
              ),
              onPressed: () => _submit(ref),
              child: Text('${i + 1}'),
            );
          },
        ),
      ),
    ],
  );

  final _chapterAnchors = <int, List<AristotleChapterAnchor>>{};

  AristotleChapterAnchor? _chapterAnchor(AristotleChapter chapter) {
    final passage = chapter.passage;
    if (passage == null) return null;
    final anchors = _chapterAnchors.putIfAbsent(
      passage,
      () => aristotleChapterAnchors(widget.pack, passage),
    );
    return anchors.where((a) => a.chapter == chapter).firstOrNull;
  }

  Widget _chapterChip(BuildContext context, AristotleChapter chapter) {
    final anchor = _chapterAnchor(chapter);
    final estimated =
        anchor != null && const {'aligned', 'approximate', 'projected'}.contains(anchor.evidence);
    final label = tr('Chapter {0} · {1}', [
      aristotleChapterLabel(widget.pack, chapter),
      chapter.line,
    ]);
    return ActionChip(
      label: Text(estimated ? '≈$label' : label),
      onPressed: chapter.passage == null
          ? null
          : () => Navigator.pop<GoToTarget>(context, (
              start: chapter.passage!,
              end: chapter.passage!,
              token: anchor?.token,
            )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.pack.info;
    final bible = info.references == 'bible';
    final outline = widget.pack.outline;
    final open = _open;
    final sections = open?.sections ?? outline;
    final aristotle = _aristotle;
    return AlertDialog(
      title: open == null
          ? Text(info.shownTitle)
          : Row(
              children: [
                IconButton(
                  tooltip: bible ? tr('All books') : tr('All parts'),
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => setState(() => _open = null),
                ),
                Expanded(child: Text(shownRef(open.name, info.references))),
              ],
            ),
      content: SizedBox(
        width: 520,
        height: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              autofocus: MediaQuery.sizeOf(context).width >= 720,
              textInputAction: TextInputAction.go,
              onSubmitted: _submit,
              onChanged: !_quran
                  ? null
                  : (value) => setState(() {
                      _error = null;
                      _selected = null;
                      _query = value;
                      if (_order == _Order.juz) _order = _Order.chapters;
                    }),
              decoration: InputDecoration(
                labelText: tr('Go to'),
                hintText: bible
                    ? tr('Mk 1,1 or John 3:16')
                    : _quran
                    ? tr('2:255, Al-Baqara 255 or Juz 30')
                    : _place ?? widget.pack.refs[widget.current],
                errorText: _error,
              ),
            ),
            const SizedBox(height: 16),
            if (_quran && open == null)
              Expanded(
                child: _selected == null
                    ? _QuranContents(
                        query: _query,
                        onChoose: (s) {
                          FocusScope.of(context).unfocus();
                          setState(() => _selected = s);
                        },
                        order: _order,
                        onOrder: (o) => setState(() => _order = o),
                        current: suraOf(widget.pack, widget.current).number,
                        onSura: (s) => _submit(
                          RegExp(r'\d').hasMatch(quranDigits(_query)) ? _query : '${s.number}',
                        ),
                        onJuz: (n) => _submit('Juz $n'),
                      )
                    : _ayahs(_selected!),
              )
            else
              Expanded(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (aristotle.isNotEmpty && open == null) ...[
                        SizedBox(
                          width: double.infinity,
                          child: Text(tr('Chapters — jump to the marked line when available')),
                        ),
                        if (_chapterBooks.length > 1)
                          SizedBox(
                            width: double.infinity,
                            child: DropdownButton<int>(
                              value: _chapterBook,
                              isExpanded: true,
                              items: [
                                for (final b in _chapterBooks)
                                  DropdownMenuItem(value: b, child: Text(tr('Book {0}', [b]))),
                              ],
                              onChanged: (book) => setState(() => _chapterBook = book),
                            ),
                          ),
                        for (final c in aristotle.where((c) => c.book == _chapterBook))
                          _chapterChip(context, c),
                        const SizedBox(width: double.infinity, height: 8),
                      ],
                      for (final s in sections)
                        ActionChip(
                          label: Text(open == null ? shownRef(s.name, info.references) : s.name),
                          onPressed: () => s.sections.isEmpty
                              ? Navigator.pop<GoToTarget>(context, (
                                  start: s.first,
                                  end: s.first,
                                  token: null,
                                ))
                              : setState(() => _open = s),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The ways in which the chapters of the Quran are listed.
enum _Order { chapters, revelation, juz }

class _QuranContents extends StatelessWidget {
  const _QuranContents({
    required this.order,
    required this.onOrder,
    required this.current,
    required this.onSura,
    required this.onChoose,
    required this.query,
    required this.onJuz,
  });

  final String query;
  final void Function(Sura) onChoose;
  final _Order order;
  final void Function(_Order) onOrder;

  /// The number of the chapter that is open.
  final int current;
  final void Function(Sura) onSura;
  final void Function(int number) onJuz;

  @override
  Widget build(BuildContext context) {
    final listed = filterSuras(
      order == _Order.revelation ? surasByRevelation : suras,
      query,
    ).toList();
    Widget number(int n) => SizedBox(
      width: 28,
      child: Text('$n', textAlign: TextAlign.end, style: Theme.of(context).textTheme.bodyMedium),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (o, name) in [
              (_Order.chapters, tr('Suras')),
              (_Order.revelation, tr('Revelation')),
              (_Order.juz, tr('Juz')),
            ])
              ChoiceChip(
                label: Text(name),
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                selected: o == order,
                onSelected: (_) => onOrder(o),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          // A list for each order, so that each begins at its top.
          child: listed.isEmpty && order != _Order.juz
              ? Center(child: Text(tr('No matching sura')))
              : ListView.builder(
                  key: ValueKey((order, query)),
                  itemCount: order == _Order.juz ? juzStarts.length : listed.length,
                  itemBuilder: (context, i) {
                    if (order == _Order.juz) {
                      final (sura, verse) = juzStarts[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: number(i + 1),
                        title: Text(tr('Begins at {0}', ['${suras[sura - 1].name} $sura.$verse'])),
                        onTap: () => onJuz(i + 1),
                      );
                    }
                    final s = listed[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      selected: s.number == current,
                      leading: number(order == _Order.revelation ? s.revealed : s.number),
                      title: Wrap(
                        spacing: 10,
                        children: [
                          Text(order == _Order.revelation ? '${s.name} (${s.number})' : s.name),
                          Text(
                            s.arabic,
                            locale: const Locale('ar'),
                            textDirection: TextDirection.rtl,
                            style: readingStyle(context, 'ar', 20),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        [
                          s.meccan ? tr('Mecca') : tr('Medina'),
                          tr('{0} verses', [s.verses]),
                        ].join(' · '),
                      ),
                      trailing: IconButton(
                        tooltip: tr('Choose an ayah'),
                        onPressed: () => onChoose(s),
                        icon: const Icon(Icons.grid_view),
                      ),
                      onTap: () => onSura(s),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
