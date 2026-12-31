part of '../export.dart';

List<String> _teiHead(
  List<Pack> texts,
  List<String> credits, {
  String type = '',
  _TeiApparatus? apparatus,
  bool comparison = false,
}) {
  final info = texts.first.info;
  final languages = {for (final t in texts) t.info.language};
  return [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<TEI xmlns="http://www.tei-c.org/ns/1.0"$type><teiHeader><fileDesc>',
    '<titleStmt><title>${_x(info.title)}</title>'
        '${info.author == null ? '' : '<author>${_x(info.author!)}</author>'}</titleStmt>',
    '<publicationStmt>$_teiPublisher<availability>'
        '${comparison ? [for (final (i, p) in texts.indexed) '<licence corresp="#edition$i">${_x(p.info.licence.id)}</licence>'].join() : '<licence>${_x(info.licence.id)}</licence>'}'
        '</availability></publicationStmt>',
    if (apparatus?.sources case final sources? when sources.isNotEmpty)
      // Lists cannot stand beside paragraphs.
      '<sourceDesc>${[for (final c in credits) '<bibl>${_x(c)}</bibl>'].join()}\n'
          '${sources.join('\n')}\n</sourceDesc>'
    else
      '<sourceDesc>${[for (final c in credits) '<p>${_x(c)}</p>'].join()}</sourceDesc>',
    '</fileDesc>${apparatus?.encoding ?? ''}<profileDesc>${apparatus?.profile.join() ?? ''}'
        '<langUsage>${[for (final l in languages) '<language ident="${_attribute(l)}"/>'].join()}</langUsage>'
        '</profileDesc></teiHeader>',
    ...?apparatus?.apart,
  ];
}

/// Without somebody who makes a file available, there can be no licence in it.
const _teiPublisher = '<authority>Written with CrispFolio</authority>';

final _lexSenseNumber = RegExp(r'^(\d+)[.)] (.+)$');
final _lexEtymology = RegExp('^(Etymology|Herkunft): ');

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
    for (final l in lines.where((l) => l.isNotEmpty)) {
      if (_lexSenseNumber.firstMatch(l) case final m?) {
        final n = senses.length + 1;
        senses.add(StringBuffer('<sense xml:id="$id.s$n" n="${m[1]}"><def>${_x(m[2]!)}</def>'));
      } else if (_lexEtymology.hasMatch(l)) {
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
  final states = TextStates.mayBeIn(primary)
      ? _TeiApparatus(primary, passages ?? Iterable<int>.generate(primary.passageCount))
      : null;
  final apparatus = states == null || states.isEmpty ? null : states;
  final isEpidoc = primary.annotations.any(
    (a) =>
        a.type == 'gap' ||
        a.type == 'unclear' ||
        a.type == 'supplied' ||
        (a.type == 'milestone' && a.data['unit'] == 'line'),
  );
  String body(int text) {
    if (text == 0 && passages != null) {
      final pagesByPassage = _pagesByPassage(primary);
      final inner = [
        for (final p in primaryPassages)
          if (primary.end(p) > primary.start(p) ||
              primary.lead(p).trim().isNotEmpty ||
              (apparatus?.isAt(p) ?? false))
            '<ab n="${_attribute(primary.refs[p])}">'
                '${_teiPassage(primary, p, marks: marks, caseEndings: caseEndings, edition: edition, apparatus: apparatus, pages: pagesByPassage[p] ?? const <Annotation>[])}'
                '</ab>',
      ].join('\n');
      if (inner.trim().isEmpty) return '<gap reason="omitted"/>';
      return isEpidoc
          ? '<div type="edition" xml:lang="${_attribute(primary.info.language)}">\n$inner\n</div>'
          : inner;
    }
    final inner = [
      for (final r in rows)
        if (text == 0)
          '<ab n="${_attribute(r.ref)}">${[
            for (final p in r.pieces) ...[_x(p.text), if (p.note case final n?) '<note>${_x(n)}</note>'],
          ].join().trim()}</ab>'
        else if (r.others[text - 1].isNotEmpty)
          '<ab n="${_attribute(r.ref)}">${_x(r.others[text - 1])}</ab>',
    ].join('\n');
    return inner.trim().isEmpty ? '<gap reason="omitted"/>' : inner;
  }

  String one(int i) =>
      '<text xml:lang="${_attribute(texts[i].info.language)}"'
      '${texts.length > 1 ? ' n="${_attribute(texts[i].info.id)}"' : ''}><body>\n${body(i)}\n</body></text>';
  return [
    ..._teiHead(texts, credits, apparatus: apparatus),
    if (texts.length == 1)
      one(0)
    else
      '<text><group>\n${[for (var i = 0; i < texts.length; i++) one(i)].join('\n')}\n</group></text>',
    '</TEI>',
    '',
  ].join('\n');
}

