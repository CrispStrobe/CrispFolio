import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show quranLocalPresets, quranMorphologyEdition;
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/scan_inputs.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/deferred_page.dart';
import '../words/words.dart';
import 'batch_ocr_page.dart' deferred as _batch_ocr_page;
import 'reader_page.dart';

Map<String, String> get _languages => {
  '': tr('As the file says, or a guess'),
  'la': tr('Latin'),
  'grc': tr('Ancient Greek'),
  'hbo': tr('Biblical Hebrew'),
  'ar': tr('Arabic'),
  'fa': tr('Persian'),
  'de': tr('German'),
  'en': tr('English'),
  'fr': tr('French'),
  'it': tr('Italian'),
  'es': tr('Spanish'),
};

const _ownUse = 'LicenseRef-Unknown';

/// Just the metadata needed to resolve duplicate names in a worker isolate.
/// No shelf listeners, storage handles or open texts travel with the job.
class ImportSnapshot implements Library {
  ImportSnapshot(Library shelf) : packs = List.of(shelf.packs);

  @override
  final List<PackInfo> packs;

  @override
  Future<Pack> open(String id) => throw UnsupportedError('Metadata only');
}

/// Turns files of the user into texts on the shelf.
class ImportPage extends StatefulWidget {
  const ImportPage({
    super.key,
    this.format = 'auto',
    this.ayah,
    this.parallel,
    this.initialFiles = const [],
  });
  final String format;
  final String? ayah, parallel;
  final List<UserFile> initialFiles;

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  late final Shelf _shelf = ShelfScope.of(context);
  final _title = TextEditingController(),
      _author = TextEditingController(),
      _credit = TextEditingController();
  late List<UserFile> _files = widget.initialFiles;
  Map<String, Map<String, String>>? _manifest;
  String? _error, _entities, _codes, _footnotes;
  late String _format = widget.format;
  String _language = '', _licence = '', _base = '';

