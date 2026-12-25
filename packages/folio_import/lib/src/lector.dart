import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Official verbatim diplomatic prompt for `julioalonzom/lector-4b-v2`
/// (Apache-2.0, full fine-tune of `lightonai/LightOnOCR-3-4B`, max_side=1600).
const lector4bV2Prompt =
    'Transcribe this printed page as a Markdown page file. One paragraph per block; '
    '*italic* and **bold** as printed; headings as whole-bold lines; footnotes as ^[text] '
    'right after their anchor; every printed marginal note, whatever it says, as ^[⟦M⟧ text] '
    'at the end of the body line beside the note\'s first line, keeping the print\'s font and '
    'words; a footnote continued from the previous page as a last block starting '
    '⟦CONTINUED-NOTE⟧; never leave out a note; omit running heads, page numbers and line '
    'numbers. Copy the print: keep its spelling, long s (ſ), æ/œ, &, accents, u/v, i/j and '
    'abbreviation marks.';

/// Official verbatim diplomatic prompt for `julioalonzom/lector-2b-v1`
/// (Apache-2.0, full fine-tune of `Qwen/Qwen3.5-2B`, max_side=1280).
const lector2bV1Prompt =
    'Transcribe this printed page as a Markdown page file. One paragraph per block; '
    '*italic* and **bold** as printed; headings as whole-bold lines; footnotes as ^[text] '
    'right after their anchor; printed marginal notes as ^[⟦M⟧ text] at the passage they '
    'stand beside; only a confirmed summary of a whole paragraph is ^[⟦M⟧⟦R⟧ text] at its '
    'first governing anchor, keeping the print\'s font and words; citations and local glosses '
    'keep only ⟦M⟧; never move a marginal summary to a run-in title in the page file; a '
    'footnote continued from the previous page as a last block starting ⟦CONTINUED-NOTE⟧; '
    'never leave out a note; omit running heads, page numbers and line numbers. Copy the '
    'print: keep its spelling, æ/œ, &, accents, u/v, i/j and abbreviation marks; write long '
    's as s.';

/// Post-processor matching `lector.prompts.unloop`: strips hallucinated Markdown
/// tables and collapses 3+ consecutive repetitions of 12–1500 character spans.
String unloopLectorOutput(String text) {
  var out = text.replaceAll(RegExp(r'^\|.*$\r?\n?', multiLine: true), '');
  out = out.replaceAllMapped(RegExp(r'(.{12,1500}?)\1{2,}', dotAll: true), (m) => m[1]!);
  return out.trim();
}

/// Whether [source] uses `lector-4b-v2` / `lector-2b-v1` scholarly Markdown
/// markers (`^[⟦M⟧ ...]`, `⟦CONTINUED-NOTE⟧`, or inline `^[...]`).
bool isLectorMarkdown(String source) =>
    source.contains('^[⟦M⟧') ||
    source.contains('⟦CONTINUED-NOTE⟧') ||
    RegExp(r'\^\[[^\]]{3,}\]').hasMatch(source);

final _pageMarkerRe = RegExp(r'^<!--\s*page:\s*([^\s>]+)\s*-->$');
final _inlineNoteRe = RegExp(r'\^\[((?:[^\[\]]|\[[^\]]*\])*)\]');
final _boldWholeLineRe = RegExp(r'^\*\*([^*]+)\*\*$');

