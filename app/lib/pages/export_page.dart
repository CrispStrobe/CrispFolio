import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/notices.dart';
import '../data/reading_view.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/save_file.dart';
import '../words/words.dart';

/// Saves a text as a file, with other texts beside it.
class ExportPage extends StatefulWidget {
  const ExportPage(
    this.info, {
    super.key,
    this.initialFormat,
    this.pickAlignmentJson,
    this.onSaveFile,
  });

  final PackInfo info;
  final String? initialFormat;
  final Future<String?> Function()? pickAlignmentJson;
  final Future<bool> Function(String name, Uint8List bytes, {Rect? from})? onSaveFile;

  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends State<ExportPage> {
  late final Shelf _shelf = ShelfScope.of(context);
  late String _format = exportFormats.containsKey(widget.initialFormat)
      ? widget.initialFormat!
      : 'docx';
  bool _keepLocalEdits = true;
  late final _beside = {
    for (final id in [?_shelf.beside[widget.info.id]])
      if (_others.any((p) => p.id == id)) id,
  };
  late ExportLayout _layout = switch (_shelf.views[widget.info.id]) {
    ReadingView.words => ExportLayout.words,
    ReadingView.lines => ExportLayout.lines,
    _ => ExportLayout.columns,
  };
  late bool _sentences = _shelf.bySentence;
  late bool _points = _shelf.showPoints;
  late bool _caseEndings = _shelf.showCaseEndings;
  late bool _edition = _shelf.showEdition;
  bool _hasEdition = false;

  /// What stands below the words of the original in a reverse interlinear text.
  final _below = {...OriginalLine.values};

  /// Whether this is a translation of the text beside it, by that one's id.
  final _renders = <String, bool>{};
  bool _checkedEdition = false;
  String? _error;
  bool _working = false;
  final _button = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedEdition) return;
    _checkedEdition = true;
    unawaited(_look());
    if (widget.info.notes.any((n) => n.startsWith('Edition layer expanded'))) {
      _hasEdition = true;
    } else {
      _shelf.openTransient(widget.info.id).then((pack) {
        if (mounted && pack.layerNames.contains(editionLayer)) {
          setState(() => _hasEdition = true);
        }
      }, onError: (_) {});
    }
  }

  bool get _reverse =>
      _layout == ExportLayout.words && _beside.length == 1 && (_renders[_beside.single] ?? false);

  /// Looks whether the words of the text are linked to those of the one beside it.
  Future<void> _look() async {
    if (_layout != ExportLayout.words || _beside.length != 1) return;
    final id = _beside.single;
    if (_renders.containsKey(id)) return;
    try {
      final pack = await _shelf.openTransient(widget.info.id);
      final renders = rendersWordsOf(pack, await _shelf.openTransient(id));
      if (mounted) setState(() => _renders[id] = renders);
    } catch (_) {
      // Saving says what is wrong.
    }
  }

  /// The Word document the text comes from, if its layout is to stay.
  (String, Uint8List)? _original;
  bool get _canKeepLayout => _format == 'docx' && _beside.length == 1;
  bool get _keepsLayout => _canKeepLayout && _original != null;

  late final _others = [
    for (final p in _shelf.packs)
      if (p.id != widget.info.id && p.references == widget.info.references && _belongs(p)) p,
  ];

  /// Texts without a system of their own only fit if they are made from it.
  bool _belongs(PackInfo other) =>
      widget.info.references == 'bible' ||
      _shelf.beside[widget.info.id] == other.id ||
      other.id.startsWith('${widget.info.id}-');

  Future<void> _choose() async {
    try {
      final file = await openFile();
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _original = (file.name, bytes);
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    }
  }

  Future<void> _save() async {
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final pack = await _shelf.open(widget.info.id);
      final beside = [for (final id in _beside) await _shelf.open(id)];
      final name = '${idFrom(widget.info.title)}.${exportFormats[_format]!.$2}';
      final into = _keepsLayout ? exportInto(_original!.$2, pack, beside.single) : null;
      final bytes =
          into?.file ??
          exportText(
            pack,
            _format,
            beside: beside,
            layout: _layout,
            sentences: _sentences,
            marks: _points && hasAddedMarks(pack.info),
            caseEndings: _caseEndings,
            edition: _edition && pack.layerNames.contains(editionLayer),
            original: _below,
          );
      final left = into == null ? 0 : into.missing.length + into.changed.length;
      if (!mounted) return;
      final box = _button.currentContext?.findRenderObject() as RenderBox?;
      final from = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
      final saver = widget.onSaveFile ?? saveFile;
      if (await saver(name, bytes, from: from)) {
        _shelf.notices.say(
          [
            tr('{0} is ready', [name]),
            if (left > 0) tr('Paragraphs that stay as they were: {0}', [left]),
          ].join('. '),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = explain(e));
      } else {
        _shelf.notices.say(explain(e), kind: NoticeKind.error);
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _exportAlignment() async {
    if (_beside.length != 1) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final doc = await _shelf.exportAlignmentExchange(widget.info.id, _beside.single);
      final name = '${idFrom(widget.info.title)}.alignment.json';
      final bytes = Uint8List.fromList(utf8.encode(doc.encodeJson(pretty: true)));
      if (!mounted) return;
      final box = _button.currentContext?.findRenderObject() as RenderBox?;
      final from = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
      final saver = widget.onSaveFile ?? saveFile;
      if (await saver(name, bytes, from: from)) {
        _shelf.notices.say(tr('{0} is ready', [name]));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = explain(e));
      } else {
        _shelf.notices.say(explain(e), kind: NoticeKind.error);
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _importAlignment() async {
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final String? jsonText;
      if (widget.pickAlignmentJson != null) {
        jsonText = await widget.pickAlignmentJson!();
      } else {
        final file = await openFile(
          acceptedTypeGroups: const [
            XTypeGroup(label: 'JSON', extensions: ['json']),
          ],
        );
        jsonText = file == null ? null : utf8.decode(await file.readAsBytes());
      }
      if (jsonText == null || jsonText.trim().isEmpty) return;
      final result = await _shelf.importAlignmentExchange(
        jsonText,
        policy: _keepLocalEdits
            ? AlignmentConflictResolution.keepReaderEdits
            : AlignmentConflictResolution.keepIncoming,
      );
      if (!mounted) return;
      _shelf.notices.say(
        tr('Imported {0} alignment units ({1} conflicts)', [
          result.document.units.length,
          result.conflicts.length,
        ]),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = explain(e));
      } else {
        _shelf.notices.say(explain(e), kind: NoticeKind.error);
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: tr('Save as a file'),
    children: [
      Text(widget.info.shownTitle, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 16),
      DropdownButtonFormField<String>(
        initialValue: _format,
        isExpanded: true,
        decoration: InputDecoration(labelText: tr('Format')),
        items: [
          for (final MapEntry(:key, :value) in exportFormats.entries)
            DropdownMenuItem(value: key, child: Text(trMessage(value.$1))),
        ],
        onChanged: (v) => setState(() => _format = v!),
      ),
      if (_others.isNotEmpty) SectionTitle(tr('Beside it')),
      for (final p in _others)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _beside.contains(p.id),
          title: Text(
            Shelf.isMachine(p.id) ? tr('{0} (machine translation)', [p.shownTitle]) : p.shownTitle,
          ),
          subtitle: Text(p.licence.name),
          onChanged: (on) {
            setState(() => on! ? _beside.add(p.id) : _beside.remove(p.id));
            unawaited(_look());
          },
        ),
      if (_canKeepLayout)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.description_outlined),
          title: Text(
            _original == null
                ? tr('Keep the layout of the original')
                : tr('In the layout of {0}', [_original!.$1]),
          ),
          subtitle: Text(
            _original == null
                ? tr(
                    'Choose the Word document this text comes from. '
                    'The translation takes the place of its text.',
                  )
                : tr(
                    'Styles, tables, pictures and notes stay. Bold and italic words within a '
                    'paragraph stay only if the words of both texts are linked.',
                  ),
          ),
          trailing: _original == null
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: tr('Do not use this document'),
                  onPressed: () => setState(() => _original = null),
                ),
          onTap: _choose,
        ),
      if (!_keepsLayout && const {'docx', 'html', 'markdown', 'text'}.contains(_format)) ...[
        const SizedBox(height: 16),
        DropdownButtonFormField<ExportLayout>(
          initialValue: _layout,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr('Text and translation')),
          items: [
            for (final l in ExportLayout.values)
              DropdownMenuItem(value: l, child: Text(trMessage(l.title))),
          ],
          onChanged: (v) {
            setState(() => _layout = v!);
            unawaited(_look());
          },
        ),
        if (_reverse) ...[
          const SizedBox(height: 12),
          Text(tr('Below each word of the original')),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final l in OriginalLine.values)
                FilterChip(
                  label: Text(trMessage(l.title)),
                  selected: _below.contains(l),
                  onSelected: (on) => setState(() => on ? _below.add(l) : _below.remove(l)),
                ),
            ],
          ),
        ],
      ],
      if (_beside.length == 1 &&
          !const {
            'tei',
            'tei-ms',
            'tei-ling',
            'conllu',
            'typst',
            'reledmac',
            'web-edition',
          }.contains(_format) &&
          !_keepsLayout)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _sentences,
          title: Text(tr('Sentence by sentence')),
          onChanged: (v) => setState(() => _sentences = v),
        ),
      if (hasAddedMarks(widget.info) && !_keepsLayout)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _points,
          title: Text(tr('Added points and accents')),
          onChanged: (v) => setState(() => _points = v),
        ),
      if (_hasEdition && !_keepsLayout)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _edition,
          title: Text(tr('Edition text')),
          onChanged: (v) => setState(() => _edition = v),
        ),
      if (hasCaseEndings(widget.info.language) && !_keepsLayout)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _caseEndings,
          title: Text(tr('Case endings')),
          onChanged: (v) => setState(() => _caseEndings = v),
        ),
      Message(
        tr(
          'Editions and licences are written at the end. {0}: '
          '{1}. Look at what it allows before you pass the file on.',
          [widget.info.shownTitle, widget.info.licence.name],
        ),
      ),
      if (_error case final e?) Message(e, icon: Icons.error_outline),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          key: _button,
          onPressed: _working ? null : _save,
          icon: const Icon(Icons.save_alt),
          label: Text(_working ? tr('Working') : tr('Save')),
        ),
      ),
      if (_others.isNotEmpty) ...[
        const SizedBox(height: 20),
        SectionTitle(tr('Alignment exchange')),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _keepLocalEdits,
          title: Text(tr('Keep local reader edits on conflict')),
          onChanged: _working ? null : (v) => setState(() => _keepLocalEdits = v),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: !_working && _beside.length == 1 ? _exportAlignment : null,
              icon: const Icon(Icons.ios_share),
              label: Text(tr('Export alignment (JSON)')),
            ),
            OutlinedButton.icon(
              onPressed: _working ? null : _importAlignment,
              icon: const Icon(Icons.file_open_outlined),
              label: Text(tr('Import alignment (JSON)')),
            ),
          ],
        ),
      ],
    ],
  );
}
