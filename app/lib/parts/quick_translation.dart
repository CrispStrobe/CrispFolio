import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../pages/settings_page.dart';
import '../theme.dart';
import '../words/words.dart';
import 'common.dart';
import 'offers.dart';

/// Translates one passage where the user reads it. What was translated is
/// kept, together with the longer machine translations of the text.
class QuickTranslation extends StatefulWidget {
  const QuickTranslation(this.pack, this.passage, {super.key});

  final Pack pack;
  final int passage;

  @override
  State<QuickTranslation> createState() => _QuickTranslationState();
}

class _QuickTranslationState extends State<QuickTranslation> {
  bool _shown = false, _offers = false, _asked = false;
  Object? _error;

  /// Which language is shown, if the user reads several.
  String? _chosen;
  String? _article, _credit;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    final shelf = ShelfScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => shelf.ensureModelsLoaded().ignore());
  }

  @override
  void didUpdateWidget(QuickTranslation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack) || oldWidget.passage != widget.passage) {
      _shown = false;
      _offers = false;
      _error = null;
      _article = null;
      _credit = null;
      _busy = false;
    }
  }

  Future<void> _translate(Shelf shelf, Machine machine, String target) async {
    setState(() => _error = null);
    try {
      if (widget.pack.info.references == 'lexicon') {
        setState(() => _busy = true);
        final translated = await machine.translate(widget.pack, [widget.passage], target).first;
        if (mounted) {
          setState(() {
            _article = translated.text;
            _credit = machine.credit;
          });
        }
        return;
      }
      await shelf.translateInto(widget.pack.info.id, machine, target, [widget.passage]);
      if (mounted) setState(() => _shown = true);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context), info = widget.pack.info;
    final theme = Theme.of(context);
    final targets = [
      for (final r in shelf.readers)
        if (r != info.language.split('-').first) r,
    ];
    // Pages that show a translation offer to translate the original.
    if (targets.isEmpty || Shelf.isMachine(info.id)) return const SizedBox.shrink();
    final target = targets.contains(_chosen) ? _chosen! : targets.first;
    final machines = shelf.machinesFor(info, target);
    final id = machineId(info.id, target);
    final running = _busy || shelf.translating.containsKey(info.id);

    Widget buttons({bool again = false}) => Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (running)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5, semanticsLabel: tr('Translating')),
            ),
          )
        else if (machines.isEmpty)
          OutlinedButton(
            onPressed: () => setState(() => _offers = !_offers),
            child: Text(tr('Translate')),
          )
        else
          for (final (i, m) in machines.indexed)
            i == 0
                ? OutlinedButton(
                    onPressed: () => _translate(shelf, m, target),
                    child: Text(
                      m is TranslationService
                          ? tr(again ? 'Translate again with {0}' : 'Translate with {0}', [m.host])
                          : tr(again ? 'Translate again' : 'Translate'),
                    ),
                  )
                : TextButton(
                    onPressed: () => _translate(shelf, m, target),
                    child: Text(
                      m is TranslationService
                          ? tr('With {0}', [m.host])
                          : tr('With another model: {0}', [trMessage(m.title)]),
                    ),
                  ),
        if (targets.length > 1 && !_busy)
          PopupMenuButton<String>(
            tooltip: tr('Language of the translation'),
            onSelected: (t) => setState(() {
              _chosen = t;
              _article = null;
            }),
            itemBuilder: (_) => [
              for (final t in targets)
                PopupMenuItem(value: t, child: Text(tr('Into {0}', [readerLanguages[t] ?? t]))),
            ],
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(tr('Into {0}', [readerLanguages[target] ?? target])),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (info.references == 'lexicon') ...[
            if (_article case final text?) ...[
              SelectableText(text, style: readingStyle(context, target, shelf.textSize * 0.95)),
              Credit(tr('Machine translation, not checked. {0}', [_credit!])),
            ],
            buttons(again: _article != null),
          ] else if (shelf.has(id))
            FutureBuilder(
              future: shelf.open(id),
              builder: (context, state) {
                final machine = state.data;
                final at = machine?.find(widget.pack.refs[widget.passage]).firstOrNull;
                if (machine == null || at == null) return buttons();
                if (!_shown) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                      onPressed: () => setState(() => _shown = true),
                      child: Text(tr('Show the translation')),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SelectableText(
                      machine.passageText(at),
                      style: readingStyle(context, target, shelf.textSize * 0.95),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('Machine translation, not checked. {0}', [
                        machine.info.attribution.split('Translated by a machine: ').last,
                      ]),
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    buttons(again: true),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: () => setState(() => _shown = false),
                        child: Text(tr('Hide the translation')),
                      ),
                    ),
                  ],
                );
              },
            )
          else
            buttons(),
          if (_error != null) Message(explain(_error!), icon: Icons.error_outline),
          if (_offers && machines.isEmpty) ...[
            ReadingAids(widget.pack, kinds: const {AidKind.machine}),
            Text(
              tr(
                'A model works on this device. You can also use a translation service on the '
                'internet; it then receives the passages you translate.',
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
                child: Text(tr('Set up a service')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
