import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show FilledDocx, exportTextFabric, fillDocx;
import 'package:xml/xml.dart';

import 'columns.dart';
import 'library.dart';
import 'marks.dart';

part 'export/docx.dart';
part 'export/ocr.dart';
part 'export/tei.dart';
part 'export/tei_apparatus.dart';
part 'export/tei_validate.dart';
part 'export/text_formats.dart';

/// Formats a text can be written in, with their names and file endings.
const exportFormats = {
  'docx': ('Word document', 'docx'),
  'html': ('Web page', 'html'),
  'markdown': ('Markdown', 'md'),
  'text': ('Plain text', 'txt'),
  'csv': ('Table (CSV)', 'csv'),
  'jsonl': ('JSON lines', 'jsonl'),
  'tmx': ('Translation memory (TMX)', 'tmx'),
  'tei': ('TEI XML (dictionaries: TEI Lex-0)', 'xml'),
  'tei-ms': ('TEI XML (diplomatic manuscript)', 'xml'),
  'tei-ling': ('TEI XML (linguistic <w> annotations)', 'xml'),
  'conllu': ('Universal Dependencies (CoNLL-U)', 'conllu'),
  'typst': ('Typst critical edition (PDF source)', 'typ'),
  'reledmac': ('LaTeX reledmac critical edition', 'tex'),
  'web-edition': ('Standalone interactive web edition (HTML)', 'html'),
  'tf': ('Text-Fabric corpus (.tf ZIP archive)', 'zip'),
};

/// A stretch of text, and the note that stands after it.
typedef _Piece = ({String text, String? note});

/// How translations stand in documents.
enum ExportLayout {
  columns('Side by side'),
  lines('Line by line'),
  words('Word by word');

  const ExportLayout(this.title);

  final String title;
}

/// A passage, or a sentence of it, with its counterparts in the other texts.
/// [words] are given for the layout word by word: text, transliteration, gloss
/// and translation of each. Below a translation stand the words of the original,
/// and what [OriginalLine] says of them.
typedef _Row = ({
  String ref,
  bool head,
  List<_Piece> pieces,
  List<String> others,
  List<List<String>> words,
});

/// Identifies companions in [beside] whose alignment to [pack] is estimated
/// rather than verified exact passage correspondence (ARI-07).
Map<String, String> estimatedAlignments(Pack pack, List<Pack> beside) => {
  for (final other in beside)
    if (registeredEditorialAlignment(pack, other) != null)
      other.info.id: 'chapter-estimate'
    else if (FacingColumns.of(pack, other) != null)
      other.info.id: 'facing-column-estimate'
    else if (LineGroups.of(pack, other) != null && !dividedAlike(pack, other))
      other.info.id: 'line-group-estimate',
};

bool _hasEstimatedRowMarker(Pack pack, int passage) => pack.annotationsOf(passage).any((a) {
  if (a.type != 'alignment' && a.type != 'editorial-alignment') return false;
  final status = (a.data['status'] ?? a.data['method'] ?? '').toLowerCase();
  final verified = (a.data['verified'] ?? '').toLowerCase();
  return verified == 'false' ||
      status == 'estimated' ||
      status == 'chapter-estimate' ||
      status == 'projected' ||
      status == 'candidate';
});

