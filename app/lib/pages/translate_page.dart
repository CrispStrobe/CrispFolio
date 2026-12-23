import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';

const _languages = {'de': 'German', 'en': 'English', 'nl': 'Dutch'};

/// Lets a model on this device translate a text. The page closes with the id of
/// the translation, once there is something to read.
class TranslatePage extends StatefulWidget {
  const TranslatePage({super.key, required this.pack, required this.passage});

  final Pack pack;

  /// Where the reader is.
  final int passage;

  @override
  State<TranslatePage> createState() => _TranslatePageState();
}

enum _Scope { passage, section, rest }

class _TranslatePageState extends State<TranslatePage> {
  late final Shelf _shelf = ShelfScope.of(context);
  Pack get _pack => widget.pack;

  late String _target = _offered.keys.first;
  _Scope _scope = _Scope.section;
  Object? _error;
  bool _asked = false;

  /// Languages some model can translate this text into, on this device.
  late final Map<String, String> _offered = {
    for (final MapEntry(:key, :value) in _languages.entries)
      if (key != _pack.info.language && _modelsFor(key).isNotEmpty) key: value,
  };

  List<TranslationModel> _modelsFor(String target) => [
    for (final m in models)
      if (m.fits(_pack.info, target) && _shelf.canHold(m)) m,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _try(_shelf.loadModels));
  }

  Future<void> _try(Future<void> Function() work) async {
    setState(() => _error = null);
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  List<int> get _passages {
    final here = widget.passage;
    String? parent(int p) {
      final ref = _pack.refs[p], dot = ref.lastIndexOf('.');
      return dot < 0 ? null : ref.substring(0, dot);
    }

    return switch (_scope) {
      _Scope.passage => [here],
      _Scope.rest => [for (var p = here; p < _pack.passageCount; p++) p],
      _Scope.section => [
        for (var p = 0; p < _pack.passageCount; p++)
          if (p == here || parent(p) != null && parent(p) == parent(here)) p,
      ],
    };
  }

  Future<void> _translate(TranslationModel model) => _try(() async {
    await _shelf.translateInto(_pack.info.id, model, _target, _passages);
    if (mounted && ModalRoute.of(context)!.isCurrent) {
      Navigator.of(context).pop(Shelf.machineId(_pack.info.id, _target));
    }
  });

  @override
  Widget build(BuildContext context) {
    ShelfScope.of(context);
    final theme = Theme.of(context).textTheme;
    if (_offered.isEmpty) {
      return PageFrame(
        title: 'Machine translation',
        children: const [
          Message(
            'No model that runs here is good enough for this text. In a browser only Arabic can be '
            'translated; the app also knows Latin, and Greek and Hebrew in the Bible. The command '
            'line offers a larger model for other texts.',
          ),
        ],
      );
    }
    final fitting = _modelsFor(_target);
    final ready = fitting.where((m) => _shelf.installedModels.contains(m.id)).firstOrNull;
    final running = _shelf.translating[_pack.info.id];
    return PageFrame(
      title: 'Machine translation',
      children: [
        Text(_pack.info.title, style: theme.titleLarge),
        const Message(
          'The translation is made on this device; nothing is sent anywhere. It can be wrong in '
          'any place and still sound right. Use it to find your way in the original, not to quote.',
          icon: Icons.warning_amber_outlined,
        ),
        const SectionTitle('Into'),
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<String>(
            segments: [
              for (final MapEntry(:key, :value) in _offered.entries)
                ButtonSegment(value: key, label: Text(value)),
            ],
            selected: {_target},
            showSelectedIcon: false,
            onSelectionChanged: running != null ? null : (s) => setState(() => _target = s.single),
          ),
        ),
        const SectionTitle('How much'),
        RadioGroup<_Scope>(
          groupValue: _scope,
          onChanged: (v) => setState(() => _scope = v!),
          child: Column(
            children: [
              for (final (scope, label) in [
                (
                  _Scope.passage,
                  'Only ${displayRef(_pack.refs[widget.passage], _pack.info.references)}',
                ),
                (_Scope.section, 'This section'),
                (_Scope.rest, 'Everything from here on'),
              ])
                RadioListTile<_Scope>(
                  contentPadding: EdgeInsets.zero,
                  value: scope,
                  enabled: running == null,
                  title: Text(label),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_error != null) Message(explain(_error!), icon: Icons.error_outline),
        if (running != null) ...[
          LinearProgressIndicator(value: running.$1 == 0 ? null : running.$1 / running.$2),
          const SizedBox(height: 8),
          Text('${running.$1} of ${running.$2} passages'),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _shelf.stopTranslating(_pack.info.id),
              child: const Text('Stop after this passage'),
            ),
          ),
        ] else if (ready != null) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(onPressed: () => _translate(ready), child: const Text('Translate')),
          ),
          Credit(ready.credit),
        ] else
          for (final m in fitting)
            _ModelOffer(m, _shelf.modelDownloads[m.id], () => _try(() => _shelf.getModel(m))),
      ],
    );
  }
}

class _ModelOffer extends StatelessWidget {
  const _ModelOffer(this.model, this.progress, this.onGet);

  final TranslationModel model;
  final double? progress;
  final VoidCallback onGet;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Translating needs a model: ${model.title}, a download of ${model.megabytes} MB.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        progress == null
            ? FilledButton.tonal(onPressed: onGet, child: const Text('Download the model'))
            : LinearProgressIndicator(value: progress),
        Credit(model.credit),
      ],
    ),
  );
}
