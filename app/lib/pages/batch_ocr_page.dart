import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/save_file.dart';
import '../words/words.dart';
import 'settings_page.dart';

/// Also guard retries within a single OCR pass once Stop is pressed.
class _BatchClient extends http.BaseClient {
  _BatchClient(this.delegate, this.cancelled);

  final http.Client delegate;
  final bool Function() cancelled;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (cancelled()) throw UserError('OCR cancelled');
    return delegate.send(request);
  }
}

/// Separate from the proofreading editor. No scan is sent during selection,
/// and exporting a transcription never edits the open edition.
class BatchOcrPage extends StatefulWidget {
  const BatchOcrPage({super.key, this.language = '', this.httpClient});

  final String language;
  final http.Client? httpClient;

  @override
  State<BatchOcrPage> createState() => _BatchOcrPageState();
}

class _BatchOcrPageState extends State<BatchOcrPage> {
  final _title = TextEditingController(), _source = TextEditingController();
  final _author = TextEditingController(), _leaf = TextEditingController();
  final _first = TextEditingController(text: '1');
  late final _language = TextEditingController(text: widget.language);
  final _id = 'ocr-${DateTime.now().millisecondsSinceEpoch}';
  String _licence = 'LicenseRef-Unknown';
  List<XFile> _files = [];
  List<HistoricalOcrScan>? _map;
  final _pages = <HistoricalOcrRecord>[];
  int _preview = 0;
  bool _fraktur = false, _running = false, _stop = false, _saving = false;
  String? _error, _progress;
  bool get _locked => _running || _pages.isNotEmpty;

