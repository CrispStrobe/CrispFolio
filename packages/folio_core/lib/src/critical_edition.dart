import 'dart:convert';

import 'pack.dart';
import 'phylogeny.dart';
import 'structure.dart';
import 'text_reuse.dart';

/// Synchronized scholarly apparatus streams (Classical Text Editor / TEI critical model).
enum ApparatusStream {
  /// Textual variants, witness sigla, hands, and editorial conjectures (`\Afootnote`).
  criticus,

  /// Identified sources and quotations (`\Bfootnote`).
  fontium,

  /// Indirect tradition, parallels, and reception links (`\Cfootnote`).
  testimoniorum,

  /// Editorial commentary and explanatory notes (`\Dfootnote`).
  commentary,
}

/// One entry in a multi-layer critical edition apparatus.
class CriticalApparatusEntry {
  const CriticalApparatusEntry({
    required this.stream,
    required this.passage,
    required this.ref,
    required this.start,
    required this.end,
    required this.lemma,
    required this.body,
    this.witnesses = const [],
    this.sourceRef,
    this.category,
  });

  final ApparatusStream stream;
  final int passage;
  final String ref;
  final int start, end;
  final String lemma;
  final String body;
  final List<String> witnesses;
  final String? sourceRef;
  final String? category;

  Map<String, Object?> toJson() => {
    'stream': stream.name,
    'passage': passage,
    'ref': ref,
    'start': start,
    'end': end,
    'lemma': lemma,
    'body': body,
    if (witnesses.isNotEmpty) 'witnesses': witnesses,
    'source_ref': ?sourceRef,
    'category': ?category,
  };
}

/// Adds a confirmed text-reuse match as a persistent `fontes` standoff annotation
/// on [builder] (closing the loop from DH-05 reuse discovery into DH-10 apparatus fontium).
void addFontiumAnnotation(PackBuilder builder, ReuseMatch match, {String? note}) {
  builder.annotations.add(
    Annotation('fontes', match.targetStart, match.targetEnd, {
      'source': match.sourceId,
      'source_ref': match.sourceRef,
      'tier': match.tier,
      'text': note ?? '${match.sourceId} ${match.sourceRef}: ${match.sourceText}',
    }),
  );
}

/// Batch-promotes all [matches] targeting [target] (at or above [minScore] and
/// optional [tier]) into persistent `fontes` standoff annotations on a cloned
/// [PackBuilder], deduplicating against already-recorded entries (`DH-36`).
({PackBuilder builder, int added}) promoteReuseMatchesToFontium(
  Pack target,
  List<ReuseMatch> matches, {
  double minScore = 0.0,
  String? tier,
}) {
  final builder = PackBuilder.from(target);
  final existing = <String>{
    for (final a in target.annotations)
      if (a.type == 'fontes')
        '${a.start}:${a.end}:${a.data['source'] ?? ''}:${a.data['source_ref'] ?? ''}',
  };
  var added = 0;
  for (final m in matches) {
    if (m.targetId != target.info.id) continue;
    if (m.score < minScore) continue;
    if (tier != null && tier.isNotEmpty && m.tier != tier) continue;
    final key = '${m.targetStart}:${m.targetEnd}:${m.sourceId}:${m.sourceRef}';
    if (!existing.add(key)) continue;
    addFontiumAnnotation(builder, m);
    added++;
  }
  return (builder: builder, added: added);
}

/// Adds a testimonium / indirect-tradition reception entry onto [builder].
void addTestimoniumAnnotation(
  PackBuilder builder, {
  required int start,
  required int end,
  required String witness,
  required String text,
  String? sourceRef,
}) {
  builder.annotations.add(
    Annotation('testimonium', start, end, {
      'witness': witness,
      'text': text,
      'source_ref': ?sourceRef,
    }),
  );
}

/// Appends a persistent critical-edition apparatus annotation for any of the
/// four [ApparatusStream] layers (`criticus`, `fontium`, `testimoniorum`,
/// `commentary`) onto [builder] (`DH-30` / Classical Text Editor parity).
void addCriticalApparatusAnnotation(
  PackBuilder builder, {
  required ApparatusStream stream,
  required int start,
  required int end,
  required String text,
  String witnesses = '',
  String sourceRef = '',
  String category = '',
  String note = '',
  String provenance = 'manual-apparatus',
}) {
  final cleanText = text.trim();
  final cleanWits = witnesses.trim();
  final cleanSource = sourceRef.trim();
  final cleanCat = category.trim();
  final cleanNote = note.trim();
  final cleanProv = provenance.trim();

  switch (stream) {
    case ApparatusStream.criticus:
      builder.annotations.add(
        Annotation('reading', start, end, {
          'text': cleanText,
          if (cleanWits.isNotEmpty) 'wit': cleanWits,
          if (cleanCat.isNotEmpty) 'type': cleanCat,
          if (cleanNote.isNotEmpty) 'note': cleanNote,
          if (cleanProv.isNotEmpty) 'provenance': cleanProv,
        }),
      );
    case ApparatusStream.fontium:
      builder.annotations.add(
        Annotation('fontes', start, end, {
          'text': cleanText,
          if (cleanWits.isNotEmpty) 'source': cleanWits,
          if (cleanSource.isNotEmpty) 'source_ref': cleanSource,
          if (cleanProv.isNotEmpty) 'provenance': cleanProv,
        }),
      );
    case ApparatusStream.testimoniorum:
      builder.annotations.add(
        Annotation('testimonium', start, end, {
          'text': cleanText,
          if (cleanWits.isNotEmpty) 'witness': cleanWits,
          if (cleanSource.isNotEmpty) 'source_ref': cleanSource,
          if (cleanProv.isNotEmpty) 'provenance': cleanProv,
        }),
      );
    case ApparatusStream.commentary:
      builder.annotations.add(
        Annotation('note', start, end, {
          'kind': 'commentary',
          'text': cleanText,
          if (cleanSource.isNotEmpty) 'source_ref': cleanSource,
          if (cleanProv.isNotEmpty) 'provenance': cleanProv,
        }),
      );
  }
}

