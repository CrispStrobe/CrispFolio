import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/model_offer.dart';
import '../parts/passage_text.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart';
import '../parts/typed.dart';

typedef _Found = List<({Pack pack, List<MeaningHit> hits})>;

/// Finds passages that mean something similar, in whichever language.
class MeaningPage extends StatefulWidget {
  const MeaningPage({super.key, this.pack, this.passage = 0, this.endPassage, this.model});

  /// The passage to start from, if any.
  final Pack? pack;
  final int passage;
  final int? endPassage;
  int get last => endPassage ?? passage;

  /// A model for certain languages, if it is to be used.
  final String? model;

  @override
  State<MeaningPage> createState() => _MeaningPageState();
}

class _MeaningPageState extends State<MeaningPage> {
  late final Shelf _shelf = ShelfScope.of(context);
  final _field = TextEditingController();
  Future<_Found>? _found;
  Object? _error;
  bool _asked = false;
  late String? _model = widget.model;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _try(_shelf.loadModels);
      if (mounted && widget.pack != null) _search();
    });
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _try(Future<void> Function() work) async {
    setState(() => _error = null);
    try {
      await work();
    } on CancelledException {
      return;
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _search() {
    final pack = widget.pack, words = _field.text.trim();
    if (pack == null && words.isEmpty || _shelf.prepared.isEmpty) return;
    final what = pack == null
        ? Meaning.words(words)
        : Meaning.place(pack, pack.start(widget.passage), pack.end(widget.last));
    setState(() {
      _error = null;
      _found = _look(what);
    });
  }

  Future<_Found> _look(Meaning what) async {
    // Lets the page show first that it is working.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final out = <({Pack pack, List<MeaningHit> hits})>[];
    for (final info in _shelf.packs) {
      final key = Shelf.preparation(info.id, _model);
      if (!_shelf.prepared.containsKey(key)) continue;
      final pack = await _shelf.open(info.id);
      final index = await openMeaning(_shelf, pack, model: _model);
      if (index == null || index.done == 0) {
        // The page must not go on saying that this text is ready.
        if (_shelf.preparing != key) await _shelf.forgetPrepared(key);
        continue;
      }
      final own = info.id == widget.pack?.info.id;
      final hits = index.nearest(
        await what.directionIn(_shelf, index),
        limit: 5,
        where: own ? (p) => p < widget.passage || p > widget.last : null,
      );
      out.add((pack: pack, hits: hits));
    }
    out.sort((a, b) => _top(b).compareTo(_top(a)));
    return out;
  }

  bool _fits(String language) => _model == null || meaningModel(_model!).fits(language);

  static double _top(({Pack pack, List<MeaningHit> hits}) t) =>
      t.hits.isEmpty ? -1 : t.hits.first.score;

  @override
  Widget build(BuildContext context) {
    ShelfScope.of(context);
    final pack = widget.pack, theme = Theme.of(context).textTheme;
    final texts = [
      for (final i in _shelf.items)
        if (isText(i.info) && !Shelf.isMachine(i.info.id) && _fits(i.info.language)) i.info,
    ];
    final here = [
      for (final m in meaningModels)
        if (_shelf.installedModels.contains(m.id)) m,
    ];
    final ready = here.any((m) => _model == null ? m.languages.isEmpty : m.id == _model);
    final special = here.where(
      (m) => m.languages.isNotEmpty && (pack == null || m.fits(pack.info.language)),
    );
    // Some texts can be searched without a model.
    final made = texts.any((i) => finishedMeaning(i.id, _model) != null);
    final offer = [
      if (texts.isNotEmpty && !ready)
        for (final m in meaningModels.reversed)
          if (_shelf.canHold(m) && (_model == null ? m.languages.isEmpty : m.id == _model))
            ValueListenableBuilder<double?>(
              valueListenable: _shelf.progress.model(m.id),
              builder: (_, done, _) => ModelOffer(
                m,
                done ?? _shelf.modelDownloads[m.id],
                () => _try(() => _shelf.getModel(m)),
                onCancel: () => _shelf.cancelModelDownload(m.id),
              ),
            ),
    ];
    return PageFrame(
      title: tr('Search by meaning'),
      children: [
        if (pack != null) ...[
          Text(
            '${shownRange(pack, widget.passage, widget.last)} · ${pack.info.shownTitle}',
            style: theme.bodySmall,
          ),
          const SizedBox(height: 4),
          PassageText(
            pack: pack,
            from: pack.start(widget.passage),
            to: pack.end(widget.last),
            lead: '',
            style: readingStyle(context, pack.info.language, _shelf.textSize),
          ),
        ] else
          Typed(
            _field,
            (direction) => TextField(
              controller: _field,
              textDirection: direction,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                labelText: tr('A thought, as a sentence in any language'),
                suffixIcon: IconButton(
                  tooltip: tr('Search'),
                  icon: const Icon(Icons.search),
                  onPressed: _search,
                ),
              ),
            ),
          ),
        Message(
          tr(
            'A model on this device compares what sentences mean, across languages. It finds good '
            'hints, but it also misses things and errs. Whole sentences work better than single '
            'words.',
          ),
          icon: Icons.info_outline,
        ),
        if (special.isNotEmpty || _model != null)
          DropdownButtonFormField<String?>(
            initialValue: _model,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr('Compare with')),
            items: [
              DropdownMenuItem(child: Text(tr('The model for all languages'))),
              for (final m in {...special, if (_model != null) meaningModel(_model!)})
                DropdownMenuItem(value: m.id, child: Text(trMessage(m.title))),
            ],
            onChanged: (id) {
              setState(() {
                _model = id;
                _found = null;
              });
              _search();
            },
          ),
        if (_error != null) Message(explain(_error!), icon: Icons.error_outline),
        if (_found case final found?)
          Later<_Found>(
            key: ObjectKey(found),
            found,
            explain: explain,
            (f) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final t in f)
                  if (t.hits.isNotEmpty) ...[
                    SectionTitle(t.pack.info.shownTitle),
                    for (final h in t.hits) _HitTile(t.pack, h),
                  ],
              ],
            ),
          ),
        SectionTitle(tr('Texts to search')),
        if (texts.isEmpty) Message(tr('No texts installed yet. Download some under Texts.')),
        if (!made) ...offer,
        for (final info in texts)
          if (Shelf.preparation(info.id, _model) case final key
              when ready ||
                  finishedMeaning(info.id, _model) != null ||
                  _shelf.prepared.containsKey(key))
            ValueListenableBuilder<(int, int)?>(
              valueListenable: _shelf.progress.preparing(key),
              builder: (_, live, _) => _TextTile(
                info,
                live == null ? _shelf.prepared[key] : (done: live.$1, of: live.$2),
                working: _shelf.preparing == key,
                finishedMegabytes: finishedMeaningMegabytes(info.id, _model),
                onPrepare:
                    (ready || finishedMeaning(info.id, _model) != null) && _shelf.preparing == null
                    ? () => _try(() async {
                        await _shelf.prepare(info.id, model: _model);
                        if (mounted) _search();
                      })
                    : null,
              ),
            ),
        if (made && offer.isNotEmpty) ...[
          SectionTitle(tr('For other texts and words of your own')),
          ...offer,
        ],
      ],
    );
  }
}