  @override
  void dispose() {
    _stop = true;
    for (final controller in [_title, _source, _first, _language, _author, _leaf]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _choose() async {
    try {
      final picked = await openFiles(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'JPEG, PNG, WebP',
            extensions: ['jpg', 'jpeg', 'png', 'webp'],
            uniformTypeIdentifiers: ['public.jpeg', 'public.png', 'org.webmproject.webp'],
          ),
        ],
      );
      if (!mounted || picked.isEmpty || _locked) return;
      setState(() {
        _files = picked.toList();
        _map = null;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    }
  }

  Future<void> _chooseMap() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'JSON', extensions: ['json'], uniformTypeIdentifiers: ['public.json']),
        ],
      );
      if (file == null) return;
      final scans = historicalOcrPageMap(jsonDecode(await file.readAsString()));
      if (!mounted || _locked) return;
      final files = {for (final f in _files) f.name: f};
      if (files.length != _files.length ||
          scans.length != files.length ||
          scans.any((s) => !files.containsKey(s.imageName))) {
        throw UserError('Select exactly the images named in the page map');
      }
      setState(() {
        _map = scans;
        _files = [for (final s in scans) files[s.imageName]!];
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    }
  }

  HistoricalOcrBook get _book => HistoricalOcrBook(
    id: _id,
    title: _title.text.trim(),
    author: _author.text.trim(),
    language: _language.text.trim(),
    source: _source.text.trim(),
    licence: _licence,
    pages: _pages.toList(),
  );

  Future<void> _start() async {
    if (_running || _files.isEmpty || _saving) return;
    final shelf = ShelfScope.of(context);
    final service = shelf.service;
    if (service == null || !service.supportsLlmOcr) return;
    final ocr = shelf.llmOcrModel, review = shelf.llmReviewModel;
    final first = _map != null ? 1 : int.tryParse(_first.text.trim());
    if (_title.text.trim().isEmpty || _language.text.trim().isEmpty || first == null || first < 1) {
      setState(
        () => _error = tr('Enter a title, a language code and a positive first page number.'),
      );
      return;
    }
    final leaf = int.tryParse(_leaf.text.trim());
    if (_map == null && _leaf.text.trim().isNotEmpty && (leaf == null || leaf < 0)) {
      setState(() => _error = tr('Enter a nonnegative leaf number or leave it empty.'));
      return;
    }
    final start = _pages.length;
    http.Client? owned;
    bool cancelled() => _stop || !mounted;
    try {
      final scans =
          _map ??
          historicalOcrScans(_files.map((f) => f.name).toList(), firstPage: first, firstLeaf: leaf);
      final files = {for (final (i, scan) in scans.indexed) scan.id: _files[i]};
      final remaining = scans.skip(start).toList();
      final destination = Uri.parse(service.address).origin;
      final approved = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(tr('Send scans for OCR?')),
          content: Text(
            tr(
              'Send {0} scans, title, language and page references to {1}? '
              'The service will process each image with {2} and review it with {3}. '
              'A repair pass may follow. Charges may apply.',
              [remaining.length, destination, ocr, review],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancel'))),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('Send scans')),
            ),
          ],
        ),
      );
      if (!mounted || approved != true) return;
      setState(() {
        _running = true;
        _error = null;
        _stop = false;
      });
      await runHistoricalOcrBatch(
        service: service,
        scans: remaining,
        readImage: (scan) => files[scan.id]!.readAsBytes(),
        id: _id,
        title: _title.text.trim(),
        author: _author.text.trim(),
        language: _language.text.trim(),
        source: _source.text.trim(),
        licence: _licence,
        fraktur: _fraktur,
        ocrModel: ocr,
        reviewModel: review,
        client: _BatchClient(widget.httpClient ?? (owned = http.Client()), cancelled),
        cancelled: cancelled,
        onProgress: (i, pass, _) {
          if (mounted) {
            setState(
              () => _progress = tr('Scan {0} of {1} · pass {2}', [
                start + i + 1,
                _files.length,
                pass,
              ]),
            );
          }
        },
        onPage: (record) async {
          if (!mounted) return;
          setState(() {
            _pages.add(record);
            _preview = _pages.length - 1;
          });
        },
      );
    } catch (e) {
      if (mounted && !_stop) setState(() => _error = explain(e));
    } finally {
      owned?.close();
      if (mounted) {
        setState(() {
          _running = false;
          _progress = null;
          _stop = false;
        });
      }
    }
  }

  Future<void> _export(BuildContext button, String suffix) async {
    final box = button.findRenderObject() as RenderBox?;
    final from = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final book = _book;
      final bytes = switch (suffix) {
        'folio' => book.pack(),
        'txt' => Uint8List.fromList(utf8.encode(book.readingText)),
        'tei.xml' => Uint8List.fromList(utf8.encode(book.tei())),
        'alto.xml' => Uint8List.fromList(utf8.encode(book.alto())),
        _ => Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              ...book.manifest(),
              'records': [for (final p in book.pages) p.toJson()],
            }),
          ),
        ),
      };
      final name = '$_id.$suffix';
      if (await saveFile(name, bytes, from: from) && mounted) {
        ShelfScope.of(context).notices.say(tr('{0} is ready', [name]));
      }
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = ShelfScope.of(context).service?.supportsLlmOcr ?? false;
    const gap = SizedBox(height: 12);
    Widget field(TextEditingController controller, String label, {String? hint}) => TextField(
      controller: controller,
      enabled: !_locked,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
    return PopScope<void>(
      canPop: !_running && !_saving,
      child: PageFrame(
        title: tr('Batch OCR'),
        children: [
          if (!ready) ...[
            Text(tr('Choose an OpenAI-compatible service in Settings for two-pass OCR.')),
            TextButton(
              onPressed: () async {
                await Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
                if (mounted) setState(() {});
              },
              child: Text(tr('Settings')),
            ),
          ],
          if (!_locked) ...[
            OutlinedButton.icon(
              onPressed: _choose,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(tr('Choose scans')),
            ),
            if (_files.isNotEmpty) ...[
              gap,
              TextButton(
                onPressed: _map == null ? _chooseMap : () => setState(() => _map = null),
                child: Text(_map == null ? tr('Load page map (JSON)') : tr('Remove page map')),
              ),
              Text(tr('Check the page order before sending.')),
              SizedBox(
                height: _files.length.clamp(1, 4) * 48.0,
                child: ListView.builder(
                  primary: false,
                  itemCount: _files.length,
                  itemBuilder: (context, i) => Row(
                    children: [
                      Expanded(
                        child: Text(
                          _map == null
                              ? '${i + 1}. ${_files[i].name}'
                              : [
                                  _map![i].printedPage,
                                  ?_map![i].witness,
                                  ?_map![i].leaf,
                                  _files[i].name,
                                ].join(' · '),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (_map == null) ...[
                        IconButton(
                          tooltip: tr('Move scan up'),
                          icon: const Icon(Icons.arrow_upward),
                          onPressed: i == 0
                              ? null
                              : () => setState(() => _files.insert(i - 1, _files.removeAt(i))),
                        ),
                        IconButton(
                          tooltip: tr('Move scan down'),
                          icon: const Icon(Icons.arrow_downward),
                          onPressed: i + 1 == _files.length
                              ? null
                              : () => setState(() => _files.insert(i + 1, _files.removeAt(i))),
                        ),
                        IconButton(
                          tooltip: tr('Remove'),
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _files.removeAt(i)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              field(_title, tr('Title')),
              gap,
              field(_author, tr('Author')),
              gap,
              field(_language, tr('Language code'), hint: 'ar, la, de, …'),
              gap,
              if (_map == null) ...[
                field(_first, tr('First printed page')),
                gap,
                field(_leaf, tr('First scan leaf (optional)')),
              ],
              gap,
              CheckboxListTile(
                value: _fraktur,
                onChanged: (v) => setState(() => _fraktur = v ?? false),
                title: Text(tr('German Fraktur · check long ſ')),
              ),
              field(_source, tr('Source edition or witness')),
              gap,
              DropdownButtonFormField<String>(
                initialValue: _licence,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Licence')),
                items: [
                  DropdownMenuItem(
                    value: 'LicenseRef-Unknown',
                    child: Text(tr('Unknown, for my own use')),
                  ),
                  for (final l in Licence.known)
                    if (l.id != 'LicenseRef-Unknown')
                      DropdownMenuItem(
                        value: l.id,
                        child: Text(trMessage(l.name), overflow: TextOverflow.ellipsis),
                      ),
                ],
                onChanged: (v) => setState(() => _licence = v!),
              ),
            ],
          ],
          gap,
          if (_error case final error?) Message(error, icon: Icons.error_outline),
          if (_running) ...[
            Text(tr('Stop prevents further passes. A request already sent may finish.')),
            LinearProgressIndicator(value: _pages.length / _files.length),
            if (_progress case final progress?) Text(progress),
            OutlinedButton(
              onPressed: _stop ? null : () => setState(() => _stop = true),
              child: Text(_stop ? tr('Stopping…') : tr('Stop')),
            ),
          ] else if (_files.length > _pages.length)
            FilledButton(
              onPressed: ready && !_saving ? _start : null,
              child: Text(_pages.isEmpty ? tr('Run OCR') : tr('Continue with remaining scans')),
            ),
          if (_pages.isNotEmpty) ...[
            SectionTitle(tr('{0} of {1} scans transcribed', [_pages.length, _files.length])),
            if (!_running) Text(tr('Save the completed pages before leaving.')),
            if (!_running)
              Wrap(
                spacing: 8,
                children: [
                  for (final (label, suffix) in [
                    ('CrispFolio', 'folio'),
                    ('TXT', 'txt'),
                    ('TEI', 'tei.xml'),
                    ('ALTO', 'alto.xml'),
                    ('JSON', 'json'),
                  ])
                    Builder(
                      builder: (button) => OutlinedButton.icon(
                        onPressed: _saving ? null : () => _export(button, suffix),
                        icon: const Icon(Icons.download_outlined),
                        label: Text(label),
                      ),
                    ),
                ],
              ),
            Row(
              children: [
                IconButton(
                  tooltip: tr('Previous page'),
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _preview == 0 ? null : () => setState(() => _preview--),
                ),
                Expanded(child: Text(_files[_preview].name, textAlign: TextAlign.center)),
                IconButton(
                  tooltip: tr('Next page'),
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _preview + 1 == _pages.length
                      ? null
                      : () => setState(() => _preview++),
                ),
              ],
            ),
            for (final warning in _pages[_preview].warnings)
              Message(trMessage(warning), icon: Icons.warning_amber_outlined),
            SelectableText(_pages[_preview].result.diplomaticText),
          ],
        ],
      ),
    );
  }
}
