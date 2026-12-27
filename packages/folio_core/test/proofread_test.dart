import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _sampleOcrPack() {
  final info = PackInfo(
    id: 'cusanus-ocr',
    title: 'De docta ignorantia',
    author: 'Nicolaus Cusanus',
    language: 'la',
    references: 'plain',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Paris 1514 scan',
    source: 'https://example.org/cusanus',
  );
  final b = PackBuilder(info);
  b.passage('1r.1');
  b.token('In', after: ' ');
  b.token('principio', after: ' ');
  b.token('ſapientia', after: '.');
  final p0Start = 0, p0End = b.tokenCount;

  b.passage('1r.2');
  final p1Start = b.tokenCount;
  b.token('Doc-');
  b.token('ta', after: ' ');
  b.token('ﬁdes', after: '.');
  final p1End = b.tokenCount;

  b.passage('1r.3');
  final p2Start = b.tokenCount;
  b.token('Finis', after: '.');
  final p2End = b.tokenCount;

  b.annotations.addAll([
    Annotation('page', p0Start, p2End, {'folio': '1r', 'image': '1r.jpg', 'width': '1000'}),
    Annotation('line', p0Start, p0End, {'bbox': '10,20,400,60', 'conf': '0.92'}),
    Annotation('line', p1Start, p1End, {'bbox': '10,80,400,120', 'conf': '0.51'}),
    Annotation('doubt', p1Start, p1End, {'reason': 'low OCR confidence', 'conf': '0.51'}),
    Annotation('line', p2Start, p2End, {'bbox': '10,140,400,180', 'conf': '0.98'}),
  ]);
  return Pack.open(b.build());
}

