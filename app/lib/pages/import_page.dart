import 'package:file_selector/file_selector.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import 'reader_page.dart';

const _languages = {
  '': 'As the file says, or a guess',
  'la': 'Latin',
  'grc': 'Ancient Greek',
  'hbo': 'Biblical Hebrew',
  'ar': 'Arabic',
  'fa': 'Persian',
  'de': 'German',
  'en': 'English',
  'fr': 'French',
  'it': 'Italian',
  'es': 'Spanish',
};

const _ownUse = 'LicenseRef-Unknown';

/// Turns files of the user into texts on the shelf.
class ImportPage extends StatefulWidget {
  const ImportPage({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  late final Shelf _shelf = ShelfScope.of(context);
  final _title = TextEditingController(),
      _author = TextEditingController(),
      _credit = TextEditingController();
  List<UserFile> _files = const [];
  Map<String, Map<String, String>>? _manifest;
  String? _error, _entities, _codes;
  String _format = 'auto', _language = '', _licence = '';

  /// How many files are done, while the work goes on.
  int? _done;

  bool get _single => _files.length == 1;

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _credit.dispose();
    super.dispose();
  }

  Future<void> _try(Future<void> Function() work) async {
    setState(() => _error = null);
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    }
  }

  Future<void> _choose() => _try(() async {
    // No filter: iOS and Android do not know the endings .tei or .tustep.
    final picked = await openFiles();
    if (picked.isEmpty) return;
    final files = unzipped([for (final f in picked) (name: f.name, bytes: await f.readAsBytes())])
        .toList();
    if (!mounted) return;
    setState(() {
      _files = files;
      _format = 'auto';
      if (files.isEmpty) _error = 'There are no files in it';
    });
  });

  Future<void> _table(void Function(String content) use) => _try(() async {
    final file = await openFile();
    if (file == null) return;
    final content = readText(file.name, await file.readAsBytes());
    if (mounted) setState(() => use(content));
  });

  Future<void> _import() => _try(() async {
    CorpusImport make({required bool replace}) => CorpusImport(
      _shelf,
      format: _format,
      manifest: _manifest ?? const {},
      facts: {
        for (final (name, value) in [
          if (_single) ('title', _title.text.trim()),
          ('author', _author.text.trim()),
          ('attribution', _credit.text.trim()),
          ('language', _language),
          ('licence', _licence),
        ])
          if (value.isNotEmpty) name: value,
      },
      entities: _entities,
      codes: _codes,
      prefix: 'own-',
      again: true,
      replace: replace,
    );

    final there = [for (final f in _files) ?make(replace: true).earlier(f)?.title];
    var replace = true;
    if (there.isNotEmpty) {
      final answer = await _ask(there);
      if (answer == null) return;
      replace = answer;
    }
    final work = make(replace: replace);
    final results = <Imported>[], ids = <String>[];
    try {
      for (final f in _files) {
        if (!mounted) return;
        setState(() => _done = results.length);
        // Lets the page show how far it is.
        await Future<void>.delayed(const Duration(milliseconds: 1));
        final result = work.add(f);
        results.add(result);
        for (final bytes in result.packs) {
          await _shelf.add(bytes);
          ids.add(Pack.open(bytes).info.id);
        }
      }
    } finally {
      if (mounted) setState(() => _done = null);
    }
    if (!mounted) return;
    if (_single && results.single.problem != null) throw UserError(results.single.problem!);
    final navigator = Navigator.of(context);
    if (results.length > 1 || results.any((r) => r.warnings.isNotEmpty)) {
      await _report(results, ids.length);
    }
    if (!mounted || ids.isEmpty) return;
    navigator.pop();
    if (results.length == 1) await openReader(navigator.context, ids.first);
  });