/// Writes [passages] of [pack], or all, together with their counterparts in
/// the texts [beside]. Editions, licences and credits always go with them.
///
/// With one text beside it, rows can be [sentences] that belong together
/// instead of whole passages. [layout] is for documents to read or print. With
/// [marks], the words of [pack] have the points or accents that were added.
/// When [caseEndings] is false on an Arabic text, final case and mood vowels
/// are left out.
///
/// Word by word, a translation can have its original beside it. Then [original]
/// says what stands below each word of that.
///
/// When [format] is `'tmx'`, estimated alignments are refused by default so
/// estimated rows never enter verified translation memory units. Passing
/// [excludeEstimated] as `true` drops estimated companions and estimated rows
/// while keeping verified translation units.
Uint8List exportText(
  Pack pack,
  String format, {
  List<Pack> beside = const [],
  Iterable<int>? passages,
  ExportLayout layout = ExportLayout.columns,
  bool sentences = false,
  bool marks = false,
  bool caseEndings = true,
  bool edition = false,
  bool excludeEstimated = false,
  Set<OriginalLine> original = const {...OriginalLine.values},
}) {
  final structure = {
    for (final other in beside)
      if (registeredEditorialAlignment(pack, other) != null) other.info.id: 'chapter-estimate',
  };
  final estimated = estimatedAlignments(pack, beside);
  // A translation memory must never assert verified units for estimated cuts or rows.
  if (format == 'tmx') {
    if (estimated.isNotEmpty) {
      if (!excludeEstimated) {
        throw UserError(
          'Export estimated chapter comparisons as documents, TEI, CSV or JSONL, or export each edition separately.',
        );
      }
      beside = [
        for (final other in beside)
          if (!estimated.containsKey(other.info.id)) other,
      ];
      if (beside.isEmpty) {
        throw UserError(
          'No verified translation companions remain after excluding estimated alignments.',
        );
      }
    }
    final requested = passages ?? Iterable<int>.generate(pack.passageCount);
    passages = [
      for (final p in requested)
        if (!_hasEstimatedRowMarker(pack, p)) p,
    ];
  }
  if (structure.isNotEmpty && format == 'tei') {
    return utf8.encode(
      _comparisonTei(
        [pack, ...beside],
        passages ?? Iterable<int>.generate(pack.passageCount),
        marks: marks,
        caseEndings: caseEndings,
        edition: edition && pack.layerNames.contains(editionLayer),
      ),
    );
  }
  final document = const {'docx', 'html', 'markdown', 'text'}.contains(format);
  final byWord = document && layout == ExportLayout.words;
  final one = beside.length == 1 ? beside.single : null;
  // TEI says where a passage is, not where a sentence is.
  final divided = sentences && one != null && format != 'tei';
  final linkedOne = one != null && linked(pack, one) ? one : null;
  final useEdition = edition && pack.layerNames.contains(editionLayer);

  // The original below each word of its translation.
  final reverse = byWord && linkedOne != null && rendersWordsOf(pack, linkedOne);
  final codes = <String, String>{};
  List<List<String>> originalsIn(int p, List<InterlinearUnit> units) {
    final words = OriginalWords(pack, p, linkedOne!);
    if (original.contains(OriginalLine.grammar)) codes.addAll(words.grammar);
    return [
      for (final u in units)
        [
          stretchText(pack, (from: u.from, to: u.to)),
          '${words.text(u, caseEndings: caseEndings)}${u.sure ? '' : ' ?'}',
          for (final l in OriginalLine.values)
            original.contains(l) ? words.line(u, l, caseEndings: caseEndings) : '',
        ],
    ];
  }

  List<List<String>> wordsIn(int p, List<InterlinearUnit> units) => [
    if (reverse)
      ...originalsIn(p, units)
    else
      for (final u in units)
        [
          useEdition
              ? [
                  for (var t = u.from; t < u.to; t++)
                    '${_exportWord(pack, t, marks: marks, caseEndings: caseEndings, edition: true)}'
                        '${pack.layer('after')!.value(t)}',
                ].join().trim()
              : marks || (!caseEndings && hasCaseEndings(pack.info.language))
              ? markedText(pack, u.from, u.to, marks: marks, caseEndings: caseEndings).trim()
              : stretchText(pack, (from: u.from, to: u.to)),
          u.transliteration(pack, marks: marks, caseEndings: caseEndings) ?? '',
          (u.gloss(pack) ?? '').replaceAll('.', ' '),
          if (linkedOne != null) u.translationText(linkedOne, caseEndings: caseEndings) else '',
        ],
  ];
  _Row besideOnly(int q) => (
    ref: one!.refs[q],
    head: false,
    pieces: const [],
    others: [stretchText(one, (from: one.start(q), to: one.end(q)), caseEndings: caseEndings)],
    words: const [],
  );
  Iterable<_Row> rowsOf(int p) sync* {
    final titles = [
      _title(pack, p),
      for (final other in beside)
        beginningBeside(
          pack,
          p,
          other,
        ).map((q) => _title(other, q)).where((t) => t.isNotEmpty).join(' '),
    ];
    if (document && beside.isNotEmpty && titles.any((t) => t.isNotEmpty)) {
      yield (
        ref: '',
        head: true,
        pieces: [(text: titles.first, note: null)],
        others: titles.sublist(1),
        words: const [],
      );
    }
    final only = document && one != null ? onlyBeside(pack, p, one) : null;
    yield* (only?.before ?? const []).map(besideOnly);
    final head = pack
        .annotationsOf(p)
        .any((a) => a.type == 'head' && a.end == pack.end(p) && a.end > a.start);
    final units = byWord ? interlinear(pack, p, linkedOne) : const <InterlinearUnit>[];
    if (divided) {
      for (final l in alignedLines(pack, p, one)) {
        final s = l.source;
        yield (
          ref: pack.refs[p],
          head: head,
          pieces: s == null
              ? const []
              : _pieces(pack, p, s, marks: marks, caseEndings: caseEndings, edition: useEdition),
          others: [
            [for (final o in l.other) stretchText(one, o, caseEndings: caseEndings)].join(' '),
          ],
          words: s == null ? const [] : wordsIn(p, unitsOf(units, s)),
        );
      }
    } else {
      yield (
        ref: pack.refs[p],
        head: head,
        pieces: _pieces(
          pack,
          p,
          (from: pack.start(p), to: pack.end(p)),
          marks: marks,
          caseEndings: caseEndings,
          edition: useEdition,
        ),
        others: [
          for (final other in beside)
            partBeside(
              pack,
              p,
              other,
            ).map((s) => stretchText(other, s, caseEndings: caseEndings)).join(' ').trim(),
        ],
        words: wordsIn(p, units),
      );
    }
    yield* (only?.after ?? const []).map(besideOnly);
  }

  final rows = [
    for (final p in passages ?? Iterable<int>.generate(pack.passageCount))
      if (pack.end(p) > pack.start(p) || pack.lead(p).trim().isNotEmpty) ...rowsOf(p),
  ];
  final texts = [pack, ...beside];
  final credits = [
    if (codes.isNotEmpty)
      'Grammar: ${[for (final c in codes.keys.toList()..sort()) '$c = ${codes[c]}'].join('; ')}',
    ..._credits(texts, marks: marks, edition: useEdition),
  ];
  if (format == 'tei' && pack.info.references == 'lexicon') {
    return utf8.encode(_lex0(pack, passages ?? Iterable<int>.generate(pack.passageCount)));
  }
  return switch (format) {
    'docx' => _docx(texts, rows, credits, layout, reverse: reverse),
    'html' => utf8.encode(_html(texts, rows, credits, layout, reverse: reverse)),
    'markdown' => utf8.encode(_markdown(texts, rows, credits)),
    'text' => utf8.encode(_plain(texts, rows, credits)),
    // Spreadsheets need the mark at the beginning to see that it is UTF-8.
    'csv' => utf8.encode('\uFEFF${_csv(texts, rows, structure)}'),
    'jsonl' => utf8.encode(_jsonl(texts, rows, structure)),
    'tmx' => utf8.encode(_tmx(texts, rows, credits)),
    'tei' => utf8.encode(
      _tei(
        texts,
        rows,
        credits,
        passages: [
          for (final p in passages ?? Iterable<int>.generate(pack.passageCount))
            if (pack.end(p) > pack.start(p) || pack.lead(p).trim().isNotEmpty) p,
        ],
        marks: marks,
        caseEndings: caseEndings,
        edition: useEdition,
      ),
    ),
    'tei-ms' => utf8.encode(exportManuscriptTei(pack, passages: passages)),
    'tei-ling' => utf8.encode(exportTeiLing(pack, passages: passages)),
    'conllu' => utf8.encode(exportConllu(pack, passages: passages)),
    'typst' => utf8.encode(exportTypstCritical(CriticalEdition.fromPack(pack), passages: passages)),
    'reledmac' => utf8.encode(
      exportReledmacCritical(CriticalEdition.fromPack(pack), passages: passages),
    ),
    'web-edition' => utf8.encode(
      exportWebEdition(
        CriticalEdition.fromPack(pack),
        translation: beside.firstOrNull,
        passages: passages,
      ),
    ),
    'tf' => _exportTfZip(pack),
    _ => throw UserError('Unknown format "$format". There are ${exportFormats.keys.join(', ')}'),
  };
}

