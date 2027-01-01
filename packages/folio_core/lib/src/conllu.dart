import 'pack.dart';

/// Canonical Universal Dependencies layer names inside a CrispFolio [Pack].
const udLayers = ['lemma', 'pos', 'xpos', 'morph', 'head', 'relation', 'ner'];

/// Parses Universal Dependencies CoNLL-U text into a [PackBuilder].
///
/// Maps `FORM` → `text`, `LEMMA` → `lemma`, `UPOS` → `pos`, `XPOS` → `xpos`,
/// `FEATS` → `morph`, `HEAD` → 0-based absolute token index in `head` (empty
/// for root), `DEPREL` → `relation`, and `NER=`/`Entity=` in `MISC` → `ner`.
/// Multi-word ranges (`1-2`) and enhanced empty nodes (`1.1`) are skipped cleanly.
PackBuilder parseConllu(String source, PackInfo info) {
  final builder = PackBuilder(info);
  final rawSentences = <({String? sentId, List<List<String>> rows})>[];
  String? currentId;
  var currentRows = <List<String>>[];

  void flushSentence() {
    if (currentRows.isEmpty) {
      currentId = null;
      return;
    }
    rawSentences.add((sentId: currentId, rows: currentRows));
    currentId = null;
    currentRows = <List<String>>[];
  }

  for (final rawLine in source.split('\n')) {
    final line = rawLine.trimRight();
    if (line.isEmpty) {
      flushSentence();
      continue;
    }
    if (line.startsWith('#')) {
      final m = _sentIdRe.firstMatch(line);
      if (m != null) currentId = m[1]!.trim();
      continue;
    }
    final cols = line.split('\t');
    if (cols.length < 2) continue;
    final id = cols[0].trim();
    // Skip multi-word token ranges (1-2) and empty enhanced nodes (1.1).
    if (id.contains('-') || id.contains('.')) continue;
    if (int.tryParse(id) == null) continue;
    currentRows.add(cols);
  }
  flushSentence();

  final allHeads = <String>[];
  var sentenceIndex = 0;
  for (final s in rawSentences) {
    sentenceIndex++;
    builder.passage(s.sentId ?? '$sentenceIndex');
    final sentStart = builder.tokenCount;
    final idToToken = <String, int>{};
    for (var i = 0; i < s.rows.length; i++) {
      idToToken[s.rows[i][0].trim()] = sentStart + i;
    }
    for (var i = 0; i < s.rows.length; i++) {
      final c = s.rows[i];
      String col(int idx) => idx < c.length && c[idx].trim() != '_' ? c[idx].trim() : '';
      final form = col(1);
      final lemma = col(2);
      final upos = col(3);
      final xpos = col(4);
      final feats = col(5);
      final headRaw = col(6);
      final deprel = col(7);
      final misc = col(9);

      final noSpace = misc.split('|').any((m) => m.trim() == 'SpaceAfter=No');
      final after = (i + 1 == s.rows.length || noSpace) ? '' : ' ';

      String ner = '';
      if (misc.isNotEmpty) {
        for (final part in misc.split('|')) {
          if (part.startsWith('NER=')) {
            ner = part.substring(4).trim();
          } else if (part.startsWith('Entity=') && ner.isEmpty) {
            ner = part.substring(7).trim();
          }
        }
      }

      final layers = <String, String>{
        if (lemma.isNotEmpty) 'lemma': lemma,
        if (upos.isNotEmpty) 'pos': upos,
        if (xpos.isNotEmpty) 'xpos': xpos,
        if (feats.isNotEmpty) 'morph': feats,
        if (deprel.isNotEmpty) 'relation': deprel,
        if (ner.isNotEmpty && ner != 'O') 'ner': ner,
      };
      builder.token(form, after: after, layers: layers);

      final resolvedHead = headRaw == '0' || headRaw.isEmpty ? null : idToToken[headRaw];
      allHeads.add(resolvedHead == null || resolvedHead == sentStart + i ? '' : '$resolvedHead');
    }
  }

  if (allHeads.any((h) => h.isNotEmpty)) {
    builder.layer('head', allHeads);
  }
  return builder;
}

final _sentIdRe = RegExp(r'^#\s*sent_id\s*=\s*(.+)$');

