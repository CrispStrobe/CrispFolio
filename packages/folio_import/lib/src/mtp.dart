import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tei.dart';

// These editions have a single series of numbered verse groups or prose
// paragraphs. Keep the existing line addresses of previously shipped packs.
const _numberedAmbuda = {
  'mtp-sanskrit-a.shankara.subrahmanyabhujangam',
  'mtp-sanskrit-a.shankara.annapurnashtakam',
  'mtp-sanskrit-a.shankara.yamunashtakam-1',
  'mtp-sanskrit-a.shankara.shivanandalahari',
  'mtp-sanskrit-a.shankara.shivapadadikeshantavarnanastotram',
  'mtp-sanskrit-a.shankara.aparokshanubhuti',
  'mtp-sanskrit-a.shankara.ekashloki',
  'mtp-sanskrit-a.shankara.pancikaranam',
  'mtp-sanskrit-a.shankara.tattvopadesha',
  'mtp-sanskrit-a.shankara.prashnottararatnamalika',
};

void _groupVerses(XmlElement text) {
  final groups = text.descendantElements.where((e) => e.localName == 'lg').toList();
  final seen = <String>{};
  for (final group in groups) {
    final n = group.getAttribute('n');
    if (n == null || !RegExp(r'^[1-9]\d*$').hasMatch(n) || !seen.add(n)) {
      throw const FormatException('Missing or ambiguous Ambuda verse number');
    }
    // A TEI line group is one addressable stanza here. Leave the line
    // elements inside it so the TEI importer retains all editorial markup.
    _asStanza(group, n);
  }
}

void _asStanza(XmlElement group, String n) {
  group.replace(
    XmlElement(XmlName.parts('ab'), [
      XmlAttribute(XmlName.parts('n'), n),
    ], group.children.map((node) => node.copy())),
  );
}

// The double-bar references belong to the base edition. Some Cowell-only
// groups share these numbers. Do not count lines or fill the gap after 1.24.
void _buddhacarita(XmlElement text) {
  final base = RegExp(r'\|\|([1-9]\d*)\.([1-9]\d*)\|$');
  final cowell = RegExp(r'\|(1\.\d+)\| C\)$');
  final seen = <String>{};
  for (final canto in text.findAllElements('div').toList()) {
    final n = canto.getAttribute('n');
    canto.removeAttribute('n');
    for (final group in canto.findElements('lg').toList()) {
      final last = group.findElements('l').last;
      final line = last.children.whereType<XmlText>().map((t) => t.value).join().trim();
      final hit = base.firstMatch(line);
      final supplement = cowell.firstMatch(line);
      final String ref;
      if (hit != null && hit[1] == n) {
        ref = '$n.${hit[2]}';
      } else if (n == '1' && supplement != null) {
        ref = 'cowell.${supplement[1]}';
      } else if (n == '13' && line.endsWith('| C)')) {
        ref = 'cowell.13.supplement';
      } else if (n == '14' && line == '[[xxxxxx]]') {
        ref = 'endnote';
      } else {
        throw const FormatException('Unknown Buddhacarita verse boundary');
      }
      if (!seen.add(ref)) throw FormatException('Repeated Buddhacarita address $ref');
      _asStanza(group, ref);
    }
  }
}

// Three sūtras end an introductory commentary paragraph. Split only where
// both the marked segment and its terminal printed label identify the text.
void _splitBhoja(XmlElement text) {
  const labels = {
    'rājamārtaṇḍa.sū.1.18': '||samādhi 18||',
    'rājamārtaṇḍa.sū.2.15': '||sādhana 15||',
    'rājamārtaṇḍa.sū.4.1': '||kaivalya 1||',
  };
  for (final seg in text.findAllElements('seg').toList()) {
    if (seg.getAttribute('type') != 'sutra') continue;
    final id = seg.attributes.where((a) => a.localName == 'id').firstOrNull;
    final p = seg.parentElement;
    if (id == null || p == null || p.localName != 'p') continue;
    final label = labels[id.value.trim()];
    final tail = p.children.last;
    if (label == null ||
        tail is! XmlText ||
        tail.value.trim() != label ||
        p.children.indexOf(seg) != p.children.length - 2) {
      continue;
    }
    final group = XmlElement(
      XmlName.parts('div'),
      [XmlAttribute(XmlName.parts('type'), 'sutra'), id.copy()],
      [
        XmlElement(XmlName.parts('p'), [], [...seg.children.map((e) => e.copy()), tail.copy()]),
      ],
    );
    final parent = p.parentElement!;
    parent.children.insert(parent.children.indexOf(p) + 1, group);
    p.children.removeRange(p.children.length - 2, p.children.length);
  }
}