/// Returns a [PackBuilder] cloned from [pack] with a new multi-layer apparatus
/// annotation attached at token span `[start, end)` (`DH-30`).
PackBuilder updatePackWithApparatus(
  Pack pack, {
  required ApparatusStream stream,
  required int start,
  required int end,
  required String text,
  String witnesses = '',
  String sourceRef = '',
  String category = '',
  String note = '',
  String provenance = 'manual-apparatus',
}) {
  final n = pack.tokenCount;
  if (n == 0) {
    throw StateError('Cannot annotate apparatus on an empty pack');
  }
  final clampedStart = start.clamp(0, n - 1);
  final clampedEnd = end <= clampedStart ? clampedStart + 1 : end.clamp(clampedStart + 1, n);
  if (stream != ApparatusStream.criticus && text.trim().isEmpty) {
    throw ArgumentError.value(text, 'text', 'Apparatus entry text must not be empty');
  }
  final builder = PackBuilder.from(pack);
  addCriticalApparatusAnnotation(
    builder,
    stream: stream,
    start: clampedStart,
    end: clampedEnd,
    text: text,
    witnesses: witnesses,
    sourceRef: sourceRef,
    category: category,
    note: note,
    provenance: provenance,
  );
  return builder;
}

/// A multi-layer critical edition extracted from a [Pack] with synchronized
/// *apparatus criticus*, *apparatus fontium*, *apparatus testimoniorum*, and commentary.
class CriticalEdition {
  const CriticalEdition({required this.pack, required this.entries, required this.witnesses});

  final Pack pack;
  final List<CriticalApparatusEntry> entries;
  final List<TextState> witnesses;

  /// Builds a [CriticalEdition] from [pack], automatically populating all four
  /// apparatus streams from `TextStates`, `StructureIndex` (`<cit>`/`<bibl>`),
  /// `fontes`/`testimonium`/`note` annotations, and optional [reuseFontium] matches.
  factory CriticalEdition.fromPack(
    Pack pack, {
    List<ReuseMatch> reuseFontium = const [],
    List<CriticalApparatusEntry> extraEntries = const [],
  }) {
    final entries = <CriticalApparatusEntry>[...extraEntries];
    final states = TextStates.of(pack);

    // 1. Apparatus criticus from TextStates variation places.
    for (final place in states.places) {
      if (place.marked) continue;
      final passage =
          place.passage ??
          (pack.tokenCount == 0
              ? 0
              : pack.passageOf(place.start < pack.tokenCount ? place.start : pack.tokenCount - 1));
      final ref = pack.passageCount == 0 ? '' : pack.refs[passage];
      final lemma = place.lemmaOf(pack);
      final variants = <String>[];
      final allWits = <String>{};
      String? cat;
      for (final r in place.readings) {
        cat ??= r.data['type'];
        allWits.addAll(r.states);
        if (r.shown) continue;
        final label = r.text.isEmpty ? 'om.' : r.text;
        final wits = r.states.join(' ');
        variants.add(wits.isEmpty ? label : '$label $wits');
      }
      if (variants.isEmpty) continue;
      entries.add(
        CriticalApparatusEntry(
          stream: ApparatusStream.criticus,
          passage: passage,
          ref: ref,
          start: place.start,
          end: place.end,
          lemma: lemma,
          body: variants.join(' | '),
          witnesses: allWits.toList()..sort(),
          category: cat,
        ),
      );
    }

    // 2. Apparatus fontium from TEI <cit> / <bibl> structural spans.
    final structIdx = StructureIndex.of(pack);
    for (final cit in structIdx.byTag('cit')) {
      final bibls = structIdx.descendantsOf(cit, selector: StructureSelector.parse('bibl'));
      final quotes = structIdx.descendantsOf(cit, selector: StructureSelector.parse('quote'));
      final lemma = quotes.isNotEmpty ? quotes.first.textIn(pack) : cit.textIn(pack);
      final biblText = [
        for (final b in bibls) b['corresp'] ?? b['target'] ?? b.textIn(pack),
      ].where((s) => s.isNotEmpty).join('; ');
      if (biblText.isEmpty) continue;
      final p = cit.passageIn(pack);
      entries.add(
        CriticalApparatusEntry(
          stream: ApparatusStream.fontium,
          passage: p,
          ref: pack.passageCount == 0 ? '' : pack.refs[p],
          start: cit.start,
          end: cit.end,
          lemma: lemma,
          body: biblText,
          sourceRef: bibls.firstOrNull?['corresp'],
        ),
      );
    }

    // 3. Explicit fontes, testimonium, and commentary note annotations.
    for (final a in pack.annotations) {
      if (a.type == 'fontes' || a.type == 'testimonium' || a.type == 'note') {
        final body = a.data['text']?.trim() ?? '';
        if (body.isEmpty) continue;
        final p = pack.tokenCount == 0
            ? 0
            : pack.passageOf(a.start < pack.tokenCount ? a.start : pack.tokenCount - 1);
        final lemma = a.end > a.start ? _tokensText(pack, a.start, a.end) : '';
        final stream = switch (a.type) {
          'fontes' => ApparatusStream.fontium,
          'testimonium' => ApparatusStream.testimoniorum,
          _ => ApparatusStream.commentary,
        };
        entries.add(
          CriticalApparatusEntry(
            stream: stream,
            passage: p,
            ref: pack.passageCount == 0 ? '' : pack.refs[p],
            start: a.start,
            end: a.end,
            lemma: lemma,
            body: body,
            witnesses: a.data['witness'] == null ? const [] : [a.data['witness']!],
            sourceRef: a.data['source_ref'],
          ),
        );
      }
    }

    // 4. Optional reuse matches promoted directly into apparatus fontium.
    for (final m in reuseFontium) {
      if (m.targetId != pack.info.id) continue;
      final p = pack.tokenCount == 0
          ? 0
          : pack.passageOf(m.targetStart < pack.tokenCount ? m.targetStart : pack.tokenCount - 1);
      entries.add(
        CriticalApparatusEntry(
          stream: ApparatusStream.fontium,
          passage: p,
          ref: m.targetRef,
          start: m.targetStart,
          end: m.targetEnd,
          lemma: m.targetText,
          body: 'cf. ${m.sourceId} ${m.sourceRef} (${m.tier}): "${m.sourceText}"',
          sourceRef: '${m.sourceId}:${m.sourceRef}',
        ),
      );
    }

    entries.sort((a, b) {
      final p = a.passage.compareTo(b.passage);
      if (p != 0) return p;
      final s = a.start.compareTo(b.start);
      return s != 0 ? s : a.stream.index.compareTo(b.stream.index);
    });

    return CriticalEdition(pack: pack, entries: entries, witnesses: states.states.values.toList());
  }