  /// Whether to replace texts that are there, or null to do nothing.
  Future<bool?> _ask(List<String> titles) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titles.length == 1 ? '${titles.single} is there already' : 'Some are there'),
      content: Text(
        '${titles.length == 1 ? 'A file' : '${titles.length} files'} of the same name '
        '${titles.length == 1 ? 'has' : 'have'} been opened before. Replacing also removes what '
        'has been added to the text since, such as dictionary forms.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Replace')),
        FilledButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep both'),
        ),
      ],
    ),
  );

  Future<void> _report(List<Imported> results, int texts) => showDialog<void>(
    context: context,
    builder: (context) {
      final failed = results.where((r) => r.problem != null).length;
      return AlertDialog(
        title: Text(
          '${texts == 1 ? '1 text' : '$texts texts'} imported${failed > 0 ? ', $failed failed' : ''}',
        ),
        content: SizedBox(
          width: 480,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final r in results) ...[
                if (r.problem case final problem?)
                  Message(
                    problem.startsWith(r.file) ? problem : '${r.file}: $problem',
                    icon: Icons.error_outline,
                  ),
                if (r.warnings.isNotEmpty)
                  Message(
                    [
                      '${r.file}, left as it is in the file:',
                      for (final MapEntry(key: what, value: n) in r.warnings.entries)
                        n == 1 ? what : '$what ($n times)',
                    ].join('\n'),
                  ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    Widget choice(
      String label,
      String value,
      Map<String, String> items,
      void Function(String) use, {
      String? help,
    }) => DropdownButtonFormField<String>(
      key: ValueKey((label, _files.length)),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, helperText: help, helperMaxLines: 3),
      items: [
        for (final MapEntry(:key, :value) in items.entries)
          DropdownMenuItem(
            value: key,
            child: Text(value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => setState(() => use(v!)),
    );
    Widget line(TextEditingController controller, String label, {String? help}) => TextField(
      controller: controller,
      decoration: InputDecoration(labelText: label, helperText: help, helperMaxLines: 3),
    );
    Widget table(String label, bool there, void Function(String) use) => TextButton.icon(
      icon: Icon(there ? Icons.check : Icons.add),
      label: Text(label),
      onPressed: () => _table(use),
    );
    return PageFrame(
      title: 'Open files',
      children: [
        const Text(
          'Word, EPUB, web pages, Markdown and plain text; TUSTEP, TEI XML and OpenITI mARkdown; '
          'tables (CSV, JSON lines) and translation memories (TMX) with a text and its '
          'translations. One file, several, or a ZIP. They stay on this device.',
        ),
        gap,
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: _done == null ? _choose : null,
            icon: const Icon(Icons.file_open_outlined),
            label: Text(switch (_files.length) {
              0 => 'Choose files',
              1 => _files.single.name,
              final n => '$n files',
            }),
          ),
        ),
        if (_error case final e?) Message(e, icon: Icons.error_outline),
        if (_files.isNotEmpty) ...[
          gap,
          choice('Format', _format, {
            'auto': 'As the ${_single ? 'file shows' : 'files show'}',
            ...importFormats,
          }, (v) => _format = v),
          gap,
          if (_single) ...[
            line(_title, 'Title', help: 'Empty: as the file says, or its name'),
            gap,
          ],
          line(_author, 'Author'),
          gap,
          choice(
            'Language',
            _language,
            _languages,
            (v) => _language = v,
            help: 'Decides how spelling is matched in searches',
          ),
          gap,
          choice('Licence', _licence, {
            '': 'As the file says, or unknown',
            _ownUse: 'Unknown, for my own use',
            for (final l in Licence.known)
              if (l.id != _ownUse) l.id: l.name,
          }, (v) => _licence = v),
          gap,
          line(_credit, 'Edition or credit line'),
          gap,
          Wrap(
            spacing: 8,
            children: [
              if (!_single)
                table('Table with titles', _manifest != null, (t) => _manifest = readManifest(t)),
              if (const {'auto', 'tei', 'tustep'}.contains(_format))
                table('Character table', _entities != null, (t) => _entities = t),
              if (const {'auto', 'tustep'}.contains(_format))
                table('More TUSTEP codes', _codes != null, (t) => _codes = t),
            ],
          ),
          if (!_single)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Credit(
                'The table with titles has the column "file", and any of title, author, edition, '
                'language, licence and attribution.',
              ),
            ),
          gap,
          if (_done case final done? when !_single) ...[
            LinearProgressIndicator(value: done / _files.length),
            const SizedBox(height: 8),
            Text('$done of ${_files.length} files'),
          ] else
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: _done == null ? _import : null,
                child: const Text('Add to my texts'),
              ),
            ),
        ],
      ],
    );
  }
}
