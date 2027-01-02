import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/save_file.dart';
import '../words/words.dart';

/// Packages and uploads a scholar's translation or proofread OCR edition as a
/// reproducible, licence-checked contribution bundle (local `.crisp-contrib.zip`
/// for GitHub/Hugging Face PRs or direct HTTP upload to a configured CrispFolio
/// server such as `crispstro.be`).
class ContributePage extends StatefulWidget {
  const ContributePage({super.key, required this.pack, this.sourcePack, this.httpClient});

  final Pack pack;
  final Pack? sourcePack;
  final http.Client? httpClient;

  @override
  State<ContributePage> createState() => _ContributePageState();
}

class _ContributePageState extends State<ContributePage> {
  late ContributionKind _kind = Shelf.isMachine(widget.pack.info.id)
      ? ContributionKind.translation
      : ContributionKind.ocrCorrection;
  late final TextEditingController _author = TextEditingController(
    text: widget.pack.info.author ?? authorGroupOf(widget.pack.info),
  );
  late final TextEditingController _work = TextEditingController(text: widget.pack.info.shownTitle);
  late final TextEditingController _source = TextEditingController(
    text: widget.pack.info.shownEdition ?? 'community',
  );
  final TextEditingController _contributor = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  final TextEditingController _token = TextEditingController();
  String _licence = 'CC-BY-4.0';
  bool _rightsConfirmed = false;
  bool _working = false;
  String? _error;
  final _saveButtonKey = GlobalKey();

  @override
  void dispose() {
    _author.dispose();
    _work.dispose();
    _source.dispose();
    _contributor.dispose();
    _notes.dispose();
    _token.dispose();
    super.dispose();
  }

  ContributionMetadata get _meta => ContributionMetadata(
    kind: _kind,
    author: _author.text.trim(),
    work: _work.text.trim(),
    language: widget.pack.info.language,
    source: _source.text.trim().isEmpty ? 'community' : _source.text.trim(),
    licence: _licence,
    contributor: _contributor.text.trim(),
    notes: _notes.text.trim(),
  );

  Future<ContributionArchive> _buildArchive(Shelf shelf) async {
    final packBytes = await shelf.readPackBytes(widget.pack.info.id);
    return buildContributionArchive(
      widget.pack,
      meta: _meta,
      sourcePack: widget.sourcePack,
      packBytes: packBytes,
    );
  }

  Future<void> _saveArchive() async {
    if (!_rightsConfirmed) {
      setState(() => _error = tr('Confirm the licence and rights declaration first.'));
      return;
    }
    setState(() {
      _working = true;
      _error = null;
    });
    final shelf = ShelfScope.of(context);
    try {
      final archive = await _buildArchive(shelf);
      if (!mounted) return;
      final box = _saveButtonKey.currentContext?.findRenderObject() as RenderBox?;
      final from = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
      if (await saveFile(archive.fileName, archive.zipBytes, from: from)) {
        shelf.notices.say(tr('{0} is ready', [archive.fileName]));
      }
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _uploadToServer() async {
    if (!_rightsConfirmed) {
      setState(() => _error = tr('Confirm the licence and rights declaration first.'));
      return;
    }
    final shelf = ShelfScope.of(context);
    if (shelf.offlineOnly) {
      setState(() => _error = tr('Offline-only mode is enabled'));
      return;
    }
    final endpoint = shelf.hubEndpoint.trim();
    if (endpoint.isEmpty) {
      setState(
        () => _error = tr(
          'Set a CrispFolio server URL in Settings first, or save the .zip archive for a GitHub/Hugging Face PR.',
        ),
      );
      return;
    }
    setState(() {
      _working = true;
      _error = null;
    });
    final client = widget.httpClient ?? http.Client();
    try {
      final archive = await _buildArchive(shelf);
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (_token.text.trim().isNotEmpty) 'Authorization': 'Bearer ${_token.text.trim()}',
      };
      final resp = await client.post(
        Uri.parse(endpoint),
        headers: headers,
        body: jsonEncode({
          'fileName': archive.fileName,
          'manifest': archive.manifest,
          'archiveBase64': base64Encode(archive.zipBytes),
        }),
      );
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw UserError('Upload failed (HTTP ${resp.statusCode})');
      }
      if (!mounted) return;
      shelf.notices.say(tr('Contribution uploaded: {0}', [archive.fileName]));
    } catch (e) {
      if (mounted) setState(() => _error = explain(e));
    } finally {
      if (widget.httpClient == null) client.close();
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final summary = summarizeProofread(widget.pack);
    final hasServer = shelf.hubEndpoint.trim().isNotEmpty;

    return PageFrame(
      title: tr('Upload translation or OCR'),
      children: [
        Text(widget.pack.info.shownTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          tr('{0} / {1} proofread · {2} validated · {3} problematic', [
            summary.completed,
            summary.total,
            summary.validated,
            summary.problematic,
          ]),
          style: theme.textTheme.bodySmall,
        ),
        if (widget.pack.annotations.any((a) => a.type == 'proofread-revision'))
          Text(tr('This pack includes previous text, reviewer names and proofreading notes.')),
        const SizedBox(height: 16),
        DropdownButtonFormField<ContributionKind>(
          initialValue: _kind,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr('Contribution type')),
          items: [
            DropdownMenuItem(
              value: ContributionKind.ocrCorrection,
              child: Text(tr('Proofread OCR transcription')),
            ),
            DropdownMenuItem(value: ContributionKind.translation, child: Text(tr('Translation'))),
            DropdownMenuItem(value: ContributionKind.edition, child: Text(tr('Scholarly edition'))),
          ],
          onChanged: (v) => setState(() => _kind = v!),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _author,
          decoration: InputDecoration(labelText: tr('Author')),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _work,
          decoration: InputDecoration(labelText: tr('Work')),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _source,
          decoration: InputDecoration(labelText: tr('Source edition or witness')),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _contributor,
          decoration: InputDecoration(labelText: tr('Contributor credit')),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _licence,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr('Open licence')),
          items: [
            for (final lic in contributionLicences) DropdownMenuItem(value: lic, child: Text(lic)),
          ],
          onChanged: (v) => setState(() => _licence = v!),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _notes,
          maxLines: 3,
          decoration: InputDecoration(labelText: tr('Editorial notes')),
        ),
        const SizedBox(height: 12),
        Text(
          '${tr('Canonical catalog path')}: ${_meta.targetPath}',
          style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
        ),
        const SizedBox(height: 10),
        if (hasServer) ...[
          TextField(
            controller: _token,
            obscureText: true,
            decoration: InputDecoration(labelText: tr('Server access token (optional)')),
          ),
          const SizedBox(height: 10),
        ],
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _rightsConfirmed,
          title: Text(
            tr(
              'I confirm this translation or transcription is cleared for the chosen open licence.',
            ),
          ),
          onChanged: (v) => setState(() => _rightsConfirmed = v ?? false),
        ),
        if (_error case final e?) Message(e, icon: Icons.error_outline),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              key: _saveButtonKey,
              onPressed: _working ? null : _saveArchive,
              icon: const Icon(Icons.archive_outlined),
              label: Text(tr('Save contribution archive (.zip)')),
            ),
            OutlinedButton.icon(
              onPressed: _working ? null : _uploadToServer,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: Text(
                hasServer ? tr('Upload to server') : tr('Upload to server (configure in Settings)'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
