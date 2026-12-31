import 'dart:async';

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart' show missingOcrGates;
import 'package:material_ui/material_ui.dart';

import '../data/model_catalogue.dart';
import '../data/ocr_weights.dart' as ocr;
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/model_language.dart';
import '../parts/model_offer.dart';
import '../words/words.dart';
import 'asset_manager_page.dart';

class ModelCataloguePage extends StatefulWidget {
  const ModelCataloguePage({super.key, this.pickOcr = false, this.protectedOcrPaths = const {}});

  /// OCR settings can pick a configured model from the same catalogue.
  final bool pickOcr;
  final Set<String> protectedOcrPaths;

  @override
  State<ModelCataloguePage> createState() => _ModelCataloguePageState();
}

class _ModelCataloguePageState extends State<ModelCataloguePage> {
  late ModelTask? _task = widget.pickOcr ? ModelTask.ocr : null;
  String _query = '';
  String? _languageCode;
  bool _installedOnly = false;
  bool _loading = true;
  Object? _loadError;
  CatalogueModel? _changing;
  bool _cancelOcr = false;
  double? _ocrProgress;
  Set<ocr.OcrWeight> _installedOcr = {};
  final _errors = <String, Object>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load(ShelfScope.read(context)));
    });
  }

  Future<void> _load(Shelf shelf) async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      await shelf.ensureModelsLoaded();
      if (shelf.ocrFolder case final folder? when !kIsWeb) {
        final files = await Future.wait([
          for (final weight in ocr.ocrWeights) ocr.installed(weight.path(folder)),
        ]);
        _installedOcr = {
          for (final (index, weight) in ocr.ocrWeights.indexed)
            if (files[index]) weight,
        };
      }
    } catch (error) {
      _loadError = error;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isInstalled(Shelf shelf, CatalogueModel entry) =>
      entry.local != null && shelf.storedModels.contains(entry.id) ||
      _installedOcr.contains(entry.weight);

  bool get _changingModel => _changing != null;

  Future<void> _change(Shelf shelf, CatalogueModel entry, {required bool remove}) async {
    if (_changingModel || shelf.modelDownloads.isNotEmpty) return;
    setState(() {
      _changing = entry;
      _errors.remove(entry.id);
      _cancelOcr = false;
      _ocrProgress = entry.weight != null && !remove ? 0 : null;
    });
    try {
      if (entry.local case final model?) {
        if (remove) {
          await shelf.removeModel(model.id);
        } else {
          await shelf.getModel(model);
        }
      } else if (entry.weight case final model?) {
        final folder = shelf.ocrFolder!;
        if (remove) {
          await ocr.removeWeight(model.path(folder));
          _installedOcr.remove(model);
        } else {
          await ocr.installWeight(model, folder, (progress) {
            if (!mounted || _cancelOcr) return false;
            if (progress - _ocrProgress! >= 0.005) setState(() => _ocrProgress = progress);
            return true;
          });
          _installedOcr.add(model);
        }
      }
    } on CancelledException {
      // A cancelled download returns to its previous state.
    } catch (error) {
      if (!_cancelOcr) _errors[entry.id] = error;
    } finally {
      if (mounted) {
        setState(() {
          _changing = null;
          _ocrProgress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final terms = _query.toLowerCase().split(RegExp(r'[\s→↔]+')).where((term) => term.isNotEmpty);
    final codes = {for (final entry in modelCatalogue) ...entry.languages}..remove('*');
    final languages = codes.toList()..sort((a, b) => _language(a).compareTo(_language(b)));
    final entries = modelCatalogue.where((entry) {
      if (_languageCode != null && !entry.languages.contains(_languageCode)) return false;
      if (_task != null &&
          !entry.tasks.contains(_task) &&
          !(_task == ModelTask.ocr && entry.tasks.contains(ModelTask.layout))) {
        return false;
      }
      if (_installedOnly && !_isInstalled(shelf, entry)) return false;
      return terms.isEmpty || _matches(entry, terms);
    });
    return PageFrame(
      title: tr('Model catalogue'),
      actions: [
        if (!widget.pickOcr)
          IconButton(
            icon: const Icon(Icons.storage_outlined),
            tooltip: tr('Asset manager'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => AssetManagerPage(language: _languageCode)),
            ),
          ),
      ],
      children: [
        TextField(
          key: const ValueKey('model-catalogue-search'),
          decoration: InputDecoration(
            labelText: tr('Search models'),
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 8),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            ChoiceMenu<ModelTask?>(
              label: tr('Model task'),
              value: _task,
              options: [
                (null, tr('All tasks')),
                for (final task in ModelTask.values) (task, _taskName(task)),
              ],
              onChanged: (task) => setState(() => _task = task),
            ),
            ModelLanguage(
              codes: languages,
              value: _languageCode,
              onChanged: (v) => setState(() => _languageCode = v),
            ),
            FilterChip(
              label: Text(tr('Installed')),
              selected: _installedOnly,
              onSelected: (selected) => setState(() => _installedOnly = selected),
            ),
          ],
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_loadError case final error?) ...[
          Message(explain(error), icon: Icons.error_outline),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(onPressed: () => _load(shelf), child: Text(tr('Retry'))),
          ),
        ],
        if (entries.isEmpty && !_loading) Message(tr('No matching models')),
        for (final entry in entries) _row(shelf, entry),
      ],
    );
  }

  Widget _row(Shelf shelf, CatalogueModel entry) {
    final ready = _isInstalled(shelf, entry);
    final problem = _unavailable(shelf, entry);
    final managed = entry.delivery == ModelDelivery.managed;
    final title = _title(entry);
    final model = entry.local;
    final weight = entry.weight;
    final path = weight != null && shelf.ocrFolder != null ? weight.path(shelf.ocrFolder!) : null;
    final inUse =
        path != null &&
        {
          shelf.htrRecognizerPath,
          shelf.htrComparePath,
          shelf.htrLayoutPath,
          shelf.htrSegmenterPath,
          ...widget.protectedOcrPaths,
        }.contains(path);
    final gates = weight?.kind == null || kIsWeb || !shelf.supportsLocalOcr
        ? const <String>[]
        : missingOcrGates(weight!.kind!, ocr.ocrEnvironment, model: weight.filename);
    final canChange =
        !_loading && _loadError == null && !_changingModel && shelf.modelDownloads.isEmpty;
    final status = switch (entry.delivery) {
      ModelDelivery.builtIn => tr('Available offline'),
      _ when ready => tr('Installed'),
      _ when managed && problem == null && !_loading && _loadError == null => tr(
        'Available to download',
      ),
      _ => null,
    };
    final info = [
      entry.tasks.map(_taskName).join(' · '),
      if (entry.alignment case final kind?) _alignmentName(kind),
      ?_languageSummary(entry),
      ?_downloadSize(entry),
      ?status,
      if (model is CrispNlpModel) model.id,
    ];
    Widget actions(double? progress) {
      final done = weight != null && identical(_changing, entry) ? _ocrProgress : progress;
      if (done != null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(value: done, semanticsLabel: tr('Downloading {0}', [title])),
            TextButton(
              onPressed: weight != null
                  ? () => _cancelOcr = true
                  : () => shelf.cancelModelDownload(entry.id),
              child: Text(tr('Cancel')),
            ),
          ],
        );
      }
      if (identical(_changing, entry)) {
        return LinearProgressIndicator(semanticsLabel: tr('Working on {0}', [title]));
      }
      if (!ready) {
        return problem == null
            ? OutlinedButton(
                onPressed: canChange ? () => _change(shelf, entry, remove: false) : null,
                child: Text(tr('Download')),
              )
            : const SizedBox.shrink();
      }
      return Wrap(
        spacing: 8,
        children: [
          if (widget.pickOcr && weight != null && problem == null) ...[
            FilledButton.tonal(
              onPressed: canChange ? () => Navigator.pop(context, (weight, false)) : null,
              child: Text(weight.kind == null ? tr('Use for layout') : tr('Use for OCR')),
            ),
            if (weight.kind != null)
              TextButton(
                onPressed: canChange ? () => Navigator.pop(context, (weight, true)) : null,
                child: Text(tr('Use for comparison')),
              ),
          ],
          if (inUse)
            Text(tr('Selected in OCR settings'))
          else
            TextButton(
              onPressed: canChange ? () => _change(shelf, entry, remove: true) : null,
              child: Text(tr('Remove')),
            ),
        ],
      );
    }

    return Padding(
      key: ValueKey(entry.id),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(title),
            subtitle: Text(info.join(' · ')),
            trailing: IconButton(
              tooltip: tr('Technical metadata'),
              icon: const Icon(Icons.info_outline),
              onPressed: () => _showInfo(context, entry),
            ),
          ),
          if (problem != null) Text(problem),
          if (gates.isNotEmpty)
            Text(tr('Restart with {0}', [gates.map((gate) => '$gate=1').join(' ')])),
          if (_errors[entry.id] case final error?)
            Semantics(liveRegion: true, child: Text(explain(error))),
          if (managed)
            if (model == null)
              actions(null)
            else
              ValueListenableBuilder<double?>(
                valueListenable: shelf.progress.model(entry.id),
                builder: (_, progress, _) => actions(progress),
              ),
          const Divider(height: 24),
        ],
      ),
    );
  }
}