  List<CriticalApparatusEntry> stream(ApparatusStream kind) => [
    for (final e in entries)
      if (e.stream == kind) e,
  ];

  Map<int, List<CriticalApparatusEntry>> entriesByPassage() {
    final out = <int, List<CriticalApparatusEntry>>{};
    for (final e in entries) {
      (out[e.passage] ??= []).add(e);
    }
    return out;
  }

  static String _tokensText(Pack pack, int start, int end) {
    final text = pack.layer('text')!, after = pack.layer('after')!;
    final stop = end <= pack.tokenCount ? end : pack.tokenCount;
    final buf = StringBuffer();
    for (var t = start; t < stop; t++) {
      buf.write(text.value(t));
      if (t + 1 < stop) buf.write(after.value(t));
    }
    return buf.toString().trim();
  }
}

/// Exports [edition] to a print-ready **Typst** critical edition source file
/// with line numbering, RTL support, and multi-layer apparatus streams (DH-11 / CTE parity).
String exportTypstCritical(CriticalEdition edition, {Iterable<int>? passages}) {
  final pack = edition.pack;
  final info = pack.info;
  final byPassage = edition.entriesByPassage();
  final chosen = passages ?? [for (var p = 0; p < pack.passageCount; p++) p];

  String esc(String s) => s
      .replaceAll(r'\', r'\\')
      .replaceAll('#', r'\#')
      .replaceAll('*', r'\*')
      .replaceAll('_', r'\_')
      .replaceAll('[', r'\[')
      .replaceAll(']', r'\]')
      .replaceAll('<', r'\<')
      .replaceAll('>', r'\>')
      .replaceAll('@', r'\@')
      .replaceAll(r'$', r'\$');

  final out = StringBuffer()
    ..writeln('// CrispFolio Critical Edition — Typst source')
    ..writeln('#set page(paper: "a4", margin: 2.4cm, numbering: "1")')
    ..writeln(
      '#set text(size: 11pt, lang: "${info.language.split('-').first}"'
      '${info.rightToLeft ? ', dir: rtl' : ''})',
    )
    ..writeln('#set par(justify: true, leading: 0.7em)')
    ..writeln('#set par.line(numbering: "5", number-clearance: 10pt)')
    ..writeln()
    ..writeln('= ${esc(info.title)}');
  if (info.author != null && info.author!.isNotEmpty) {
    out.writeln('_${esc(info.author!)}_');
  }
  out.writeln();

  if (edition.witnesses.isNotEmpty) {
    out.writeln('== Conspectus Siglorum');
    for (final w in edition.witnesses) {
      out.writeln('- *${esc(w.sign)}*${w.name == null ? '' : ': ${esc(w.name!)}'}');
    }
    out.writeln();
  }

  for (final p in chosen) {
    final ref = pack.refs[p];
    final body = pack.passageText(p);
    out.write('*${esc(ref)}* ${esc(body)}');
    final pEntries = byPassage[p] ?? const <CriticalApparatusEntry>[];
    for (final e in pEntries) {
      final prefix = switch (e.stream) {
        ApparatusStream.criticus => 'Crit.',
        ApparatusStream.fontium => 'Font.',
        ApparatusStream.testimoniorum => 'Test.',
        ApparatusStream.commentary => 'Comm.',
      };
      final lem = e.lemma.isEmpty ? '' : '*${esc(e.lemma)}*] ';
      out.write('#footnote[_${prefix}_ ${esc(ref)}: $lem${esc(e.body)}]');
    }
    out
      ..writeln()
      ..writeln();
  }

  out
    ..writeln('#line(length: 100%)')
    ..writeln('#text(size: 8.5pt)[Licence: ${esc(info.licence.id)} · ${esc(info.attribution)}]');
  return out.toString();
}

/// Exports [edition] to a compilable XeLaTeX/LuaLaTeX **`reledmac`** critical edition
/// with four synchronized apparatus footnote layers (`\Afootnote`–`\Dfootnote`) (DH-11 / CTE parity).
String exportReledmacCritical(CriticalEdition edition, {Iterable<int>? passages}) {
  final pack = edition.pack;
  final info = pack.info;
  final byPassage = edition.entriesByPassage();
  final chosen = passages ?? [for (var p = 0; p < pack.passageCount; p++) p];

  String esc(String s) => s
      .replaceAll(r'\', r'\textbackslash{}')
      .replaceAll('{', r'\{')
      .replaceAll('}', r'\}')
      .replaceAll('#', r'\#')
      .replaceAll(r'$', r'\$')
      .replaceAll('%', r'\%')
      .replaceAll('&', r'\&')
      .replaceAll('_', r'\_')
      .replaceAll('^', r'\textasciicircum{}')
      .replaceAll('~', r'\textasciitilde{}');

  final out = StringBuffer()
    ..writeln(r'% CrispFolio Critical Edition — LaTeX reledmac source')
    ..writeln(r'\documentclass[11pt,a4paper]{article}')
    ..writeln(r'\usepackage{fontspec}')
    ..writeln(r'\usepackage[series={A,B,C,D}]{reledmac}')
    ..writeln(r'\Xarrangement[A]{paragraph}')
    ..writeln(r'\Xarrangement[B]{paragraph}')
    ..writeln(r'\Xarrangement[C]{paragraph}')
    ..writeln(r'\Xarrangement[D]{normal}')
    ..writeln('\\title{${esc(info.title)}}')
    ..writeln('\\author{${esc(info.author ?? '')}}')
    ..writeln(r'\date{}')
    ..writeln(r'\begin{document}')
    ..writeln(r'\maketitle');

  if (edition.witnesses.isNotEmpty) {
    out
      ..writeln(r'\section*{Conspectus Siglorum}')
      ..writeln(r'\begin{itemize}');
    for (final w in edition.witnesses) {
      out.writeln('  \\item \\textbf{${esc(w.sign)}}${w.name == null ? '' : ': ${esc(w.name!)}'}');
    }
    out.writeln(r'\end{itemize}');
  }

  out.writeln(r'\beginnumbering');
  for (final p in chosen) {
    final ref = pack.refs[p];
    final pEntries = byPassage[p] ?? const <CriticalApparatusEntry>[];
    out.write('\\pstart\n\\textbf{${esc(ref)}} ');
    if (pEntries.isEmpty) {
      out.writeln(esc(pack.passageText(p)));
    } else {
      // Emit tokens with inline \edtext wrappers for anchored entries.
      final pStart = pack.start(p), pEnd = pack.end(p);
      final text = pack.layer('text')!, after = pack.layer('after')!;
      final byStart = <int, List<CriticalApparatusEntry>>{};
      final unanchored = <CriticalApparatusEntry>[];
      for (final e in pEntries) {
        if (e.start >= pStart && e.start < pEnd) {
          (byStart[e.start] ??= []).add(e);
        } else {
          unanchored.add(e);
        }
      }
      for (var t = pStart; t < pEnd; t++) {
        final anchored = byStart[t];
        final surf = esc(text.value(t));
        if (anchored == null || anchored.isEmpty) {
          out.write(surf);
        } else {
          final notes = StringBuffer();
          for (final e in anchored) {
            final macro = switch (e.stream) {
              ApparatusStream.criticus => r'\Afootnote',
              ApparatusStream.fontium => r'\Bfootnote',
              ApparatusStream.testimoniorum => r'\Cfootnote',
              ApparatusStream.commentary => r'\Dfootnote',
            };
            final lemPrefix = e.lemma.isNotEmpty && e.end > t + 1 ? '\\lemma{${esc(e.lemma)}}' : '';
            notes.write('$lemPrefix$macro{${esc(e.body)}}');
          }
          out.write('\\edtext{$surf}{$notes}');
        }
        out.write(esc(after.value(t)));
      }
      for (final e in unanchored) {
        final macro = switch (e.stream) {
          ApparatusStream.criticus => r'\Afootnote',
          ApparatusStream.fontium => r'\Bfootnote',
          ApparatusStream.testimoniorum => r'\Cfootnote',
          ApparatusStream.commentary => r'\Dfootnote',
        };
        out.write('\\edtext{}{$macro{${esc(e.body)}}}');
      }
      out.writeln();
    }
    out.writeln(r'\pend');
  }
  out
    ..writeln(r'\endnumbering')
    ..writeln(
      '\\bigskip\\noindent\\footnotesize{Licence: ${esc(info.licence.id)} --- ${esc(info.attribution)}}',
    )
    ..writeln(r'\end{document}');
  return out.toString();
}

/// Exports [edition] as a self-contained, zero-dependency interactive static HTML5
/// critical web edition (DH-12 / TEI Publisher parity) with toggleable multi-layer
/// apparatus, optional diplomatic/normalized switch, optional side-by-side translation,
/// live search, canonical `#ref` deep links, and embedded stemmatology panel.
String exportWebEdition(CriticalEdition edition, {Pack? translation, Iterable<int>? passages}) {
  final pack = edition.pack;
  final info = pack.info;
  final hasEditionLayer = pack.layerNames.contains(editionLayer);
  final chosen = (passages ?? [for (var p = 0; p < pack.passageCount; p++) p]).toList();
  final byPassage = edition.entriesByPassage();

  // Compute stemma summary, PAUP* CI/RI diagnostics, and vector SVG if multi-witness.
  final textStates = TextStates.of(pack);
  final matrix = CharacterMatrix.fromTextStates(textStates);
  final hasStemma = matrix.witnesses.length >= 2 && matrix.sites.isNotEmpty;
  final njTree = hasStemma ? neighborJoining(matrix) : null;
  final rootedNj = njTree != null ? midpointRoot(njTree) : null;
  final njNewick = rootedNj != null ? rootedNj.toNewick() : '';
  final splitNet = hasStemma ? splitDecomposition(matrix) : null;
  final diag = rootedNj != null ? evaluateSiteDiagnostics(rootedNj, matrix) : null;
  final stemmaSvg = rootedNj != null ? renderTreeSvg(rootedNj, diagnostics: diag, width: 300) : '';

  final witnessList = edition.witnesses.take(24).toList();

  String esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  final passageData = <Map<String, Object?>>[];
  for (final p in chosen) {
    final ref = pack.refs[p];
    final dipl = pack.passageText(p);
    String? norm;
    if (hasEditionLayer) {
      final ed = pack.layer(editionLayer)!, txt = pack.layer('text')!, aft = pack.layer('after')!;
      final buf = StringBuffer();
      for (var t = pack.start(p); t < pack.end(p); t++) {
        final w = ed.value(t);
        buf.write(w.isEmpty ? txt.value(t) : w);
        buf.write(aft.value(t));
      }
      norm = buf.toString().trim();
    }
    String? trans;
    if (translation != null) {
      final q = translation.findExact(ref);
      if (q != null) trans = translation.passageText(q);
    }
    final witTexts = <String, String>{};
    if (witnessList.isNotEmpty) {
      for (final w in witnessList) {
        if (textStates.states.containsKey(w.id)) {
          final wt = markedStateText(textStates.textOf(pack, p, w.id)).trim();
          if (wt.isNotEmpty && wt != dipl.trim()) {
            witTexts[w.sign] = wt;
          }
        }
      }
    }
    passageData.add({
      'ref': ref,
      'text': dipl,
      'norm': ?norm,
      'trans': ?trans,
      if (witTexts.isNotEmpty) 'wits': witTexts,
      'app': [for (final e in byPassage[p] ?? const <CriticalApparatusEntry>[]) e.toJson()],
    });
  }

  final payloadJson = jsonEncode({
    'title': info.title,
    'author': info.author,
    'language': info.language,
    'rtl': info.rightToLeft,
    'licence': info.licence.id,
    'attribution': info.attribution,
    'hasEdition': hasEditionLayer,
    'hasTranslation': translation != null,
    'witnesses': [
      for (final w in witnessList) {'sign': w.sign, 'name': w.name},
    ],
    'stemma': hasStemma
        ? {
            'newick': njNewick,
            'svg': stemmaSvg,
            'parsimony': diag!.totalSteps,
            'ci': double.parse(diag.ensembleCi.toStringAsFixed(3)),
            'ri': double.parse(diag.ensembleRi.toStringAsFixed(3)),
            'homoplasticSites': diag.homoplasticSites,
            'incompatibleSplits': splitNet!.incompatiblePairs,
            'reticulationRatio': splitNet.reticulationRatio,
            'splits': [
              for (final s in splitNet.splits)
                if (!s.isTrivial) {'a': s.sideA, 'b': s.sideB, 'w': s.weight},
            ],
          }
        : null,
    'passages': passageData,
  }).replaceAll('</', r'<\/');

  final witOptions = witnessList.map((w) {
    final wName = w.name ?? '';
    return '<option value="${esc(w.sign)}">${esc(w.sign)}${wName.isEmpty ? '' : ' — ${esc(wName)}'}</option>';
  }).join();

  return '''<!DOCTYPE html>
<html lang="${esc(info.language)}"${info.rightToLeft ? ' dir="rtl"' : ''}>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>${esc(info.title)} — Critical Web Edition</title>
<style>
  :root{--bg:#faf8f4;--fg:#1d1b18;--muted:#686258;--accent:#7a2e1d;--card:#fff;--border:#e2ddd3}
  *{box-sizing:border-box} body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.65 Georgia,serif}
  header{background:var(--card);border-bottom:1px solid var(--border);padding:14px 24px;position:sticky;top:0;z-index:10;display:flex;flex-wrap:wrap;gap:12px;align-items:center;justify-content:space-between}
  header h1{margin:0;font-size:1.15rem} .controls{display:flex;flex-wrap:wrap;gap:10px;align-items:center;font:13px system-ui,sans-serif}
  .controls label{display:inline-flex;gap:4px;align-items:center;cursor:pointer}
  .controls input[type=search],.controls select{padding:4px 8px;border:1px solid var(--border);border-radius:4px;background:var(--card);color:var(--fg)}
  main{display:grid;grid-template-columns:1fr 340px;max-width:1280px;margin:0 auto;gap:24px;padding:24px}
  @media(max-width:900px){main{grid-template-columns:1fr}}
  .passage{background:var(--card);border:1px solid var(--border);border-radius:6px;padding:14px 18px;margin-bottom:14px}
  .passage.selected{border-color:var(--accent);box-shadow:0 0 0 1px var(--accent)}
  .ref{font:600 12px system-ui,sans-serif;color:var(--accent);text-decoration:none;margin-inline-end:8px}
  .wit-view{margin-top:6px;padding:6px 10px;background:#f5efe4;border-inline-start:3px solid var(--accent);border-radius:3px;font-size:.95rem}
  .trans{margin-top:8px;padding-top:8px;border-top:1px dashed var(--border);color:var(--muted);font-size:.95rem}
  aside{position:sticky;top:72px;align-self:start;max-height:calc(100vh - 96px);overflow:auto;background:var(--card);border:1px solid var(--border);border-radius:6px;padding:16px;font:14px/1.5 system-ui,sans-serif}
  .badge{display:inline-block;padding:1px 6px;border-radius:3px;font-size:11px;font-weight:600;margin-inline-end:6px;background:#efeae0;color:#4a3d2a}
  .entry{padding:8px 0;border-bottom:1px solid var(--border)} .entry:last-child{border-bottom:none}
  .stemma{margin-top:14px;padding-top:12px;border-top:1px solid var(--border);font-size:12px;color:var(--muted)}
  .stemma svg{max-width:100%;height:auto;margin:6px 0;border:1px solid var(--border);border-radius:4px}
  footer{max-width:1280px;margin:0 auto;padding:16px 24px 36px;color:var(--muted);font:12px system-ui,sans-serif}
</style>
</head>
<body>
<header>
  <div><h1>${esc(info.title)}</h1>${info.author == null ? '' : '<small style="color:var(--muted)">${esc(info.author!)}</small>'}</div>
  <div class="controls">
    <input id="q" type="search" placeholder="Filter passages…">
    ${witnessList.isEmpty ? '' : '<select id="wit" aria-label="Witness view"><option value="">Critical text</option>$witOptions</select>'}
    ${hasEditionLayer ? '<label><input id="norm" type="checkbox"> Normalized</label>' : ''}
    <label><input type="checkbox" class="stream" value="criticus" checked> Criticus</label>
    <label><input type="checkbox" class="stream" value="fontium" checked> Fontium</label>
    <label><input type="checkbox" class="stream" value="testimoniorum" checked> Testimoniorum</label>
    <label><input type="checkbox" class="stream" value="commentary" checked> Commentary</label>
  </div>
</header>
<main>
  <section id="text"></section>
  <aside>
    <strong id="app-title">Apparatus</strong>
    <div id="app"></div>
    <div id="stemma" class="stemma"></div>
  </aside>
</main>
<footer>Published with CrispFolio · Licence: ${esc(info.licence.id)} · ${esc(info.attribution)}</footer>
<script>
const DATA = $payloadJson;
const textEl = document.getElementById('text');
const appEl = document.getElementById('app');
const appTitle = document.getElementById('app-title');
const qEl = document.getElementById('q');
const normEl = document.getElementById('norm');
const witEl = document.getElementById('wit');
let activeRef = location.hash ? decodeURIComponent(location.hash.slice(1)) : (DATA.passages[0]?.ref || '');
function escHtml(s){ return String(s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;'); }
function activeStreams(){ return new Set([...document.querySelectorAll('.stream:checked')].map(x=>x.value)); }
function renderApp(p){
  const streams = activeStreams();
  appTitle.textContent = p ? ('Apparatus · ' + p.ref) : 'Apparatus';
  const items = (p?.app || []).filter(e => streams.has(e.stream));
  appEl.innerHTML = items.length ? items.map(e =>
    '<div class="entry"><span class="badge">' + escHtml(e.stream) + '</span>' +
    (e.lemma ? '<strong>' + escHtml(e.lemma) + '</strong>] ' : '') + escHtml(e.body) + '</div>'
  ).join('') : '<p style="color:var(--muted)">No apparatus entries in selected streams.</p>';
}
function render(){
  const q = (qEl.value || '').trim().toLowerCase();
  const useNorm = normEl && normEl.checked;
  const wit = witEl ? witEl.value : '';
  textEl.innerHTML = '';
  let activeObj = null;
  for (const p of DATA.passages) {
    const txt = (useNorm && p.norm) ? p.norm : p.text;
    const witTxt = (wit && p.wits && p.wits[wit]) ? p.wits[wit] : '';
    const appText = (p.app || []).map(e => (e.lemma || '') + ' ' + (e.body || '')).join(' ').toLowerCase();
    if (q && !txt.toLowerCase().includes(q) && !witTxt.toLowerCase().includes(q) && !p.ref.toLowerCase().includes(q) && !appText.includes(q)) continue;
    if (p.ref === activeRef) activeObj = p;
    const div = document.createElement('article');
    div.className = 'passage' + (p.ref === activeRef ? ' selected' : '');
    div.id = p.ref;
    div.innerHTML = '<a class="ref" href="#' + encodeURIComponent(p.ref) + '">' + escHtml(p.ref) + '</a>' +
      '<span>' + escHtml(txt) + '</span>' +
      (witTxt ? '<div class="wit-view"><span class="badge">' + escHtml(wit) + '</span>' + escHtml(witTxt) + '</div>' : '') +
      (p.trans ? '<div class="trans">' + escHtml(p.trans) + '</div>' : '');
    div.onclick = () => { activeRef = p.ref; history.replaceState(null, '', '#' + encodeURIComponent(p.ref)); render(); };
    textEl.appendChild(div);
  }
  renderApp(activeObj || DATA.passages[0]);
}
if (DATA.stemma) {
  const s = DATA.stemma;
  document.getElementById('stemma').innerHTML =
    '<strong>Stemma (Midpoint-rooted NJ)</strong>' +
    (s.svg || '') +
    '<div>CI=' + s.ci + ' · RI=' + s.ri + ' · homoplastic sites: ' + s.homoplasticSites + '</div>' +
    '<div>Contamination splits: ' + s.incompatibleSplits + ' (reticulation ' + (s.reticulationRatio*100).toFixed(1) + '%)</div>' +
    '<details><summary>Newick</summary><code>' + escHtml(s.newick) + '</code></details>';
}
qEl.oninput = render;
if (normEl) normEl.onchange = render;
if (witEl) witEl.onchange = render;
document.querySelectorAll('.stream').forEach(el => el.onchange = render);
render();
</script>
</body>
</html>
''';
}

// ---------------------------------------------------------------------------
// Intertextual Citation & Reuse Network (BaseX / Gephi / Passim, DH-27)
// ---------------------------------------------------------------------------

/// One work or cited authority node in an [IntertextualGraph].
typedef IntertextualNode = ({
  String id,
  String label,
  String kind,
  int inDegree,
  int outDegree,
  int weightedIn,
  int weightedOut,
});

/// One directed weighted intertextual edge (`source` cites/reuses `target`).
typedef IntertextualEdge = ({
  String source,
  String target,
  String kind,
  int weight,
  List<String> sampleRefs,
});

/// Directed weighted intertextual citation network uniting explicit TEI
/// `<cit>`/`<bibl>`/`<ref>` tags, `fontes`/`testimonium` apparatus annotations,
/// and discovered [ReuseMatch] parallels (DH-27).
class IntertextualGraph {
  const IntertextualGraph({required this.nodes, required this.edges});

  final List<IntertextualNode> nodes;
  final List<IntertextualEdge> edges;

  /// Most-cited authority nodes ranked by weighted in-degree.
  List<IntertextualNode> topCited({int limit = 10}) {
    final sorted =
        [
          for (final n in nodes)
            if (n.weightedIn > 0) n,
        ]..sort((a, b) {
          final c = b.weightedIn.compareTo(a.weightedIn);
          return c != 0 ? c : a.id.compareTo(b.id);
        });
    return limit > 0 && sorted.length > limit ? sorted.sublist(0, limit) : sorted;
  }

  /// Most-citing works ranked by weighted out-degree.
  List<IntertextualNode> topCiting({int limit = 10}) {
    final sorted =
        [
          for (final n in nodes)
            if (n.weightedOut > 0) n,
        ]..sort((a, b) {
          final c = b.weightedOut.compareTo(a.weightedOut);
          return c != 0 ? c : a.id.compareTo(b.id);
        });
    return limit > 0 && sorted.length > limit ? sorted.sublist(0, limit) : sorted;
  }

  Map<String, Object?> toJson() => {
    'node_count': nodes.length,
    'edge_count': edges.length,
    'nodes': [
      for (final n in nodes)
        {
          'id': n.id,
          'label': n.label,
          'kind': n.kind,
          'in_degree': n.inDegree,
          'out_degree': n.outDegree,
          'weighted_in': n.weightedIn,
          'weighted_out': n.weightedOut,
        },
    ],
    'edges': [
      for (final e in edges)
        {
          'source': e.source,
          'target': e.target,
          'kind': e.kind,
          'weight': e.weight,
          'sample_refs': e.sampleRefs,
        },
    ],
    'top_cited': [
      for (final n in topCited()) {'id': n.id, 'label': n.label, 'citations': n.weightedIn},
    ],
  };

  /// Exports a Gephi / Cytoscape-compatible GraphML directed citation graph.
  String toGraphMl() {
    String esc(String s) => s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
    final out = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<graphml xmlns="http://graphml.graphdrawing.org/xmlns">')
      ..writeln('  <key id="n0" for="node" attr.name="label" attr.type="string"/>')
      ..writeln('  <key id="n1" for="node" attr.name="kind" attr.type="string"/>')
      ..writeln('  <key id="n2" for="node" attr.name="weighted_in" attr.type="int"/>')
      ..writeln('  <key id="e0" for="edge" attr.name="kind" attr.type="string"/>')
      ..writeln('  <key id="e1" for="edge" attr.name="weight" attr.type="int"/>')
      ..writeln('  <graph id="citation_network" edgedefault="directed">');
    for (final n in nodes) {
      out.writeln(
        '    <node id="${esc(n.id)}">'
        '<data key="n0">${esc(n.label)}</data>'
        '<data key="n1">${esc(n.kind)}</data>'
        '<data key="n2">${n.weightedIn}</data></node>',
      );
    }
    var eid = 0;
    for (final e in edges) {
      out.writeln(
        '    <edge id="e${++eid}" source="${esc(e.source)}" target="${esc(e.target)}">'
        '<data key="e0">${esc(e.kind)}</data>'
        '<data key="e1">${e.weight}</data></edge>',
      );
    }
    out
      ..writeln('  </graph>')
      ..writeln('</graphml>');
    return out.toString();
  }

  /// Exports a Graphviz DOT directed citation network.
  String toDot() {
    String esc(String s) => s.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
    final out = StringBuffer('digraph CitationNetwork {\n  rankdir=LR;\n');
    for (final n in nodes) {
      out.writeln('  "${esc(n.id)}" [label="${esc(n.label)}"];');
    }
    for (final e in edges) {
      out.writeln(
        '  "${esc(e.source)}" -> "${esc(e.target)}" '
        '[label="${esc(e.kind)} (${e.weight})", weight=${e.weight}];',
      );
    }
    out.writeln('}');
    return out.toString();
  }

  /// Exports an RFC-4180 CSV edge list (`source,target,kind,weight,sample_refs`).
  String toCsv() {
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final out = StringBuffer('source,target,kind,weight,sample_refs\n');
    for (final e in edges) {
      out.writeln(
        '${q(e.source)},${q(e.target)},${q(e.kind)},${e.weight},${q(e.sampleRefs.join('; '))}',
      );
    }
    return out.toString();
  }
}

/// Builds a directed [IntertextualGraph] across [packs] from:
/// 1. Explicit TEI `<cit>`, `<bibl>`, and `<ref>` markup (`StructureIndex`).
/// 2. Persisted `fontes` and `testimonium` apparatus annotations.
/// 3. Optional discovered [reuseMatches] (`targetId -> sourceId`).
IntertextualGraph buildCitationGraph(List<Pack> packs, {List<ReuseMatch> reuseMatches = const []}) {
  final nodeLabel = <String, String>{};
  final nodeKind = <String, String>{};
  final edgeWeight = <(String, String, String), int>{};
  final edgeRefs = <(String, String, String), List<String>>{};

  void ensureNode(String id, {String? label, String kind = 'authority'}) {
    nodeLabel.putIfAbsent(id, () => (label != null && label.isNotEmpty) ? label : id);
    if (kind == 'pack') {
      nodeKind[id] = 'pack';
    } else {
      nodeKind.putIfAbsent(id, () => kind);
    }
  }

  void addEdge(String source, String target, String kind, {String? ref}) {
    final s = source.trim();
    final t = target.trim();
    if (s.isEmpty || t.isEmpty || s == t) return;
    ensureNode(s);
    ensureNode(t);
    final key = (s, t, kind);
    edgeWeight[key] = (edgeWeight[key] ?? 0) + 1;
    if (ref != null && ref.isNotEmpty) {
      final list = edgeRefs[key] ??= <String>[];
      if (list.length < 5 && !list.contains(ref)) list.add(ref);
    }
  }

  for (final pack in packs) {
    final pid = pack.info.id;
    ensureNode(pid, label: pack.info.title, kind: 'pack');

    // 1. Explicit TEI citations (<bibl>, <ref>, <cit>).
    final struct = StructureIndex.of(pack);
    final seenCitationSpans = <(int, int, String)>{};
    for (final tag in const ['bibl', 'ref', 'cit']) {
      for (final span in struct.byTag(tag)) {
        final attrTarget =
            span['corresp'] ?? span['target'] ?? span['source'] ?? span['ref'] ?? span['key'];
        var target = attrTarget?.trim() ?? '';
        if (target.isEmpty && tag == 'bibl') {
          target = span.textIn(pack).trim();
        }
        if (target.isEmpty) continue;
        if (target.startsWith('#')) target = target.substring(1);
        final pIdx = pack.tokenCount == 0
            ? 0
            : pack.passageOf(span.start < pack.tokenCount ? span.start : pack.tokenCount - 1);
        final ref = pIdx < pack.passageCount ? pack.refs[pIdx] : '';
        if (seenCitationSpans.add((span.start, span.end, target))) {
          addEdge(pid, target, 'tei-cit', ref: ref);
        }
      }
    }

    // 2. Persisted fontes / testimonium annotations.
    for (final a in pack.annotations) {
      if (a.type == 'fontes') {
        final src = a.data['source']?.trim() ?? '';
        final sRef = a.data['source_ref']?.trim() ?? '';
        if (src.isNotEmpty) {
          addEdge(pid, src, 'fontes', ref: sRef);
        }
      } else if (a.type == 'testimonium') {
        final wit = a.data['witness']?.trim() ?? '';
        final sRef = a.data['source_ref']?.trim() ?? '';
        if (wit.isNotEmpty) {
          addEdge(wit, pid, 'testimonium', ref: sRef);
        }
      }
    }
  }

  // 3. Optional ReuseMatch links (target text reuses/cites source text).
  for (final m in reuseMatches) {
    addEdge(m.targetId, m.sourceId, 'reuse', ref: '${m.targetRef} -> ${m.sourceRef}');
  }

  final inDeg = <String, int>{};
  final outDeg = <String, int>{};
  final wIn = <String, int>{};
  final wOut = <String, int>{};

  final edges = <IntertextualEdge>[];
  edgeWeight.forEach((key, w) {
    final (s, t, k) = key;
    outDeg[s] = (outDeg[s] ?? 0) + 1;
    inDeg[t] = (inDeg[t] ?? 0) + 1;
    wOut[s] = (wOut[s] ?? 0) + w;
    wIn[t] = (wIn[t] ?? 0) + w;
    edges.add((source: s, target: t, kind: k, weight: w, sampleRefs: edgeRefs[key] ?? const []));
  });
  edges.sort((a, b) {
    final c = b.weight.compareTo(a.weight);
    return c != 0 ? c : a.source.compareTo(b.source);
  });

  final nodes =
      <IntertextualNode>[
        for (final id in nodeLabel.keys)
          (
            id: id,
            label: nodeLabel[id]!,
            kind: nodeKind[id] ?? 'authority',
            inDegree: inDeg[id] ?? 0,
            outDegree: outDeg[id] ?? 0,
            weightedIn: wIn[id] ?? 0,
            weightedOut: wOut[id] ?? 0,
          ),
      ]..sort((a, b) {
        final c = b.weightedIn.compareTo(a.weightedIn);
        return c != 0 ? c : a.id.compareTo(b.id);
      });

  return IntertextualGraph(nodes: nodes, edges: edges);
}
