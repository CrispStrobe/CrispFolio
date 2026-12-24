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

String _tei(List<Pack> texts, List<_Row> rows, List<String> credits) {
  String body(int text) => [
    for (final r in rows)
      if (text == 0)
        '<ab n="${_attribute(r.ref)}">${[
          for (final p in r.pieces) ...[_x(p.text), if (p.note case final n?) '<note>${_x(n)}</note>'],
        ].join().trim()}</ab>'
      else if (r.others[text - 1].isNotEmpty)
        '<ab n="${_attribute(r.ref)}">${_x(r.others[text - 1])}</ab>',
  ].join('\n');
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
