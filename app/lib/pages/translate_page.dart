import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../data/model_catalogue.dart';
import '../parts/common.dart';
import '../parts/model_offer.dart';
import '../parts/service_settings.dart';
import '../words/words.dart';

Map<String, String> get _languages => {
  'de': tr('German'),
  'en': tr('English'),
  'nl': tr('Dutch'),
  'fr': tr('French'),
  'it': tr('Italian'),
  'es': tr('Spanish'),
  'pl': tr('Polish'),
  'tr': tr('Turkish'),
  'ar': tr('Arabic'),
};

/// Lets a model on this device, or a service, translate a text. The page closes with the id of
/// the translation, once there is something to read.
class TranslatePage extends StatefulWidget {
  const TranslatePage({super.key, required this.pack, required this.passage});

  final Pack pack;

  /// Where the reader is.
  final int passage;

  @override
  State<TranslatePage> createState() => _TranslatePageState();
}

enum _Scope { passage, section, rest, missing, doubtful }

class _TranslatePageState extends State<TranslatePage> {
  late final Shelf _shelf = ShelfScope.of(context);
  Pack get _pack => widget.pack;

  late String _target =
      _shelf.readers.where(_offered.containsKey).firstOrNull ?? _offered.keys.first;
  late _Scope _scope = _usual;
  Object? _error;
  bool _asked = false, _withNotes = false;

  late final bool _hasNotes = [
    for (final a in _pack.annotations)
      if (a.type == 'note') a,
  ].isNotEmpty;

  /// What there is of the translation into [_target].
  TextTranslation? _state;

  /// Chosen backend id (`'model:<id>'` or `'service'`), or null for default.
  String? _backend;
  bool _tryBible = false;
  late final _glossary = TextEditingController(text: _shelf.glossary);
  late final _wishes = TextEditingController(text: _shelf.wishes);

  /// Languages some model can translate this text into, on this device.
  late final Map<String, String> _offered = {
    for (final MapEntry(:key, :value) in _languages.entries)
      if (key != _pack.info.language &&
          (!_shelf.offlineOnly ||
              _modelsFor(key, experiments: true).isNotEmpty ||
              _shelf.machinesFor(_pack.info, key).isNotEmpty))
        key: value,
  };

