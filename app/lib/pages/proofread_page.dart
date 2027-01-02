import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show unloopLectorOutput, entryOf;
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart' show HtrLine, HtrPoint, HtrRecognizerKind;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart' show launchUrl, LaunchMode;

import '../data/notices.dart';
import '../data/scan_proof.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/deferred_page.dart';
import '../parts/folio_scan.dart';
import '../parts/ocr_exports.dart';
import '../parts/offers.dart' show getEntry;
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'batch_ocr_page.dart' deferred as _batch_ocr_page;
import 'contribute_page.dart';

part 'proofread_editions.dart';

/// OCR backend selection inside [ProofreadPage].
enum OcrBackendChoice { auto, crispEmbed, llm, byokVision, server }

/// Scholarly side-by-side OCR correction and proofreading workspace
/// (Wikisource ProofreadPage-inspired, enhanced with line-synced folio scans,
/// on-device CrispEmbed HTR/OCR, BYOK Vision OCR across OpenAI/Claude/Gemini/Ollama,
/// CrispSorter-style bulk find/replace with protected terms, non-destructive raw
/// OCR snapshots, inline word diffs, and four-state verification badges).
class ProofreadPage extends StatefulWidget {
  const ProofreadPage({
    super.key,
    required this.pack,
    this.initialPassage = 0,
    this.onJump,
    this.httpClient,
  });

  final Pack pack;
  final int initialPassage;
  final void Function(int passage)? onJump;
  final http.Client? httpClient;

  @override
  State<ProofreadPage> createState() => _ProofreadPageState();
}

class _ProofreadPageState extends State<ProofreadPage> {
  late Pack _pack = widget.pack;
  late int _passage = widget.pack.passageCount == 0
      ? 0
      : widget.initialPassage.clamp(0, widget.pack.passageCount - 1);
  late List<FolioPage> _folios = folioPagesOf(widget.pack);
  final _localImages = <String, Uint8List>{};
  Uint8List? _attachedScan;
  String? _attachedScanName;

  late final TextEditingController _editor = TextEditingController();
  late final TextEditingController _note = TextEditingController();
  late final TextEditingController _reviewer = TextEditingController();
  ProofreadStatus _status = ProofreadStatus.unproofread;
  OcrBackendChoice _ocrBackend = OcrBackendChoice.auto;
  bool _saving = false;
  bool _runningOcr = false;
  int _ocrRevision = 0;
  final _pendingRuns = <Map<String, String>>[];
  bool _dirty = false;
  String? _sessionReviewer;
  ScanProof? _proof;
  ScanSpan? _selected;
  bool _switching = false;
  (Pack, ProofreadSummary)? _progress;
  bool get _plain => _pack.info.id == _proof?.readingId;
  String get _other => _plain ? _proof!.diplomaticId : _proof!.readingId;

  ProofreadSummary get _summary {
    if (_progress case (final pack, final summary) when identical(pack, _pack)) return summary;
    final summary = summarizeProofread(_pack);
    _progress = (_pack, summary);
    return summary;
  }

  Future<void> _loadProof() async {
    final proof = ScanProof.supports(_pack)
        ? await ScanProof.load()
        : await ShelfScope.of(context).scans.index(_pack);
    if (proof == null) return;
    if (mounted && proof.matches(_pack)) {
      setState(() {
        _proof = proof;
        _selected = proof.at(_plain, _passage).first;
      });
    }
  }

  void _showScan(ScanSpan span) {
    setState(() {
      _ocrRevision++;
      _selected = span;
    });
  }

