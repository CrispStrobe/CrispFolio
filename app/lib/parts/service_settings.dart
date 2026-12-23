import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import 'common.dart';

/// Chooses a translation service. None is used otherwise.
class ServiceSettings extends StatefulWidget {
  const ServiceSettings({super.key});

  @override
  State<ServiceSettings> createState() => _ServiceSettingsState();
}

class _ServiceSettingsState extends State<ServiceSettings> {
  late final Shelf _shelf = ShelfScope.of(context);
  late ServiceKind? _kind = _shelf.service?.kind;
  late final _address = TextEditingController(text: _shelf.service?.address);
  late final _key = TextEditingController(text: _shelf.service?.key);
  late final _model = TextEditingController(text: _shelf.service?.model);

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
      address: _address.text,
      key: _key.text.trim(),
      model: kind == ServiceKind.chat ? _model.text.trim() : '',
    ),
  });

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<ServiceKind?>(
          initialValue: kind,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Service'),
          items: [
            const DropdownMenuItem(child: Text('None, translate only on this device')),
            for (final k in ServiceKind.values)
              DropdownMenuItem(
                value: k,
                child: Text(k.title, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (k) => setState(() {
            _kind = k;
            // A key belongs to one service and must not reach another.
            _key.clear();
            _model.clear();
            _address.text = k?.address ?? '';
            _save();
          }),
        ),
        if (kind != null) ...[
          const SizedBox(height: 8),
          Text(kind.about),
          if (kind != ServiceKind.myMemory) ...[
            field(
              _address,
              'Address',
              help: kind == ServiceKind.chat ? 'For Ollama: http://localhost:11434/v1' : null,
            ),
            if (kind == ServiceKind.chat) field(_model, 'Model', help: 'As the service calls it'),
            field(
              _key,
              'Key',
              help: 'Kept on this device, readable for others who use it',
              key: true,
            ),
          ],
          Message(
            missing ??
                'The passages you translate with it are sent to ${_shelf.service?.host}. Everything '
                    'else stays on this device.',
            icon: missing == null ? Icons.cloud_upload_outlined : Icons.edit_outlined,
          ),
        ],
      ],
    );
  }
}
