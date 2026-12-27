import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'decretales.g.dart';
import 'report.dart';
import 'tokenise.dart';

/// Parse only the reviewed edition. A changed upstream file requires a new audit.
ImportResult importChurch(
  PackInfo info,
  List<int> bytes,
  String digest,
  String format, {
  List<String> divisions = const [],
}) {
  if (sha256.convert(bytes).toString() != digest) {
    throw FormatException('Church source digest mismatch: ${info.id}');
  }
  final source = utf8.decode(bytes);
  final pack = PackBuilder(info);
  final seen = <String>{};
  void add(String ref, String text, [Map<String, String> evidence = const {}]) {
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) return;
    if (ref.isEmpty || !seen.add(ref)) throw FormatException('Invalid church reference: $ref');
    final start = pack.tokenCount;
    addPassage(pack, ref, clean);
    if (evidence.isNotEmpty) {
      pack.annotations.add(Annotation('source', start, pack.tokenCount, evidence));
    }
  }

  switch (format) {
    case 'council':
      final chapters = (jsonDecode(source) as Map)['chapters'] as List;
      if (chapters.length != divisions.length) {
        throw FormatException('Invalid church reference: ${info.id}');
      }
      for (final (i, chapter) in chapters.cast<Map<String, dynamic>>().indexed) {
        final evidence = {
          'title': chapter['title'] as String,
          if (chapter['subtitle'] case final String label) 'subtitle': label,
          if (chapter['part'] case final String part) 'part': part,
        };
        var paragraph = 0;
        for (final text in (chapter['paragraphs'] as List).cast<String>()) {
          if (text.startsWith('## ')) {
            evidence['heading'] = text.substring(3);
          } else if (text.trim().isNotEmpty) {
            add('${divisions[i]}.${++paragraph}', text, {...evidence});
          }
        }
        if (paragraph == 0) throw FormatException('Invalid church reference: ${divisions[i]}');
      }
    case 'augsburg':
    case 'heidelberg':
    case 'apology':
      _confession(source, info.language, format, add);
    case 'friedberg':
      for (final line in const LineSplitter().convert(source)) {
        final row = jsonDecode(line) as Map<String, dynamic>;
        final id = row['id'] as String;
        add(id.replaceFirst(' ', '.'), row['text'] as String, {
          'citation': id,
          if (_decretal(id) case final String url) 'parallel': url,
          for (final key in ['rubrik', 'summarium', 'inscriptio', 'zaehlung'])
            if (row[key] case final String value when value.isNotEmpty) key: value,
          for (final key in ['umbrueche', 'korrekturen', 'unsicher', 'kursiv'])
            if ((row[key] as List).isNotEmpty) key: jsonEncode(row[key]),
        });
      }
    case 'cic1917':
      var n = 0;
      var page = 3;
      for (final line in const LineSplitter().convert(source)) {
        final row = jsonDecode(line) as Map<String, dynamic>;
        n++;
        final book = switch (n) {
          <= 86 => 1,
          <= 725 => 2,
          <= 1551 => 3,
          <= 2194 => 4,
          _ => 5,
        };
        final firstPage = row['page'] as int;
        final body = row['text'] as String;
        if (row['canon'] != n ||
            row['book'] != book ||
            firstPage < page ||
            firstPage > 577 ||
            body.trim().isEmpty) {
          throw FormatException('Invalid church reference: $n');
        }
        page = firstPage;
        add('$n', body, {
          'canon': '$n',
          'book': '$book',
          'page': '$page',
          if (row['heading'] case final String heading) 'heading': heading,
        });
      }
      if (n != 2414) throw FormatException('Invalid church reference: $n');
    case 'canon':
      final body = XmlDocument.parse(source).findAllElements('body').single;
      for (final div in body.findElements('div')) {
        final id = div.getAttribute('n')!;
        for (final (i, p) in div.findElements('p').indexed) {
          add('$id.${i + 1}', p.innerText, {'canon': id});
        }
      }
    case 'osis':
      final doc = XmlDocument.parse(source);
      final groups = doc
          .findAllElements('div')
          .where(
            (e) => info.language == 'grc'
                ? e.getAttribute('type') == 'section'
                : e.parentElement?.localName == 'osisText',
          );
      for (final (i, group) in groups.indexed) {
        for (final (j, p) in group.findAllElements('p').indexed) {
          final parent = p.parentElement!;
          add(
            '${info.id == 'church.apology-de' ? 'ApDE.' : ''}${i + 1}.${j + 1}',
            p.innerText.replaceAllMapped(RegExp(r'\s+([.,;·:])'), (m) => m[1]!),
            {
              'osisID': parent.getAttribute('osisID')!,
              if (parent.getElement('title') case final title?) 'heading': title.innerText,
            },
          );
        }
      }
    case 'moreau':
      final text = source.replaceAll('\r', '');
      final life = text.indexOf('\nVIE DE SAINT AUGUSTIN\n');
      final books = text.indexOf('\nLES CONFESSIONS\n');
      final end = text.indexOf('\nTABLE DES MATIÈRES\n');
      if (life < 0 || books <= life || end <= books) {
        throw const FormatException('Invalid Moreau edition');
      }
      var section = 0, number = 0;
      for (final paragraph in text.substring(life, end).trim().split(RegExp(r'\n\s*\n'))) {
        if (paragraph.startsWith('LIVRE ')) {
          section++;
          number = 0;
        }
        add('${section == 0 ? "Vita" : section}.${++number}', paragraph);
      }
      if (section != 13) throw const FormatException('Invalid Moreau edition');
    case 'schaff':
      final doc = XmlDocument.parse(source);
      if (doc.findAllElements('DC.Rights').single.innerText.trim() != 'Public Domain') {
        throw const FormatException('Unverified Schaff edition');
      }
      final selected = divisions;
      for (final part in doc.findAllElements('div1')) {
        if (!selected.contains(part.getAttribute('id'))) continue;
        var serial = 0;
        // A footnote may contain paragraphs of its own. Never count them twice.
        for (final p in part.findAllElements('p')) {
          if (p.ancestors.whereType<XmlElement>().any(
            (e) => e.localName == 'note' || e.localName == 'p',
          )) {
            continue;
          }
          serial++;
          final notes = <String>[];
          String read(XmlNode node) {
            if (node is XmlText) return node.value;
            if (node is XmlElement && node.localName == 'note') {
              notes.add(node.innerText.trim());
              return '';
            }
            if (node is XmlElement && node.localName == 'br') return ' ';
            return node.children.map(read).join();
          }

          final body = read(p);
          final parent = p.ancestors.whereType<XmlElement>().firstWhere(
            (e) => e.localName.startsWith('div'),
          );
          add(p.getAttribute('id') ?? '${part.getAttribute("id")}.para$serial', body, {
            'division': parent.getAttribute('id') ?? '',
            'heading': parent.getAttribute('title') ?? '',
            if (notes.isNotEmpty) 'notes': jsonEncode(notes),
          });
        }
      }
    case 'lila':
      _encyclical(source, pack);
    default:
      throw FormatException('Unsupported church edition: $format');
  }
  if (pack.tokenCount == 0) throw FormatException('Empty church edition: ${info.id}');
  return ImportResult(pack);
}