String _taskName(ModelTask task) => switch (task) {
  ModelTask.translation => tr('Translation'),
  ModelTask.semanticSearch => tr('Search by meaning'),
  ModelTask.passageAlignment => tr('Passage alignment'),
  ModelTask.wordAlignment => tr('Word alignment'),
  ModelTask.morphology => tr('Morphology'),
  ModelTask.passagePrediction => tr('CrispNLP passage prediction'),
  ModelTask.names => tr('Names'),
  ModelTask.vocalization => tr('Vocalization'),
  ModelTask.ocr => tr('OCR'),
  ModelTask.layout => tr('Page layout'),
};

String _alignmentName(AlignmentKind kind) => switch (kind) {
  AlignmentKind.statistical => tr('Statistical alignment'),
  AlignmentKind.neural => tr('Neural alignment'),
  AlignmentKind.supervised => tr('Supervised alignment'),
};

String _title(CatalogueModel entry) => switch (entry.delivery) {
  ModelDelivery.builtIn => tr(entry.title),
  _ => trMessage(entry.title),
};

String _language(String code) => code == '*' ? tr('Many languages') : trLanguage(code);

bool _matches(CatalogueModel entry, Iterable<String> terms) {
  final fields = [
    _title(entry),
    entry.id,
    entry.title,
    entry.licence,
    if (entry.alignment case final kind?) ...[_alignmentName(kind), kind.name],
    for (final task in entry.tasks) ...[_taskName(task), task.name],
    if (entry.multilingual) tr('Many languages'),
    for (final code in entry.languages) ...[code, _language(code), languageNames[code] ?? code],
    if (entry.ocrKind case final kind?) kind.name,
  ].map((text) => text.toLowerCase()).toList();
  return terms.every((term) => fields.any((field) => field.contains(term)));
}

