import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../words/words.dart';
import 'common.dart';

Future<void> showTranslationServices(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(tr('Translation service')),
    content: const SizedBox(width: 440, child: SingleChildScrollView(child: ServiceSettings())),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
  ),
);

const _none = '', _other = 'other';
const _saveDelay = Duration(milliseconds: 400);

/// Configures the two model names for two-pass LLM OCR. The service configured
/// above provides the OpenAI-compatible address and API key.
class LlmOcrSettings extends StatefulWidget {
  const LlmOcrSettings({super.key});

  @override
  State<LlmOcrSettings> createState() => _LlmOcrSettingsState();
}

class _LlmOcrSettingsState extends State<LlmOcrSettings> {
  late final Shelf _shelf = ShelfScope.of(context);
  late final _ocr = TextEditingController(text: _shelf.llmOcrModel);
  late final _review = TextEditingController(text: _shelf.llmReviewModel);

  @override
  void dispose() {
    _save();
    _ocr.dispose();
    _review.dispose();
    super.dispose();
  }

  void _save() {
    _shelf
      ..llmOcrModel = _ocr.text.trim().isEmpty ? defaultLlmOcrModel : _ocr.text.trim()
      ..llmReviewModel = _review.text.trim().isEmpty ? defaultLlmReviewModel : _review.text.trim();
    unawaited(_shelf.saveSettings(quiet: true));
  }

  @override
  Widget build(BuildContext context) {
    final ready = _shelf.service?.supportsLlmOcr ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _ocr,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: tr('OCR model'),
            helperText: defaultLlmOcrModel,
            helperMaxLines: 2,
          ),
          onChanged: (_) => _save(),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _review,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: tr('Review model'),
            helperText: defaultLlmReviewModel,
            helperMaxLines: 2,
          ),
          onChanged: (_) => _save(),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 8),
        Message(
          tr(
            'Uses the configured OpenAI-compatible service address and key. Qwen reads each page; DeepSeek reviews it against the page image.',
          ),
          icon: ready ? Icons.auto_awesome_outlined : Icons.edit_outlined,
        ),
        if (!ready)
          Message(
            tr(
              'Choose an OpenAI-compatible service such as OpenRouter above to use two-pass LLM OCR.',
            ),
            icon: Icons.warning_amber_outlined,
          ),
      ],
    );
  }
}

/// Chooses a translation service. None is used otherwise.
class ServiceSettings extends StatefulWidget {
  const ServiceSettings({super.key});

  @override
  State<ServiceSettings> createState() => _ServiceSettingsState();
}

class _ServiceSettingsState extends State<ServiceSettings> {
  late final Shelf _shelf = ShelfScope.of(context);
  late String _choice = _saved;
  late final _address = TextEditingController(text: _shelf.service?.address);
  late final _key = TextEditingController(text: _shelf.service?.key);
  late final _model = TextEditingController(text: _shelf.service?.model);
  Timer? _saveTimer;
  bool _dirty = false;
  bool _looking = false;
  String? _error;

  String get _saved {
    final s = _shelf.service;
    if (s == null) return _none;
    bool own(Provider p) => p.kind == s.kind;
    return (providers.where((p) => own(p) && p.address == s.address).firstOrNull ??
                (s.kind == ServiceKind.chat ? null : providers.firstWhere(own)))
            ?.id ??
        _other;
  }

  Provider? get _provider => providers.where((p) => p.id == _choice).firstOrNull;
  ServiceKind? get _kind => _choice == _none ? null : (_provider?.kind ?? ServiceKind.chat);

