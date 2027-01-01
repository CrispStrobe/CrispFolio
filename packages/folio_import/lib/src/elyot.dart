import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'lexical_annotations.dart';
import 'report.dart';

final _eolLineBreak = RegExp(r'[ \t]*\r?\n[ \t]*');
final _multiSpace = RegExp(r'[ \t\r\n]+');
final _ornament = RegExp(r'^[❧▪•\s]+');
final _trailingPunct = RegExp(r'[,;:.]+$');
final _lemmaClean = RegExp(r'[❧▪•\[\]()]');

/// Imports Sir Thomas Elyot's 1538 *Dictionary* from the keyed CC0 EEBO-TCP
/// TEI P5 XML (`textcreationpartnership/A21313`) with historical early-modern
/// spellings (`ſ`, `v`/`u`, combining abbreviation strokes, and `<gap>` marks)
/// preserved intact.
///
/// Imports both `<div type="dictionary">` and `<div type="addition">`, keeping
/// marginal source notes (`<note>`) in a separate `margin-note` layer and
/// recording printed folio/page markers (`<pb>`) in `page`.
ImportResult importElyot1538(String source, PackInfo info) {
  final doc = XmlDocument.parse(source);
  final body = doc.rootElement.descendants
      .whereType<XmlElement>()
      .where((e) => e.localName == 'body')
      .firstOrNull;
  if (body == null) {
    throw const FormatException('Missing TEI <body> in Elyot 1538 XML');
  }

  final pack = PackBuilder(info);
  var count = 0;
  String? currentPage;

  String? pageOf(XmlElement pb) {
    final n = pb.getAttribute('n')?.trim() ?? '';
    final facs = pb.getAttribute('facs')?.trim() ?? '';
    if (n.isNotEmpty && facs.isNotEmpty) return '$n ($facs)';
    if (n.isNotEmpty) return n;
    if (facs.isNotEmpty) return facs;
    return null;
  }

  void walkNodes(
    Iterable<XmlNode> nodes,
    StringBuffer out, {
    required bool skipLabel,
    required List<String> marginNotes,
    required void Function(String) onPage,
  }) {
    for (final node in nodes) {
      if (node is XmlText) {
        out.write(node.value);
        continue;
      }
      if (node is! XmlElement) continue;
      final name = node.localName;
      if (skipLabel && name == 'label') continue;
      if (name == 'pb') {
        final p = pageOf(node);
        if (p != null) onPage(p);
        continue;
      }
      if (name == 'note') {
        final noteBuf = StringBuffer();
        walkNodes(node.children, noteBuf, skipLabel: false, marginNotes: const [], onPage: onPage);
        final cleaned = _normalizeInline('$noteBuf');
        if (cleaned.isNotEmpty) marginNotes.add(cleaned);
        continue;
      }
      if (name == 'g') {
        final ref = node.getAttribute('ref') ?? '';
        if (ref == 'char:EOLhyphen' || ref == 'char:EOLunhyphen') {
          // Join words split across printed line breaks without adding a space.
          out.write('\uE010');
          continue;
        }
        out.write(node.innerText);
        continue;
      }
      if (name == 'expan') {
        // TCP wraps <am><g .../></am><ex>que</ex>; emit <ex> inline without breaks.
        final ex = node.childElements.where((c) => c.localName == 'ex').firstOrNull;
        if (ex != null) {
          out.write(ex.innerText.replaceAll(_multiSpace, ''));
        } else {
          walkNodes(node.children, out, skipLabel: false, marginNotes: marginNotes, onPage: onPage);
        }
        continue;
      }
      if (name == 'am') continue;
      if (name == 'gap') {
        final desc = node.childElements.where((c) => c.localName == 'desc').firstOrNull;
        out.write(desc?.innerText.trim() ?? '•');
        continue;
      }
      walkNodes(node.children, out, skipLabel: false, marginNotes: marginNotes, onPage: onPage);
    }
  }

  void processDiv(XmlElement div, String section) {
    void visit(XmlElement el) {
      for (final child in el.childElements) {
        final name = child.localName;
        if (name == 'pb') {
          final p = pageOf(child);
          if (p != null) currentPage = p;
          continue;
        }
        if (name != 'item') {
          visit(child);
          continue;
        }

        final itemPage = currentPage;
        final marginNotes = <String>[];
        final labelEl = child.childElements.where((c) => c.localName == 'label').firstOrNull;
        if (labelEl == null) continue;

        final labelBuf = StringBuffer();
        walkNodes(
          labelEl.children,
          labelBuf,
          skipLabel: false,
          marginNotes: marginNotes,
          onPage: (p) => currentPage = p,
        );
        final displayLabel = _normalizeInline('$labelBuf');
        if (displayLabel.isEmpty) continue;

        final bodyBuf = StringBuffer();
        walkNodes(
          child.children,
          bodyBuf,
          skipLabel: true,
          marginNotes: marginNotes,
          onPage: (p) => currentPage = p,
        );
        final bodyText = _normalizeInline('$bodyBuf');

        final (displayHead, lookupLemma) = _extractHeadword(displayLabel);
        if (displayHead.isEmpty || lookupLemma.isEmpty) continue;

        final fullLine = bodyText.isEmpty ? displayLabel : '$displayLabel $bodyText';
        final gloss = _extractGloss(bodyText.isEmpty ? displayLabel : bodyText);
        final page = itemPage ?? currentPage;

        final start = pack.tokenCount;
        final ref = pack.passage(lookupLemma.replaceAll(' ', '_'));
        pack.annotations.add(
          Annotation('head', start, start, {
            'text': displayLabel,
            'section': section,
            'page': ?page,
          }),
        );
        pack.token(
          displayHead,
          after: '\n',
          layers: {
            'lemma': lookupLemma,
            if (gloss.isNotEmpty) 'gloss': gloss,
            'section': section,
            'page': ?page,
            if (marginNotes.isNotEmpty) 'margin-note': marginNotes.join('; '),
          },
        );
        pack.token(fullLine, after: '\n');
        addLexicalAnnotation(
          pack,
          start: start,
          ref: ref,
          headword: displayHead,
          senses: [
            LexicalSenseRecord(
              id: '$ref.s1',
              order: 1,
              definition: bodyText.isNotEmpty ? bodyText : displayLabel,
            ),
          ],
          notes: [if (page != null) 'Page: $page', ...marginNotes],
        );
        count++;
      }
    }

    visit(div);
  }

  for (final div in body.childElements) {
    if (div.localName != 'div') continue;
    final type = (div.getAttribute('type') ?? '').trim().toLowerCase();
    if (type == 'dictionary' || type == 'addition') {
      processDiv(div, type);
    }
  }

  if (count == 0) {
    throw const FormatException('No dictionary entries found in Elyot 1538 XML');
  }
  return ImportResult(pack);
}