String? _languageSummary(CatalogueModel entry) => switch (entry.local) {
  TranslationModel(:final from, :final to) => '${_languageList(from)} → ${_languageList(to.keys)}',
  WordLinkModel(:final from, :final to) => '${_languageList(from)} ↔ ${_languageList(to)}',
  _ when entry.languages.isNotEmpty || entry.multilingual => _languageList(entry.languages),
  _ => null,
};

String _languageList(Iterable<String> codes) {
  if (codes.isEmpty) return tr('Many languages');
  final languages = codes.map(_language).toList()..sort();
  if (languages.length <= 4) return languages.join(', ');
  return tr('{0} and {1} more', [languages.take(3).join(', '), languages.length - 3]);
}

String? _downloadSize(CatalogueModel entry) {
  if (entry.local case final model?) return '${model.megabytes} MB';
  if (entry.weight case final weight?) {
    final bytes = weight.file.bytes;
    return bytes >= 1000000000
        ? '${(bytes / 1000000000).toStringAsFixed(2)} GB'
        : '${(bytes / 1000000).round()} MB';
  }
  return null;
}

String? _unavailable(Shelf shelf, CatalogueModel entry) {
  if (entry.local case final model?) {
    if (shelf.forStore && !model.storeSafe) return tr('Licence unavailable in this distribution');
    if (entry.retired) return tr('Available only to existing installations');
    if (shelf.canHold(model)) return null;
    if (kIsWeb) {
      return switch (browserModelRequirement(model, 1)) {
        BrowserModelRequirement.nativeHelper when model is CrispNlpModel => tr(
          'Requires the CrispNLP helper in the desktop app',
        ),
        BrowserModelRequirement.nativeHelper => tr('Requires CrispASR in the desktop app'),
        BrowserModelRequirement.translationConversion => tr(
          'Requires desktop conversion of translation weights',
        ),
        BrowserModelRequirement.extraWorkers => tr('Requires at least two browser workers'),
        BrowserModelRequirement.modelTooLarge => tr('Exceeds the browser model size limit'),
        null => tr('Models unavailable on this device'),
      };
    }
    if (model is CrispNlpModel) return tr('Requires the CrispNLP helper (CRISPNLP_EXECUTABLE)');
    if (model.native != null) {
      return switch (defaultTargetPlatform) {
        TargetPlatform.android || TargetPlatform.iOS => tr('Requires CrispASR in the desktop app'),
        _ => tr('Requires the CrispASR library (CRISPASR_LIBRARY)'),
      };
    }
    return tr('Models unavailable on this device');
  }
  if (entry.delivery == ModelDelivery.builtIn) return null;
  if (entry.delivery == ModelDelivery.browserAssets) {
    return kIsWeb ? tr('Loaded by the browser during OCR') : tr('Available in the browser app');
  }
  if (kIsWeb) return tr('Requires CrispEmbed in the native app');
  if (!shelf.supportsLocalOcr || shelf.ocrFolder == null) {
    return tr('Requires the CrispEmbed OCR library (CRISPEMBED_LIBRARY)');
  }
  if (entry.delivery == ModelDelivery.manualFile) return tr('Choose a local GGUF in OCR settings');
  return null;
}

