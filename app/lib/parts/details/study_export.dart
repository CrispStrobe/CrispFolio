part of '../details.dart';

String? _readingKind(Object? kind) => switch (kind) {
  'meaning' => tr('Variant reading'),
  'spelling' => tr('Spelling variant'),
  'additional' => tr('Additional word'),
  'orthographic' => tr('Spelling variant'),
  'defective' => tr('Slip of the pen'),
  'correction' => tr('Correction'),
  'transposition' => tr('Words in another order'),
  damaged => tr('Mended damage'),
  NoReading.missing => tr('Lost or illegible'),
  NoReading.unclear => tr('Uncertain which reading'),
  _ => null,
};

String _readingDetails(Json data) => [
  if (data['shown'] != null) tr('Reading in the text'),
  ?_readingKind(data['kind']),
  for (final entry in data.entries)
    if (entry.key != 'shown' && entry.key != 'kind' && !placementKeys.contains(entry.key))
      entry.key == 'text' && entry.value == '' ? tr('left out') : entry.value,
].join(' · ');

/// A study contains the selected text and its cited sources. Personal marks
/// are kept outside the document, even when visible in the study pane.
String studyMarkdown({
  required Detail detail,
  required List<PackInfo> packs,
  required String heading,
  required String quotation,
  required List<Json> editions,
  required List<Json> notes,
  required List<CrossReferencePlace> links,
  bool includeWords = false,
}) {
  final pack = detail.pack;
  final byId = {for (final p in packs) p.id: p};
  PackInfo info(Json j) => byId[j['id']]!;
  final start = pack.refs[detail.passage], end = pack.refs[detail.lastPassage];
  final rangeRef = detail.isRange ? '$start-$end' : start;
  final sources = <String, PackInfo>{
    pack.info.id: pack.info,
    for (final e in [...editions, ...notes]) info(e).id: info(e),
    for (final i in links.map((link) => link.info).nonNulls) i.id: i,
    if (links.isNotEmpty)
      for (final i in packs)
        if (i.references == crossReferences) i.id: i,
  };
  final words = StringBuffer();
  void excerpt(PackInfo i, String ref, String text) {
    words.writeln('## ${i.title} · ${i.id} · $ref\n');
    for (final line in text.split('\n')) {
      words.writeln('> $line');
    }
    words.writeln();
  }

  void readings(PackInfo source, Iterable<Json> entries) {
    for (final row in entries) {
      final data = row['data'] as Map<String, Object?>;
      final credit = row['kind'] == 'note' ? noteSourceOf(source.id) : null;
      words.writeln(
        '> ${row['ref']} · ${credit ?? row['kind']} · ${_readingDetails(data).replaceAll('\n', '\n> ')}\n',
      );
    }
  }

  words.writeln('# $heading\n');
  excerpt(pack.info, rangeRef, quotation);
  if (includeWords) _wordTable(words, detail);
  readings(pack.info, [
    for (var p = detail.passage; p <= detail.lastPassage; p++)
      for (final a in pack.annotationsOf(p))
        if (a.type == 'reading' || a.type == 'note')
          {'ref': pack.refs[p], 'kind': a.type, 'data': a.data},
  ]);
  for (final e in editions) {
    excerpt(info(e), (e['refs'] as List).join(', '), e['text'] as String);
    readings(info(e), (e['apparatus'] as List? ?? const []).cast<Json>());
  }
  if (notes.isNotEmpty) words.writeln("# ${tr('Study notes')}\n");
  for (final n in notes) {
    excerpt(info(n), n['ref'] as String, n['text'] as String);
  }
  if (links.isNotEmpty) words.writeln("# ${tr('Cross-references')}\n");
  for (final link in links) {
    if (link.info case final i?) {
      excerpt(i, '${link.name} · ${link.ref}', link.text);
    } else {
      words.writeln('- ${link.name}\n');
    }
  }
  words.writeln("# ${tr('Sources and licences')}\n");
  for (final i in sources.values) {
    words.writeln(
      '- ${[i.id, i.title, ?i.edition, ?i.revision, ?i.numbering, i.licence.id, i.attribution, i.source].where((s) => s.isNotEmpty).join(' · ')}',
    );
    if (i.edition == quranMorphologyEdition) {
      for (final notice in i.notes) {
        for (final line in const LineSplitter().convert(notice)) {
          words.writeln('> $line');
        }
        words.writeln();
      }
    }
  }
  return words.toString();
}

/// Keep the layer names used in queries. A row is a source token, which
/// can be a prefix or an unwritten suffix of a longer word.
void _wordTable(StringBuffer out, Detail detail) {
  final pack = detail.pack;
  final fields = [
    for (final key in const [
      'text',
      'lemma',
      'root',
      'strong',
      'pos',
      'morph',
      'gloss',
      'segment',
      'tag',
      'analysis',
      'guess',
    ])
      if (pack.layer(key) != null) key,
  ];
  String cell(String value) {
    if (value.isEmpty) return '';
    final cleaned = value.replaceAll(RegExp(r'[\r\n]+'), ' ').replaceAll('|', r'\|');
    var ticks = '`';
    while (cleaned.contains(ticks)) {
      ticks += '`';
    }
    return '$ticks $cleaned $ticks';
  }

  void row(List<String> cells) => out.writeln('| ${cells.join(' | ')} |');
  out.writeln("## ${tr('Words')}\n");
  if (isGuessed(pack.info) || fields.contains('guess')) {
    out.writeln("${tr('Found by a program, not checked')}\n");
  }
  row(['#', ...fields]);
  row(List.filled(fields.length + 1, '---'));
  for (var p = detail.passage; p <= detail.lastPassage; p++) {
    final start = pack.start(p);
    for (var t = start; t < pack.end(p); t++) {
      final token = pack.token(t);
      row([
        cell(token['location'] ?? '${pack.refs[p]} · ${t - start + 1}'),
        for (final field in fields)
          cell(field == 'text' && token[field] == '' ? '∅' : token[field] ?? ''),
      ]);
    }
  }
  out.writeln();
}