  Future<void> _goToScan(ScanProof proof) async {
    final starts = <String, ScanSpan>{};
    for (final span in proof.spans) {
      starts.putIfAbsent(span.page, () => span);
    }
    final labels = starts.keys.toList();
    final selected = await showDialog<ScanSpan>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Go to scan')),
        content: SizedBox(
          width: 420,
          height: 500,
          child: Scrollbar(
            child: ListView.builder(
              itemCount: labels.length,
              itemBuilder: (context, i) {
                final label = labels[i];
                return ListTile(
                  selected: _selected?.page == label,
                  title: Text([label, proof.page(label)['witness']].join(' · ')),
                  onTap: () => Navigator.pop(context, starts[label]),
                );
              },
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
      ),
    );
    if (!mounted || selected == null) return;
    await _selectPassage(_plain ? selected.paragraph : selected.line, scan: selected);
  }

  Future<void> _switchEdition(ScanSpan span) async {
    if (_saving || _switching || _runningOcr) return;
    if (_dirty) {
      await _saveCurrent();
      if (!mounted || _dirty) return;
    }
    final shelf = ShelfScope.of(context);
    final target = _other;
    final revision = _ocrRevision;
    setState(() => _switching = true);
    try {
      if (!shelf.has(target) && _proof!.localId == null) await getEntry(shelf, entryOf(target));
      if (!mounted || !shelf.has(target)) return;
      final pack = await shelf.open(target);
      if (!mounted || _dirty || _saving || revision != _ocrRevision) return;
      if (!_proof!.matches(pack)) {
        shelf.notices.say(tr('This edition does not match the page index.'));
        return;
      }
      setState(() {
        final index = _plain ? span.line : span.paragraph;
        _pack = pack;
        _folios = folioPagesOf(pack);
        _loadPassage(index);
        _selected = span;
      });
    } catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  Future<void> _history(List<ProofreadRevision> entries) async {
    final restored = await showDialog<String>(
      context: context,
      builder: (_) => _RevisionList(entries),
    );
    if (!mounted || restored == null) return;
    if (_dirty) {
      ShelfScope.of(context).notices
          .say(tr('Save your current draft before restoring a revision.'));
      return;
    }
    setState(() {
      _editor.text = restored;
      _status = ProofreadStatus.unproofread;
      _dirty = true;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadPassage(_passage);
  }

  bool _requestedIndex = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_requestedIndex) {
      _requestedIndex = true;
      unawaited(_loadProof());
    }
  }

  @override
  void dispose() {
    _editor.dispose();
    _note.dispose();
    _reviewer.dispose();
    super.dispose();
  }

  void _loadPassage(int index) {
    if (_pack.passageCount == 0) return;
    _ocrRevision++;
    _pendingRuns.clear();
    _passage = index.clamp(0, _pack.passageCount - 1);
    _selected = _proof?.at(_plain, _passage).first;
    final state = proofreadStateOf(_pack, _passage);
    _editor.text = _pack.passageText(_passage).trim();
    _note.text = state.note;
    // Only a name typed in this session may carry over to another passage.
    _reviewer.text = _sessionReviewer ?? state.reviewer;
    _status = state.status;
    _dirty = false;
  }

  Future<void> _selectPassage(int index, {ScanSpan? scan}) async {
    if (_saving) return;
    if (_dirty) {
      await _saveCurrent();
      if (!mounted || _dirty) return;
    }
    setState(() {
      _loadPassage(index);
      if (scan != null) _selected = scan;
    });
  }

  Future<void> _saveCurrent({ProofreadStatus? overrideStatus, bool advance = false}) async {
    if (_pack.passageCount == 0 || _saving) return;
    final shelf = ShelfScope.of(context);
    final targetStatus = overrideStatus ?? _status;
    _ocrRevision++;
    final draft = (_editor.text, _reviewer.text, _note.text, _status);
    setState(() => _saving = true);
    try {
      final result = editPassage(
        _pack,
        _passage,
        _editor.text,
        status: targetStatus,
        reviewer: _reviewer.text.trim(),
        note: _note.text.trim(),
        replaceMetadata: true,
        ocrRuns: _pendingRuns,
      );
      await shelf.add(result.bytes);
      final updated = await shelf.open(_pack.info.id);
      if (!mounted) return;
      setState(() {
        _pendingRuns.clear();
        _pack = updated;
        _folios = folioPagesOf(updated);
        // A save can finish after the reader has continued typing.
        if (draft != (_editor.text, _reviewer.text, _note.text, _status)) return;
        _status = targetStatus;
        _dirty = false;
        if (advance && _passage + 1 < _pack.passageCount) {
          _loadPassage(_passage + 1);
        }
      });
    } catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Saves the edited lines of one page. The draft of the open line is saved first.
  Future<void> _saveLines(FolioPage page, List<PageLine> lines) async {
    if (_saving) return;
    if (_dirty) {
      await _saveCurrent();
      if (!mounted || _dirty) return;
    }
    final shelf = ShelfScope.of(context);
    setState(() => _saving = true);
    try {
      final old = _pack;
      final (:bytes, :moved) = editPageLines(old, page.firstPassage, page.lastPassage, lines);
      await shelf.add(bytes);
      final updated = await shelf.open(old.info.id);
      await shelf.scans.moveLines(old, moved, updated.passageCount);
      final proof = _proof?.localId == null ? _proof : await shelf.scans.index(updated);
      if (!mounted) return;
      setState(() {
        _pack = updated;
        _folios = folioPagesOf(updated);
        _proof = proof;
        _loadPassage(moved[_passage]);
      });
    } catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _jumpNextMatching(bool Function(ProofreadState) predicate) {
    final total = _pack.passageCount;
    for (var step = 1; step <= total; step++) {
      final candidate = (_passage + step) % total;
      if (predicate(proofreadStateOf(_pack, candidate))) {
        unawaited(_selectPassage(candidate));
        return;
      }
    }
    ShelfScope.of(context).notices.say(tr('No further matching passages'));
  }

  Future<void> _attachFolioImage(String folio) async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(extensions: ['jpg', 'jpeg', 'png', 'webp']),
      ],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _ocrRevision++;
      _localImages[folio] = bytes;
    });
  }

