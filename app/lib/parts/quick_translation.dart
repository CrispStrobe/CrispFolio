import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show addPassage;
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'common.dart';
import 'model_offer.dart';
import 'service_settings.dart';

/// Passage translations join the saved parallel text. Individual notes and
/// dictionary entries stay in the pane and cannot overwrite a verse.
class QuickTranslation extends StatelessWidget {
  const QuickTranslation(Pack pack, this.passage, {super.key})
    : _pack = pack,
      _source = null,
      _note = null;

  const QuickTranslation.note(PackInfo source, String text, {super.key})
    : _source = source,
      _note = text,
      _pack = null,
      passage = 0;

  final Pack? _pack;
  final PackInfo? _source;
  final String? _note;
  final int passage;

  @override
  Widget build(BuildContext context) {
    final source = _source ?? _pack!.info;
    if (Shelf.isMachine(source.id) || (_note?.trim().isEmpty ?? false)) {
      return const SizedBox.shrink();
    }
    // A commentary is prose, even when bundled with a Bible. Verse-only
    // models must never be offered for it.
    final info = _note == null
        ? source
        : PackInfo.fromJson({...source.toJson(), 'references': 'commentary'});
    return _TranslateHere(
      key: ValueKey((_pack, passage, source.id, source.language, _note)),
      info: info,
      pack: _pack,
      passage: passage,
      note: _note,
    );
  }
}

class _TranslateHere extends StatefulWidget {
  const _TranslateHere({
    super.key,
    required this.info,
    required this.pack,
    required this.passage,
    required this.note,
  });

  final PackInfo info;
  final Pack? pack;
  final int passage;
  final String? note;

  @override
  State<_TranslateHere> createState() => _TranslateHereState();
}

class _TranslateHereState extends State<_TranslateHere> {
  bool _expanded = false, _busy = false;
  Object? _error;
  String? _chosen;
  ({String text, String credit, String target})? _result;

  bool get _save => widget.note == null && widget.info.references != 'lexicon';

