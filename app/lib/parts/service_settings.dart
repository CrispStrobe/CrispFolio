import 'package:flutter/foundation.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import 'common.dart';

const _none = '', _other = 'other';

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

  @override
  void dispose() {
    for (final c in [_address, _key, _model]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() => _shelf.setService(switch (_kind) {
    null => null,
    final kind => TranslationService(
      kind,
      address: _address.text.trim(),
      key: _key.text.trim(),
      model: kind.listens ? _model.text.trim() : '',
    ),
  });

  Future<void> _listModels() async {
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
          title: Text(all.isEmpty ? '${service.host} names no models' : 'Models'),
          children: [
            for (final m in all)
              SimpleDialogOption(onPressed: () => Navigator.pop(context, m), child: Text(m)),
          ],
        ),
      );
      if (chosen == null) return;
      _model.text = chosen;
      _save();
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
        onChanged: (_) => _save(),
      ),
    );
    final local = _choice == 'ollama';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _choice,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Service'),
          items: [
            const DropdownMenuItem(
              value: _none,
              child: Text('None, translate only on this device'),
            ),
            for (final p in providers)
              // DeepL does not answer to web pages.
              if (!kIsWeb || p.kind != ServiceKind.deepl || p.id == _choice)
                DropdownMenuItem(
                  value: p.id,
                  child: Text(p.title, overflow: TextOverflow.ellipsis),
                ),
            const DropdownMenuItem(
              value: _other,
              child: Text('Another language model', overflow: TextOverflow.ellipsis),
            ),
          ],
          onChanged: (choice) => setState(() {
            _choice = choice!;
            _error = null;
            // A key belongs to one service and must not reach another.
            _key.clear();
            _model.clear();
            _address.text = _provider?.address ?? '';
            _save();
          }),
        ),
        if (kind != null) ...[
          const SizedBox(height: 8),
          Text(switch (_choice) {
            _other => 'Any server with an interface like that of OpenAI, also your own',
            'ollama' when kIsWeb =>
              'Models on your own computer. Ollama must be told to answer this page: start it with '
                  'OLLAMA_ORIGINS=${Uri.base.origin}',
            'ollama' => 'Models on your own computer',
            _ when kind == ServiceKind.chat => 'With your own key',
            _ => kind.about,
          }),
          if (_choice == _other || local || kind == ServiceKind.libre || kind == ServiceKind.lingva)
            field(
              _address,
              'Address',
              help: _choice == _other ? 'Such as https://example.org/v1' : null,
            ),
          if (kind.takesKey && !local)
            field(
              _key,
              'Key',
              help: 'Kept on this device, readable for others who use it',
              key: true,
            ),
          if (kind.listens) ...[
            field(_model, 'Model', help: 'As the service calls it'),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _looking ? null : _listModels,
                icon: const Icon(Icons.list),
                label: Text(_looking ? 'Asking' : 'Show the models'),
              ),
            ),
          ],
          if (_error case final e?) Message(e, icon: Icons.error_outline),
          Message(
            missing ??
                (local
                    ? 'The passages you translate with it go to ${_shelf.service?.host}.'
                    : 'The passages you translate with it are sent to ${_shelf.service?.host}. '
                          'Everything else stays on this device.'),
            icon: missing == null ? Icons.cloud_upload_outlined : Icons.edit_outlined,
          ),
        ],
      ],
    );
  }
}
