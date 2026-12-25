part of '../export.dart';

List<String> _teiHead(List<Pack> texts, List<String> credits, {String type = ''}) {
  final info = texts.first.info;
  return [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<TEI xmlns="http://www.tei-c.org/ns/1.0"$type><teiHeader><fileDesc>',
    '<titleStmt><title>${_x(info.title)}</title>'
        '${info.author == null ? '' : '<author>${_x(info.author!)}</author>'}</titleStmt>',
    '<publicationStmt><availability><licence>${_x(info.licence.id)}</licence></availability>'
        '</publicationStmt>',
    '<sourceDesc>${[for (final c in credits) '<p>${_x(c)}</p>'].join()}</sourceDesc>',
    '</fileDesc><profileDesc><langUsage><language ident="${_attribute(info.language)}"/></langUsage>'
        '</profileDesc></teiHeader>',
  ];
}

/// A dictionary as TEI Lex-0. Numbered lines are the meanings; what stands
/// above them describes the word.
String _lex0(Pack pack, Iterable<int> passages) {
  final info = pack.info, language = _attribute(info.language), text = pack.layer('text')!;
  final out = _teiHead([pack], _credits([pack]), type: ' type="lex-0"')..add('<text><body>');
  for (final p in passages) {
    final start = pack.start(p), end = pack.end(p);
    if (start == end) continue;
    final id = 'e${p + 1}';
    final lines = pack.text(start + 1, end).split('\n').map((l) => l.trim());
    final senses = <StringBuffer>[], above = <String>[], below = <String>[];
    final number = RegExp(r'^(\d+)[.)] (.+)$');
    for (final l in lines.where((l) => l.isNotEmpty)) {
      if (number.firstMatch(l) case final m?) {
        final n = senses.length + 1;
        senses.add(StringBuffer('<sense xml:id="$id.s$n" n="${m[1]}"><def>${_x(m[2]!)}</def>'));
      } else if (RegExp('^(Etymology|Herkunft): ').hasMatch(l)) {
        below.add('<etym>${_x(l.substring(l.indexOf(' ') + 1))}</etym>');
      } else if (senses.isEmpty) {
        above.add(l);
      } else if (_afterMeanings.hasMatch(l)) {
        below.add('<note>${_x(l)}</note>');
      } else {
        senses.last.write('<note>${_x(l)}</note>');
      }
    }
    out.add(
      '<entry xml:id="$id" xml:lang="$language" n="${_attribute(pack.refs[p])}">'
      '<form type="lemma"><orth>${_x(text.value(start))}</orth></form>'
      '${senses.isEmpty
          ? above.isEmpty
                ? ''
                : '<sense xml:id="$id.s1">${above.map((l) => '<def>${_x(l)}</def>').join()}</sense>'
          : above.map((l) => '<note type="grammar">${_x(l)}</note>').join()}'
      '${senses.map((s) => '$s</sense>').join()}${below.join()}</entry>',
    );
  }
  return (out..addAll(['</body></text>', '</TEI>', ''])).join('\n');
}

/// The lists that Wiktionary puts below all meanings.
final _afterMeanings = RegExp(
  '^(Synonyms|Opposites|Wider terms|Narrower terms|Related terms|Derived|Synonyme|Gegenwörter|'
  'Oberbegriffe|Unterbegriffe|Sinnverwandte Wörter|Redewendungen): ',
);

String _tei(
  List<Pack> texts,
  List<_Row> rows,
  List<String> credits, {
  List<int>? passages,
  bool marks = false,
  bool caseEndings = true,
  bool edition = false,
}) {
  final primary = texts.first;
  final primaryPassages = passages ?? const <int>[];
  final isEpidoc = primary.annotations.any(
    (a) =>
        a.type == 'gap' ||
        a.type == 'unclear' ||
        a.type == 'supplied' ||
        (a.type == 'milestone' && a.data['unit'] == 'line'),
  );
  String body(int text) {
    if (text == 0 && primaryPassages.length == rows.length) {
      final inner = [
        for (var i = 0; i < rows.length; i++)
          '<ab n="${_attribute(rows[i].ref)}">'
              '${_teiPassage(primary, primaryPassages[i], marks: marks, caseEndings: caseEndings, edition: edition)}'
              '</ab>',
      ].join('\n');
      return isEpidoc
          ? '<div type="edition" xml:lang="${_attribute(primary.info.language)}">\n$inner\n</div>'
          : inner;
    }
    return [
      for (final r in rows)
        if (text == 0)
          '<ab n="${_attribute(r.ref)}">${[
            for (final p in r.pieces) ...[_x(p.text), if (p.note case final n?) '<note>${_x(n)}</note>'],
          ].join().trim()}</ab>'
        else if (r.others[text - 1].isNotEmpty)
          '<ab n="${_attribute(r.ref)}">${_x(r.others[text - 1])}</ab>',
    ].join('\n');
  }

  String one(int i) =>
      '<text xml:lang="${_attribute(texts[i].info.language)}"'
      '${texts.length > 1 ? ' n="${_attribute(texts[i].info.id)}"' : ''}><body>\n${body(i)}\n</body></text>';
  return [
    ..._teiHead(texts, credits),
    if (texts.length == 1)
      one(0)
    else
      '<text><group>\n${[for (var i = 0; i < texts.length; i++) one(i)].join('\n')}\n</group></text>',
    '</TEI>',
    '',
  ].join('\n');
}