  Future<void> _attachStandaloneScan() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(extensions: ['jpg', 'jpeg', 'png', 'webp']),
      ],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _ocrRevision++;
      _attachedScan = bytes;
      _attachedScanName = file.name;
    });
  }

  Future<Uint8List?> _currentScanBytes(http.Client client, Shelf shelf) async {
    if (_selected case final span?) {
      if (_localImages[span.page] case final bytes?) return bytes;
      if (_proof!.localId != null) return shelf.scans.read(_proof!, span.page);
      if (shelf.offlineOnly) return null;
      final response = await client.get(_proof!.image(span.page));
      return response.statusCode == 200 ? response.bodyBytes : null;
    }
    if (_folios.isNotEmpty) {
      final page = _folios
          .where((p) => _passage >= p.firstPassage && _passage <= p.lastPassage)
          .firstOrNull;
      if (page == null) return null;
      if (_localImages[page.folio] case final bytes?) return bytes;
      if (shelf.offlineOnly) return null;
      if (page.imageUrl case final uri?) {
        final proxy = shelf.iiifProxyEndpoint.trim();
        final target = proxy.isNotEmpty
            ? Uri.parse('$proxy?url=${Uri.encodeQueryComponent(uri.toString())}')
            : uri;
        final response = await client.get(target);
        if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
          return response.bodyBytes;
        }
      }
    }
    return _attachedScan;
  }

  List<HtrLine>? _activeHtrLines() {
    for (final page in _folios) {
      for (final line in page.lines) {
        if (line.passage != _passage) continue;
        final bounds = line.bounds;
        if (bounds == null) continue;
        return [
          HtrLine(
            id: line.ref,
            type: 'default',
            regionId: line.region,
            column: 0,
            baseline: [for (final p in line.baseline) HtrPoint(p.dx, p.dy)],
            boundary: [for (final p in line.polygon) HtrPoint(p.dx, p.dy)],
            bbox: [bounds.left, bounds.top, bounds.right, bounds.bottom],
            score: 1.0,
            text: _pack.passageText(_passage).trim(),
            confidence: line.confidence ?? -1.0,
          ),
        ];
      }
    }
    return null;
  }

  OcrBackendChoice? _resolveOcrBackend(Shelf shelf) {
    final canLocal =
        shelf.supportsLocalOcr && (kIsWeb || shelf.htrRecognizerPath.trim().isNotEmpty);
    final canLlm = shelf.service?.supportsLlmOcr ?? false;
    final canByok = shelf.service != null && shelf.service!.kind.listens;
    final canServer = shelf.ocrEndpoint.trim().isNotEmpty;
    return switch (_ocrBackend) {
      OcrBackendChoice.crispEmbed => canLocal ? OcrBackendChoice.crispEmbed : null,
      OcrBackendChoice.llm => canLlm ? OcrBackendChoice.llm : null,
      OcrBackendChoice.byokVision => canByok ? OcrBackendChoice.byokVision : null,
      OcrBackendChoice.server => canServer ? OcrBackendChoice.server : null,
      // A translation key is not consent to send a manuscript page.
      OcrBackendChoice.auto => canLocal ? OcrBackendChoice.crispEmbed : null,
    };
  }

  Future<void> _runOcr() async {
    if (_runningOcr || _saving || _pack.passageCount == 0) return;
    final shelf = ShelfScope.of(context);
    final chosen = _resolveOcrBackend(shelf);
    if (chosen == null) {
      shelf.notices.say(
        _ocrBackend == OcrBackendChoice.auto
            ? tr(
                'Choose an OCR service from the arrow menu to send this scan, or configure on-device OCR.',
              )
            : tr(
                'Configure on-device CrispEmbed OCR, a BYOK Vision API, or an OCR server in Settings first.',
              ),
        kind: NoticeKind.warning,
      );
      return;
    }
    if (shelf.offlineOnly && chosen != OcrBackendChoice.crispEmbed) {
      shelf.notices.say(tr('Offline-only mode is enabled'), kind: NoticeKind.warning);
      return;
    }
    final service = shelf.service;
    final endpoint = shelf.ocrEndpoint.trim();
    final revision = _ocrRevision;
    final original = _editor.text;
    final pack = _pack;
    bool current() =>
        mounted && revision == _ocrRevision && identical(pack, _pack) && original == _editor.text;
    setState(() => _runningOcr = true);
    final client = widget.httpClient ?? http.Client();
    try {
      final bytes = await _currentScanBytes(client, shelf);
      if (!current()) return;
      if (bytes == null) {
        if (mounted) {
          shelf.notices.say(tr('Attach a folio scan image first.'), kind: NoticeKind.warning);
        }
        return;
      }
      final String extracted;
      final run = <String, String>{
        'backend': chosen.name,
        'utc': DateTime.now().toUtc().toIso8601String(),
      };
      switch (chosen) {
        case OcrBackendChoice.crispEmbed:
          final currentLine = _pack
              .annotationsOf(_passage)
              .where((a) => a.type == 'line')
              .firstOrNull;
          final fraktur = kIsWeb && (currentLine?.data['model']?.endsWith('/deu_latf') ?? false);
          final result = await shelf.ocrImage(
            bytes,
            language: fraktur ? 'deu_latf' : _pack.info.language,
            lines: _activeHtrLines(),
          );
          run['model'] = result.recognizer;
          run['geometry'] = jsonEncode(result.toJson());
          final rawText = [for (final l in result.lines) l.text.trim()]
              .where((t) => t.isNotEmpty)
              .join('\n')
              .trim();
          extracted =
              shelf.htrKind == HtrRecognizerKind.lighton4b ||
                  shelf.htrKind == HtrRecognizerKind.lector2b
              ? unloopLectorOutput(rawText)
              : rawText;
        case OcrBackendChoice.llm:
          final result = await ocrWithLlmPipeline(
            service!,
            bytes,
            language: _pack.info.language,
            title: _pack.info.shownTitle,
            ref: _pack.passageCount > 0 ? _pack.refs[_passage] : '',
            ocrModel: shelf.llmOcrModel,
            reviewModel: shelf.llmReviewModel,
            client: client,
          );
          run.addAll({
            'model': result.ocrModel,
            'reviewModel': result.reviewModel,
            'passes': result.passesUsed.toString(),
            'draft': result.draft?.diplomaticText ?? result.diplomaticText,
            'diplomatic': result.diplomaticText,
          });
          extracted = result.page.bodyText;
        case OcrBackendChoice.byokVision:
          run['model'] = service!.model;
          extracted = await ocrWithByokService(
            service,
            bytes,
            language: _pack.info.language,
            title: _pack.info.shownTitle,
            ref: _pack.refs[_passage],
            client: client,
          );
        case OcrBackendChoice.server:
          extracted = await ocrWithServer(
            endpoint,
            bytes,
            language: _pack.info.language,
            ref: _pack.refs[_passage],
            client: client,
          );
        case OcrBackendChoice.auto:
          extracted = '';
      }
      if (!current()) return;
      if (extracted.isEmpty) {
        shelf.notices.say(tr('OCR returned no text.'), kind: NoticeKind.warning);
      } else if (_selected != null &&
          !_proof!.wholePage &&
          !(kIsWeb && chosen == OcrBackendChoice.crispEmbed && _activeHtrLines() != null)) {
        // For an unlocated reading the engine may have transcribed the entire page.
        // Never replace a single passage with the output of a full-page pass.
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(tr('Page OCR · copy the relevant passage')),
            scrollable: true,
            content: SelectableText(extracted),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close'))),
            ],
          ),
        );
      } else {
        setState(() {
          _pendingRuns.add({...run, 'text': extracted});
          _status = ProofreadStatus.unproofread;
          _editor.text = extracted;
          _dirty = true;
        });
        shelf.notices.say(tr('OCR text inserted for review'));
      }
    } catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      if (widget.httpClient == null) client.close();
      if (mounted) setState(() => _runningOcr = false);
    }
  }

  Future<void> _openBulkReplace() async {
    if (_saving) return;
    if (_dirty) {
      await _saveCurrent();
      if (!mounted || _dirty) return;
    }
    final shelf = ShelfScope.of(context);
    final confirmed = await showDialog<BulkCorrectionPreview>(
      context: context,
      builder: (_) => _BulkReplaceDialog(pack: _pack),
    );
    if (confirmed == null || !mounted) return;

    final bytes = applyBulkCorrection(_pack, confirmed, reviewer: _reviewer.text.trim());
    await shelf.add(bytes);
    final updated = await shelf.open(_pack.info.id);
    if (!mounted) return;
    setState(() {
      _pack = updated;
      _folios = folioPagesOf(updated);
      _loadPassage(_passage);
    });
    shelf.notices.say(tr('{0} passages updated', [confirmed.matchCount]));
  }

  void _insertSymbol(String symbol) {
    final selection = _editor.selection;
    final text = _editor.text;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    _editor.value = TextEditingValue(
      text: text.replaceRange(start, end, symbol),
      selection: TextSelection.collapsed(offset: start + symbol.length),
    );
    setState(() => _dirty = true);
  }

  (Pack, OcrConfusions)? _vocabulary;
  (Pack, int, List<ProofreadRevision>, String)? _passageCache;
  (Pack, int, String, List<DiffSegment>)? _diffCache;
  (Pack, int, String, List<({String from, String to})>)? _suggestionsCache;

  static final _ocrWordRe = RegExp(r'[\p{L}\p{M}]{3,}', unicode: true);

  ({List<ProofreadRevision> history, String rawOcr}) _passageMeta() {
    if (_passageCache case (final pack, final passage, final history, final rawOcr)
        when identical(pack, _pack) && passage == _passage) {
      return (history: history, rawOcr: rawOcr);
    }
    final state = _pack.passageCount > 0
        ? proofreadStateOf(_pack, _passage)
        : const ProofreadState(status: ProofreadStatus.unproofread);
    final history = _pack.passageCount == 0
        ? const <ProofreadRevision>[]
        : proofreadHistoryOf(_pack, _passage);
    final rawOcr =
        state.rawOcr ?? (_pack.passageCount > 0 ? _pack.passageText(_passage).trim() : '');
    _passageCache = (_pack, _passage, history, rawOcr);
    return (history: history, rawOcr: rawOcr);
  }

  List<DiffSegment> _diffFor(String rawOcr) {
    final text = _editor.text;
    if (_diffCache case (final pack, final passage, final cachedText, final diff)
        when identical(pack, _pack) && passage == _passage && cachedText == text) {
      return diff;
    }
    final trimmed = text.trim();
    final diff = rawOcr != trimmed ? proofreadDiff(rawOcr, trimmed) : const <DiffSegment>[];
    _diffCache = (_pack, _passage, text, diff);
    return diff;
  }

  /// Collects a lightweight offline reference vocabulary from the pack's
  /// already-proofread passages and recurring forms (≥ 2 occurrences) so
  /// confusion-pair OCR typos surface as 1-click chips without a server.
  /// Kept for as long as the text is the same, for it reads all of it.
  OcrConfusions _packVocabulary() {
    if (_vocabulary case (final of, final words) when identical(of, _pack)) return words;
    final words = OcrConfusions(_collectVocabulary());
    _vocabulary = (_pack, words);
    return words;
  }

  Set<String> _collectVocabulary() {
    final textLayer = _pack.layer('text');
    if (textLayer == null || _pack.passageCount == 0) return const {};
    final lemma = _pack.layer('lemma');
    final vocab = <String>{};

    // Passages with a `proofread` annotation are the only ones whose status can
    // be `proofread` or `validated`.
    final proofPassages = <int>{};
    if (_pack.tokenCount > 0) {
      for (final a in _pack.annotations) {
        if (a.type != 'proofread') continue;
        final from = _pack.passageOf(a.start < _pack.tokenCount ? a.start : _pack.tokenCount - 1);
        final to = a.end > a.start ? _pack.passageOf(a.end - 1) : from;
        for (var p = from; p <= to; p++) {
          proofPassages.add(p);
        }
        if (a.end == a.start && from > 0 && a.start == _pack.start(from)) {
          proofPassages.add(from - 1);
        }
      }
    }

    if (textLayer.indexed) {
      final seenOnce = <String>{};
      for (var id = 0; id < textLayer.terms.length; id++) {
        final w = textLayer.terms[id].trim();
        if (w.length < 3 || w.contains('ſ')) continue;
        final c = textLayer.count(id);
        if (c >= 2 || (c == 1 && !seenOnce.add(w))) {
          vocab.add(w);
        } else if (c == 1 && lemma != null) {
          final pos = textLayer.firstPositions(id, 1);
          if (pos.isNotEmpty && lemma.value(pos.first).trim().isNotEmpty) vocab.add(w);
        }
      }
      for (final p in proofPassages) {
        final st = proofreadStateOf(_pack, p).status;
        if (st != ProofreadStatus.proofread && st != ProofreadStatus.validated) continue;
        for (var t = _pack.start(p); t < _pack.end(p); t++) {
          final w = textLayer.value(t).trim();
          if (w.length >= 3 && !w.contains('ſ')) vocab.add(w);
        }
      }
      return vocab;
    }

    final counts = <String, int>{};
    final verifiedProof = <int>{};
    for (final p in proofPassages) {
      final st = proofreadStateOf(_pack, p).status;
      if (st == ProofreadStatus.proofread || st == ProofreadStatus.validated) {
        verifiedProof.add(p);
      }
    }
    for (var p = 0; p < _pack.passageCount; p++) {
      final isProof = verifiedProof.contains(p);
      final from = _pack.start(p), to = _pack.end(p);
      for (var t = from; t < to; t++) {
        final w = textLayer.value(t).trim();
        if (w.length < 3 || w.contains('ſ')) continue;
        counts[w] = (counts[w] ?? 0) + 1;
        if (isProof || (lemma?.value(t).trim().isNotEmpty ?? false)) vocab.add(w);
      }
    }
    for (final MapEntry(:key, :value) in counts.entries) {
      if (value >= 2) vocab.add(key);
    }
    return vocab;
  }

  /// Finds up to 5 high-signal confusion-pair OCR correction suggestions for
  /// tokens currently in the editor.
  List<({String from, String to})> _liveSuggestions() {
    final text = _editor.text;
    if (_suggestionsCache case (final pack, final passage, final cachedText, final cached)
        when identical(pack, _pack) && passage == _passage && cachedText == text) {
      return cached;
    }
    final vocabulary = _packVocabulary();
    final seen = <String>{};
    final out = <({String from, String to})>[];
    for (final m in _ocrWordRe.allMatches(text)) {
      final word = m[0]!;
      if (!seen.add(word)) continue;
      if (vocabulary.of(word) case final to?) out.add((from: word, to: to));
      if (out.length >= 5) break;
    }
    _suggestionsCache = (_pack, _passage, text, out);
    return out;
  }

  void _applyWordSuggestion(String from, String to) {
    // The word itself, not the same letters within another one.
    final word = _ocrWordRe.allMatches(_editor.text).where((m) => m[0] == from).firstOrNull;
    if (word == null) return;
    final next = _editor.text.replaceRange(word.start, word.end, to);
    if (next == _editor.text) return;
    setState(() {
      _editor.text = next;
      _dirty = true;
    });
  }

  void _applyQuickFix({bool longS = false, bool ligatures = false, bool brokenHyphens = false}) {
    final fixed = applyQuickOcrFixes(
      _editor.text,
      longS: longS,
      ligatures: ligatures,
      brokenHyphens: brokenHyphens,
    );
    if (fixed == _editor.text) return;
    setState(() {
      _editor.text = fixed;
      _dirty = true;
    });
  }

  Widget _menu(IconData icon, String tooltip, List<Widget> items) => MenuAnchor(
    menuChildren: items,
    builder: (_, menu, _) => IconButton(
      tooltip: tooltip,
      icon: Icon(icon),
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    List<TextSpan> changes(List<DiffSegment> diff) => [
      for (final seg in diff)
        TextSpan(
          text: seg.text,
          style: switch (seg.kind) {
            DiffKind.equal => null,
            DiffKind.delete => TextStyle(
              backgroundColor: colors.errorContainer,
              color: colors.onErrorContainer,
              decoration: TextDecoration.lineThrough,
            ),
            DiffKind.insert => TextStyle(
              backgroundColor: colors.secondaryContainer,
              color: colors.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
          },
        ),
    ];

    final wide = MediaQuery.sizeOf(context).width >= 900;
    final summary = _summary;
    final (:history, :rawOcr) = _passageMeta();
    final proof = _proof;
    final selected = _selected;
    final source = selected == null ? null : proof?.page(selected.page);
    final diff = _diffFor(rawOcr);

    final evidence = _pack
        .annotationsOf(_passage)
        .where((a) => a.type == 'line' && a.data.containsKey('model'))
        .firstOrNull
        ?.data;
    final projected = evidence?['projection'] == 'page';
    final original = evidence?['original'] ?? '';
    final alternative = evidence?['alternative'] ?? '';
    final draft = projected
        ? (_editor.text == original ? ocrPunctuationDraft(original, alternative) : null)
        : alternative;
    final comparisonDiff =
        alternative.isNotEmpty &&
            alternative != original &&
            original.length * alternative.length <= 1000000 &&
            original.length + alternative.length <= 4000
        ? proofreadDiff(original, alternative)
        : const <DiffSegment>[];
    final scanPane =
        proof?.localId != null && selected != null && evidence != null && _folios.isNotEmpty
        ? _StoredPage(
            key: ValueKey((proof!.localId, selected.page)),
            proof: proof,
            label: selected.page,
            viewer: (bytes) => FolioScanView(
              pack: _pack,
              pages: _folios,
              currentPassage: _passage,
              selectedPassage: _passage,
              localImages: {selected.page: bytes, ..._localImages},
              onAttachImage: _attachFolioImage,
              onEditLines: _saveLines,
              onSelectPassage: (p) => unawaited(_selectPassage(p)),
            ),
          )
        : proof != null && selected != null
        ? _ProofScan(
            proof: proof,
            spans: proof.at(_plain, _passage),
            selected: selected,
            onPage: _showScan,
            local: _localImages[selected.page],
            onAttach: () => _attachFolioImage(selected.page),
          )
        : _folios.isNotEmpty
        ? FolioScanView(
            pack: _pack,
            pages: _folios,
            currentPassage: _passage,
            selectedPassage: _passage,
            localImages: _localImages,
            onAttachImage: _attachFolioImage,
            onEditLines: _saveLines,
            onSelectPassage: (p) => unawaited(_selectPassage(p)),
          )
        : Container(
            color: colors.surfaceContainerLow,
            padding: const EdgeInsets.all(16),
            child: _attachedScan != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _attachedScanName ?? tr('Folio scan'),
                              style: theme.textTheme.labelLarge,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _attachStandaloneScan,
                            icon: const Icon(Icons.image_outlined, size: 18),
                            label: Text(tr('Replace scan')),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: InteractiveViewer(
                          minScale: 0.5,
                          maxScale: 6,
                          child: Image.memory(_attachedScan!, fit: BoxFit.contain),
                        ),
                      ),
                    ],
                  )
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.document_scanner_outlined,
                          size: 42,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(tr('No page scan attached yet'), style: theme.textTheme.titleSmall),
                        const SizedBox(height: 6),
                        Text(
                          tr('Attach a folio scan to compare side by side or run OCR.'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _attachStandaloneScan,
                          icon: const Icon(Icons.upload_file),
                          label: Text(tr('Attach page scan')),
                        ),
                      ],
                    ),
                  ),
          );

    final ocrIcon = _runningOcr
        ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
        : const Icon(Icons.document_scanner_outlined, size: 18);

    // Stays below the text, however long that is.
    final saving = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ChoiceMenu<ProofreadStatus>(
            label: tr('State of this passage'),
            options: [
              (ProofreadStatus.unproofread, tr('Raw')),
              (ProofreadStatus.problematic, tr('Problem')),
              (ProofreadStatus.proofread, tr('Checked')),
              (ProofreadStatus.validated, tr('Validated')),
            ],
            value: _status,
            onChanged: (status) => setState(() {
              _status = status;
              _dirty = true;
            }),
          ),
          IconButton(
            tooltip: tr('Save'),
            onPressed: _saving ? null : () => unawaited(_saveCurrent()),
            icon: const Icon(Icons.save_outlined),
          ),
          FilledButton.icon(
            onPressed: _saving
                ? null
                : () => unawaited(
                    _saveCurrent(overrideStatus: ProofreadStatus.proofread, advance: true),
                  ),
            icon: const Icon(Icons.check, size: 18),
            label: Text(tr('Save & mark proofread')),
          ),
        ],
      ),
    );

    final editorPane = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Progress header
        Row(
          children: [
            Expanded(
              child: Text(
                tr('{0} / {1} proofread · {2} validated · {3} problematic', [
                  summary.completed,
                  summary.total,
                  summary.validated,
                  summary.problematic,
                ]),
                style: theme.textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(value: summary.fractionDone),
        const SizedBox(height: 12),

        LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              IconButton(
                tooltip: tr('Previous passage'),
                onPressed: _passage > 0 ? () => unawaited(_selectPassage(_passage - 1)) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              if (_pack.passageCount > 0)
                Flexible(
                  child: Text(
                    _pack.refs[_passage],
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(color: colors.tertiary),
                  ),
                ),
              IconButton(
                tooltip: tr('Next passage'),
                onPressed: _passage + 1 < _pack.passageCount
                    ? () => unawaited(_selectPassage(_passage + 1))
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
              _menu(Icons.skip_next_outlined, tr('Go to the next one'), [
                if (proof != null)
                  MenuItemButton(
                    onPressed: () => _goToScan(proof),
                    child: MenuText(tr('Go to scan')),
                  ),
                if (proof != null && selected != null && proof.hasQuestions)
                  MenuItemButton(
                    onPressed: () {
                      final next = proof.nextQuestion(selected.page);
                      unawaited(_selectPassage(_plain ? next.paragraph : next.line, scan: next));
                    },
                    child: MenuText(tr('Next editorial question')),
                  ),
                MenuItemButton(
                  onPressed: () =>
                      _jumpNextMatching((s) => s.status == ProofreadStatus.unproofread),
                  child: MenuText(tr('Next unproofread')),
                ),
                MenuItemButton(
                  onPressed: () =>
                      _jumpNextMatching((s) => s.status == ProofreadStatus.problematic),
                  child: MenuText(tr('Next doubtful')),
                ),
              ]),
              const Spacer(),
              if (box.maxWidth < 480)
                IconButton(
                  tooltip: tr('Run OCR'),
                  onPressed: _runningOcr || _saving ? null : _runOcr,
                  icon: ocrIcon,
                )
              else
                OutlinedButton.icon(
                  onPressed: _runningOcr || _saving ? null : _runOcr,
                  icon: ocrIcon,
                  label: Text(tr('Run OCR')),
                ),
              _menu(Icons.arrow_drop_down, tr('What reads the scan'), [
                for (final (backend, name) in [
                  (OcrBackendChoice.auto, tr('OCR: On device only')),
                  if (shelf.supportsLocalOcr)
                    (
                      OcrBackendChoice.crispEmbed,
                      kIsWeb ? 'Tesseract.js (Wasm)' : tr('OCR: CrispEmbed'),
                    ),
                  (OcrBackendChoice.llm, tr('OCR: Qwen + DeepSeek')),
                  (OcrBackendChoice.byokVision, tr('OCR: BYOK Vision')),
                  (OcrBackendChoice.server, tr('OCR: Server')),
                ])
                  MenuItemButton(
                    leadingIcon: Icon(
                      Icons.check,
                      size: 18,
                      color: backend == _ocrBackend ? null : Colors.transparent,
                    ),
                    onPressed: () => setState(() {
                      _ocrRevision++;
                      _ocrBackend = backend;
                    }),
                    child: MenuText(name),
                  ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.document_scanner_outlined, size: 18),
                  onPressed: _runningOcr || _saving
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DeferredPage(
                              load: _batch_ocr_page.loadLibrary,
                              builder: (_) => _batch_ocr_page.BatchOcrPage(
                                language: _pack.info.language,
                                httpClient: widget.httpClient,
                              ),
                            ),
                          ),
                        ),
                  child: MenuText(tr('Batch OCR')),
                ),
              ]),
              _menu(Icons.auto_fix_high_outlined, tr('Corrections'), [
                MenuItemButton(
                  onPressed: () => _applyQuickFix(longS: true, ligatures: true),
                  child: MenuText(tr('Fix long s & ligatures')),
                ),
                MenuItemButton(
                  onPressed: () => _applyQuickFix(brokenHyphens: true),
                  child: MenuText(tr('Rejoin hyphens')),
                ),
                MenuItemButton(
                  onPressed: () => unawaited(_openBulkReplace()),
                  child: MenuText(tr('Find & replace')),
                ),
                MenuItemButton(
                  onPressed: rawOcr == _editor.text.trim()
                      ? null
                      : () => setState(() {
                          _editor.text = rawOcr;
                          _dirty = true;
                        }),
                  child: MenuText(tr('Revert to raw OCR')),
                ),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 8),

        if (evidence != null && evidence.containsKey('original')) ...[
          OcrExports(pack: _pack),
          ExpansionTile(
            title: Text(
              [
                evidence['model'],
                if (double.tryParse(evidence['conf'] ?? '') case final conf? when conf.isFinite)
                  '${(conf * 100).round()} %',
                switch (evidence['reason']) {
                  'confidence' => tr('Low recognition confidence'),
                  'disagreement' => tr('Readings differ'),
                  'empty' => tr('No text recognized'),
                  'punctuation' => tr('Check punctuation'),
                  'unaligned' => tr('No matching line'),
                  'order' => null,
                  'encoding' => tr('Check unreadable character'),
                  final other => other,
                },
                if (evidence['orderWarning'] == 'true') tr('Check line order'),
              ].nonNulls.join(' · '),
            ),
            initiallyExpanded: evidence.containsKey('reason'),
            key: ValueKey((_pack.info.id, _passage)),
            children: [
              SelectableText(original),
              if (evidence['projection'] == 'unavailable')
                Text(tr('The second reading could not be aligned to these lines.')),
              if (evidence['comparison'] case final model?
                  when evidence.containsKey('alternative')) ...[
                Text(model),
                if (projected) Text(tr('Estimated line from the second reading')),
                if (comparisonDiff.isEmpty)
                  SelectableText(alternative)
                else
                  SelectableText.rich(TextSpan(children: changes(comparisonDiff))),
                if (draft != null &&
                    !draft.contains('�') &&
                    draft.trim().isNotEmpty &&
                    draft != _editor.text)
                  TextButton(
                    onPressed: _dirty || _saving || _runningOcr
                        ? null
                        : () => setState(() {
                            _editor.text = draft;
                            _status = ProofreadStatus.unproofread;
                            _pendingRuns.add({
                              'model': model,
                              'text': _editor.text,
                              'backend': projected ? 'punctuation' : 'comparison',
                              'utc': DateTime.now().toUtc().toIso8601String(),
                            });
                            _dirty = true;
                          }),
                    child: Text(projected ? tr('Use punctuation as draft') : tr('Use as draft')),
                  ),
              ],
              if (_pack.info.language == 'ar' && evidence.containsKey('reason'))
                for (final word
                    in _ocrWordRe.allMatches(_editor.text).map((m) => m[0]!).toSet().take(12))
                  if (analyzeArabicWord(word) case final m?)
                    SelectableText(
                      [
                        word,
                        m.segmentation,
                        if (m.root.length >= 3) '≈ ${m.root}',
                        ?m.pos,
                      ].join(' · '),
                    ),
            ],
          ),
        ],
        if (selected != null && proof != null) ...[
          if (!proof.wholePage && (proof.localId == null || shelf.has(_other)))
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _switching || _saving || _runningOcr
                    ? null
                    : () => _switchEdition(selected),
                icon: Icon(shelf.has(_other) ? Icons.swap_horiz : Icons.download),
                label: Text(
                  shelf.has(_other)
                      ? (_plain ? tr('Show diplomatic lines') : tr('Show reading paragraph'))
                      : (_plain
                            ? tr('Download diplomatic edition')
                            : tr('Download reading edition')),
                ),
              ),
            ),
          if (_switching) const LinearProgressIndicator(),
          if (source?['note'] case final String note)
            Message(
              note,
              icon: source?['uncertain'] == true ? Icons.help_outline : Icons.info_outline,
            ),
        ],
        if (history.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _saving || _runningOcr ? null : () => _history(history),
              icon: const Icon(Icons.history),
              label: Text(tr('Correction history')),
            ),
          ),
        // Signs that a keyboard lacks
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final sym in const ['ſ', 'æ', 'œ', '—', '†', '[?]'])
              ActionChip(
                label: Text(sym),
                visualDensity: VisualDensity.compact,
                onPressed: () => _insertSymbol(sym),
              ),
          ],
        ),
        if (_liveSuggestions() case final suggestions when suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in suggestions)
                ActionChip(
                  avatar: const Icon(Icons.spellcheck, size: 16),
                  label: Text('${s.from} → ${s.to}'),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _applyWordSuggestion(s.from, s.to),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),

        // Editable passage text
        TextField(
          controller: _editor,
          minLines: 4,
          maxLines: 12,
          textDirection: _pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
          style: readingStyle(context, _pack.info.language, shelf.textSize, typed: true),
          decoration: InputDecoration(
            labelText: tr('Transcription ({0})', [
              _pack.refs.length == 0 ? '' : _pack.refs[_passage],
            ]),
            alignLabelWithHint: true,
          ),
          onChanged: (_) => setState(() => _dirty = true),
        ),
        const SizedBox(height: 10),

        // Word-level diff against original raw OCR
        if (diff.isNotEmpty) ...[
          Text(
            tr('Changes against raw OCR'),
            style: theme.textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: RichText(
              textDirection: _pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
              text: TextSpan(
                style: readingStyle(
                  context,
                  _pack.info.language,
                  shelf.textSize * 0.88,
                  typed: true,
                ),
                children: changes(diff),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Reviewer & note metadata
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: _reviewer,
                decoration: InputDecoration(labelText: tr('Reviewer')),
                onChanged: (name) => setState(() {
                  _sessionReviewer = name;
                  _dirty = true;
                }),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: TextField(
                controller: _note,
                decoration: InputDecoration(labelText: tr('Proofreading note')),
                onChanged: (_) => setState(() => _dirty = true),
              ),
            ),
          ],
        ),
      ],
    );

    return PopScope<void>(
      canPop: !_saving && !_dirty,
      onPopInvokedWithResult: (popped, _) async {
        if (popped || _saving || !_dirty) return;
        final save = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(tr('Save this draft before leaving?')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr('Discard draft')),
              ),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Save'))),
            ],
          ),
        );
        if (!context.mounted || save == null) return;
        if (save) await _saveCurrent();
        if (context.mounted && (!save || !_dirty)) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            tr('Proofread: {0}', [_pack.info.shownTitle]),
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            if (widget.onJump != null)
              IconButton(
                tooltip: tr('Open in reader'),
                icon: const Icon(Icons.menu_book_outlined),
                onPressed: _saving
                    ? null
                    : () async {
                        if (_dirty) await _saveCurrent();
                        if (!context.mounted || _dirty) return;
                        final destination = _pack.info.id == widget.pack.info.id
                            ? _passage
                            : (_plain ? _selected!.line : _selected!.paragraph);
                        Navigator.of(context).pop();
                        widget.onJump!(destination);
                      },
              ),
            BarAction(
              onPressed: () => unawaited(
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => ContributePage(pack: _pack)),
                ),
              ),
              icon: Icons.cloud_upload_outlined,
              label: tr('Upload'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        bottomNavigationBar: const StatusBar(),
        body: wide
            ? Row(
                children: [
                  Expanded(flex: 5, child: scanPane),
                  const VerticalDivider(width: 1),
                  Expanded(
                    flex: 5,
                    child: Column(
                      children: [
                        Expanded(child: editorPane),
                        const Divider(height: 1),
                        Align(alignment: AlignmentDirectional.centerEnd, child: saving),
                      ],
                    ),
                  ),
                ],
              )
            : LayoutBuilder(
                builder: (context, box) => Column(
                  children: [
                    if (selected == null && _folios.isEmpty && _attachedScan == null)
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.document_scanner_outlined),
                        title: Text(tr('No page scan attached yet')),
                        trailing: IconButton(
                          tooltip: tr('Attach page scan'),
                          icon: const Icon(Icons.upload_file),
                          onPressed: _attachStandaloneScan,
                        ),
                      )
                    else
                      // Less of it while the keyboard is there.
                      SizedBox(height: min(240, box.maxHeight * 0.35), child: scanPane),
                    const Divider(height: 1),
                    Expanded(child: editorPane),
                    const Divider(height: 1),
                    saving,
                  ],
                ),
              ),
      ),
    );
  }
}