/// Comparative reading excerpts retain the address of the edition whose
/// words they contain. Links join XML identifiers, not shared verse numbers.
/// A cut inside a passage is explicitly a fragment; the comparison is an
/// estimated navigation aid, not a translation memory.
String _comparisonTei(
  List<Pack> texts,
  Iterable<int> passages, {
  required bool marks,
  required bool caseEndings,
  required bool edition,
}) {
  final primary = texts.first;
  final selected = passages.toSet().toList()..sort();
  final states = TextStates.mayBeIn(primary) ? _TeiApparatus(primary, selected) : null;
  final apparatus = states == null || states.isEmpty ? null : states;
  final pagesByPassage = _pagesByPassage(primary);
  final bodies = [for (final _ in texts) <String>[]];
  final groups = [for (final _ in texts.skip(1)) <String>[]];
  for (final (row, p) in selected.indexed) {
    if (primary.end(p) <= primary.start(p) &&
        primary.lead(p).trim().isEmpty &&
        !(apparatus?.isAt(p) ?? false)) {
      continue;
    }
    final id = 'e0r$row';
    bodies.first.add(
      '<ab xml:id="$id" n="${_attribute(primary.refs[p])}">'
      '${_teiPassage(primary, p, marks: marks, caseEndings: caseEndings, edition: edition, apparatus: apparatus, pages: pagesByPassage[p] ?? const <Annotation>[])}</ab>',
    );
    for (var i = 1; i < texts.length; i++) {
      final target = texts[i], ids = <String>[];
      // For the registered pair, this is a monotone, half-open partition.
      // Other companions retain their existing comparison behavior.
      final spans = [
        for (final range in partBeside(primary, p, target))
          if (range.from < range.to)
            for (var q = target.passageOf(range.from); q <= target.passageOf(range.to - 1); q++)
              if (max(range.from, target.start(q)) < min(range.to, target.end(q)))
                (from: max(range.from, target.start(q)), to: min(range.to, target.end(q))),
      ];
      for (final (j, span) in spans.indexed) {
        final q = target.passageOf(span.from), fragment = 'e${i}r${row}s$j';
        final initial = span.from == target.start(q), finalPart = span.to == target.end(q);
        final part = initial && finalPart
            ? ''
            : ' part="${initial
                  ? 'I'
                  : finalPart
                  ? 'F'
                  : 'M'}"';
        ids.add(fragment);
        bodies[i].add(
          '<ab xml:id="$fragment" n="${_attribute(target.refs[q])}"$part>'
          '${_x(stretchText(target, span, caseEndings: caseEndings))}</ab>',
        );
      }
      if (ids.isNotEmpty) {
        groups[i - 1].add('<link target="#$id ${ids.map((s) => '#$s').join(' ')}"/>');
      }
    }
  }
  final hasLinks = groups.any((g) => g.isNotEmpty);
  return [
    ..._teiHead(
      texts,
      _credits(texts, marks: marks, edition: edition),
      apparatus: apparatus,
      comparison: true,
    ),
    if (hasLinks) ...[
      '<standOff>',
      for (var i = 1; i < texts.length; i++)
        if (groups[i - 1].isNotEmpty)
          '<linkGrp type="${registeredEditorialAlignment(primary, texts[i]) != null ? 'chapter-estimate' : 'comparison'}">'
              '${groups[i - 1].join('\n')}</linkGrp>',
      '</standOff>',
    ],
    '<text><group>',
    for (final (i, text) in texts.indexed)
      '<text xml:id="edition$i" xml:lang="${_attribute(text.info.language)}" n="${_attribute(text.info.id)}"><body>\n'
          '${bodies[i].isEmpty ? '<gap reason="omitted"/>' : bodies[i].join('\n')}\n</body></text>',
    '</group></text>',
    '</TEI>',
    '',
  ].join('\n');
}

typedef _TeiEntry = ({VariationPlace place, int order});
typedef _TeiAnchor = ({VariationPlace place, int order, bool end});

/// Where [p] begins and ends in the text of a passage, of whose words we know where they are.
(int, int) _within(
  VariationPlace p,
  int start,
  int end,
  List<int> starts,
  List<int> ends,
  int length,
) {
  if (start == end) return (0, 0);
  // In a passage before or after it.
  final first = p.start < start ? 0 : p.start - start;
  if (first >= starts.length) return (length, length);
  final from = p.start < start ? 0 : (starts[first] + (p.from ?? 0)).clamp(0, length);
  // Between words there can be a stop.
  if (p.end <= p.start) return (from, (starts[first] + (p.to ?? 0)).clamp(from, length));
  if (p.end > end) return (from, length);
  final to = p.to != null && p.start >= start ? starts[first] + p.to! : ends[p.end - 1 - start];
  return (from, to.clamp(from, length));
}

typedef _TeiSpan = ({int from, int to, String open, String close, int order, bool whole});