Future<void> _showInfo(BuildContext context, CatalogueModel entry) {
  final model = entry.local;
  final alternatives = <String, Set<String>>{};
  for (final (source, target) in entry.pairs) {
    alternatives.putIfAbsent(source, () => {}).add(target);
  }
  final metadata = <(String, String)>[
    if (_downloadSize(entry) case final size?) (tr('Download size'), size),
    if (model != null && model.convert) (tr('Stored size'), '${model.kept} MB'),
    if (model is AnalysisModel) (tr('Estimated memory per worker'), '${model.kept * 4} MB'),
    if (entry.weight != null)
      (tr('Memory'), tr('OCR needs working memory in addition to the model weights.')),
    if (entry.languages.isNotEmpty)
      (tr('Languages'), (entry.languages.map(_language).toList()..sort()).join(', ')),
    if (alternatives.isNotEmpty)
      (
        tr('Language pairs'),
        [
          for (final MapEntry(key: source, value: targets) in alternatives.entries)
            '${_language(source)} → ${(targets.map(_language).toList()..sort()).join(', ')}',
        ].join('\n'),
      ),
    if (entry.bibleOnly.isNotEmpty)
      (tr('Bible only'), (entry.bibleOnly.map(_language).toList()..sort()).join(', ')),
    if (entry.notes case final notes?) (tr('Notes'), tr(notes)),
    if (entry.evidence case final evidence?) (tr('Evaluation'), tr(evidence)),
  ];
  return showModelMetadata(
    context,
    title: _title(entry),
    fields: [
      (tr('Identifier'), entry.id),
      ...metadata,
      (tr('Licence'), entry.licence),
      if (model != null) (tr('Credit'), model.credit),
      if (entry.revision case final revision?) (tr('Revision'), revision),
      if (entry.sha256 case final hash?) ('SHA-256', hash),
    ],
    links: [
      (tr('Source'), entry.source),
      if (model?.storeSafe != false || entry.licence.startsWith('CC-'))
        (tr('Licence'), 'https://spdx.org/licenses/${entry.licence}.html'),
      if (entry.evidenceSource case final source?) (tr('Evaluation report'), source),
    ],
  );
}
