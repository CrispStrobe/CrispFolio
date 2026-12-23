import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import 'reader_page.dart';

const _languages = {
  'la': 'Latin',
  'grc': 'Ancient Greek',
  'hbo': 'Biblical Hebrew',
  'ar': 'Arabic',
  'fa': 'Persian',
  'de': 'German',
  'en': 'English',
  'fr': 'French',
};

const _ownUse = 'LicenseRef-Unknown';

/// Turns a file of the user into a text on the shelf.
class ImportPage extends StatefulWidget {
  const ImportPage({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(),
      _author = TextEditingController(),
      _credit = TextEditingController();
  String? _name, _source, _error, _entities, _codes;
  String _format = 'text', _language = 'la', _licence = _ownUse;

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _credit.dispose();
    super.dispose();
  }

  Future<(String, String)?> _pick() async {
    // No filter: iOS and Android do not know the endings .tei or .tustep.
    final file = await openFile();
    if (file == null) return null;
    try {
      return (file.name, utf8.decode(await file.readAsBytes()));
    } on FormatException {
      throw UserError('${file.name} is not UTF-8. In TUSTEP, export with CO=UTF8.');
    }
  }

  Future<void> _choose() async {
    try {
      final picked = await _pick();
      if (picked == null || !mounted) return;
      final (name, source) = picked;
      setState(() {
        _name = name;
        _source = source;
        _error = null;
        _format = guessFormat(source);
        final title = RegExp(r'<title[^>]*>([^<]+)</title>').firstMatch(source)?[1]?.trim();
        _title.text = title ?? name.replaceFirst(RegExp(r'\.[^.]*$'), '');
      });
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    }
  }

  Future<void> _table(void Function(String content) use) async {
    try {
      final picked = await _pick();
      if (picked != null && mounted) setState(() => use(picked.$2));
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    }
  }

  Future<void> _import() async {
    if (!_form.currentState!.validate()) return;
    final shelf = ShelfScope.of(context);
    final navigator = Navigator.of(context);
    try {
      final title = _title.text.trim();
      final result = importText(
        _format,
        _source!,
        PackInfo(
          id: _freeId(shelf, title),
          title: title,
          author: _author.text.trim().isEmpty ? null : _author.text.trim(),
          language: _language,
          licence: Licence.parse(_licence),
          attribution: _credit.text.trim().isEmpty ? _name! : _credit.text.trim(),
          source: _name!,
        ),
        entities: _entities,
        codes: _codes,
      );
      await shelf.add(result.pack.build());
      if (!mounted) return;
      if (result.warnings.isNotEmpty) await _report(result.warnings);
      if (!mounted) return;
      navigator.pop();
      await openReader(navigator.context, result.pack.info.id);
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    }
  }

  static String _freeId(Shelf shelf, String title) {
    final base = 'own-${title.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}'.replaceAll(
      RegExp(r'-+$'),
      '',
    );
    var id = base;
    for (var n = 2; shelf.has(id); n++) {
      id = '$base-$n';
    }
    return id;
  }

  Future<void> _report(Map<String, int> warnings) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Imported, with open questions'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('These were left in the text as they are:'),
              const SizedBox(height: 12),
              for (final MapEntry(key: what, value: n) in warnings.entries)
                Text('$what ($n times)'),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Open the text')),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return PageFrame(
      title: 'Open a file',
      children: [
        const Text(
          'TEI XML, TUSTEP exports, OpenITI mARkdown and plain text, in UTF-8. '
          'The file stays on this device.',
        ),
        gap,
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: _choose,
            icon: const Icon(Icons.file_open_outlined),
            label: Text(_name ?? 'Choose a file'),
          ),
        ),
        if (_error case final e?) Message(e, icon: Icons.error_outline),
        if (_source != null)
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                gap,
                DropdownButtonFormField<String>(
                  key: ValueKey(_format),
                  initialValue: _format,
                  decoration: const InputDecoration(labelText: 'Format'),
                  items: [
                    for (final MapEntry(:key, :value) in importFormats.entries)
                      DropdownMenuItem(value: key, child: Text(value)),
                  ],
                  onChanged: (v) => setState(() => _format = v!),
                ),
                gap,
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (v) => v!.trim().isEmpty ? 'Give the text a title' : null,
                ),
                gap,
                TextFormField(
                  controller: _author,
                  decoration: const InputDecoration(labelText: 'Author (optional)'),
                ),
                gap,
                DropdownButtonFormField<String>(
                  initialValue: _language,
                  decoration: const InputDecoration(
                    labelText: 'Language',
                    helperText: 'Decides how spelling is matched in searches',
                  ),
                  items: [
                    for (final MapEntry(:key, :value) in _languages.entries)
                      DropdownMenuItem(value: key, child: Text(value)),
                  ],
                  onChanged: (v) => _language = v!,
                ),
                gap,
                DropdownButtonFormField<String>(
                  initialValue: _licence,
                  decoration: const InputDecoration(labelText: 'Licence'),
                  items: [
                    const DropdownMenuItem(value: _ownUse, child: Text('Unknown, for my own use')),
                    for (final l in Licence.known)
                      if (l.id != _ownUse)
                        DropdownMenuItem(
                          value: l.id,
                          child: Text(l.id.replaceFirst('LicenseRef-', '').replaceAll('-', ' ')),
                        ),
                  ],
                  onChanged: (v) => _licence = v!,
                ),
                gap,
                TextFormField(
                  controller: _credit,
                  decoration: const InputDecoration(labelText: 'Edition or credit line (optional)'),
                ),
                gap,
                Wrap(
                  spacing: 8,
                  children: [
                    if (_format == 'tei' || _format == 'tustep')
                      TextButton.icon(
                        icon: Icon(_entities == null ? Icons.add : Icons.check),
                        label: const Text('Character table'),
                        onPressed: () => _table((t) => _entities = t),
                      ),
                    if (_format == 'tustep')
                      TextButton.icon(
                        icon: Icon(_codes == null ? Icons.add : Icons.check),
                        label: const Text('More TUSTEP codes'),
                        onPressed: () => _table((t) => _codes = t),
                      ),
                  ],
                ),
                gap,
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(onPressed: _import, child: const Text('Add to my texts')),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