/// Exports [pack] (or [passages]) to lossless Universal Dependencies CoNLL-U format.
String exportConllu(Pack pack, {Iterable<int>? passages}) {
  final text = pack.layer('text')!;
  final after = pack.layer('after')!;
  final lemma = pack.layer('lemma');
  final pos = pack.layer('pos');
  final xpos = pack.layer('xpos');
  final morph = pack.layer('morph');
  final head = pack.layer('head');
  final rel = pack.layer('relation') ?? pack.layer('deprel');
  final ner = pack.layer('ner');

  final chosen = passages ?? [for (var p = 0; p < pack.passageCount; p++) p];
  final out = StringBuffer();

  for (final p in chosen) {
    final pStart = pack.start(p), pEnd = pack.end(p);
    if (pStart >= pEnd) continue;
    out.writeln('# sent_id = ${pack.refs[p]}');
    out.writeln('# text = ${pack.passageText(p)}');
    for (var t = pStart; t < pEnd; t++) {
      final localId = t - pStart + 1;
      String val(Layer? l) {
        final v = l?.value(t).trim() ?? '';
        return v.isEmpty ? '_' : v;
      }

      var headStr = '_';
      if (head != null) {
        final raw = head.value(t).trim();
        if (raw.isEmpty) {
          headStr = (rel != null && rel.value(t).trim().isNotEmpty) ? '0' : '_';
        } else {
          final absHead = int.tryParse(raw);
          if (absHead != null && absHead >= pStart && absHead < pEnd && absHead != t) {
            headStr = '${absHead - pStart + 1}';
          } else {
            headStr = '0';
          }
        }
      }

      final miscParts = <String>[];
      if (t + 1 < pEnd && after.value(t).isEmpty) miscParts.add('SpaceAfter=No');
      final nerVal = ner?.value(t).trim() ?? '';
      if (nerVal.isNotEmpty) miscParts.add('NER=$nerVal');
      final misc = miscParts.isEmpty ? '_' : miscParts.join('|');

      out.writeln(
        '$localId\t${text.value(t)}\t${val(lemma)}\t${val(pos)}\t${val(xpos)}\t'
        '${val(morph)}\t$headStr\t${val(rel)}\t_\t$misc',
      );
    }
    out.writeln();
  }
  return out.toString();
}

/// Applies Universal Dependencies annotations from a CoNLL-U document onto an
/// existing [pack], preserving its passages, text, apparatus, and TEI annotations.
///
/// Tokens are aligned sequentially within each sentence (or across the whole
/// pack when sentence boundaries match token counts). Records optional [provenance].
PackBuilder applyConlluAnnotations(Pack pack, String conllu, {String? provenance}) {
  final parsed = Pack.open(parseConllu(conllu, pack.info).build());
  final builder = PackBuilder.from(pack);
  final n = pack.tokenCount;

  if (parsed.tokenCount != n) {
    throw FormatException(
      'CoNLL-U token count (${parsed.tokenCount}) does not match pack token count ($n)',
    );
  }

  for (final name in udLayers) {
    final src = parsed.layer(name);
    if (src == null) continue;
    builder.layer(name, [for (var t = 0; t < n; t++) src.value(t)]);
  }
  if (provenance != null && provenance.trim().isNotEmpty) {
    builder.annotations.add(Annotation('nlp-provenance', 0, n, {'backend': provenance.trim()}));
  }
  return builder;
}

/// Exports [pack] as linguistically annotated TEI XML (`<w lemma="..." pos="..." msd="..." ana="...">`).
String exportTeiLing(Pack pack, {Iterable<int>? passages}) {
  final text = pack.layer('text')!;
  final after = pack.layer('after')!;
  final lemma = pack.layer('lemma');
  final pos = pack.layer('pos');
  final morph = pack.layer('morph');
  final rel = pack.layer('relation') ?? pack.layer('deprel');
  final head = pack.layer('head');
  final ner = pack.layer('ner');

  String esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  final chosen = passages ?? [for (var p = 0; p < pack.passageCount; p++) p];
  final out = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<TEI xmlns="http://www.tei-c.org/ns/1.0">')
    ..writeln('  <teiHeader>')
    ..writeln('    <fileDesc>')
    ..writeln('      <titleStmt><title>${esc(pack.info.title)}</title></titleStmt>')
    ..writeln('      <publicationStmt><p>${esc(pack.info.licence.id)}</p></publicationStmt>')
    ..writeln('      <sourceDesc><p>${esc(pack.info.attribution)}</p></sourceDesc>')
    ..writeln('    </fileDesc>')
    ..writeln('  </teiHeader>')
    ..writeln('  <text xml:lang="${esc(pack.info.language)}">')
    ..writeln('    <body>');

  for (final p in chosen) {
    final pStart = pack.start(p), pEnd = pack.end(p);
    out.write('      <ab n="${esc(pack.refs[p])}">');
    final lead = pack.lead(p);
    if (lead.isNotEmpty) out.write(esc(lead));
    for (var t = pStart; t < pEnd; t++) {
      final attrs = StringBuffer(' xml:id="t$t"');
      final l = lemma?.value(t).trim() ?? '';
      final u = pos?.value(t).trim() ?? '';
      final m = morph?.value(t).trim() ?? '';
      final r = rel?.value(t).trim() ?? '';
      final h = head?.value(t).trim() ?? '';
      final e = ner?.value(t).trim() ?? '';
      if (l.isNotEmpty) attrs.write(' lemma="${esc(l)}"');
      if (u.isNotEmpty) attrs.write(' pos="${esc(u)}"');
      if (m.isNotEmpty) attrs.write(' msd="${esc(m)}"');
      if (r.isNotEmpty) attrs.write(' ana="#$r"');
      if (h.isNotEmpty) attrs.write(' corresp="#t$h"');
      if (e.isNotEmpty) attrs.write(' type="${esc(e)}"');
      out.write('<w$attrs>${esc(text.value(t))}</w>');
      final aft = after.value(t);
      if (aft.isNotEmpty) out.write(esc(aft));
    }
    out.writeln('</ab>');
  }

  out
    ..writeln('    </body>')
    ..writeln('  </text>')
    ..writeln('</TEI>');
  return out.toString();
}