Uint8List _exportTfZip(Pack pack) {
  final files = exportTextFabric(pack);
  final archive = Archive();
  final names = files.keys.toList()..sort();
  for (final name in names) {
    final bytes = utf8.encode(files[name]!);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// Writes [translation] into the Word document that [pack] was imported from,
/// and keeps its layout. Credits go to its end.
FilledDocx exportInto(Uint8List original, Pack pack, Pack translation) =>
    fillDocx(original, pack, translation, credits: _credits([pack, translation]));

/// A heading that an edition prints above a passage.
String _title(Pack pack, int passage) => [
  for (final a in pack.annotationsOf(passage))
    if (a.type == 'head' && a.end == a.start) a.data['text'] ?? '',
].join(' ');

String _exportWord(
  Pack pack,
  int token, {
  required bool marks,
  required bool caseEndings,
  required bool edition,
}) {
  if (edition) {
    final ed = pack.layer(editionLayer)?.value(token);
    if (ed != null && ed.isNotEmpty) {
      return !caseEndings && hasCaseEndings(pack.info.language) ? withoutArabicCaseEndings(ed) : ed;
    }
  }
  return shownWord(pack, token, marks: marks, caseEndings: caseEndings);
}

final _pieceSpace = RegExp(r'\s');

/// The words of [part] of a passage, divided at its notes.
List<_Piece> _pieces(
  Pack pack,
  int passage,
  Stretch part, {
  required bool marks,
  required bool caseEndings,
  required bool edition,
}) {
  final start = pack.start(passage), end = pack.end(passage);
  Map<int, List<String>>? notesByToken;
  if (start < end && part.from < part.to) {
    for (final a in pack.annotationsOf(passage)) {
      if (a.type == 'note') {
        final text = a.data['text'] ?? '';
        if (text.isNotEmpty) {
          final target = a.end > a.start ? a.end : a.start.clamp(start + 1, end);
          ((notesByToken ??= <int, List<String>>{})[target] ??= <String>[]).add(text);
        }
      }
    }
  }
  final out = <_Piece>[];
  final after = pack.layer('after')!;
  final buffer = StringBuffer(
    part.from == start ? pack.lead(passage) : leadBefore(pack, part.from),
  );
  for (var t = part.from; t < part.to; t++) {
    buffer.write(_exportWord(pack, t, marks: marks, caseEndings: caseEndings, edition: edition));
    final here = notesByToken?[t + 1];
    final whole = after.value(t);
    final gap = t + 1 == part.to && part.to < end ? closing(whole) : whole;
    if (here == null) {
      buffer.write(gap);
      continue;
    }
    // The sign of a note stands after the punctuation.
    final space = gap.indexOf(_pieceSpace);
    buffer.write(space < 0 ? gap : gap.substring(0, space));
    out.add((text: buffer.toString(), note: here.join(' ')));
    buffer
      ..clear()
      ..write(space < 0 ? '' : gap.substring(space));
  }
  out.add((text: buffer.toString().trimRight(), note: null));
  return out;
}

String _text(_Row r) => r.pieces.map((p) => p.text).join().trim();

/// Titles, editions, licences and credits.
/// With [marks], also who added the marks of the first text. With [edition],
/// also how the edition layer was derived.
List<String> _credits(List<Pack> texts, {bool marks = false, bool edition = false}) => [
  for (final other in texts.skip(1))
    if (registeredEditorialAlignment(texts.first, other) != null)
      '${other.info.id}: shared book and chapter, estimated position within the chapter; not a verified sentence or word alignment.',
  for (final (i, t) in texts.indexed) ...[
    [
      '${t.info.title}${t.info.author == null ? '' : ', ${t.info.author}'}',
      ?t.info.edition,
      t.info.attribution,
      if (t.info.licence.id != 'LicenseRef-Unknown') 'Licence: ${t.info.licence.name}',
    ].join('. '),
    if (i > 0)
      ...t.info.notes
    else ...[
      if (marks) ...marksNotes(t.info),
      if (edition) ...t.info.notes.where((n) => n.startsWith('Edition layer expanded')),
    ],
  ],
];

String _shown(_Row r, PackInfo info) => r.ref.isEmpty ? '' : displayRef(r.ref, info.references);

/// References, each only where it begins.
List<String> _numbers(List<_Row> rows, PackInfo info) => [
  for (final (i, r) in rows.indexed) i > 0 && rows[i - 1].ref == r.ref ? '' : _shown(r, info),
];

const _escape = HtmlEscape(HtmlEscapeMode.element);
String _x(String s) => _escape.convert(s);
String _attribute(String s) => const HtmlEscape(HtmlEscapeMode.attribute).convert(s);