typedef _TeiSpan = ({int from, int to, String open, String close, int order});
typedef _TeiPoint = ({int pos, String xml, int order});

String _teiAttrs(Map<String, String> data, List<String> keys) {
  final out = StringBuffer();
  for (final k in keys) {
    final v = data[k];
    if (v != null && v.isNotEmpty) out.write(' $k="${_attribute(v)}"');
  }
  return '$out';
}

String _teiPassage(
  Pack pack,
  int passage, {
  required bool marks,
  required bool caseEndings,
  required bool edition,
}) {
  final start = pack.start(passage), end = pack.end(passage);
  final count = end - start;
  final after = pack.layer('after')!;
  final buf = StringBuffer(pack.lead(passage));
  final tokStarts = List<int>.filled(count, 0);
  final tokEnds = List<int>.filled(count, 0);
  for (var i = 0; i < count; i++) {
    final t = start + i;
    tokStarts[i] = buf.length;
    buf.write(_exportWord(pack, t, marks: marks, caseEndings: caseEndings, edition: edition));
    tokEnds[i] = buf.length;
    buf.write(after.value(t));
  }
  final raw = '$buf'.trimRight();
  for (var i = 0; i < count; i++) {
    if (tokStarts[i] > raw.length) tokStarts[i] = raw.length;
    if (tokEnds[i] > raw.length) tokEnds[i] = raw.length;
  }

  final points = <_TeiPoint>[];
  final spans = <_TeiSpan>[];
  final refPrefix = '${pack.refs[passage]}.';
  var order = 0;

  int pointPos(Annotation a, {bool preferAfter = false}) {
    if (count == 0) return raw.length;
    if (a.data['at'] case final rawAt?) {
      final at = int.tryParse(rawAt);
      if (at != null && a.start >= start && a.start < end) {
        return (tokStarts[a.start - start] + at).clamp(0, raw.length);
      }
    }
    if (preferAfter) {
      if (a.end > a.start) {
        final idx = (a.end - 1 - start).clamp(0, count - 1);
        return tokEnds[idx];
      }
      if (a.start > start && a.start <= end) {
        return tokEnds[(a.start - 1 - start).clamp(0, count - 1)];
      }
    }
    if (a.start >= end) return raw.length;
    if (a.start <= start) return tokStarts[0];
    return tokStarts[a.start - start];
  }

  // Include page breaks inside this passage alongside its normal annotations.
  final all = [
    ...pack.annotationsOf(passage),
    for (final a in pack.annotations)
      if (a.type == 'page' && a.start >= start && a.start < end) a,
  ];

  for (final a in all) {
    order++;
    switch (a.type) {
      case 'milestone':
        final unit = a.data['unit'] ?? '';
        var n = a.data['n'] ?? '';
        if (unit == 'line') {
          if (n.startsWith(refPrefix)) n = n.substring(refPrefix.length);
          final brk = a.data['break'] == 'no' ? ' break="no"' : '';
          points.add((
            pos: pointPos(a),
            xml: '<lb${n.isEmpty ? '' : ' n="${_attribute(n)}"'}$brk/>',
            order: order,
          ));
        } else {
          points.add((
            pos: pointPos(a),
            xml:
                '<milestone${unit.isEmpty ? '' : ' unit="${_attribute(unit)}"'}'
                '${n.isEmpty ? '' : ' n="${_attribute(n)}"'}/>',
            order: order,
          ));
        }
      case 'page':
        points.add((
          pos: pointPos(a),
          xml: '<pb${_teiAttrs(a.data, const ['n', 'facs'])}/>',
          order: order,
        ));
      case 'gap':
        points.add((
          pos: pointPos(a),
          xml:
              '<gap${_teiAttrs(a.data, const ['reason', 'quantity', 'extent', 'unit', 'cert', 'resp'])}/>',
          order: order,
        ));
      case 'deleted':
        final text = a.data['text'] ?? '';
        points.add((
          pos: pointPos(a),
          xml:
              '<del${_teiAttrs(a.data, const ['reason', 'hand', 'resp', 'place'])}>${_x(text)}</del>',
          order: order,
        ));
      case 'note':
        final text = a.data['text'] ?? '';
        if (text.isEmpty) continue;
        final attrs = StringBuffer();
        if (a.data['n'] case final n? when n.isNotEmpty) attrs.write(' n="${_attribute(n)}"');
        if (a.data['by'] case final by? when by.isNotEmpty) {
          attrs.write(' resp="${_attribute(by)}"');
        }
        points.add((
          pos: pointPos(a, preferAfter: true),
          xml: '<note$attrs>${_x(text)}</note>',
          order: order,
        ));
      case 'supplied' || 'unclear' || 'added' || 'alternative':
        if (edition && a.type != 'added') continue;
        if (count == 0 || a.end <= a.start) continue;
        final sIdx = (a.start - start).clamp(0, count - 1);
        final eIdx = (a.end - 1 - start).clamp(sIdx, count - 1);
        final baseFrom = tokStarts[sIdx];
        final baseTo = tokEnds[eIdx];
        final relFrom = int.tryParse(a.data['from'] ?? '');
        final relTo = int.tryParse(a.data['to'] ?? '');
        final charFrom = relFrom == null ? baseFrom : (baseFrom + relFrom).clamp(0, raw.length);
        final charTo = relTo == null ? baseTo : (baseFrom + relTo).clamp(charFrom, raw.length);
        if (charTo <= charFrom) continue;
        if (a.type == 'supplied') {
          if (a.data['reason'] == 'abbreviation') {
            spans.add((from: charFrom, to: charTo, open: '<ex>', close: '</ex>', order: order));
          } else {
            final attrs = _teiAttrs(a.data, const ['reason', 'cert', 'resp']);
            spans.add((
              from: charFrom,
              to: charTo,
              open: '<supplied$attrs>',
              close: '</supplied>',
              order: order,
            ));
          }
        } else if (a.type == 'unclear') {
          final attrs = _teiAttrs(a.data, const ['reason', 'cert', 'resp']);
          spans.add((
            from: charFrom,
            to: charTo,
            open: '<unclear$attrs>',
            close: '</unclear>',
            order: order,
          ));
        } else if (a.type == 'added') {
          final attrs = _teiAttrs(a.data, const ['place', 'hand', 'resp', 'cert']);
          spans.add((
            from: charFrom,
            to: charTo,
            open: '<add$attrs>',
            close: '</add>',
            order: order,
          ));
        } else {
          final kind = a.data['kind'] ?? 'reg';
          final altText = a.data['text'] ?? '';
          if (altText.isEmpty) continue;
          final (origTag, altTag) = switch (kind) {
            'corr' => ('sic', 'corr'),
            'expan' => ('abbr', 'expan'),
            _ => ('orig', 'reg'),
          };
          spans.add((
            from: charFrom,
            to: charTo,
            open: '<choice><$origTag>',
            close: '</$origTag><$altTag>${_x(altText)}</$altTag></choice>',
            order: order,
          ));
        }
    }
  }

  // Sort spans outer-first (earlier start, wider extent, then declaration order).
  spans.sort((a, b) {
    final c = a.from.compareTo(b.from);
    if (c != 0) return c;
    final d = b.to.compareTo(a.to);
    return d != 0 ? d : a.order.compareTo(b.order);
  });
  // Drop any span that partially overlaps an outer span so emitted XML is always well-formed.
  final nested = <_TeiSpan>[];
  final stack = <_TeiSpan>[];
  for (final s in spans) {
    while (stack.isNotEmpty && stack.last.to <= s.from) {
      stack.removeLast();
    }
    if (stack.isNotEmpty && s.to > stack.last.to) continue;
    nested.add(s);
    stack.add(s);
  }

  final pointsByPos = <int, List<_TeiPoint>>{};
  for (final pt in points) {
    pointsByPos.putIfAbsent(pt.pos, () => []).add(pt);
  }
  for (final list in pointsByPos.values) {
    list.sort((a, b) => a.order.compareTo(b.order));
  }

  final out = StringBuffer();
  final open = <_TeiSpan>[];
  var nextSpan = 0;

  void emitPoints(int pos) {
    final list = pointsByPos.remove(pos);
    if (list == null) return;
    for (final pt in list) {
      out.write(pt.xml);
    }
  }

  for (var i = 0; i <= raw.length; i++) {
    // Close spans ending at i before opening new spans or trailing points.
    while (open.isNotEmpty && open.last.to == i) {
      out.write(open.removeLast().close);
    }
    emitPoints(i);
    while (nextSpan < nested.length && nested[nextSpan].from == i) {
      final s = nested[nextSpan++];
      out.write(s.open);
      open.add(s);
    }
    if (i < raw.length) out.write(_x(raw[i]));
  }
  while (open.isNotEmpty) {
    out.write(open.removeLast().close);
  }
  return '$out'.trim();
}
