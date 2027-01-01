import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'lexical_annotations.dart';
import 'report.dart';

const _invalid = FormatException('Invalid Abbott-Smith dictionary');
final _number = RegExp(r'^G([0-9]{1,4})([a-z]?)$');
final _homograph = RegExp(r'_[0-9]+$');
final _spaces = RegExp(r'\s+');
String _plain(String text) => text.replaceAll(_spaces, ' ').trim();

String _strong(String raw) {
  final m = _number.firstMatch(raw);
  if (m == null) throw _invalid;
  return 'G${m[1]!.padLeft(4, '0')}${m[2]}';
}

/// CrossWire TEI. Only the body is a dictionary. The conjugation appendix in
/// the back also uses entry elements, but has no entry labels or definitions.
ImportResult importAbbottSmith(String source, PackInfo info) {
  final document = XmlDocument.parse(source);
  final body = document.findAllElements('body').singleOrNull;
  if (body == null) throw _invalid;
  final pack = PackBuilder(info);
  for (final entry in body.findAllElements('entry')) {
    final label = entry.getAttribute('n') ?? '';
    final parts = label.split('|');
    final lemma = compose(_plain(parts.first.replaceFirst(_homograph, '').replaceAll('_', ' ')));
    if (lemma.isEmpty) throw _invalid;
    final numbers = parts.skip(1).map(_strong).toList();
    // Some articles have no orth. Others give more forms than the lookup
    // key. Keep all of that printed matter in the body, including grammar.
    final article = _Article();
    for (final node in entry.children) {
      article.write(node);
    }
    article.flush();
    if (article.lines.isEmpty) throw _invalid;
    final rawPos = _plain(entry.findAllElements('pos').firstOrNull?.innerText ?? '') != ''
        ? _plain(entry.findAllElements('pos').first.innerText)
        : (entry.findAllElements('gen').isNotEmpty ? 'noun' : '');
    final pos = normalizeLexiconPos(rawPos);
    final start = pack.tokenCount;
    final ref = pack.passage(numbers.firstOrNull ?? parts.first.replaceAll(' ', '_'));
    pack.annotations.add(Annotation('head', start, start, {'text': lemma}));
    pack.token(
      lemma,
      after: '\n',
      layers: {
        'lemma': lemma,
        'n': label,
        'strong': numbers.join(' '),
        if (pos.isNotEmpty) 'pos': pos,
        'gloss': article.gloss,
        'occurrencesNT': article.count,
      },
    );
    for (final (text, layers) in article.lines) {
      pack.token(text, after: '\n', layers: layers);
    }
    final bySense = <String, List<String>>{};
    for (final (text, layers) in article.lines) {
      final path = layers['sensePath'] ?? '';
      (bySense[path] ??= []).add(text);
    }
    final hasNamedSenses = bySense.keys.any((k) => k.isNotEmpty);
    final notes = <String>[];
    final senses = <LexicalSenseRecord>[];
    var order = 0;
    for (final MapEntry(key: path, value: lines) in bySense.entries) {
      final definition = lines.join('\n').trim();
      if (definition.isEmpty) continue;
      if (hasNamedSenses && path.isEmpty) {
        notes.add(definition);
        continue;
      }
      order++;
      final seg = path.isEmpty ? 's$order' : path.replaceAll(' ', '.');
      senses.add(
        LexicalSenseRecord(
          id: '$ref.$seg',
          order: order,
          definition: definition,
          labels: [if (path.isNotEmpty) path],
        ),
      );
    }
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: lemma,
      partOfSpeech: pos.isNotEmpty ? pos : (rawPos.isNotEmpty ? rawPos : null),
      senses: senses,
      notes: notes,
    );
  }
  if (pack.passageCount == 0) throw _invalid;
  return ImportResult(pack);
}

// Only map exact NT verse addresses to the Greek works supported by
// cited_places.dart. LXX, other numbering systems and ranges retain their OSIS.
final _nt = {
  for (final (i, book) in newTestament.indexed) book: 'tlg0031.tlg${'${i + 1}'.padLeft(3, '0')}',
};
final _verse = RegExp(r'^([1-3]?[A-Za-z]+)\.([1-9]\d*)\.([1-9]\d*)$');

class _Article {
  final lines = <(String, Map<String, String>)>[];
  final _line = StringBuffer();
  final _places = <CitedPlace>[];
  final _osis = <String>[];
  final _targets = <String>[];
  final _sense = <String>[];
  String gloss = '', count = '';
  bool _space = false;

  void flush() {
    if (_line.isNotEmpty) {
      lines.add((
        _line.toString(),
        {
          if (_places.isNotEmpty) placesLayer: writePlaces(_places),
          if (_osis.isNotEmpty) 'osisRef': _osis.join('|'),
          if (_targets.isNotEmpty) 'xref': _targets.join('|'),
          if (_sense.isNotEmpty) 'sensePath': _sense.join(' '),
        },
      ));
    }
    _line.clear();
    _places.clear();
    _targets.clear();
    _osis.clear();
    _space = false;
  }

  // Resolve XML formatting whitespace before recording UTF-16 offsets.
  void _append(String raw) {
    final text = raw.replaceAll(_spaces, ' ');
    if (text.isEmpty) return;
    if (text == ' ') {
      _space = true;
      return;
    }
    if (_line.isNotEmpty && (_space || text.startsWith(' '))) _line.write(' ');
    _line.write(text.trim());
    _space = text.endsWith(' ');
  }

  void write(XmlNode node) {
    if (node is XmlText) return _append(node.value);
    if (node is XmlCDATA) return _append(node.value);
    if (node is! XmlElement) return;
    final name = node.localName;
    if (name == 'note' && node.getAttribute('type') == 'occurrencesNT') {
      count = _plain(node.innerText);
      return;
    }
    if (name == 'lb') return _append(' ');
    if (name == 'pb') return;
    if (name == 'sense') {
      flush();
      final mark = _plain(node.getAttribute('n') ?? '');
      if (mark.isNotEmpty) {
        _sense.add(mark);
        final prefix = node.firstChild;
        final printed = prefix is XmlText ? prefix.value.trimLeft() : '';
        if (!printed.startsWith(mark)) _append('$mark ');
      }
      node.children.forEach(write);
      flush();
      if (mark.isNotEmpty) _sense.removeLast();
      return;
    }
    if (name == 're') flush();
    if (name == 'gloss' &&
        gloss.isEmpty &&
        node.ancestors.whereType<XmlElement>().any((e) => e.localName == 'sense')) {
      gloss = _plain(node.innerText);
    }
    if (name == 'ref') {
      final label = _plain(node.innerText);
      final osis = node.getAttribute('osisRef');
      if (node.getAttribute('target') case final target?) _targets.add(target);
      _append(node.innerText);
      if (osis != null) {
        _osis.add(osis);
        final m = _verse.firstMatch(osis);
        if (m != null && label.isNotEmpty) {
          final book = bookCode(m[1]!);
          final work = _nt[book];
          final ref = '${m[2]}.${m[3]}';
          if (work != null && verseCode('$book.$ref') != null) {
            _places.add((
              start: _line.length - label.length,
              end: _line.length,
              work: work,
              ref: ref,
            ));
          }
        }
      }
      return;
    }
    if (name == 'foreign') {
      if (node.getAttribute('n') case final n?) _targets.add(n);
    }
    node.children.forEach(write);
  }
}
