part of '../details.dart';

/// The words that render a word in the text beside it, or that it renders.
/// Where a program linked the wrong ones, a tap on the right ones corrects it.
class _Counterparts extends StatefulWidget {
  const _Counterparts(
    this.pack,
    this.from,
    this.to,
    this.other, {
    super.key,
    required this.onChanged,
  });

  /// The word [from] to [to] of [pack].
  final Pack pack;
  final int from;
  final int to;

  /// The text beside it.
  final Pack other;
  final VoidCallback? onChanged;

  @override
  State<_Counterparts> createState() => _CounterpartsState();
}

class _CounterpartsState extends State<_Counterparts> {
  late Pack _pack = widget.pack, _other = widget.other;

  /// The words that are marked while the link is being corrected.
  Set<int>? _marked;
  bool _all = false, _busy = false;

  @override
  void didUpdateWidget(_Counterparts old) {
    super.didUpdateWidget(old);
    if (!identical(old.pack, widget.pack)) _pack = widget.pack;
    if (!identical(old.other, widget.other)) _other = widget.other;
  }

  /// As many words as fit on a page or two. Beyond, only the neighbourhood is
  /// offered at first.
  static const _many = 120;

  /// Written words that could belong to this one.
  List<(int, int)> _candidates(Set<int> linkedNow) {
    final words = <(int, int)>[];
    final parts = partBeside(_pack, _pack.passageOf(widget.from), _other);
    for (final part in parts) {
      for (var t = part.from; t < part.to;) {
        final to = _other.writtenWord(t).$2;
        words.add((t, to));
        t = to;
      }
    }
    if (_all || words.length <= _many) return words;
    final passage = _pack.passageOf(widget.from), start = _pack.start(passage);
    var middle = words.indexWhere((w) => linkedNow.contains(w.$1));
    if (middle < 0) {
      middle = words.length * (widget.from - start) ~/ (_pack.end(passage) - start);
    }
    final first = (middle - _many ~/ 2).clamp(0, words.length - _many);
    return words.sublist(first, first + _many);
  }

  Future<void> _store(LinkChange change) async {
    final shelf = ShelfScope.of(context);
    setState(() => _busy = true);
    try {
      final changed = await shelf.correctLinks(change);
      if (!mounted) return;
      changed.info.id == _pack.info.id ? _pack = changed : _other = changed;
      _marked = null;
      widget.onChanged?.call();
    } on Exception catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _text(Set<int> tokens) {
    final out = StringBuffer(), after = _other.layer('after')!;
    int? last;
    for (final t in tokens.toList()..sort()) {
      if (last != null) {
        out.write(last + 1 < t ? ' … ' : (after.value(last).isEmpty ? '' : ' '));
      }
      out.write(shownWord(_other, t));
      last = t;
    }
    return '$out';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), info = _other.info;
    final direction = info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;
    final now = linkedTo(_pack, widget.from, widget.to, _other), marked = _marked;
    final undo = marked == null && hasLinks(_pack, _other)
        ? linkUndo(_pack, widget.from, widget.to, _other)
        : null;
    final words = marked == null ? const <(int, int)>[] : _candidates(now);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            marked == null ? info.shownTitle : tr('Tap the words that belong to it'),
            style: theme.textTheme.bodySmall,
          ),
          if (marked == null) ...[
            if (now.isEmpty)
              Text(tr('No word is linked to it there'), style: theme.textTheme.bodyMedium)
            else
              Text(
                _text(now),
                textDirection: direction,
                style: readingStyle(context, info.language, 20),
              ),
            Wrap(
              spacing: 8,
              children: [
                if (hasLinks(_pack, _other))
                  TextButton.icon(
                    onPressed: _busy ? null : () => setState(() => _marked = {...now}),
                    icon: const Icon(Icons.link, size: 20),
                    label: Text(tr('Correct the link')),
                  ),
                if (undo != null)
                  TextButton.icon(
                    onPressed: _busy ? null : () => _store(undo),
                    icon: const Icon(Icons.undo, size: 20),
                    label: Text(tr('Back to the link of the program')),
                  ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            Directionality(
              textDirection: direction,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (from, to) in words)
                    FilterChip(
                      showCheckmark: false,
                      label: Text(
                        [for (var t = from; t < to; t++) shownWord(_other, t)].join(),
                        style: readingStyle(context, info.language, 18),
                      ),
                      selected: [for (var t = from; t < to; t++) t].any(marked.contains),
                      onSelected: _busy
                          ? null
                          : (on) => setState(() {
                              final all = [for (var t = from; t < to; t++) t];
                              on ? marked.addAll(all) : marked.removeAll(all);
                            }),
                    ),
                ],
              ),
            ),
            if (!_all && words.length == _many)
              TextButton(
                onPressed: () => setState(() => _all = true),
                child: Text(tr('Show all words')),
              ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                TextButton(
                  onPressed: _busy ? null : () => setState(() => _marked = null),
                  child: Text(tr('Cancel')),
                ),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () {
                          final change = linkChange(_pack, widget.from, widget.to, _other, marked);
                          change.links.isEmpty ? setState(() => _marked = null) : _store(change);
                        },
                  child: Text(tr('Save')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
