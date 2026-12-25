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