/// Snapshot of Universal Dependencies fields at one token inside a [Pack].
typedef UdTokenAnnotation = ({
  int token,
  String text,
  String lemma,
  String pos,
  String xpos,
  String morph,
  int? head,
  String relation,
  String ner,
});

/// Reads the Universal Dependencies fields of token [tokenIndex] in [pack].
UdTokenAnnotation udTokenAt(Pack pack, int tokenIndex) {
  if (tokenIndex < 0 || tokenIndex >= pack.tokenCount) {
    throw RangeError.range(tokenIndex, 0, pack.tokenCount - 1, 'tokenIndex');
  }
  String val(String name) => pack.layer(name)?.value(tokenIndex).trim() ?? '';
  final rel = val('relation').isNotEmpty ? val('relation') : val('deprel');
  final rawHead = val('head');
  return (
    token: tokenIndex,
    text: pack.layer('text')?.value(tokenIndex) ?? '',
    lemma: val('lemma'),
    pos: val('pos'),
    xpos: val('xpos'),
    morph: val('morph'),
    head: rawHead.isEmpty ? null : int.tryParse(rawHead),
    relation: rel,
    ner: val('ner'),
  );
}

/// Applies an editorial Universal Dependencies correction to a single token
/// [tokenIndex] in [pack], returning an updated [PackBuilder] that preserves
/// all passages, other tokens, apparatus, and TEI annotations (DH-23 / DH-07).
///
/// Pass a negative [head] (e.g. `-1`) to mark the token as sentence root
/// (empty `head` layer value); pass `null` to keep the existing head unchanged.
PackBuilder correctTokenAnnotation(
  Pack pack,
  int tokenIndex, {
  String? lemma,
  String? pos,
  String? xpos,
  String? morph,
  int? head,
  String? relation,
  String? ner,
  String provenance = 'manual-correction',
}) {
  final n = pack.tokenCount;
  if (tokenIndex < 0 || tokenIndex >= n) {
    throw RangeError.range(tokenIndex, 0, n - 1, 'tokenIndex');
  }
  if (head != null && head >= n) {
    throw RangeError.range(head, -1, n - 1, 'head');
  }

  final builder = PackBuilder.from(pack);

  void patchLayer(String name, String value) {
    final existing = pack.layer(name);
    final vals = [for (var t = 0; t < n; t++) existing?.value(t) ?? ''];
    vals[tokenIndex] = value.trim();
    builder.layer(name, vals);
  }

  if (lemma != null) patchLayer('lemma', lemma);
  if (pos != null) patchLayer('pos', pos);
  if (xpos != null) patchLayer('xpos', xpos);
  if (morph != null) patchLayer('morph', morph);
  if (head != null) patchLayer('head', head < 0 ? '' : '$head');
  if (relation != null) patchLayer('relation', relation);
  if (ner != null) patchLayer('ner', ner);

  if (provenance.trim().isNotEmpty) {
    builder.annotations.add(
      Annotation('nlp-provenance', tokenIndex, tokenIndex + 1, {
        'backend': provenance.trim(),
        'corrected': 'true',
      }),
    );
  }
  return builder;
}