  List<TranslationModel> _modelsFor(String target, {bool experiments = false}) => [
    for (final m in models)
      if ((m.fits(_pack.info, target) || experiments && m.experimentalFor(_pack.info, target)) &&
          _shelf.canHold(m))
        m,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _try(_shelf.loadModels));
    if (_offered.isNotEmpty) _look();
  }

  @override
  void dispose() {
    _glossary.dispose();
    _wishes.dispose();
    super.dispose();
  }

  Future<void> _look() async {
    final target = _target;
    final state = await _shelf.translationOf(_pack.info.id, target);
    if (!mounted || target != _target) return;
    setState(() {
      _state = state;
      if (!_offersScope(_scope)) _scope = _usual;
    });
  }

  bool _offersScope(_Scope scope) => switch (scope) {
    _Scope.section => _section.length > 1,
    _Scope.missing => _open > 0,
    _Scope.doubtful => _state != null && _state!.doubtful.isNotEmpty,
    _ => true,
  };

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

  /// The passages that belong together with the present one, if the text has
  /// parts.
  late final List<int> _section = () {
    final here = widget.passage;
    String? parent(int p) {
      final ref = _pack.refs[p], dot = ref.lastIndexOf('.');
      return dot < 0 ? null : ref.substring(0, dot);
    }

    return [
      for (var p = 0; p < _pack.passageCount; p++)
        if (p == here || parent(p) != null && parent(p) == parent(here)) p,
    ];
  }();

  /// How many passages, and notes if they are wanted, are not translated yet.
  int get _open => switch (_state) {
    final s? => s.missing.length + (_withNotes ? s.missingNotes(s.all).length : 0),
    _ => 0,
  };

  List<int> get _passages => switch (_scope) {
    _Scope.passage => [widget.passage],
    _Scope.section => _section,
    _Scope.rest => [for (var p = widget.passage; p < _pack.passageCount; p++) p],
    _Scope.missing => _state!.missing,
    _Scope.doubtful => _state!.doubtful,
  };

  /// What is chosen if the choice before is not possible.
  _Scope get _usual => _section.length > 1 ? _Scope.section : _Scope.passage;

  Future<void> _translate(Machine machine) => _try(() async {
    _shelf
      ..glossary = _glossary.text
      ..wishes = _wishes.text;
    await _shelf.saveSettings(quiet: true);
    final work = await _shelf.translateInto(
      _pack.info.id,
      machine,
      _target,
      _passages,
      ifBetter: _scope == _Scope.doubtful,
      notesIn: !_withNotes
          ? const []
          : _scope == _Scope.missing
          ? _state!.all
          : _passages,
    );
    if (work == null) return;
    if (mounted) await _look();
    if (work.notesFailed case final reason?) {
      throw UserError(tr('Some notes could not be translated: {0}', [trMessage(reason)]));
    }
    if (work.failed.isNotEmpty) {
      final n = work.failed.length;
      throw UserError(
        [
          tr(
            n == 1
                ? 'One passage could not be translated: {1}'
                : '{0} passages could not be translated: {1}',
            [n, trMessage(work.failed.values.last)],
          ),
          if (work.broken != null) tr('The work ended early.'),
        ].join('. '),
      );
    }
    if (mounted && ModalRoute.of(context)!.isCurrent) {
      Navigator.of(context).pop(machineId(_pack.info.id, _target));
    }
  });

  @override
  Widget build(BuildContext context) {
    ShelfScope.of(context);
    final theme = Theme.of(context).textTheme;
    if (_offered.isEmpty) {
      return PageFrame(
        title: tr('Machine translation'),
        children: [
          Message(
            tr(
              'No compatible local model is available for this text. Check the translation service settings.',
            ),
          ),
        ],
      );
    }
    final fitting = _modelsFor(_target, experiments: _tryBible);
    final trial = models
        .where((m) => m.experimentalFor(_pack.info, _target) && _shelf.canHold(m))
        .firstOrNull;
    bool relevant(TranslationModel m) =>
        m.fits(_pack.info, _target) || m.experimentalFor(_pack.info, _target);
    final machines = _shelf.machinesFor(_pack.info, _target);
    final service = machines.whereType<TranslationService>().firstOrNull;
    final installed = _shelf.installedModels;
    final options = <(String id, String label, TranslationModel? model, Machine? ready)>[
      for (final m in fitting)
        if (installed.contains(m.id))
          (
            'model:${m.id}',
            '${trMessage(m.title)} (${tr('Installed')})',
            m,
            LocalMachine(_shelf, m),
          ),
      if (service != null) ('service', '${service.host} (${tr('Service')})', null, service),
      for (final m in fitting)
        if (!installed.contains(m.id))
          ('model:${m.id}', '${trMessage(m.title)} (${m.megabytes} MB)', m, null),
      for (final alternative in _shelf.oneOffServices)
        (
          'once:${alternative.kind.name}',
          '${alternative.host} (${tr('Service')})',
          null,
          alternative,
        ),
    ];
    final selected = options.where((o) => o.$1 == _backend).firstOrNull ?? options.firstOrNull;
    final running = _shelf.translating[_pack.info.id];
    return PageFrame(
      title: tr('Machine translation'),
      children: [
        Row(
          children: [
            Expanded(child: Text(_pack.info.shownTitle, style: theme.titleLarge)),
            IconButton(
              tooltip: tr('Machine translation'),
              icon: const Icon(Icons.info_outline),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  scrollable: true,
                  content: Text(
                    tr(
                      'A machine translation can be wrong in any place and still sound right. Use it to find '
                      'your way in the original, not to quote.',
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close'))),
                  ],
                ),
              ),
            ),
          ],
        ),
        SectionTitle(tr('Into')),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ChoiceMenu<String>(
            label: tr('Language of the translation'),
            icon: Icons.language,
            value: _target,
            onChanged: running != null
                ? null
                : (language) {
                    setState(() {
                      _target = language;
                      _tryBible = false;
                      _backend = null;
                      _state = null;
                      if (!_offersScope(_scope)) _scope = _usual;
                    });
                    _look();
                  },
            options: [for (final MapEntry(:key, :value) in _offered.entries) (key, value)],
          ),
        ),
        if (trial != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Try the Bible model')),
            subtitle: Text(
              tr('Experimental for Ancient Greek outside the Bible. It may invent verses.'),
            ),
            value: _tryBible,
            onChanged: running != null
                ? null
                : (enabled) => setState(() {
                    _tryBible = enabled;
                    _backend = enabled ? 'model:${trial.id}' : null;
                    if (enabled) _scope = _Scope.passage;
                  }),
          ),
        if (options.isNotEmpty && selected != null) ...[
          SectionTitle(tr('Backend')),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('backend:$_target:${selected.$1}'),
                  initialValue: selected.$1,
                  isExpanded: true,
                  items: [
                    for (final o in options)
                      DropdownMenuItem<String>(
                        value: o.$1,
                        child: Text(o.$2, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: running != null
                      ? null
                      : (v) {
                          if (v != null) setState(() => _backend = v);
                        },
                ),
              ),
              if (!_shelf.offlineOnly)
                IconButton(
                  tooltip: tr('Set up a service'),
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: running != null ? null : () => showTranslationServices(context),
                ),
              if (selected.$3 case final model?) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: tr('Technical metadata'),
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => showModelAbout(context, model),
                ),
              ],
            ],
          ),
        ],
        if (selected?.$4 case final TranslationService backend
            when backend.usesModernGreek(_pack.info.language))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              tr(
                '{0} receives Ancient Greek as Modern Greek (el). Check the result against a published translation.',
                [backend.host],
              ),
            ),
          ),
        if (_state case final s? when s.done.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              s.doubtful.isEmpty
                  ? tr('{0} of {1} passages are translated.', [s.done.length, s.all.length])
                  : tr('{0} of {1} passages are translated, {2} of them may be wrong.', [
                      s.done.length,
                      s.all.length,
                      s.doubtful.length,
                    ]),
            ),
          ),
        SectionTitle(tr('How much')),
        RadioGroup<_Scope>(
          groupValue: _scope,
          onChanged: (v) => setState(() => _scope = v!),
          child: Column(
            children: [
              for (final (scope, label) in [
                (
                  _Scope.passage,
                  tr('Only {0}', [shownRef(_pack.refs[widget.passage], _pack.info.references)]),
                ),
                (_Scope.section, tr('This section')),
                (_Scope.rest, tr('Everything from here on')),
                (_Scope.missing, tr('Everything that is not translated yet ({0})', [_open])),
                (
                  _Scope.doubtful,
                  tr('Again what may be wrong ({0}), keeping the better one', [
                    _state?.doubtful.length,
                  ]),
                ),
              ].where((s) => _offersScope(s.$1)))
                RadioListTile<_Scope>(
                  contentPadding: EdgeInsets.zero,
                  value: scope,
                  enabled: running == null,
                  title: Text(label),
                ),
            ],
          ),
        ),
        if (_hasNotes)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _withNotes,
            onChanged: running != null
                ? null
                : (v) => setState(() {
                    _withNotes = v;
                    if (!_offersScope(_scope)) _scope = _usual;
                  }),
            title: Text(tr('Also the notes')),
            subtitle: Text(tr('They are taken to be in the language of the text')),
          ),
        if (selected?.$4 case final TranslationService s when s.kind.listens)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 12, top: 6),
            title: Text(tr('Glossary and wishes')),
            subtitle: Text(tr('For language models')),
            children: [
              TextField(
                controller: _glossary,
                minLines: 3,
                maxLines: 8,
                decoration: InputDecoration(
                  labelText: tr('Glossary'),
                  helperText: tr('One word on each line, such as: deus = Gott'),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _wishes,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: tr('Wishes'),
                  helperText: tr('What else to observe, such as: keep the sentences short'),
                ),
              ),
            ],
          ),
        const SizedBox(height: 16),
        if (_error != null) Message(explain(_error!), icon: Icons.error_outline),
        if (running != null) ...[
          ValueListenableBuilder<(int, int)?>(
            valueListenable: _shelf.progress.translating(_pack.info.id),
            builder: (context, live, _) {
              final current = live ?? running;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(value: current.$1 == 0 ? null : current.$1 / current.$2),
                  const SizedBox(height: 8),
                  Text(tr('{0} of {1} passages', [current.$1, current.$2])),
                ],
              );
            },
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _shelf.stopTranslating(_pack.info.id),
              child: Text(tr('Stop')),
            ),
          ),
        ] else if (selected != null) ...[
          if (selected.$4 case final ready?) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: ready is TranslationService
                  ? OutlinedButton(
                      onPressed: () => _translate(ready),
                      child: Text(tr('Translate with {0}', [ready.host])),
                    )
                  : FilledButton(
                      onPressed: () => _translate(ready),
                      child: Text(tr('Translate on this device')),
                    ),
            ),
            Credit(
              ready is TranslationService
                  ? tr('The passages are sent to {0}. {1}', [ready.host, ready.credit])
                  : ready.credit,
            ),
            if (selected.$3 case final model?) ModelSource(model.address),
            if (ready is TranslationService) ModelSource(ready.address),
          ] else if (selected.$3 case final model?)
            ValueListenableBuilder<double?>(
              valueListenable: _shelf.progress.model(model.id),
              builder: (_, done, _) => ModelOffer(
                model,
                done ?? _shelf.modelDownloads[model.id],
                () => _try(() => _shelf.getModel(model)),
                onCancel: () => _shelf.cancelModelDownload(model.id),
              ),
            ),
        ],
        if (models.any((m) => relevant(m) && !_shelf.canHold(m)))
          ExpansionTile(
            title: Text(tr('Models unavailable on this device')),
            children: [
              for (final m in models)
                if (relevant(m) && !_shelf.canHold(m))
                  ListTile(
                    title: Text(trMessage(m.title)),
                    subtitle: Text(
                      [
                        '${m.megabytes} MB · ${m.licence}',
                        if (m.experimentalFor(_pack.info, _target))
                          tr(
                            'Experimental for Ancient Greek outside the Bible. It may invent verses.',
                          ),
                        if (_shelf.forStore && !m.storeSafe)
                          tr('Licence unavailable in this distribution')
                        else if (kIsWeb) ...[
                          if (browserModelRequirement(m, 1) == BrowserModelRequirement.nativeHelper)
                            tr('Requires the native translation runtime on desktop')
                          else if (browserModelRequirement(m, 1) ==
                              BrowserModelRequirement.translationConversion)
                            tr('Requires desktop conversion of translation weights'),
                          if (m.kept >= browserTranslationLimitMB)
                            tr(
                              'Browser translation models must use less than 200 MB after conversion.',
                            ),
                        ],
                      ].join('\n'),
                    ),
                    trailing: const Icon(Icons.info_outline),
                    onTap: () => showModelAbout(context, m),
                  ),
            ],
          ),
      ],
    );
  }
}