String _normalizeInline(String raw) {
  // Remove whitespace directly adjacent to EOL hyphen markers so split words rejoin.
  final joined = raw
      .replaceAll(RegExp(r'\s*\uE010\s*'), '')
      .replaceAll(_eolLineBreak, ' ')
      .replaceAll(_multiSpace, ' ')
      .replaceAllMapped(RegExp(r'\s+([,;:.)])'), (m) => m[1]!)
      .replaceAllMapped(RegExp(r'([(])\s+'), (m) => m[1]!)
      .trim();
  return joined;
}

(String displayHead, String lookupLemma) _extractHeadword(String displayLabel) {
  final stripped = displayLabel.replaceFirst(_ornament, '').trim();
  if (stripped.isEmpty) return ('', '');
  final comma = stripped.indexOf(',');
  final semi = stripped.indexOf(';');
  final colon = stripped.indexOf(':');
  var cut = stripped.length;
  for (final idx in [comma, semi, colon]) {
    if (idx > 0 && idx < cut) cut = idx;
  }
  final displayHead = stripped.substring(0, cut).replaceAll(_trailingPunct, '').trim();
  if (displayHead.isEmpty) return ('', '');
  // Preserve historical spelling in displayHead and prose; normalize only long-s
  // and combining abbreviation strokes in the lookup lemma so readers find e.g.
  // "abbatissa" from "Abbatiſſa".
  final lemma = displayHead
      .replaceAll('ſ', 's')
      .replaceAll('\u0304', '')
      .replaceAll(_lemmaClean, '')
      .replaceAll(_multiSpace, ' ')
      .trim();
  return (displayHead, lemma.isEmpty ? displayHead : lemma);
}

String _extractGloss(String text) {
  final cleaned = text.trim();
  if (cleaned.isEmpty) return '';
  final period = cleaned.indexOf('.');
  final first = period > 8 && period <= 110 ? cleaned.substring(0, period) : cleaned;
  if (first.length <= 110) return first;
  final space = first.lastIndexOf(' ', 108);
  return '${first.substring(0, space > 40 ? space : 108).trimRight()}…';
}

/// Retain the original importer name for clients using the catalogue mirror.
ImportResult importElyot(String source, PackInfo info) => importElyot1538(source, info);