/// Earlier ones first, then wider ones, then as they were declared.
int _outerFirst(_TeiSpan a, _TeiSpan b) {
  final c = a.from.compareTo(b.from);
  if (c != 0) return c;
  final d = b.to.compareTo(a.to);
  return d != 0 ? d : a.order.compareTo(b.order);
}

List<_TeiSpan> _cut(_TeiSpan s, int at) => [
  (from: s.from, to: at, open: s.open, close: s.close, order: s.order, whole: s.whole),
  (from: at, to: s.to, open: s.open, close: s.close, order: s.order, whole: s.whole),
];

/// [s] in parts, where one of [all] that stays whole begins or ends within it and goes on outside.
Iterable<_TeiSpan> _dividedBy(_TeiSpan s, List<_TeiSpan> all) sync* {
  if (!s.whole) {
    for (final o in all) {
      if (!o.whole) continue;
      final at = o.from < s.from && s.from < o.to && o.to < s.to
          ? o.to
          : s.from < o.from && o.from < s.to && s.to < o.to
          ? o.from
          : null;
      if (at == null) continue;
      for (final part in _cut(s, at)) {
        yield* _dividedBy(part, all);
      }
      return;
    }
  }
  yield s;
}

/// The attributes of an addition or a deletion.
String _changeAttrs(Map<String, String> data, _TeiApparatus? apparatus) => _teiAttrs(
  {
    ...data,
    for (final name in const ['hand', 'change'])
      if (data[name] case final id?) name: apparatus?.pointer(id) ?? id,
  },
  const ['reason', 'place', 'hand', 'change', 'instant', 'resp', 'cert'],
);

/// Words that were deleted, with those among them that had been added before.
String _deletedWords(Map<String, String> data) {
  final all = data['text'] ?? '', first = data['before'];
  if (first == null || first == all) return _x(all);
  final now = all.split(' '), then = first.isEmpty ? const <String>[] : first.split(' ');
  var a = 0, z = 0;
  while (a < then.length && a < now.length && then[a] == now[a]) {
    a++;
  }
  while (z < then.length - a &&
      z < now.length - a &&
      then[then.length - 1 - z] == now[now.length - 1 - z]) {
    z++;
  }
  String words(Iterable<String> w) => _x(w.join(' '));
  final added = now.sublist(a, now.length - z), gone = then.sublist(a, then.length - z);
  return [
    if (a > 0) words(now.take(a)),
    if (gone.isNotEmpty) words(gone),
    if (added.isNotEmpty) '<add>${words(added)}</add>',
    if (z > 0) words(now.skip(now.length - z)),
  ].join(' ');
}

typedef _TeiPoint = ({int pos, String xml, int order});

String _teiAttrs(Map<String, String> data, List<String> keys) {
  final out = StringBuffer();
  for (final k in keys) {
    final v = data[k];
    if (v != null && v.isNotEmpty) out.write(' $k="${_attribute(v)}"');
  }
  return '$out';
}

Map<int, List<Annotation>> _pagesByPassage(Pack pack) {
  final out = <int, List<Annotation>>{};
  if (pack.passageCount == 0 || pack.tokenCount == 0) return out;
  for (final a in pack.annotations) {
    if (a.type == 'page' && a.start >= 0 && a.start < pack.tokenCount) {
      (out[pack.passageOf(a.start)] ??= []).add(a);
    }
  }
  return out;
}