class _BulkReplaceDialog extends StatefulWidget {
  const _BulkReplaceDialog({required this.pack});

  final Pack pack;

  @override
  State<_BulkReplaceDialog> createState() => _BulkReplaceDialogState();
}

class _BulkReplaceDialogState extends State<_BulkReplaceDialog> {
  // The fields are still there while the dialog closes, so they keep their own text.
  String _find = '', _replaceWith = '', _protectedTerms = '';
  bool _wholeWord = false, _caseSensitive = true, _includeProofread = false;
  Timer? _debounce;

  (String, bool, bool)? _candidateKey;
  RegExp? _candidatePattern;
  List<({int passage, String text, bool proofread})> _candidates = const [];
  BulkCorrectionPreview _preview = const BulkCorrectionPreview(
    find: '',
    replace: '',
    matches: [],
    skippedProofread: 0,
    skippedProtected: 0,
  );

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _recomputePreview() {
    if (_find.isEmpty) {
      _preview = BulkCorrectionPreview(
        find: '',
        replace: _replaceWith,
        matches: const [],
        skippedProofread: 0,
        skippedProtected: 0,
      );
      return;
    }
    final key = (_find, _wholeWord, _caseSensitive);
    if (_candidateKey != key) {
      final escaped = RegExp.escape(_find);
      final pattern = RegExp(
        _wholeWord ? '(?<![\\p{L}\\p{M}\\p{N}_])$escaped(?![\\p{L}\\p{M}\\p{N}_])' : escaped,
        caseSensitive: _caseSensitive,
        unicode: true,
      );
      final found = <({int passage, String text, bool proofread})>[];
      for (var p = 0; p < widget.pack.passageCount; p++) {
        final text = widget.pack.passageText(p).trim();
        if (!pattern.hasMatch(text)) continue;
        final status = proofreadStateOf(widget.pack, p).status;
        found.add((
          passage: p,
          text: text,
          proofread: status == ProofreadStatus.proofread || status == ProofreadStatus.validated,
        ));
      }
      _candidateKey = key;
      _candidatePattern = pattern;
      _candidates = found;
    }

    final pattern = _candidatePattern!;
    final protected = [
      for (final term in _protectedTerms.split(','))
        if (term.trim().isNotEmpty)
          RegExp(
            '(?<![\\p{L}\\p{M}\\p{N}_])${RegExp.escape(term.trim())}(?![\\p{L}\\p{M}\\p{N}_])',
            caseSensitive: _caseSensitive,
            unicode: true,
          ),
    ];
    final matches = <BulkCorrectionMatch>[];
    var skippedProofread = 0;
    var skippedProtected = 0;

    for (final c in _candidates) {
      if (!_includeProofread && c.proofread) {
        skippedProofread++;
        continue;
      }
      final protectedSpans = <(int, int)>[
        for (final re in protected)
          for (final m in re.allMatches(c.text)) (m.start, m.end),
      ];
      final buf = StringBuffer();
      var cursor = 0;
      var passageChanged = false;
      for (final m in pattern.allMatches(c.text)) {
        final hitsProtected = protectedSpans.any((s) => m.start < s.$2 && m.end > s.$1);
        if (hitsProtected) {
          skippedProtected++;
          continue;
        }
        buf
          ..write(c.text.substring(cursor, m.start))
          ..write(_replaceWith);
        cursor = m.end;
        passageChanged = true;
      }
      if (!passageChanged) continue;
      buf.write(c.text.substring(cursor));
      final after = buf.toString();
      if (after.trim() == c.text) continue;
      matches.add(
        BulkCorrectionMatch(
          passage: c.passage,
          ref: widget.pack.refs[c.passage],
          before: c.text,
          after: after,
        ),
      );
    }
    _preview = BulkCorrectionPreview(
      find: _find,
      replace: _replaceWith,
      matches: matches,
      skippedProofread: skippedProofread,
      skippedProtected: skippedProtected,
    );
  }