// Index only explicit cross-references in the pinned Cowell projections.
// The two editions have gaps, duplicate labels and different verse orders.
ImportResult _cowell(String source, PackInfo info) {
  const prefix = 'urn:crispfolio:sarit:';
  final pairs = <String, String>{};
  final targets = <String>{};
  final addresses = <String>{};
  final local = RegExp(r'^[1-9]\d*\.[1-9]\d*[ab]?$');
  final target = RegExp(r'^(?:[1-9]\d*\.[1-9]\d*|cowell\.(?:1\.[1-9]\d*|13\.supplement))$');
  final result = importTei(
    source,
    info,
    cited: true,
    prepare: (text) {
      for (final p in text.findAllElements('p')) {
        final n = p.getAttribute('n');
        if (n == null || !local.hasMatch(n) || !addresses.add(n)) {
          throw const FormatException('Missing or repeated Cowell address');
        }
        final link = p.getAttribute('corresp');
        if (link == null) continue;
        if (!link.startsWith(prefix) ||
            !target.hasMatch(link.substring(prefix.length)) ||
            !targets.add(link)) {
          throw const FormatException('Invalid Cowell correspondence');
        }
        pairs[n] = link.substring(prefix.length);
      }
    },
  );
  for (final entry in pairs.entries) {
    final place = result.pack.places[entry.key];
    if (place == null) throw const FormatException('Empty Cowell passage');
    final (start, end) = place;
    result.pack.annotations.add(
      Annotation('sarit-verse', start, end, {'reference': entry.value, 'status': 'unreviewed'}),
    );
  }
  return result;
}

/// Retain translator notes and canonical divisions. The preface and other
/// unnumbered prose must never acquire a fabricated book or section number.
ImportResult importMtp(String source, PackInfo info) {
  if (info.id == 'tlg0016.tlg001.macaulay-eng1') {
    // The pinned TEI runs 7.34 and 7.35 together. Both Godley texts
    // start 7.35 at Xerxes' response. Preserve the upstream file and notes.
    if (info.revision == '53879f98fbbf37d88e2d05e9874eb2b66d1fc68d') {
      const boundary = 'and broke it up. Then when Xerxes heard it he was exceedingly enraged';
      if (source.contains('xml:id="ref-7.35"') || boundary.allMatches(source).length != 1) {
        throw const FormatException('Unexpected Macaulay 7.35 boundary');
      }
      source = source.replaceFirst(
        boundary,
        'and broke it up.</p></div>'
        '<div type="section" n="35" xml:id="ref-7.35"><p>'
        'Then when Xerxes heard it he was exceedingly enraged',
      );
    }
    return importTei(source, info, cited: true);
  }
  if (info.id == 'mtp-sanskrit-b.asvaghosa.buddhacarita-cowell' ||
      info.id == 'mtp-sanskrit-b.asvaghosa.buddhacarita-cowell-sa') {
    return _cowell(source, info);
  }
  if (info.id == 'mtp-sanskrit-b.asvaghosa.buddhacarita') {
    return importTei(source, info, cited: true, prepare: _buddhacarita);
  }
  if (_numberedAmbuda.contains(info.id)) {
    return importTei(source, info, cited: true, prepare: _groupVerses);
  }
  final patanjali = info.id == 'mtp-sanskrit-b.patanjali.yogasutra-with-bhasya';
  final bhoja = info.id == 'mtp-sanskrit-b.bhoja.rajamartanda';
  if (!patanjali && !bhoja) return importTei(source, info, paragraphs: true);

  // Retain every commentary paragraph, even where an ID is absent, repeated
  // or malformed. Only unique explicit base-text IDs can join two editions.
  final anchors = <String, List<(String, XmlElement)>>{};
  final result = importTei(
    source,
    info,
    cited: true,
    prepare: (text) {
      if (bhoja) _splitBhoja(text);
      final pattern = RegExp(r'\.sū\.([0-9]+\.[0-9]+)\.?$');
      for (final element in text.descendantElements) {
        final kind = element.getAttribute('type');
        if (element.localName == 'div') element.removeAttribute('n');
        final id = element.attributes.where((a) => a.localName == 'id').firstOrNull?.value;
        if (id == null) continue;
        final untyped = id == 'rājamārtaṇḍa.sū.2.19' && kind == null;
        if (patanjali
            ? element.localName != 'quote' || !const {'sutra', 'base-text'}.contains(kind)
            : element.localName != 'div' ||
                  (!untyped && !const {'sutra', 'sūtra'}.contains(kind))) {
          continue;
        }
        final paragraphs = element.childElements.where((e) => e.localName == 'p');
        if (paragraphs.length != 1) continue;
        final printed = paragraphs.single.innerText.trim();
        // These truncated IDs are disambiguated by the printed labels, never by position.
        final number = switch (id.trim()) {
          'pātañjalayogaśāstra.sū.' when patanjali && printed.endsWith('[YS 2.33]') => '2.33',
          'rājamārtaṇḍa.sū.1.4.' when bhoja && printed.endsWith('||samādhi 48||') => '1.48',
          'rājamārtaṇḍa.sū.2.3.' when bhoja && printed.endsWith('||sādhana 30||') => '2.30',
          'rājamārtaṇḍa.sū.2.4.' when bhoja && printed.endsWith('||sādhana 49||') => '2.49',
          _ when untyped && !printed.endsWith('||sādhana 19||') => null,
          _ => pattern.firstMatch(id.trim())?[1],
        };
        if (number == null) continue;
        (anchors['ys.$number'] ??= []).add((id, paragraphs.single));
      }
      for (final entry in anchors.entries) {
        if (entry.value.length == 1) entry.value.single.$2.setAttribute('n', entry.key);
      }
    },
  );
  final places = result.pack.places;
  for (final entry in anchors.entries) {
    if (entry.value.length != 1) continue;
    if (places[entry.key] case (final start, final end)) {
      result.pack.annotations.add(
        Annotation('source-reference', start, end, {
          'id': entry.value.single.$1,
          'reference': entry.key,
          'status': 'unreviewed',
        }),
      );
    }
  }
  return result;
}
