part of '../details.dart';

/// The words that render a word in the text beside it, or that it renders.
/// Where a program linked the wrong ones, a tap on the right ones corrects it.
class _Counterparts extends StatefulWidget {
  const _Counterparts(this.pack, this.from, this.to, this.other, {required this.onChanged});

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
    final changed =
        !identical(old.pack, widget.pack) ||
        !identical(old.other, widget.other) ||
        old.from != widget.from ||
        old.to != widget.to;
    if (!identical(old.pack, widget.pack)) _pack = widget.pack;
    if (!identical(old.other, widget.other)) _other = widget.other;
    if (changed) {
      _marked = null;
      _all = false;
      _busy = false;
    }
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

  static bool _anyMarked(Set<int> marked, int from, int to) {
    for (var t = from; t < to; t++) {
      if (marked.contains(t)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), colors = theme.colorScheme, info = _other.info;
    final direction = info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;
    final now = linkedTo(_pack, widget.from, widget.to, _other), marked = _marked;
    final hasAny = hasLinks(_pack, _other);
    final undo = marked == null && hasAny ? linkUndo(_pack, widget.from, widget.to, _other) : null;
    final AlignmentLinkOrigin? origin = marked != null
        ? null
        : !hasAny
        ? (linked(_pack, _other) ? AlignmentLinkOrigin.editorial : null)
        : undo != null
        ? AlignmentLinkOrigin.reviewed
        : (linkedByPeople(_pack, _other) || linkedByPeople(_other, _pack))
        ? AlignmentLinkOrigin.editorial
        : AlignmentLinkOrigin.automatic;
    final words = marked == null ? const <(int, int)>[] : _candidates(now);
    final chipStyle = marked == null ? null : readingStyle(context, info.language, 18);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  marked == null ? info.shownTitle : tr('Tap the words that belong to it'),
                  style: theme.textTheme.bodySmall,
                ),
              ),
              if (origin != null) ...[
                const SizedBox(width: 8),
                _linkOriginBadge(theme, colors, origin),
              ],
            ],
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
                        style: chipStyle,
                      ),
                      selected: _anyMarked(marked, from, to),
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

  Widget _linkOriginBadge(ThemeData theme, ColorScheme colors, AlignmentLinkOrigin origin) {
    final (label, bg, fg) = switch (origin) {
      AlignmentLinkOrigin.reviewed => (
        tr('Reviewed'),
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      AlignmentLinkOrigin.editorial => (
        tr('Editorial'),
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      AlignmentLinkOrigin.automatic => (
        tr('Automatic'),
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
    };
    return DecoratedBox(
      key: const ValueKey('word-link-origin'),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(label, style: theme.textTheme.labelSmall?.copyWith(color: fg)),
      ),
    );
  }
}

/// How the text beside it renders a word throughout, counted when a reader asks for it.
class _Renderings extends StatefulWidget {
  const _Renderings(this.pack, this.token, this.other);

  final Pack pack;
  final int token;
  final Pack other;

  @override
  State<_Renderings> createState() => _RenderingsState();
}

class _RenderingsState extends State<_Renderings> {
  Renderings? _found;
  bool _open = false, _busy = false;
  double _part = 0;
  int _run = 0;

  /// The rendering whose places are shown.
  String? _chosen;

  static const _shown = 12;

  @override
  void didUpdateWidget(_Renderings old) {
    super.didUpdateWidget(old);
    if (!identical(old.pack, widget.pack) ||
        old.token != widget.token ||
        !identical(old.other, widget.other)) {
      _run++;
      _found = null;
      _open = false;
      _busy = false;
      _part = 0;
      _chosen = null;
    }
  }

  Future<void> _count() async {
    _busy = true;
    final run = ++_run;
    // Others get their turn between the steps, so that the page can be scrolled meanwhile. A bar that moves all the
    // time would have it painted more than counted.
    final watch = Stopwatch()..start(), shown = Stopwatch()..start();
    await Future<void>.delayed(Duration.zero);
    if (!mounted || run != _run) return;
    late Renderings last;
    for (final r in Renderings.count(widget.pack, widget.token, widget.other)) {
      last = r;
      if (watch.elapsedMilliseconds < 25) continue;
      await Future<void>.delayed(Duration.zero);
      if (!mounted || run != _run) return;
      if (shown.elapsedMilliseconds > 500) {
        setState(() => _part = r.looked / r.occurrences);
        shown.reset();
      }
      watch.reset();
    }
    if (!mounted || run != _run) return;
    setState(() => _found = last);
  }

  void _toggle() {
    setState(() => _open = !_open);
    if (!_busy) _count();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), info = widget.other.info, found = _found;
    final chipStyle = _open && found != null ? readingStyle(context, info.language, 18) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: _toggle,
          icon: Icon(_open ? Icons.expand_less : Icons.expand_more),
          label: Text(tr('Its counterparts throughout the text')),
        ),
        if (_open)
          if (found == null)
            LinearProgressIndicator(value: _part)
          else ...[
            Text(
              found.all
                  ? tr('{0} of {1} places have a linked word', [found.found, found.occurrences])
                  : tr('{0} of {1} places, spread over the text, have a linked word', [
                      found.found,
                      found.occurrences,
                    ]),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final r in found.list.take(_shown))
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text.rich(
                      TextSpan(
                        text: r.text,
                        style: chipStyle,
                        children: [
                          TextSpan(text: '  ${r.places.length}', style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    selected: _chosen == r.text,
                    onSelected: (on) => setState(() => _chosen = on ? r.text : null),
                  ),
              ],
            ),
            for (final r in found.list.take(_shown))
              if (r.text == _chosen)
                Wrap(
                  children: [
                    for (final ref in {
                      for (final t in r.places) widget.pack.refs[widget.pack.passageOf(t)],
                    }.take(30))
                      TextButton(
                        onPressed: () => openReader(context, widget.pack.info.id, ref: ref),
                        child: Text(shownRef(ref, widget.pack.info.references)),
                      ),
                  ],
                ),
          ],
      ],
    );
  }
}