// Pinned LiLa Turtle serialization. The citation path of a component extends
// the parent terminal. Components describe the word and are not extra words.
void _encyclical(String source, PackBuilder pack) {
  final path = RegExp(r'/Paragraphus_(\d+)/Sentence_(\d+)/(s\d+t[\d-]+)(/s\d+t\d+)?>');
  final value = RegExp(r'powla:hasStringValue (".*");');
  final lemma = RegExp(r'lilaOntology:hasLemma ([^;]+);');
  final passages = <String, List<({String form, String id, String lemma, String readings})>>{};
  final components = <String, List<String>>{};
  for (final block in source.split('\n\n')) {
    if (!block.contains('a powla:Terminal;')) continue;
    final m = path.firstMatch(block);
    final raw = value.firstMatch(block);
    if (m == null || raw == null) throw const FormatException('Invalid LiLa terminal');
    final ref = '${m[1]}.${m[2]}';
    final id = '$ref.${m[3]}';
    // Multiple literals at one RDF subject have no trustworthy order.
    // Keep the readings as evidence, never choose a base word by guessing.
    final literals = (jsonDecode('[${raw[1]}]') as List).cast<String>();
    final form = literals.length == 1 ? literals.single : '';
    final links = lemma.firstMatch(block)?[1] ?? '';
    if (m[4] != null) {
      (components[id] ??= []).add('$form $links');
    } else {
      (passages[ref] ??= []).add((form: form, id: id, lemma: links, readings: raw[1]!));
    }
  }
  final punctuation = RegExp(r'^[^\p{L}\p{N}]+$', unicode: true);
  for (final entry in passages.entries) {
    final text = StringBuffer();
    final fixed = <FixedToken>[];
    final gaps = <({int mark, Map<String, String> evidence})>[];
    for (final word in entry.value) {
      if (text.isNotEmpty) text.write(' ');
      final start = text.length;
      final parts = components.remove(word.id);
      if (word.form.isEmpty) {
        gaps.add((
          mark: start,
          evidence: {
            'id': word.id,
            'readings': '[${word.readings}]',
            'links': word.lemma,
            if (parts != null) 'components': jsonEncode(parts),
          },
        ));
        text.write('[…]');
        continue;
      }
      text.write(word.form);
      if (punctuation.hasMatch(word.form)) continue;
      fixed.add((
        start: start,
        end: text.length,
        layers: {
          'lila-id': word.id,
          if (word.lemma.isNotEmpty) 'lila-lemma': word.lemma,
          if (parts != null) 'lila-components': jsonEncode(parts),
        },
      ));
    }
    final marks = addPassage(
      pack,
      entry.key,
      text.toString(),
      fixed: fixed,
      marks: [for (final gap in gaps) gap.mark],
    );
    for (final (i, mark) in marks.indexed) {
      pack.annotations.add(Annotation('lila-ambiguity', mark, mark, gaps[i].evidence));
    }
  }
  if (components.isNotEmpty) throw const FormatException('Invalid LiLa terminal');
}

