import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';
import 'quran_browser.dart';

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

  late final _aristotle = aristotleChapters(widget.pack);
  late final _chapterBooks = _aristotle.map((c) => c.book).toSet().toList();
  late int? _chapterBook =
      _aristotle.where((c) => c.passage != null && c.passage! <= widget.current).lastOrNull?.book ??
      _chapterBooks.firstOrNull;

  bool _submit(String ref) {
    if (ref.trim().isEmpty) return false;
    final found = widget.pack.resolve(ref);
    if (found.isEmpty) {
      if (_quran) return false;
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
    return true;
  }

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
    if (_quran) {
      return AlertDialog(
        title: Text(info.shownTitle),
        content: SizedBox(
          width: 520,
          height: 460,
          child: QuranBrowser(
            current: widget.pack.refs[widget.current],
            open: _submit,
            autofocus: MediaQuery.sizeOf(context).width >= 720,
          ),
        ),
      );
    }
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
              decoration: InputDecoration(
                labelText: tr('Go to'),
                hintText: bible
                    ? tr('Mk 1,1 or John 3:16')
                    : _place ?? widget.pack.refs[widget.current],
                errorText: _error,
              ),
            ),
            const SizedBox(height: 16),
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