  TranslationService? get _current => switch (_kind) {
    null => null,
    final kind => TranslationService(
      kind,
      address: _address.text.trim(),
      key: _key.text.trim(),
      model: kind.listens ? _model.text.trim() : '',
    ),
  };

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (_dirty) {
      _dirty = false;
      unawaited(_shelf.setService(_current));
    }
    for (final c in [_address, _key, _model]) {
      c.dispose();
    }
    super.dispose();
  }

  void _saveNow() {
    _saveTimer?.cancel();
    _saveTimer = null;
    _dirty = false;
    unawaited(_shelf.setService(_current));
  }

  void _scheduleSave() {
    _dirty = true;
    _shelf.previewService(_current);
    _saveTimer?.cancel();
    _saveTimer = Timer(_saveDelay, _saveNow);
  }

  Future<void> _listModels() async {
    if (_dirty) _saveNow();
    final service = _shelf.service!;
    setState(() {
      _looking = true;
      _error = null;
    });
    try {
      final all = await service.models();
      if (!mounted) return;
      final chosen = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(all.isEmpty ? tr('{0} names no models', [service.host]) : tr('Models')),
          children: [
            for (final m in all)
              SimpleDialogOption(onPressed: () => Navigator.pop(context, m), child: Text(m)),
          ],
        ),
      );
      if (chosen == null) return;
      _model.text = chosen;
      _saveNow();
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    } finally {
      if (mounted) setState(() => _looking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = _kind, missing = ShelfScope.of(context).service?.missing;
    Widget field(
      TextEditingController controller,
      String label, {
      String? help,
      bool key = false,
    }) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        controller: controller,
        obscureText: key,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: key ? null : TextInputType.url,
        decoration: InputDecoration(labelText: label, helperText: help, helperMaxLines: 3),
        onChanged: (_) => _scheduleSave(),
        onSubmitted: (_) => _saveNow(),
      ),
    );
    final local = _choice == 'ollama';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _choice,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr('Service')),
          items: [
            DropdownMenuItem(value: _none, child: Text(tr('None, translate only on this device'))),
            for (final p in providers)
              // DeepL does not answer to web pages.
              if (!kIsWeb || p.kind != ServiceKind.deepl || p.id == _choice)
                DropdownMenuItem(
                  value: p.id,
                  child: Text(trMessage(p.title), overflow: TextOverflow.ellipsis),
                ),
            DropdownMenuItem(
              value: _other,
              child: Text(tr('Another language model'), overflow: TextOverflow.ellipsis),
            ),
          ],
          onChanged: (choice) => setState(() {
            _choice = choice!;
            _error = null;
            // A key belongs to one service and must not reach another.
            _key.clear();
            _model.clear();
            _address.text = _provider?.address ?? '';
            _saveNow();
          }),
        ),
        if (kind != null) ...[
          const SizedBox(height: 8),
          Text(switch (_choice) {
            _other => tr('Any server with an interface like that of OpenAI, also your own'),
            'ollama' when kIsWeb => tr(
              'Models on your own computer. Ollama must be told to answer this page: start it with '
              'OLLAMA_ORIGINS={0}',
              [Uri.base.origin],
            ),
            'ollama' => tr('Models on your own computer'),
            _ when kind == ServiceKind.chat => tr('With your own key'),
            _ => trMessage(kind.about),
          }),
          if (_choice == _other || local || kind == ServiceKind.libre || kind == ServiceKind.lingva)
            field(
              _address,
              tr('Address'),
              help: _choice == _other ? tr('Such as https://example.org/v1') : null,
            ),
          if (kind.takesKey && !local)
            field(
              _key,
              tr('Key'),
              help: _shelf.usesSecureKeyStorage
                  ? tr('Kept in the secure key store of this device')
                  : tr('Kept on this device, readable for others who use it'),
              key: true,
            ),
          if (kind.listens) ...[
            field(_model, tr('Model'), help: tr('As the service calls it')),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _looking ? null : _listModels,
                icon: const Icon(Icons.list),
                label: Text(_looking ? tr('Asking') : tr('Show the models')),
              ),
            ),
          ],
          if (_error case final e?) Message(e, icon: Icons.error_outline),
          Message(
            (missing == null ? null : trMessage(missing)) ??
                (local
                    ? tr('The passages you translate with it go to {0}.', [_shelf.service?.host])
                    : tr(
                        'The passages you translate with it are sent to {0}. '
                        'Everything else stays on this device.',
                        [_shelf.service?.host],
                      )),
            icon: missing == null ? Icons.cloud_upload_outlined : Icons.edit_outlined,
          ),
        ],
      ],
    );
  }
}
