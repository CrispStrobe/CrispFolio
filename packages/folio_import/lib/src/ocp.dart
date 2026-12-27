import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// Import one explicitly selected witness of an OCP legacy `<book>` document.
/// Other versions, including translations, are never included implicitly.
/// A reading belongs to a witness only when its exact siglum is in @mss.
/// The declared alternatives must be separately reviewed, in the same language.
ImportResult importOcpWitness(
  String source,
  PackInfo info, {
  required int versionIndex,
  required String versionTitle,
  required String witness,
  Set<String> alternatives = const {},
}) {
  final document = XmlDocument.parse(source);
  final book = document.rootElement;
  if (book.localName != 'book') {
    throw const FormatException('Expected an OCP legacy book');
  }
  final versions = book.findElements('version').toList();
  if (versionIndex < 0 || versionIndex >= versions.length) {
    throw const FormatException('Unknown OCP version');
  }
  final version = versions[versionIndex];
  if (version.getAttribute('title') != versionTitle) {
    throw const FormatException('OCP version title changed');
  }
  final manuscripts = version.getElement('manuscripts')?.findElements('ms').toList() ?? [];
  final sigla = <String, String>{};
  for (final ms in manuscripts) {
    final siglum = ms.getAttribute('abbrev');
    if (siglum == null || sigla.containsKey(siglum)) {
      throw const FormatException('Missing or duplicate OCP siglum');
    }
    sigla[siglum] = ms.getAttribute('language') ?? '';
  }
  final language = sigla[witness];
  if (language == null || language.isEmpty || alternatives.contains(witness)) {
    throw const FormatException('Invalid OCP witness');
  }
  if (alternatives.any((siglum) => sigla[siglum] != language)) {
    throw const FormatException('OCP alternatives must be declared and same-language');
  }
  final result = ImportResult(PackBuilder(info));
  final text = version.getElement('text');
  if (text == null) throw const FormatException('No OCP text');
  final used = <String>{};
  int units = 0;
  Set<String> supporters(XmlElement reading) =>
      (reading.getAttribute('mss') ?? '').split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toSet();
  String value(XmlElement reading) {
    // Whitespace around the text is layout, not a reading decision.
    // Unknown inline XML is rejected rather than silently dropping its semantics.
    if (reading.childElements.isNotEmpty) {
      throw const FormatException('Unsupported inline OCP reading markup');
    }
    return reading.innerText.trim();
  }

  void visit(XmlElement section, List<String> parent) {
    for (final element in section.childElements) {
      if (element.localName == 'div') {
        final number = element.getAttribute('number');
        if (number == null || number.isEmpty) {
          throw const FormatException('Unnumbered OCP division');
        }
        visit(element, [...parent, number]);
      } else if (element.localName == 'unit') {
        units++;
        final id = element.getAttribute('id');
        if (id == null || id.isEmpty || parent.isEmpty) {
          throw const FormatException('Unaddressable OCP unit');
        }
        final ref = '${parent.join(".")}:u$id';
        if (!used.add(ref)) throw FormatException('Duplicate OCP address: $ref');
        final readings = element.findElements('reading').toList();
        if (readings.isEmpty) throw FormatException('No readings: $ref');
        final chosen = readings.where((r) => supporters(r).contains(witness)).toList();
        if (chosen.length > 1) throw FormatException('Ambiguous witness: $ref');
        final base = chosen.firstOrNull;
        final first = result.pack.tokenCount;
        if (base != null) {
          addPassage(result.pack, ref, value(base));
          result.pack.annotations.add(
            Annotation('ocp-source', first, result.pack.tokenCount, {
              'unit': id,
              'reference': parent.join('.'),
              'witness': witness,
              'option': base.getAttribute('option') ?? '',
              'group': element.getAttribute('group') ?? '',
              'parallel': element.getAttribute('parallel') ?? '',
              'linebreak':
                  base.getAttribute('linebreak') ?? element.getAttribute('linebreak') ?? '',
            }),
          );
        } else {
          result.warn('Unit not attested by selected witness');
        }
        final last = result.pack.tokenCount;
        // Those that agree, too: of a manuscript that is not named, nothing is known here.
        if (base != null && alternatives.isNotEmpty) {
          result.pack.annotations.add(
            Annotation('reading', first, last, {
              'text': value(base),
              'shown': 'yes',
              'wit': [
                for (final s in {witness, ...alternatives})
                  if (supporters(base).contains(s)) s,
              ].join(' '),
              'unit': id,
              'option': base.getAttribute('option') ?? '',
              'sourceRef': ref,
            }),
          );
        }
        for (final siglum in alternatives) {
          final matches = readings.where((r) => supporters(r).contains(siglum)).toList();
          if (matches.length > 1) throw FormatException('Ambiguous alternative: $ref');
          if (matches.isEmpty || identical(matches.single, base)) continue;
          final alternative = matches.single;
          // Point annotations preserve omissions and witness-only readings without
          // inserting their words into the base concordance.
          result.pack.annotations.add(
            Annotation('reading', first, last, {
              'text': value(alternative),
              'witness': siglum,
              'sourceRef': ref,
              'unit': id,
              'option': alternative.getAttribute('option') ?? '',
              'baseSupport': base == null ? 'unattested' : 'attested',
              'omission': value(alternative).isEmpty ? 'true' : 'false',
            }),
          );
        }
      } else {
        throw FormatException('Unsupported OCP structure: ${element.localName}');
      }
    }
  }

  visit(text, []);
  if (units == 0 || result.pack.tokenCount == 0) {
    throw const FormatException('Empty OCP witness');
  }
  return result;
}