void main() {
  test('explicitly clearing review details retains the audit trail', () {
    var pack = _sampleOcrPack();
    final text = pack.passageText(0);
    pack = Pack.open(editPassage(pack, 0, text, reviewer: 'A', note: 'verify').bytes);
    pack = Pack.open(editPassage(pack, 0, text, replaceMetadata: true).bytes);
    expect(proofreadStateOf(pack, 0).reviewer, isEmpty);
    expect(proofreadStateOf(pack, 0).note, isEmpty);
    expect(proofreadHistoryOf(pack, 0).map((r) => r.note), ['verify', '']);
  });

  test('proofreadStateOf infers problematic from doubt annotation and summarizes pack', () {
    final pack = _sampleOcrPack();
    expect(proofreadStateOf(pack, 0).status, ProofreadStatus.unproofread);
    expect(proofreadStateOf(pack, 1).status, ProofreadStatus.problematic);
    expect(proofreadStateOf(pack, 2).status, ProofreadStatus.unproofread);

    final summary = summarizeProofread(pack);
    expect(summary.total, 3);
    expect(summary.unproofread, 2);
    expect(summary.problematic, 1);
    expect(summary.completed, 0);
    expect(summary.editedCount, 0);
  });

  test('editPassage updates text, preserves raw OCR, remaps line geometry, clears doubt', () {
    final original = _sampleOcrPack();

    // First edit on passage 1 (token count shrinks from 3 to 2: "Doc- ta ﬁdes." -> "Docta fides.").
    final first = editPassage(
      original,
      1,
      'Docta fides.',
      status: ProofreadStatus.proofread,
      reviewer: 'C.S.',
      note: 'Checked against Paris 1514 f.1r',
    );
    expect(first.changed, isTrue);
    expect(first.originalText, 'Doc- ta ﬁdes.');
    expect(first.newText, 'Docta fides.');

    final updated = Pack.open(first.bytes);
    expect(updated.passageText(0).trim(), 'In principio ſapientia.');
    expect(updated.passageText(1).trim(), 'Docta fides.');
    expect(updated.passageText(2).trim(), 'Finis.');

    // Doubt annotation on passage 1 was cleared upon marking proofread.
    expect(updated.annotationsOf(1).where((a) => a.type == 'doubt'), isEmpty);

    // Proofread state + raw OCR preserved.
    final state1 = proofreadStateOf(updated, 1);
    expect(state1.status, ProofreadStatus.proofread);
    expect(state1.reviewer, 'C.S.');
    expect(state1.note, 'Checked against Paris 1514 f.1r');
    expect(state1.rawOcr, 'Doc- ta ﬁdes.');
    expect(state1.edited, isTrue);

    // Folio line geometry for passage 1 AND downstream passage 2 stayed accurately anchored.
    final line1 = updated.annotationsOf(1).firstWhere((a) => a.type == 'line');
    expect(line1.data['bbox'], '10,80,400,120');
    final line2 = updated.annotationsOf(2).firstWhere((a) => a.type == 'line');
    expect(line2.data['bbox'], '10,140,400,180');
    expect(line2.start, updated.start(2));
    expect(line2.end, updated.end(2));

    // Second edit preserves the ORIGINAL raw OCR snapshot (never overwrites with intermediate edit).
    final second = editPassage(
      updated,
      1,
      'Docta quidem fides.',
      status: ProofreadStatus.validated,
    );
    final validated = Pack.open(second.bytes);
    expect(validated.passageText(1).trim(), 'Docta quidem fides.');
    expect(proofreadStateOf(validated, 1).rawOcr, 'Doc- ta ﬁdes.');
    expect(proofreadStateOf(validated, 1).status, ProofreadStatus.validated);
    expect(summarizeProofread(validated).validated, 1);
    expect(summarizeProofread(validated).editedCount, 1);
  });

  test('history persists previous text and state, including metadata-only edits', () {
    var pack = _sampleOcrPack();
    expect(proofreadHistoryOf(pack, 1), isEmpty);
    pack = Pack.open(setProofreadStatus(pack, 1, ProofreadStatus.unproofread));
    expect(proofreadStateOf(pack, 1).status, ProofreadStatus.unproofread);
    expect(proofreadStateOf(pack, 1).rawOcr, isNull);
    pack = Pack.open(editPassage(pack, 1, 'Docta ﬁdes.', reviewer: 'A').bytes);
    pack = Pack.open(editPassage(pack, 1, 'Docta fides.', note: 'ligature').bytes);
    pack = Pack.open(editPassage(pack, 1, 'Docta fides.', reviewer: 'B').bytes);
    pack = Pack.open(editPassage(pack, 1, 'Docta fides.', note: 'verified').bytes);
    pack = Pack.open(setProofreadStatus(pack, 1, ProofreadStatus.validated));
    pack = Pack.open(setProofreadStatus(pack, 1, ProofreadStatus.validated));
    pack = Pack.open(editPassage(pack, 1, '  Docta fides.  ', reviewer: 'B').bytes);

    final history = proofreadHistoryOf(pack, 1);
    expect(history, hasLength(6));
    expect(history.first.before, 'Doc- ta ﬁdes.');
    expect(history.first.after, history.first.before);
    expect(history.first.status, ProofreadStatus.unproofread);
    expect(history[1].after, 'Docta ﬁdes.');
    expect(history[2].before, 'Docta ﬁdes.');
    expect(history[2].after, 'Docta fides.');
    expect(history[2].reviewer, 'A');
    expect(history[3].reviewer, 'B');
    expect(history[3].note, 'ligature');
    expect(history[4].note, 'verified');
    expect(history.last.status, ProofreadStatus.validated);
    expect(history.last.reviewer, 'B');
    expect(history.last.note, 'verified');
    for (final revision in history) {
      expect(DateTime.parse(revision.timestamp).isUtc, isTrue);
    }
    expect(proofreadStateOf(pack, 1).rawOcr, 'Doc- ta ﬁdes.');
  });

  test('bulk edits remap earlier revisions and skip unchanged replacements', () {
    var pack = _sampleOcrPack();
    pack = Pack.open(editPassage(pack, 2, 'Finis operis.', note: 'end').bytes);
    final preview = previewBulkCorrection(pack, find: '.', replace: ' est.');
    pack = Pack.open(applyBulkCorrection(pack, preview, reviewer: 'A'));
    pack = Pack.open(applyBulkCorrection(pack, preview, reviewer: 'B'));
    final noop = previewBulkCorrection(pack, find: '.', replace: '.');
    expect(noop.matches, isEmpty);
    pack = Pack.open(applyBulkCorrection(pack, noop, reviewer: 'B'));
    for (var p = 0; p < pack.passageCount; p++) {
      final revisions = proofreadHistoryOf(pack, p);
      expect(revisions, hasLength(p == 2 ? 2 : 1));
      expect(revisions.last.reviewer, 'A');
      expect(revisions.last.after, pack.passageText(p).trim());
      for (final a in pack.annotationsOf(p).where((a) => a.type == 'proofread-revision')) {
        expect((a.start, a.end), (pack.start(p), pack.end(p)));
      }
    }
    expect(proofreadHistoryOf(pack, 2).last.before, 'Finis operis.');
    expect(proofreadHistoryOf(pack, 2).last.note, 'end');
    expect(proofreadStateOf(pack, 2).rawOcr, 'Finis.');
  });

  test('blanking and restoring a line keeps revisions on the same passage', () {
    var pack = _sampleOcrPack();
    pack = Pack.open(editPassage(pack, 1, '').bytes);
    expect(pack.passageText(1), '');
    expect(proofreadHistoryOf(pack, 1).single.after, '');
    pack = Pack.open(editPassage(pack, 1, 'Docta fides.').bytes);
    expect(proofreadHistoryOf(pack, 0), isEmpty);
    expect(proofreadHistoryOf(pack, 2), isEmpty);
    expect(proofreadHistoryOf(pack, 1).last.before, '');
    expect(proofreadStateOf(pack, 1).rawOcr, 'Doc- ta ﬁdes.');
    expect(
      pack.annotationsOf(1).singleWhere((a) => a.type == 'line').data['bbox'],
      '10,80,400,120',
    );
  });

  test('a previously empty passage can acquire a review without affecting its neighbours', () {
    final b = PackBuilder(_sampleOcrPack().info)
      ..passage('1')
      ..token('A')
      ..passage('2')
      ..passage('3')
      ..token('B');
    b.annotations.add(Annotation('line', 1, 1, {'bbox': '10,20,400,60'}));
    var pack = Pack.open(b.build());
    pack = Pack.open(setProofreadStatus(pack, 1, ProofreadStatus.problematic));
    expect(proofreadHistoryOf(pack, 1).single.before, '');
    pack = Pack.open(editPassage(pack, 1, 'New text').bytes);
    expect(proofreadHistoryOf(pack, 1), hasLength(2));
    expect(proofreadHistoryOf(pack, 0), isEmpty);
    expect(proofreadHistoryOf(pack, 2), isEmpty);
    expect(proofreadStateOf(pack, 1).rawOcr, '');
    final line = pack.annotationsOf(1).singleWhere((a) => a.type == 'line');
    expect((line.start, line.end), (pack.start(1), pack.end(1)));
  });

  test('status-only revisions keep inner spans and recognition alone adds no revision', () {
    final b = PackBuilder.from(_sampleOcrPack());
    b.annotations.add(Annotation('note', 1, 2));
    var pack = Pack.open(b.build());
    pack = Pack.open(setProofreadStatus(pack, 0, ProofreadStatus.proofread));
    pack = Pack.open(
      editPassage(
        pack,
        0,
        pack.passageText(0),
        ocrRuns: const [
          {'id': '1'},
        ],
      ).bytes,
    );
    expect(proofreadHistoryOf(pack, 0), hasLength(1));
    expect(pack.annotationsOf(0).singleWhere((a) => a.type == 'ocr-run').data['id'], '1');
    final span = pack.annotationsOf(0).singleWhere((a) => a.type == 'note');
    expect((span.start, span.end), (1, 2));
  });

  test('applyQuickOcrFixes cleans long s, ligatures, broken hyphens, and capital V', () {
    expect(
      applyQuickOcrFixes('In con- ſectetur ﬁdes Vnde', capitalV: true),
      'In consectetur fides Unde',
    );
  });

  test('proofreadDiff produces accurate word-level equal/delete/insert segments', () {
    final diff = proofreadDiff('In principio ſapientia.', 'In principio sapientia vera.');
    expect(diff.any((d) => d.kind == DiffKind.equal && d.text.contains('In principio')), isTrue);
    expect(diff.any((d) => d.kind == DiffKind.delete && d.text.contains('ſapientia.')), isTrue);
    expect(
      diff.any((d) => d.kind == DiffKind.insert && d.text.contains('sapientia vera.')),
      isTrue,
    );
  });

  test('previewBulkCorrection skips proofread passages and protected terms', () {
    final pack0 = _sampleOcrPack();
    // Mark passage 0 as already proofread so bulk replace skips it by default.
    final pack1 = Pack.open(setProofreadStatus(pack0, 0, ProofreadStatus.proofread));
    final preview = previewBulkCorrection(
      pack1,
      find: 'ſ',
      replace: 's',
      protectedTerms: const ['ſapientia'],
    );
    expect(preview.skippedProofread, 1);
    expect(preview.matchCount, 0);

    // On unproofread passages, protected term blocks replacement on matching word.
    final preview2 = previewBulkCorrection(
      pack0,
      find: 'ſ',
      replace: 's',
      protectedTerms: const ['ſapientia'],
    );
    expect(preview2.skippedProtected, 1);
    expect(preview2.matchCount, 0);

    // Without protection, bulk replacement updates passage 0 and preserves raw OCR.
    final preview3 = previewBulkCorrection(pack0, find: 'ſ', replace: 's');
    expect(preview3.matchCount, 1);
    final applied = Pack.open(applyBulkCorrection(pack0, preview3, reviewer: 'C.S.'));
    expect(applied.passageText(0).trim(), 'In principio sapientia.');
    expect(proofreadStateOf(applied, 0).rawOcr, 'In principio ſapientia.');
  });

  test('suggestOcrCorrections ranks confusion-pair hits first', () {
    final suggestions = suggestOcrCorrections('ſapientia', const [
      'sapientia',
      'scientia',
      'patientia',
      'sapientiam',
    ]);
    expect(suggestions.first.word, 'sapientia');
    expect(suggestions.first.confusionMatch, isTrue);

    final rnSuggestions = suggestOcrCorrections('rnagna', const ['magna', 'magni', 'ragna']);
    expect(rnSuggestions.first.word, 'magna');
    expect(rnSuggestions.first.confusionMatch, isTrue);
  });

  test('OcrConfusions finds what the search through all words finds', () {
    const words = ['sapientia', 'scientia', 'magna', 'Magni', 'unum', 'fides'];
    final confusions = OcrConfusions(words);
    for (final read in ['ſapientia', 'rnagna', 'vnum', 'ficles', 'patientia', 'magna', 'MAGNI']) {
      final first = suggestOcrCorrections(read, words, limit: 1).firstOrNull;
      final known = words.any((w) => w.toLowerCase() == read.toLowerCase());
      expect(
        confusions.of(read),
        !known && (first?.confusionMatch ?? false) ? first!.word : null,
        reason: read,
      );
    }
    expect(confusions.of('ficles'), 'fides');
  });
}