  Future<void> _translate(Shelf shelf, Machine machine, String target) async {
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      if (_save) {
        await shelf.translateInto(widget.info.id, machine, target, [widget.passage]);
      } else {
        var pack = widget.pack;
        if (widget.note case final note?) {
          // Send only the selected note, never the surrounding text or personal marks.
          final builder = PackBuilder(widget.info);
          addPassage(builder, '1', note);
          pack = Pack.open(builder.build());
        }
        final translated = await machine.translate(pack!, [widget.passage], target).first;
        if (mounted) _result = (text: translated.text, credit: machine.credit, target: target);
      }
    } catch (e) {
      if (mounted) _error = e;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _settings() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('Translation service')),
      content: const SizedBox(width: 440, child: SingleChildScrollView(child: ServiceSettings())),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context), info = widget.info;
    final languages = readerLanguages;
    final targets = {...shelf.readers, ...languages.keys}..remove(info.language.split('-').first);
    final target = targets.contains(_chosen) ? _chosen! : targets.first;
    final name = languages[target] ?? target;
    final ref = widget.pack?.refs[widget.passage];
    final label = ref == null
        ? tr('Translate this note → {0}', [name])
        : tr('Translate {0} → {1}', [shownRef(ref, info.references), name]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: Icon(_expanded ? Icons.expand_less : Icons.translate, size: 18),
            label: Text(label),
            onPressed: () {
              setState(() => _expanded = !_expanded);
              if (_expanded) shelf.ensureModelsLoaded().ignore();
            },
          ),
        ),
        if (_expanded) ...[
          if (widget.pack case final pack?) ...[
            Text(
              '${info.shownTitle} · ${trLanguage(info.language)}',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            Text(pack.passageText(widget.passage), maxLines: 3, overflow: TextOverflow.ellipsis),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PopupMenuButton<String>(
              enabled: !_busy,
              tooltip: tr('Language of the translation'),
              initialValue: target,
              onSelected: (t) => setState(() {
                _chosen = t;
                _error = null;
              }),
              itemBuilder: (_) => [
                for (final t in targets)
                  PopupMenuItem(value: t, child: Text(tr('Into {0}', [languages[t] ?? t]))),
              ],
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(tr('Into {0}', [name])),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
          ),
          if (_result case final result? when result.target == target)
            _answer(shelf, target, result.text, result.credit)
          else if (_save && shelf.has(machineId(info.id, target)))
            FutureBuilder(
              key: ValueKey(target),
              future: shelf.open(machineId(info.id, target)),
              builder: (context, state) {
                final machine = state.data;
                final at = machine?.find(ref!).firstOrNull;
                if (machine == null || at == null) return const SizedBox.shrink();
                return _answer(
                  shelf,
                  target,
                  machine.passageText(at),
                  machine.info.attribution.split('Translated by a machine: ').last,
                );
              },
            ),
          if (_error case final error?) Message(explain(error), icon: Icons.error_outline),
          if (_busy || (_save && shelf.translating.containsKey(info.id)))
            LinearProgressIndicator(semanticsLabel: tr('Translating'))
          else
            ..._choices(shelf, target),
        ],
      ],
    );
  }

  Widget _answer(Shelf shelf, String target, String text, String credit) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SelectableText(text, style: readingStyle(context, target, shelf.textSize * 0.95)),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          icon: const Icon(Icons.info_outline, size: 18),
          label: Text(tr('Machine translation')),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              scrollable: true,
              content: SelectableText(tr('Machine translation, not checked. {0}', [credit])),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close'))),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  List<Widget> _choices(Shelf shelf, String target) {
    final info = widget.info;
    final ready = shelf.machinesFor(info, target);
    // One-off choices never change the saved service, inherit its key or
    // automatically retry a failed request on a different server.
    final services = [
      ...ready.whereType<TranslationService>(),
      for (final kind in [ServiceKind.lingva, ServiceKind.myMemory])
        if (shelf.service?.kind != kind) TranslationService(kind),
    ];
    final available = [
      for (final m in models)
        if (m.fits(info, target) && shelf.canHold(m) && !shelf.installedModels.contains(m.id)) m,
    ];
    return [
      Text(
        tr('The result appears here. An online service receives the selected text.'),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      if (services.where((s) => s.usesModernGreek(info.language)).map((s) => s.host).join(', ')
          case final hosts when hosts.isNotEmpty)
        Text(
          tr(
            '{0} receives Ancient Greek as Modern Greek (el). Check the result against a published translation.',
            [hosts],
          ),
        ),
      if (widget.note == null && services.any((s) => s.kind.listens))
        Text(
          tr('Language models may also receive preceding passages for context.'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      Wrap(
        spacing: 6,
        children: [
          for (final machine in [...ready.whereType<LocalMachine>(), ...services])
            OutlinedButton(
              onPressed: () => _translate(shelf, machine, target),
              child: Text(
                tr('Translate with {0}', [
                  machine is TranslationService ? machine.host : trMessage(machine.title),
                ]),
              ),
            ),
          TextButton.icon(
            icon: const Icon(Icons.settings_outlined, size: 18),
            onPressed: _settings,
            label: Text(tr('Set up a service')),
          ),
        ],
      ),
      if (available.isNotEmpty)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(tr('Translate on this device')),
          children: [
            for (final model in available)
              ValueListenableBuilder<double?>(
                valueListenable: shelf.progress.model(model.id),
                builder: (_, done, _) =>
                    ModelOffer(model, done ?? shelf.modelDownloads[model.id], () async {
                      try {
                        await shelf.getModel(model);
                      } catch (e) {
                        if (mounted) setState(() => _error = e);
                      }
                    }, onCancel: () => shelf.cancelModelDownload(model.id)),
              ),
          ],
        ),
    ];
  }
}