/// Imports page-level diplomatic Markdown produced by `julioalonzom/lector-4b-v2`
/// or `julioalonzom/lector-2b-v1` into a [Pack], preserving diplomatic spelling
/// (long `ſ`, `æ`/`œ`, `u`/`v`, `i`/`j`, abbreviations) while mapping:
/// - `<!-- page: 1r -->` / `\f` page separators → `page` annotations,
/// - whole-bold lines `**Heading**` → `head` annotations,
/// - `^[footnote]` → `note` annotations (`kind: footnote`),
/// - `^[⟦M⟧ margin]` and `^[⟦M⟧⟦R⟧ summary]` → `note` annotations (`kind: margin`),
/// - `⟦CONTINUED-NOTE⟧ ...` → `note` annotations (`kind: continued-footnote`),
/// - `*italic*` / `**bold**` inline spans → `style` annotations (`italic` / `bold`).
ImportResult importLector(String source, PackInfo info, {bool applyUnloop = true}) {
  final cleaned = (applyUnloop ? unloopLectorOutput(source) : source)
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final builder = PackBuilder(info);

  // Split into pages on form-feed `\f` or explicit `<!-- page: X -->` comments.
  final pages = <({String? label, String body})>[];
  var currentLabel = '';
  final currentLines = <String>[];
  void flushPage() {
    final text = currentLines.join('\n').trim();
    if (text.isNotEmpty) {
      pages.add((label: currentLabel.isEmpty ? null : currentLabel, body: text));
    }
    currentLines.clear();
  }

  for (final rawLine in cleaned.split('\n')) {
    if (rawLine.contains('\f')) {
      final parts = rawLine.split('\f');
      for (var i = 0; i < parts.length; i++) {
        if (i > 0) {
          flushPage();
          currentLabel = '${pages.length + 1}';
        }
        currentLines.add(parts[i]);
      }
      continue;
    }
    final marker = _pageMarkerRe.firstMatch(rawLine.trim());
    if (marker != null) {
      flushPage();
      currentLabel = marker.group(1)!;
      continue;
    }
    currentLines.add(rawLine);
  }
  flushPage();

  var globalPassage = 0;
  for (var pageIdx = 0; pageIdx < pages.length; pageIdx++) {
    final page = pages[pageIdx];
    final pageStartToken = builder.tokenCount;
    var pagePassage = 0;
    final blocks = page.body.split(RegExp(r'\n[ \t]*\n+'));

    for (final rawBlock in blocks) {
      final block = rawBlock.trim();
      if (block.isEmpty) continue;

      // Continued footnote from previous page: attach as page-end note annotation.
      if (block.startsWith('⟦CONTINUED-NOTE⟧')) {
        final noteText = block.substring('⟦CONTINUED-NOTE⟧'.length).trim();
        if (noteText.isNotEmpty) {
          final anchor = builder.tokenCount > 0 ? builder.tokenCount - 1 : 0;
          builder.annotations.add(
            Annotation('note', anchor, builder.tokenCount, {
              'kind': 'continued-footnote',
              'text': noteText,
            }),
          );
        }
        continue;
      }

      pagePassage++;
      globalPassage++;
      final ref = page.label != null ? '${page.label}.$pagePassage' : '$globalPassage';
      final isHead = _boldWholeLineRe.hasMatch(block);
      final passageStart = builder.tokenCount;

      // Extract inline footnotes & marginal notes while recording their character offsets.
      final extractedNotes = <({int offset, String kind, String text, bool summary})>[];
      final bodyBuf = StringBuffer();
      var cursor = 0;
      for (final m in _inlineNoteRe.allMatches(block)) {
        bodyBuf.write(block.substring(cursor, m.start));
        var rawNote = m.group(1)!.trim();
        var kind = 'footnote';
        var summary = false;
        if (rawNote.startsWith('⟦M⟧')) {
          kind = 'margin';
          rawNote = rawNote.substring('⟦M⟧'.length).trim();
          if (rawNote.startsWith('⟦R⟧')) {
            summary = true;
            rawNote = rawNote.substring('⟦R⟧'.length).trim();
          }
        }
        if (rawNote.isNotEmpty) {
          extractedNotes.add((offset: bodyBuf.length, kind: kind, text: rawNote, summary: summary));
        }
        cursor = m.end;
      }
      bodyBuf.write(block.substring(cursor));

      // Strip inline **bold** / *italic* delimiters while tracking style spans.
      final plainText = _stripInlineMarkdown(bodyBuf.toString());
      final stripped = plainText.text.replaceAll(RegExp(r'[ \t]*\n[ \t]*'), ' ').trim();
      if (stripped.isEmpty) {
        for (final n in extractedNotes) {
          final anchor = builder.tokenCount > 0 ? builder.tokenCount - 1 : 0;
          builder.annotations.add(
            Annotation('note', anchor, builder.tokenCount, {
              'kind': n.kind,
              if (n.summary) 'summary': 'true',
              'text': n.text,
            }),
          );
        }
        continue;
      }

      // Build tokens via shared addPassage and record token spans.
      final spans = tokenSpans(stripped);
      final tokenCharStarts = [for (final s in spans) s.start];
      final tokenCharEnds = [for (final s in spans) s.end];
      addPassage(builder, ref, stripped);
      final passageEnd = builder.tokenCount;

      if (isHead && passageEnd > passageStart) {
        builder.annotations.add(Annotation('head', passageStart, passageEnd, const {}));
      }

      // Map inline bold/italic spans to token ranges.
      for (final span in plainText.styles) {
        final range = _charSpanToTokens(
          span.start,
          span.end,
          tokenCharStarts,
          tokenCharEnds,
          passageStart,
          passageEnd,
        );
        if (range != null && !isHead) {
          builder.annotations.add(Annotation('style', range.$1, range.$2, {'kind': span.kind}));
        }
      }

      // Attach footnotes and marginalia to the nearest preceding token in the passage.
      final rawLen = bodyBuf.length;
      for (final n in extractedNotes) {
        final ratio = rawLen == 0 ? 1.0 : (n.offset / rawLen).clamp(0.0, 1.0);
        final tokCount = passageEnd - passageStart;
        final anchor = tokCount == 0
            ? passageStart
            : passageStart + ((tokCount - 1) * ratio).round();
        builder.annotations.add(
          Annotation('note', anchor, (anchor + 1).clamp(passageStart, passageEnd), {
            'kind': n.kind,
            if (n.summary) 'summary': 'true',
            'text': n.text,
          }),
        );
      }
    }

    if (page.label != null && builder.tokenCount > pageStartToken) {
      builder.annotations.add(
        Annotation('page', pageStartToken, builder.tokenCount, {'folio': page.label!}),
      );
    }
  }

  return ImportResult(builder);
}

({String text, List<({int start, int end, String kind})> styles}) _stripInlineMarkdown(String s) {
  final out = StringBuffer();
  final styles = <({int start, int end, String kind})>[];
  final re = RegExp(r'\*\*([^*]+)\*\*|\*([^*]+)\*');
  var cursor = 0;
  for (final m in re.allMatches(s)) {
    out.write(s.substring(cursor, m.start));
    final start = out.length;
    final bold = m.group(1);
    final inner = bold ?? m.group(2)!;
    out.write(inner);
    styles.add((start: start, end: out.length, kind: bold != null ? 'bold' : 'italic'));
    cursor = m.end;
  }
  out.write(s.substring(cursor));
  return (text: out.toString(), styles: styles);
}

(int, int)? _charSpanToTokens(
  int charStart,
  int charEnd,
  List<int> tokenStarts,
  List<int> tokenEnds,
  int passageStart,
  int passageEnd,
) {
  if (tokenStarts.isEmpty || passageEnd <= passageStart) return null;
  int? first, last;
  for (var i = 0; i < tokenStarts.length; i++) {
    if (tokenEnds[i] <= charStart) continue;
    if (tokenStarts[i] >= charEnd) break;
    first ??= passageStart + i;
    last = passageStart + i + 1;
  }
  if (first == null || last == null) return null;
  return (first.clamp(passageStart, passageEnd), last.clamp(passageStart, passageEnd));
}