class _HitTile extends StatelessWidget {
  const _HitTile(this.pack, this.hit);

  final Pack pack;
  final MeaningHit hit;

  @override
  Widget build(BuildContext context) {
    final info = pack.info, ref = pack.refs[hit.passage];
    return InkWell(
      onTap: () => openReader(context, info.id, ref: ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(shownRef(ref, info.references), style: Theme.of(context).textTheme.bodySmall),
            PassageText(
              pack: pack,
              from: hit.start,
              to: hit.end,
              lead: '',
              style: readingStyle(context, info.language, ShelfScope.of(context).textSize * 0.95),
            ),
          ],
        ),
      ),
    );
  }
}

/// A text, and how much of it can be searched.
class _TextTile extends StatelessWidget {
  const _TextTile(
    this.info,
    this.state, {
    required this.working,
    required this.finishedMegabytes,
    required this.onPrepare,
  });

  final PackInfo info;
  final Prepared? state;
  final bool working;

  /// Size in MB when what it needs can be downloaded instead of computed here.
  final int? finishedMegabytes;
  final VoidCallback? onPrepare;

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    final complete = state != null && state.done == state.of;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(info.shownTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            complete
                ? tr('Ready')
                : state == null || state.done == 0
                ? working
                      ? tr('Starting')
                      : finishedMegabytes != null
                      ? tr('Can be downloaded, {0} MB', [finishedMegabytes])
                      : tr('Not prepared yet')
                : tr('{0} of {1} parts ready', [state.done, state.of]),
          ),
          if (working) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: state == null || state.done == 0 ? null : state.done / state.of,
              semanticsLabel: tr('Preparing {0}', [info.shownTitle]),
            ),
          ],
        ],
      ),
      trailing: complete
          ? const Icon(Icons.check)
          : working
          ? TextButton(onPressed: ShelfScope.of(context).stopPreparing, child: Text(tr('Pause')))
          : TextButton(
              onPressed: onPrepare,
              child: Text(
                state == null ? tr('Prepare') : tr('Go on'),
                semanticsLabel: state == null
                    ? tr('Prepare {0}', [info.shownTitle])
                    : tr('Go on with {0}', [info.shownTitle]),
              ),
            ),
    );
  }
}