/// Only attested article and question numbers are common to these editions.
/// The German and English Apologies use different divisions.
void _confession(
  String source,
  String language,
  String format,
  void Function(String, String, Map<String, String>) add,
) {
  final german = language == 'de';
  final items = german
      ? XmlDocument.parse(source)
            .findAllElements('div')
            .expand(
              (div) => div.childElements
                  .where((e) => e.localName == 'p' || e.localName == 'title')
                  .map((e) => (heading: e.localName == 'title', text: e.innerText.trim())),
            )
      : const LineSplitter().convert(source).map((text) => (heading: false, text: text.trim()));
  const articles = [
    'I',
    'II',
    'III',
    'IV',
    'V',
    'VI',
    'VII',
    'VIII',
    'IX',
    'X',
    'XI',
    'XII',
    'XIII',
    'XIV',
    'XV',
    'XVI',
    'XVII',
    'XVIII',
    'XIX',
    'XX',
    'XXI',
    'XXII',
    'XXIII',
    'XXIV',
    'XXV',
    'XXVI',
    'XXVII',
    'XXVIII',
  ];
  final article = RegExp(german ? r'^Der ([IVX]+)\. Artikel:' : r'^Article ([IVX]+):');
  final question = RegExp(r'^(?:\*\s*)?(?:Question\s+)?(\d+)(?:\.|  ).*\?');
  final part = RegExp(r'^Part (\d+)$', caseSensitive: false);
  var count = 0;
  String? ref;
  var body = <String>[];
  var evidence = <String, String>{};
  void flush() {
    if (ref != null) {
      if (body.isEmpty) throw FormatException('Invalid church reference: $ref');
      add(ref!, body.join(' '), evidence);
    }
    body = [];
    evidence = {};
    ref = null;
  }

  for (final (:heading, :text) in items) {
    if (text.isEmpty) continue;
    if (format == 'augsburg') {
      if (text == 'Conclusion.' || text == 'Beschluß') break;
      if (text.startsWith('ARTICLES IN WHICH ARE REVIEWED')) {
        flush();
        continue;
      }
      if (article.firstMatch(text) case final match?) {
        flush();
        if (count >= articles.length || match[1] != articles[count]) {
          throw FormatException('Invalid church reference: $text');
        }
        ref = 'CA.${articles[count++]}';
        evidence['heading'] = text;
        continue;
      }
    } else if (format == 'heidelberg') {
      if (question.firstMatch(text) case final match?) {
        final printed = int.parse(match[1]!);
        // Good (1879) repeats 73 at the question on infant baptism.
        final repeated =
            !german &&
            count == 73 &&
            printed == 73 &&
            text.contains('Are infants also to be baptized?');
        if (printed == count + 1 || repeated) {
          flush();
          ref = 'HC.${++count}';
          evidence['printed'] = match[1]!;
        }
      }
      if (heading || text.endsWith('LORD’S DAY.')) continue;
    } else if (part.firstMatch(text) case final match?) {
      flush();
      if (int.parse(match[1]!) != ++count) throw FormatException('Invalid church reference: $text');
      ref = 'ApEN.$count';
      continue;
    }
    if (ref != null) body.add(text);
  }
  flush();
  final expected = switch (format) {
    'augsburg' => 28,
    'heidelberg' => 129,
    _ => 37,
  };
  if (count != expected) throw FormatException('Invalid church reference: $format');
}

/// Cross-reference the same chapter in Robinson without indexing its summary.
String? _decretal(String id) {
  final end = id.lastIndexOf('.');
  if (end < 0) return null;
  final lines = decretalesLines[id.substring(0, end)];
  final chapter = int.tryParse(id.substring(end + 1));
  if (lines == null || chapter == null || chapter < 1 || chapter > lines.length) return null;
  return 'https://github.com/jonwrobinson/corpus-iuris/blob/$decretalesRevision/'
      'canon-latin/decretales-0${id[2]}.txt#L${lines[chapter - 1]}';
}