  /// The witnesses of a collation, one of which gives the text.
  List<String> _signs = const [];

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
    if (picked.isEmpty || !mounted) return;
    if (widget.format == 'auto' && picked.every((f) => isScanFile(f.name))) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DeferredPage(
            load: _batch_ocr_page.loadLibrary,
            builder: (_) => _batch_ocr_page.BatchOcrPage(initialFiles: picked, language: _language),
          ),
        ),
      );
      return;
    }
    final files = unzipped([for (final f in picked) (name: f.name, bytes: await f.readAsBytes())])
        .toList();
    if (!mounted) return;
    setState(() {
      _files = files;
      _findSigns();
      if (files.isEmpty) _error = tr('There are no files in it');
    });
  });

  void _findSigns() {
    _base = '';
    _signs = _single && const {'auto', 'collation'}.contains(_format)
        ? witnessesIn(_files.single, sure: _format == 'collation')
        : const [];
  }

  Future<void> _table(void Function(String content) use) => _try(() async {
    final file = await openFile();
    if (file == null) return;
    final content = readText(file.name, await file.readAsBytes());
    if (mounted) setState(() => use(content));
  });

  Future<void> _import() => _try(() async {
    final snapshot = ImportSnapshot(_shelf);
    CorpusImport make({required bool replace}) => CorpusImport(
      snapshot,
      format: _format,
      manifest: _manifest ?? const {},
      facts: {
        for (final (name, value) in [
          if (_single) ('title', _title.text.trim()),
          ('author', _author.text.trim()),
          ('attribution', _credit.text.trim()),
          ('language', _language),
          ('licence', _licence),
          ('base', _base),
        ])
          if (value.isNotEmpty) name: value,
      },
      entities: _entities,
      codes: _codes,
      footnotes: _single && const {'auto', 'tustep'}.contains(_format) ? _footnotes : null,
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
        // A batch shares the importer's reserved ids. Only send a standalone
        // job to another isolate so subsequent files cannot reuse those ids.
        final result = _single && (_format == 'qac' || f.bytes.length >= 1024 * 1024)
            ? await compute(work.add, f)
            : work.add(f);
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
    if (results.length == 1) {
      final annotated =
          Pack.open(results.single.packs.first).info.edition == quranMorphologyEdition;
      await openReader(
        navigator.context,
        ids.first,
        ref: annotated ? widget.ayah : null,
        compared: [if (annotated) ?widget.parallel],
      );
    }
  });

  /// Whether to replace texts that are there, or null to do nothing.
  Future<bool?> _ask(List<String> titles) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        titles.length == 1 ? tr('{0} is there already', [titles.single]) : tr('Some are there'),
      ),
      content: Text(
        titles.length == 1
            ? tr(
                'A file of the same name has been opened before. Replacing also removes what has '
                'been added to the text since, such as dictionary forms.',
              )
            : tr(
                '{0} files of the same name have been opened before. Replacing also removes what '
                'has been added to the texts since, such as dictionary forms.',
                [titles.length],
              ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
        TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Replace'))),
        FilledButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Keep both'))),
      ],
    ),
  );

  Future<void> _report(List<Imported> results, int texts) => showDialog<void>(
    context: context,
    builder: (context) {
      final failed = results.where((r) => r.problem != null).length;
      return AlertDialog(
        title: Text(
          [
            trPlural(texts, '1 text imported', '{0} texts imported'),
            if (failed > 0) tr('{0} failed', [failed]),
          ].join(', '),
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
                      tr('{0}, left as it is in the file:', [r.file]),
                      for (final MapEntry(key: what, value: n) in r.warnings.entries)
                        n == 1 ? trMessage(what) : tr('{0} ({1} times)', [trMessage(what), n]),
                    ].join('\n'),
                  ),
              ],
            ],
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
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
      title: tr('Open files'),
      children: [
        if (_format == 'qac') ...[
          Text(
            tr(
              'Choose the original morphology 0.4 file with both source notices. It opens as a separate Arabic edition for private study.',
            ),
          ),
          const SelectableText('https://corpus.quran.com/download/'),
        ] else
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(tr('File formats')),
            subtitle: const Text('Dictan (.fdb) · DictUnifier (Body.data, ZIP) · StarDict · TEI'),
            children: [
              Text(
                tr(
                  'Word, EPUB, web pages, Markdown and plain text; TUSTEP, TEI XML and OpenITI mARkdown; '
                  'tables (Excel, LibreOffice, CSV, JSON lines) and translation memories (TMX) with a text and its '
                  'translations; collations of manuscripts as tables or from CollateX. One file, several, or a ZIP. They stay on this device.',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tr('Quranic local-import presets'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              for (final preset in quranLocalPresets)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(trMessage(preset.title)),
                  subtitle: Text('${preset.licenceId} · ${preset.sourceUrl}'),
                  trailing: TextButton(
                    onPressed: () => setState(() {
                      _format = preset.format;
                      _findSigns();
                    }),
                    child: Text(preset.format),
                  ),
                ),
            ],
          ),
        gap,
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: _done == null ? _choose : null,
            icon: const Icon(Icons.file_open_outlined),
            label: Text(switch (_files.length) {
              0 => tr('Choose files'),
              1 => _files.single.name,
              final n => tr('{0} files', [n]),
            }),
          ),
        ),
        if (_files.isEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DeferredPage(
                    load: _batch_ocr_page.loadLibrary,
                    builder: (_) => _batch_ocr_page.BatchOcrPage(),
                  ),
                ),
              ),
              icon: const Icon(Icons.document_scanner_outlined),
              label: Text(tr('Batch OCR · PDF, DjVu, TIFF, PNG, JPEG, WebP')),
            ),
          ),
        if (widget.format == 'auto' && _files.any((f) => isScanFile(f.name)))
          TextButton.icon(
            icon: const Icon(Icons.document_scanner_outlined),
            label: Text(tr('Import scans separately from text files.')),
            onPressed: () async {
              final scans = [
                for (final f in _files)
                  if (isScanFile(f.name))
                    XFile.fromData(f.bytes, name: f.name.split('/').last, path: f.name),
              ];
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DeferredPage(
                    load: _batch_ocr_page.loadLibrary,
                    builder: (_) =>
                        _batch_ocr_page.BatchOcrPage(initialFiles: scans, language: _language),
                  ),
                ),
              );
            },
          ),
        if (_error case final e?) Message(e, icon: Icons.error_outline),
        if (_files.isNotEmpty) ...[
          gap,
          choice(
            tr('Format'),
            _format,
            {
              'auto': _single ? tr('As the file shows') : tr('As the files show'),
              for (final MapEntry(:key, :value) in importFormats.entries) key: trMessage(value),
            },
            (v) {
              _format = v;
              _findSigns();
            },
          ),
          if (_signs.isNotEmpty) ...[
            gap,
            choice(
              tr('Leading witness'),
              _base,
              {'': tr('The edition, or the first one'), for (final s in _signs) s: s},
              (v) => _base = v,
              help: tr('The text has its words, and those of the others as readings'),
            ),
          ],
          if (_format == 'tafsir' ||
              _format == 'auto' &&
                  _files.any((f) => f.name.toLowerCase().endsWith('.tafsir.json'))) ...[
            Text(tr('Use one entry per ayah or range within a sura.')),
            const SelectableText('[{"ref":"2:1-3","text":"…"}]'),
          ],
          gap,
          if (_single) ...[
            line(_title, tr('Title'), help: tr('Empty: as the file says, or its name')),
            gap,
          ],
          line(_author, tr('Author')),
          gap,
          choice(
            tr('Language'),
            _language,
            _languages,
            (v) => _language = v,
            help: tr('Decides how spelling is matched in searches'),
          ),
          gap,
          choice(tr('Licence'), _licence, {
            '': tr('As the file says, or unknown'),
            _ownUse: tr('Unknown, for my own use'),
            for (final l in Licence.known)
              if (l.id != _ownUse) l.id: trMessage(l.name),
          }, (v) => _licence = v),
          gap,
          line(_credit, tr('Edition or credit line')),
          gap,
          Wrap(
            spacing: 8,
            children: [
              if (!_single)
                table(
                  tr('Table with titles'),
                  _manifest != null,
                  (t) => _manifest = readManifest(t),
                ),
              if (const {'auto', 'tei', 'tustep'}.contains(_format))
                table(tr('Character table'), _entities != null, (t) => _entities = t),
              if (const {'auto', 'tustep'}.contains(_format))
                table(tr('More TUSTEP codes'), _codes != null, (t) => _codes = t),
              if (_single && const {'auto', 'tustep'}.contains(_format))
                table(tr('Footnotes from TUSTEP'), _footnotes != null, (t) => _footnotes = t),
            ],
          ),
          if (!_single)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Credit(
                tr(
                  'The table with titles has the column "file", and any of title, author, edition, '
                  'language, licence and attribution.',
                ),
              ),
            ),
          gap,
          if (_done case final done? when !_single) ...[
            LinearProgressIndicator(value: done / _files.length),
            const SizedBox(height: 8),
            Text(tr('{0} of {1} files', [done, _files.length])),
          ] else
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: _done == null ? _import : null,
                child: Text(tr('Add to my texts')),
              ),
            ),
        ],
      ],
    );
  }
}
