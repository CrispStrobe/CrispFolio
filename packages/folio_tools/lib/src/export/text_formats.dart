part of '../export.dart';

String _plain(List<Pack> texts, List<_Row> rows, List<String> credits) => [
  for (final r in rows) ...[
    [
      if (r.words.isEmpty)
        _text(r)
      else ...[
        // Words in columns are hard to find a place in.
        _shown(r, texts.first.info),
        ...wordColumns(r.words, rightToLeft: texts.first.info.rightToLeft, width: 88),
      ],
      ...r.others,
    ].where((t) => t.isNotEmpty || r.words.isNotEmpty).join('\n'),
    '',
  ],
  '* * *',
  '',
  ...credits,
  '',
].join('\n');

final _mdUnsafe = RegExp(r'[\\*_`\[\]]');

String _markdown(List<Pack> texts, List<_Row> rows, List<String> credits) {
  final notes = <String>[], out = <String>[];
  String safe(String s) => s.replaceAllMapped(_mdUnsafe, (m) => '\\${m[0]}');
  final info = texts.first.info;
  out.addAll(['---', 'title: ${_yaml(info.title)}']);
  if (info.author != null) out.add('author: ${_yaml(info.author!)}');
  out.addAll([
    'language: ${_yaml(info.language)}',
    'licence: ${_yaml(info.licence.id)}',
    '---',
    '',
  ]);
  for (final r in rows) {
    final text = [
      for (final p in r.pieces) ...[
        safe(p.text),
        if (p.note case final note?) '[^${(notes..add(note)).length}]',
      ],
    ].join().trim();
    if (r.words.isNotEmpty) {
      final lines = wordColumns(r.words, rightToLeft: info.rightToLeft, width: 88);
      out.addAll(['**${_shown(r, info)}**', '', '```text', ...lines, '```', '']);
    } else if (text.isNotEmpty) {
      out.addAll(['${r.head ? '## ' : ''}$text', '']);
    }
    for (final o in r.others) {
      if (o.isNotEmpty) out.addAll(['> ${safe(o)}', '']);
    }
  }
  for (final (i, n) in notes.indexed) {
    out.addAll(['[^${i + 1}]: ${safe(n)}', '']);
  }
  out.addAll([
    '---',
    '',
    for (final c in credits) ...[safe(c), ''],
  ]);
  return out.join('\n');
}

String _html(
  List<Pack> texts,
  List<_Row> rows,
  List<String> credits,
  ExportLayout layout, {
  bool reverse = false,
}) {
  final info = texts.first.info, notes = <String>[];
  String cell(String tag, PackInfo i, String content, {String more = ''}) =>
      '<$tag lang="${_attribute(i.language)}"${i.rightToLeft ? ' dir="rtl"' : ''}$more>'
      '$content</$tag>';
  final out = StringBuffer(
    '<!DOCTYPE html>\n<html lang="${_attribute(info.language)}"><head><meta charset="utf-8">'
    '<title>${_x(info.title)}</title>'
    '${info.author == null ? '' : '<meta name="author" content="${_attribute(info.author!)}">'}'
    '<style>body{max-width:${texts.length > 1 ? 70 : 40}em;margin:2em auto;padding:0 1em;'
    'font:1.05em/1.6 Georgia,serif}td{vertical-align:top;padding:.3em .8em}td:first-child,small'
    '{color:#666;font-size:.8em}.pair{margin:0 0 1em}.pair p{margin:0}.pair .t,.w small'
    '{color:#555}.w{display:inline-block;vertical-align:top;margin:0 .7em .6em 0;line-height:1.35;text-align:left}[dir=rtl] .w{text-align:right}'
    '.w span,.w small{display:block}</style></head><body>\n<h1>${_x(info.title)}</h1>\n',
  );
  final numbers = _numbers(rows, info);
  final several = texts.length > 1, byWord = layout == ExportLayout.words;
  final table = several && layout == ExportLayout.columns;
  if (table) out.write('<table>\n');
  for (final (i, r) in rows.indexed) {
    final text = [
      for (final p in r.pieces) ...[
        _x(p.text),
        if (p.note case final note?)
          '<sup><a href="#n${(notes..add(note)).length}">${notes.length}</a></sup>',
      ],
    ].join().trim();
    final others = [
      for (final (k, o) in r.others.indexed)
        if (table || o.isNotEmpty)
          cell(table ? 'td' : 'p', texts[k + 1].info, _x(o), more: table ? '' : ' class="t"'),
    ].join();
    if (table) {
      out.write('<tr><td>${_x(numbers[i])}</td>${cell('td', info, text)}$others</tr>\n');
    } else if (several || byWord) {
      final number = numbers[i].isEmpty ? '' : '<small>${_x(numbers[i])}</small>';
      final words = [
        for (final w in r.words)
          '<div class="w"><span>${_x(w.first)}</span>'
              '${[for (final (k, below) in w.indexed)
                if (k > 0 && below.isNotEmpty) reverse && k == 1 ? cell('span', texts[1].info, _x(below)) : '<small dir="auto">${_x(below)}</small>'].join()}</div>',
      ].join();
      out.write(
        '<div class="pair">$number'
        '${words.isNotEmpty
            ? cell('div', info, words)
            : text.isEmpty
            ? ''
            : cell(r.head ? 'h2' : 'p', info, text)}$others</div>\n',
      );
    } else {
      out.write('${cell(r.head ? 'h2' : 'p', info, text)}\n');
    }
  }
  if (table) out.write('</table>\n');
  if (notes.isNotEmpty) {
    out.write('<ol>\n');
    for (final (i, n) in notes.indexed) {
      out.write('<li id="n${i + 1}">${_x(n)}</li>\n');
    }
    out.write('</ol>\n');
  }
  out.write('<footer>\n');
  for (final c in credits) {
    out.write('<p><small>${_x(c)}</small></p>\n');
  }
  out.write('</footer>\n</body></html>\n');
  return out.toString();
}