  void _schedulePreview({bool immediate = false}) {
    _debounce?.cancel();
    _debounce = null;
    if (immediate || _find.isEmpty || widget.pack.passageCount <= 250) {
      setState(_recomputePreview);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 200), () {
      _debounce = null;
      if (mounted) setState(_recomputePreview);
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Bulk find & replace')),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              decoration: InputDecoration(labelText: tr('Find')),
              onChanged: (v) {
                _find = v;
                _schedulePreview();
              },
            ),
            const SizedBox(height: 8),
            TextField(
              decoration: InputDecoration(labelText: tr('Replace with')),
              onChanged: (v) {
                _replaceWith = v;
                _schedulePreview();
              },
            ),
            const SizedBox(height: 8),
            TextField(
              decoration: InputDecoration(labelText: tr('Protected terms (comma-separated)')),
              onChanged: (v) {
                _protectedTerms = v;
                _schedulePreview();
              },
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _wholeWord,
              title: Text(tr('Whole words only')),
              onChanged: (v) {
                _wholeWord = v ?? false;
                _schedulePreview(immediate: true);
              },
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _caseSensitive,
              title: Text(tr('Case sensitive')),
              onChanged: (v) {
                _caseSensitive = v ?? true;
                _schedulePreview(immediate: true);
              },
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _includeProofread,
              title: Text(tr('Include already proofread passages')),
              onChanged: (v) {
                _includeProofread = v ?? false;
                _schedulePreview(immediate: true);
              },
            ),
            const SizedBox(height: 6),
            Text(
              tr('{0} passages to update · {1} proofread skipped · {2} protected skipped', [
                _preview.matchCount,
                _preview.skippedProofread,
                _preview.skippedProtected,
              ]),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
      FilledButton(
        onPressed: _preview.matchCount == 0
            ? null
            : () {
                if (_debounce != null) {
                  _debounce!.cancel();
                  _debounce = null;
                  _recomputePreview();
                }
                if (_preview.matchCount > 0) Navigator.pop(context, _preview);
              },
        child: Text(tr('Apply ({0})', [_preview.matchCount])),
      ),
    ],
  );
}