String _teiPassage(
  Pack pack,
  int passage, {
  required bool marks,
  required bool caseEndings,
  required bool edition,
  _TeiApparatus? apparatus,
  List<Annotation>? pages,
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

  bool blankBefore(int at) => at == 0 || raw[at - 1].trim().isEmpty;
  bool blankAfter(int at) => at == raw.length || raw[at].trim().isEmpty;

  // Pages, lines and sections end words, unless it is said that they do not: after a bracket, for one.
  String goesOn(int at) => blankBefore(at) || blankAfter(at) ? '' : ' break="no"';

  // Who made the addition within which [pos] is.
  String? additionAt(int pos) {
    String? layer;
    var length = raw.length + 1;
    for (final a in pack.annotationsOf(passage)) {
      if (a.type != 'added' || a.end <= a.start || a.start < start || a.end > end) continue;
      final base = tokStarts[a.start - start];
      final from = base + (int.tryParse(a.data['from'] ?? '') ?? 0);
      final to = switch (int.tryParse(a.data['to'] ?? '')) {
        final to? => base + to,
        _ => tokEnds[a.end - 1 - start],
      };
      if (from < pos && pos < to && to - from < length) {
        layer = a.data['change'] ?? a.data['hand'] ?? '';
        length = to - from;
      }
    }
    return layer;
  }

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

  for (final (:place, :order) in apparatus?._inside[passage] ?? const <_TeiEntry>[]) {
    final (from, to) = _within(place, start, end, tokStarts, tokEnds, raw.length);
    if (from == to) {
      points.add((
        pos: from,
        xml:
            '<app${_TeiApparatus._typeOf(place)}>${apparatus!._lemma(place, order)}</lem>'
            '${apparatus._readings(place, order, tight: (!blankBefore(from), !blankAfter(from)))}</app>',
        order: order,
      ));
    } else {
      spans.add((
        from: from,
        to: to,
        open: '<app${_TeiApparatus._typeOf(place)}>${apparatus!._lemma(place, order)}',
        close: '</lem>${apparatus._readings(place, order)}</app>',
        // The words of an apparatus have their own marks in them.
        order: order - apparatus._states.places.length,
        whole: true,
      ));
    }
  }
  for (final (:place, :order, end: isEnd) in apparatus?._anchors[passage] ?? const <_TeiAnchor>[]) {
    final (from, to) = _within(place, start, end, tokStarts, tokEnds, raw.length);
    points.add((
      pos: isEnd ? to : from,
      xml: '<anchor xml:id="p$order${isEnd ? '.e' : ''}"/>',
      order: order,
    ));
  }

  // Include page breaks inside this passage alongside its normal annotations.
  final pageAnns =
      pages ??
      [
        for (final a in pack.annotations)
          if (a.type == 'page' && a.start >= start && a.start < end) a,
      ];
  final all = pageAnns.isEmpty
      ? pack.annotationsOf(passage)
      : [...pack.annotationsOf(passage), ...pageAnns];

  for (final a in all) {
    order++;
    switch (a.type) {
      case 'milestone':
        final unit = a.data['unit'] ?? '';
        var n = a.data['n'] ?? '';
        if (unit == 'line') {
          if (n.startsWith(refPrefix)) n = n.substring(refPrefix.length);
          final pos = pointPos(a);
          final brk = a.data['break'] == 'no' ? ' break="no"' : goesOn(pos);
          points.add((
            pos: pos,
            xml: '<lb${n.isEmpty ? '' : ' n="${_attribute(n)}"'}$brk/>',
            order: order,
          ));
        } else {
          final pos = pointPos(a);
          points.add((
            pos: pos,
            xml:
                '<milestone${goesOn(pos)}${unit.isEmpty ? '' : ' unit="${_attribute(unit)}"'}'
                '${n.isEmpty ? '' : ' n="${_attribute(n)}"'}/>',
            order: order,
          ));
        }
      case 'page':
        final pos = pointPos(a);
        points.add((
          pos: pos,
          xml: '<pb${_teiAttrs(a.data, const ['n', 'facs'])}${goesOn(pos)}/>',
          order: order,
        ));
      case 'gap':
        points.add((
          pos: pointPos(a),
          xml:
              '<gap${_teiAttrs(a.data, const ['reason', 'quantity', 'extent', 'unit', 'cert', 'resp'])}/>',
          order: order,
        ));
      case 'deleted' when a.end <= a.start:
        final pos = pointPos(a), joins = a.data['joins'] ?? '';
        // Words that stood apart from the letters beside them bring their space with them.
        final before = blankBefore(pos) || joins.contains('<') ? '' : ' ';
        final behind = blankAfter(pos) || joins.contains('>') ? '' : ' ';
        if (a.data['kind'] == surplus) {
          // Outside of the variants to which they belong, all witnesses would have the words.
          if (a.data['app'] == null || spans.any((s) => s.whole && s.from < pos && pos < s.to)) {
            points.add((
              pos: pos,
              xml: '<surplus>$before${_x(a.data['text'] ?? '')}$behind</surplus>',
              order: order,
            ));
          }
          continue;
        }
        final xml =
            '<del${_changeAttrs(a.data, apparatus)}>$before${_deletedWords(a.data)}$behind</del>';
        final since = a.data['since'];
        points.add((
          pos: pos,
          xml: since == null || since == additionAt(pos)
              ? xml
              : '<add${since.isEmpty ? '' : ' ${apparatus?.kindOf(since) ?? 'hand'}="${_attribute(apparatus?.pointer(since) ?? since)}"'}>$xml</add>',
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
        if (a.data['kind'] case final kind? when kind.isNotEmpty && !kind.contains(' ')) {
          attrs.write(' type="${_attribute(kind)}"');
        }
        points.add((
          pos: pointPos(a, preferAfter: true),
          xml: '<note$attrs>${_x(text)}</note>',
          order: order,
        ));
      case 'supplied' || 'unclear' || 'added' || 'alternative' || 'deleted':
        if (edition && a.type != 'added') continue;
        // A stop can be added, too.
        final stop = a.type == 'added' && a.end == a.start && a.data['to'] != null;
        if (count == 0 || a.end <= a.start && !stop) continue;
        final sIdx = (a.start - start).clamp(0, count - 1);
        final eIdx = (a.end - 1 - start).clamp(sIdx, count - 1);
        final baseFrom = tokStarts[sIdx];
        final baseTo = tokEnds[eIdx];
        final relFrom = int.tryParse(a.data[stop ? 'at' : 'from'] ?? '');
        final relTo = int.tryParse(a.data['to'] ?? '');
        final charFrom = relFrom == null ? baseFrom : (baseFrom + relFrom).clamp(0, raw.length);
        final charTo = relTo == null ? baseTo : (baseFrom + relTo).clamp(charFrom, raw.length);
        if (charTo <= charFrom) continue;
        if (a.type == 'supplied') {
          if (a.data['reason'] == 'abbreviation') {
            spans.add((
              from: charFrom,
              to: charTo,
              open: '<ex>',
              close: '</ex>',
              order: order,
              whole: false,
            ));
          } else {
            final attrs = _teiAttrs(a.data, const ['reason', 'cert', 'resp']);
            spans.add((
              from: charFrom,
              to: charTo,
              open: '<supplied$attrs>',
              close: '</supplied>',
              order: order,
              whole: false,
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
            whole: false,
          ));
        } else if (a.type == 'deleted') {
          spans.add((
            from: charFrom,
            to: charTo,
            open: '<seg type="struck-out"${_teiAttrs(a.data, const ['reason', 'cert', 'resp'])}>',
            close: '</seg>',
            order: order,
            whole: false,
          ));
        } else if (a.type == 'added') {
          final attrs = _changeAttrs(a.data, apparatus);
          spans.add((
            from: charFrom,
            to: charTo,
            open: '<add$attrs>',
            close: '</add>',
            order: order,
            whole: false,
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
            whole: true,
          ));
        }
    }
  }

  // Elements cannot overlap. One that would is divided, unless it says something of all its words.
  final nested = <_TeiSpan>[];
  final stack = <_TeiSpan>[];
  final waiting = [for (final s in spans) ..._dividedBy(s, spans)]..sort(_outerFirst);
  var head = 0;
  while (head < waiting.length) {
    final s = waiting[head++];
    while (stack.isNotEmpty && stack.last.to <= s.from) {
      stack.removeLast();
    }
    if (stack.isNotEmpty && s.to > stack.last.to) {
      if (s.whole) continue;
      for (final part in _cut(s, stack.last.to)) {
        var lo = head, hi = waiting.length;
        while (lo < hi) {
          final mid = (lo + hi) >> 1;
          if (_outerFirst(waiting[mid], part) <= 0) {
            lo = mid + 1;
          } else {
            hi = mid;
          }
        }
        waiting.insert(lo, part);
      }
      continue;
    }
    nested.add(s);
    stack.add(s);
  }

  points.sort((a, b) {
    final c = a.pos.compareTo(b.pos);
    return c != 0 ? c : a.order.compareTo(b.order);
  });

  final out = StringBuffer();
  final open = <_TeiSpan>[];
  var nextSpan = 0, nextPoint = 0, cursor = 0;

  while (true) {
    var i = raw.length + 1;
    if (open.isNotEmpty && open.last.to < i) i = open.last.to;
    if (nextPoint < points.length && points[nextPoint].pos < i) i = points[nextPoint].pos;
    if (nextSpan < nested.length && nested[nextSpan].from < i) i = nested[nextSpan].from;
    if (i > raw.length) break;

    if (i > cursor) {
      out.write(_x(raw.substring(cursor, i)));
      cursor = i;
    }
    // Close spans ending at i before opening new spans or trailing points.
    while (open.isNotEmpty && open.last.to == i) {
      out.write(open.removeLast().close);
    }
    while (nextPoint < points.length && points[nextPoint].pos == i) {
      out.write(points[nextPoint++].xml);
    }
    while (nextSpan < nested.length && nested[nextSpan].from == i) {
      final s = nested[nextSpan++];
      out.write(s.open);
      open.add(s);
    }
  }
  if (cursor < raw.length) {
    out.write(_x(cursor == 0 ? raw : raw.substring(cursor)));
  }
  while (open.isNotEmpty) {
    out.write(open.removeLast().close);
  }
  return '$out'.trim();
}

final _msColRefPattern = RegExp(r'^(\d+[rv])([a-z])\.');
final _spellingOnlyPattern = RegExp(r'[ſæœÆŒﬀﬁﬂﬃﬄﬅﬆ]');
final _xmlIdUnsafe = RegExp(r'[^A-Za-z0-9._-]');
final _xmlIdStart = RegExp(r'^[A-Za-z_]');

String _xmlId(String raw, Set<String> used, String prefix) {
  final cleaned = raw.replaceAll(_xmlIdUnsafe, '_');
  final base = cleaned.isEmpty || !_xmlIdStart.hasMatch(cleaned) ? '${prefix}_$cleaned' : cleaned;
  var candidate = base;
  var n = 2;
  while (!used.add(candidate)) {
    candidate = '${base}_$n';
    n++;
  }
  return candidate;
}

({int ulx, int uly, int lrx, int lry})? _parseBbox(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final parts = raw.split(',').map((s) {
    final v = double.tryParse(s.trim());
    return v == null || !v.isFinite ? null : v.round();
  }).toList();
  if (parts.length != 4 || parts.any((v) => v == null)) return null;
  final x = parts[0]!, y = parts[1]!, w = parts[2]!, h = parts[3]!;
  if (w <= 0 || h <= 0) return null;
  return (ulx: x, uly: y, lrx: x + w, lry: y + h);
}

bool _isPureSpellingVariant(String diplomatic, String expanded) {
  final folded = diplomatic
      .replaceAll('ſ', 's')
      .replaceAll('æ', 'ae')
      .replaceAll('œ', 'oe')
      .replaceAll('Æ', 'Ae')
      .replaceAll('Œ', 'Oe')
      .replaceAll('ﬀ', 'ff')
      .replaceAll('ﬁ', 'fi')
      .replaceAll('ﬂ', 'fl')
      .replaceAll('ﬃ', 'ffi')
      .replaceAll('ﬄ', 'ffl')
      .replaceAll('ﬅ', 'st')
      .replaceAll('ﬆ', 'st');
  return _spellingOnlyPattern.hasMatch(diplomatic) && folded == expanded;
}

/// Exports a diplomatic manuscript TEI P5 document (`MED-09`) preserving
/// `<facsimile>` surface/zone coordinates, `<pb>`/`<cb>` foliation and column
/// links, marginalia (`<note place="..." hand="...">`), transcription
/// corrections (`<choice><sic>...</sic><corr>...</corr></choice>`), and
/// abbreviation/regularisation layers (`<choice><abbr>/<expan>` and
/// `<orig>/<reg>`).
String exportManuscriptTei(
  Pack pack, {
  Iterable<int>? passages,
  String? shelfmark,
  bool includeFacsimile = true,
  bool includeAbbreviations = true,
  bool includeCorrections = true,
}) {
  final selected = [for (final p in passages ?? Iterable<int>.generate(pack.passageCount)) p];
  final hasEdition = includeAbbreviations && pack.layerNames.contains(editionLayer);
  final credits = _credits([pack], edition: hasEdition);
  final usedIds = <String>{};

  // Pre-collect page and column marks directly from pack.annotations because
  // Pack.annotationsOf intentionally skips `page` marks and attaches boundary
  // point marks to the preceding passage.
  final pagesByPassage = <int, List<Annotation>>{};
  final columnsByPassage = <int, List<Annotation>>{};
  if (pack.passageCount > 0) {
    for (final a in pack.annotations) {
      if (a.type != 'page' && a.type != 'column') continue;
      final tok = a.start < pack.tokenCount ? a.start : pack.tokenCount;
      final p = pack.passageOf(tok).clamp(0, pack.passageCount - 1);
      if (a.type == 'page') {
        (pagesByPassage[p] ??= []).add(a);
      } else {
        (columnsByPassage[p] ??= []).add(a);
      }
    }
  }

  // Pre-collect facsimile surfaces and zones in document order.
  final surfaces =
      <({String id, String n, String image, Map<String, String> provenance, List<String> zones})>[];
  final pageSurfaceId = <Annotation, String>{};
  final annZoneId = <Annotation, String>{};
  var activeSurfaceIndex = -1;

  for (final p in selected) {
    for (final a in pagesByPassage[p] ?? const <Annotation>[]) {
      final folio = (a.data['n'] ?? a.data['folio'] ?? '').trim();
      final image = (a.data['image'] ?? '').trim();
      final rawFacs = (a.data['facs'] ?? '').trim();
      final wantedId = rawFacs.startsWith('#') ? rawFacs.substring(1) : 'f_$folio';
      final sid = _xmlId(wantedId, usedIds, 'f');
      pageSurfaceId[a] = sid;
      if (includeFacsimile && (image.isNotEmpty || rawFacs.isNotEmpty)) {
        surfaces.add((
          id: sid,
          n: folio,
          image: image.isNotEmpty ? image : rawFacs,
          provenance: a.data,
          zones: <String>[],
        ));
        activeSurfaceIndex = surfaces.length - 1;
      }
    }
    if (includeFacsimile && activeSurfaceIndex >= 0) {
      for (final a in pack.annotationsOf(p)) {
        if (a.type != 'line' && a.type != 'note') continue;
        final box = _parseBbox(a.data['bbox']);
        if (box == null) continue;
        final zid = _xmlId(a.data['id'] ?? '${a.type}_${p + 1}', usedIds, 'z');
        annZoneId[a] = zid;
        surfaces[activeSurfaceIndex].zones.add(
          '      <zone xml:id="${_attribute(zid)}" ulx="${box.ulx}" uly="${box.uly}" '
          'lrx="${box.lrx}" lry="${box.lry}"/>',
        );
      }
    }
  }

  final out = <String>[
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc>',
    '<titleStmt><title>${_x(pack.info.title)}</title>'
        '${pack.info.author == null ? '' : '<author>${_x(pack.info.author!)}</author>'}</titleStmt>',
    '<publicationStmt>$_teiPublisher<availability><licence>${_x(pack.info.licence.id)}</licence>'
        '</availability></publicationStmt>',
    '<sourceDesc>'
        '${shelfmark != null && shelfmark.trim().isNotEmpty ? '<msDesc><msIdentifier><idno>${_x(shelfmark.trim())}</idno></msIdentifier></msDesc>' : ''}'
        '${[for (final c in credits) '<p>${_x(c)}</p>'].join()}</sourceDesc>',
    '</fileDesc><profileDesc><langUsage><language ident="${_attribute(pack.info.language)}"/></langUsage>'
        '</profileDesc></teiHeader>',
  ];

  if (includeFacsimile && surfaces.isNotEmpty) {
    out.add('<facsimile>');
    for (final s in surfaces) {
      final width = s.provenance['width'], height = s.provenance['height'];
      final dims = width != null && height != null
          ? ' ulx="0" uly="0" lrx="${_attribute(width)}" lry="${_attribute(height)}"'
          : '';
      final canvas = s.provenance['canvas'];
      out.add(
        '  <surface xml:id="${_attribute(s.id)}"'
        '${s.n.isNotEmpty ? ' n="${_attribute(s.n)}"' : ''}'
        '${canvas != null ? ' corresp="${_attribute(canvas)}"' : ''}$dims>',
      );
      for (final key in ['scan', 'printed_folio']) {
        if (s.provenance[key] case final value?) {
          out.add('    <desc type="${key.replaceAll('_', '-')}">${_x(value)}</desc>');
        }
      }
      if (s.image.isNotEmpty) {
        out.add('    <graphic url="${_attribute(s.image)}"/>');
      }
      out.addAll(s.zones);
      out.add('  </surface>');
    }
    out.add('</facsimile>');
  }

  out.add('<text xml:lang="${_attribute(pack.info.language)}"><body>');
  final textLayer = pack.layer('text')!;
  final afterLayer = pack.layer('after')!;
  final edLayer = hasEdition ? pack.layer(editionLayer) : null;
  String? lastColumnKey;

  String formatNote(Annotation a) {
    final attrs = StringBuffer();
    if ((a.data['n'] ?? '').isNotEmpty) attrs.write(' n="${_attribute(a.data['n']!)}"');
    final place = (a.data['place'] ?? a.data['kind'] ?? '').trim();
    if (place.isNotEmpty) attrs.write(' place="${_attribute(place)}"');
    if ((a.data['hand'] ?? '').isNotEmpty) attrs.write(' hand="${_attribute(a.data['hand']!)}"');
    if ((a.data['by'] ?? '').isNotEmpty) attrs.write(' resp="${_attribute(a.data['by']!)}"');
    final zid = annZoneId[a];
    if (zid != null) attrs.write(' facs="#${_attribute(zid)}"');
    return '<note$attrs>${_x(a.data['text'] ?? '')}</note>';
  }

  for (final p in selected) {
    final start = pack.start(p), end = pack.end(p);
    final anns = pack.annotationsOf(p);
    final pageAnns = pagesByPassage[p] ?? const <Annotation>[];
    final colAnns = columnsByPassage[p] ?? const <Annotation>[];
    if (start == end &&
        pack.lead(p).trim().isEmpty &&
        anns.isEmpty &&
        pageAnns.isEmpty &&
        colAnns.isEmpty) {
      continue;
    }

    // Folio boundary (<pb>).
    for (final a in pageAnns) {
      final n = (a.data['n'] ?? a.data['folio'] ?? '').trim();
      final sid = pageSurfaceId[a];
      final facsAttr = sid != null
          ? ' facs="#${_attribute(sid)}"'
          : ((a.data['facs'] ?? '').isNotEmpty ? ' facs="${_attribute(a.data['facs']!)}"' : '');
      out.add('<pb${n.isNotEmpty ? ' n="${_attribute(n)}"' : ''}$facsAttr/>');
      lastColumnKey = null;
    }

    // Column boundary (<cb>) from explicit annotation or folio+column ref (`12ra.1`).
    var emittedColumn = false;
    for (final a in colAnns) {
      final colN = (a.data['n'] ?? '').trim();
      final facs = (a.data['facs'] ?? '').trim();
      out.add(
        '<cb${colN.isNotEmpty ? ' n="${_attribute(colN)}"' : ''}'
        '${facs.isNotEmpty ? ' facs="${_attribute(facs)}"' : ''}/>',
      );
      lastColumnKey = colN;
      emittedColumn = true;
    }
    if (!emittedColumn) {
      final m = _msColRefPattern.firstMatch(pack.refs[p]);
      if (m != null) {
        final key = '${m[1]}:${m[2]}';
        if (key != lastColumnKey) {
          out.add('<cb n="${_attribute(m[2]!)}"/>');
          lastColumnKey = key;
        }
      }
    }

    final lineAnn = anns.where((a) => a.type == 'line').firstOrNull;
    final lineZid = lineAnn != null ? annZoneId[lineAnn] : null;
    final ocrAnn = includeCorrections ? anns.where((a) => a.type == 'ocr').firstOrNull : null;
    final proofAnn = anns.where((a) => a.type == 'proofread').firstOrNull;
    final notesByPos = <int, List<Annotation>>{};
    final altsByStart = <int, Annotation>{};
    final doubtTokens = <int, String>{};
    for (final a in anns) {
      if (a.type == 'note') {
        (notesByPos[a.end.clamp(start, end)] ??= []).add(a);
      } else if (a.type == 'alternative' && a.end > a.start) {
        altsByStart.putIfAbsent(a.start, () => a);
      } else if (a.type == 'doubt' || a.type == 'unclear') {
        for (var t = a.start; t < a.end; t++) {
          doubtTokens[t] = a.data['reason'] ?? 'uncertain';
        }
      }
    }

    final inner = StringBuffer();
    if (pack.lead(p).isNotEmpty) inner.write(_x(pack.lead(p)));
    if (notesByPos[start] case final leadingNotes?) {
      for (final n in leadingNotes) {
        inner.write(formatNote(n));
      }
    }

    var t = start;
    while (t < end) {
      final alt = altsByStart[t];
      if (alt != null && alt.end <= end) {
        final spanText = [
          for (var i = t; i < alt.end; i++)
            '${textLayer.value(i)}${i + 1 < alt.end ? afterLayer.value(i) : ''}',
        ].join();
        final kind = alt.data['kind'] ?? 'reg';
        final altText = alt.data['text'] ?? '';
        final respAttr = (alt.data['resp'] ?? '').isNotEmpty
            ? ' resp="${_attribute(alt.data['resp']!)}"'
            : '';
        final certAttr = (alt.data['cert'] ?? '').isNotEmpty
            ? ' cert="${_attribute(alt.data['cert']!)}"'
            : '';
        final primaryTag = switch (kind) {
          'expan' => 'abbr',
          'corr' => 'sic',
          _ => 'orig',
        };
        inner.write(
          '<choice><$primaryTag>${_x(spanText)}</$primaryTag>'
          '<$kind$respAttr$certAttr>${_x(altText)}</$kind></choice>',
        );
        inner.write(_x(afterLayer.value(alt.end - 1)));
        if (notesByPos[alt.end] case final spanNotes?) {
          for (final n in spanNotes) {
            inner.write(formatNote(n));
          }
        }
        t = alt.end;
        continue;
      }

      final word = textLayer.value(t);
      final ed = edLayer?.value(t);
      String rendered;
      if (ed != null && ed.isNotEmpty && ed != word) {
        if (_isPureSpellingVariant(word, ed)) {
          rendered = '<choice><orig>${_x(word)}</orig><reg>${_x(ed)}</reg></choice>';
        } else {
          rendered = '<choice><abbr>${_x(word)}</abbr><expan>${_x(ed)}</expan></choice>';
        }
      } else {
        rendered = _x(word);
      }
      if (doubtTokens[t] case final reason?) {
        rendered = '<unclear reason="${_attribute(reason)}">$rendered</unclear>';
      }
      inner.write(rendered);
      inner.write(_x(afterLayer.value(t)));
      if (notesByPos[t + 1] case final tokNotes?) {
        for (final n in tokNotes) {
          inner.write(formatNote(n));
        }
      }
      t++;
    }

    final rawOcr = (ocrAnn?.data['raw'] ?? '').trim();
    final currentPlain = pack.passageText(p).trim();
    final content = rawOcr.isNotEmpty && rawOcr != currentPlain
        ? '<choice><sic>${_x(rawOcr)}</sic>'
              '<corr${(proofAnn?.data['reviewer'] ?? '').isNotEmpty ? ' resp="${_attribute(proofAnn!.data['reviewer']!)}"' : ''}>'
              '${inner.toString().trim()}</corr></choice>'
        : inner.toString().trim();

    out.add(
      '<ab n="${_attribute(pack.refs[p])}"'
      '${lineZid != null ? ' facs="#${_attribute(lineZid)}"' : ''}>$content</ab>',
    );
  }

  out.addAll(['</body></text>', '</TEI>', '']);
  return out.join('\n');
}