/// Names of columns: the languages, or the ids where two are alike.
List<String> _columns(List<Pack> texts) {
  final languages = [for (final t in texts) t.info.language];
  return languages.toSet().length == languages.length
      ? languages
      : [for (final t in texts) t.info.id];
}

final _yamlUnsafe = RegExp(r'''(^[\s\-?:,\[\]{}#&*!|>'"%@`]|[\s:]$|:\s|\s#|[\n\r\t"'\\])''');

/// Formats [s] as a safe YAML scalar, quoting it when it contains indicators or
/// control characters.
String _yaml(String s) => s.isEmpty || _yamlUnsafe.hasMatch(s) ? jsonEncode(s) : s;

final _csvFormula = RegExp(r'^[=+\-@\t\r]');
final _csvQuote = RegExp('[",\n;]');

String _csv(List<Pack> texts, List<_Row> rows, Map<String, String> structure) {
  String cell(String s) {
    // A spreadsheet would take these for a formula.
    final safe = _csvFormula.hasMatch(s) ? ' $s' : s;
    return _csvQuote.hasMatch(safe) ? '"${safe.replaceAll('"', '""')}"' : safe;
  }

  return [
    ['ref', ..._columns(texts), 'note', if (structure.isNotEmpty) 'alignment'].join(','),
    for (final r in rows)
      [
        r.ref,
        _text(r),
        ...r.others,
        [for (final p in r.pieces) ?p.note].join(' | '),
        if (structure.isNotEmpty) jsonEncode(structure),
      ].map(cell).join(','),
    '',
  ].join('\r\n');
}

String _jsonl(List<Pack> texts, List<_Row> rows, Map<String, String> structure) {
  final names = _columns(texts);
  return [
    for (final r in rows)
      jsonEncode({
        'ref': r.ref,
        names.first: _text(r),
        for (final (i, o) in r.others.indexed) names[i + 1]: o,
        if (structure.isNotEmpty) 'alignment': structure,
        if (r.pieces.any((p) => p.note != null))
          'note': [for (final p in r.pieces) ?p.note].join(' | '),
      }),
    '',
  ].join('\n');
}

String _tmx(List<Pack> texts, List<_Row> rows, List<String> credits) {
  if (texts.length < 2) throw UserError('A translation memory needs a translation beside the text');
  // Sentences of one passage are told apart.
  final count = <String, int>{};
  final ids = [
    for (final r in rows)
      switch (count[r.ref] = (count[r.ref] ?? 0) + 1) {
        1 => r.ref,
        final n => '${r.ref}-$n',
      },
  ];
  String segment(PackInfo i, String text) =>
      text.isEmpty ? '' : '<tuv xml:lang="${_attribute(i.language)}"><seg>${_x(text)}</seg></tuv>';
  return [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<tmx version="1.4"><header creationtool="CrispFolio" creationtoolversion="1" '
        'segtype="paragraph" o-tmf="folio" adminlang="en" datatype="plaintext" '
        'srclang="${_attribute(texts.first.info.language)}">',
    for (final c in credits) '<note>${_x(c)}</note>',
    '</header><body>',
    for (final (i, r) in rows.indexed)
      if (_text(r).isNotEmpty && r.others.any((o) => o.isNotEmpty))
        '<tu tuid="${_attribute(ids[i])}">${segment(texts.first.info, _text(r))}'
            '${[for (final (i, o) in r.others.indexed) segment(texts[i + 1].info, o)].join()}</tu>',
    '</body></tmx>',
    '',
  ].join('\n');
}
