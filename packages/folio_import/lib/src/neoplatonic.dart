import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'creuzer_notes.g.dart';
import 'neoplatonic_links.g.dart';
import 'neoplatonic_timaeus.g.dart';
import 'report.dart';
import 'tei.dart';
import 'tokenise.dart';

/// The independent witnesses have their own locators. A proposition can have
/// different numbers of paragraphs in each language.
ImportResult importNeoplatonic(String source, PackInfo info) {
  final expected = switch (info.id) {
    'neoplatonic.elements-creuzer' => 'grc',
    'neoplatonic.causis-ar' => 'ar',
    'neoplatonic.causis-la' => 'la',
    'neoplatonic.elements-taylor' ||
    'neoplatonic.cratylus-taylor' ||
    'neoplatonic.alcibiades-taylor' ||
    'neoplatonic.timaeus-taylor' => 'en',
    _ => throw const FormatException('Unknown historical witness'),
  };
  if (info.language != expected) throw const FormatException('Mismatched witness language');
  if (expected == 'en' && info.id != 'neoplatonic.elements-taylor') {
    return importTei(
      source,
      info,
      cited: info.id == 'neoplatonic.cratylus-taylor',
      paragraphs: true,
      headingsAbove: true,
    );
  }
  final root = XmlDocument.parse(source).rootElement;
  final text = root.childElements.singleWhere((e) => e.localName == 'text');
  if (text.attributes.where((a) => a.localName == 'lang').singleOrNull?.value != expected) {
    throw const FormatException('Wrong TEI language');
  }
  final body = text.childElements.singleWhere((e) => e.localName == 'body');
  final result = ImportResult(PackBuilder(info));
  final seen = <String>{};
  for (final section in body.childElements.where((e) => e.localName == 'div')) {
    final n = section.getAttribute('n');
    if (n == null || n.isEmpty || !seen.add(n)) {
      throw const FormatException('Missing or duplicate historical reference');
    }
    final paragraphs = section.childElements
        .where((e) => e.localName == 'p')
        .map((p) => p.innerText);
    if (section.getAttribute('type') == 'proposition') {
      final reading = paragraphs.join('\n\n');
      if (reading.trim().isEmpty) throw const FormatException('Empty proposition');
      final start = result.pack.tokenCount;
      addPassage(result.pack, n, reading);
      // Keep the new reading outside the original text, search and quotation.
      if (info.id == 'neoplatonic.elements-creuzer' && creuzerNotes.containsKey(n)) {
        final (base, citation, continuation) = creuzerNotes[n]!;
        final proof = paragraphs.skip(1).join('\n\n');
        if (sha256.convert(utf8.encode(proof)).toString() != base) {
          throw const FormatException('Creuzer proof differs from the checked selection');
        }
        final last = result.pack.tokenCount - 1;
        result.pack.annotations.add(
          Annotation('note', last, last, {
            'n': 'Creuzer 1822, $citation · AI transcription awaiting review',
            'source': 'Creuzer 1822, $citation · CrispFolio · AI transcription awaiting review',
            'text': continuation,
          }),
        );
      }
      for (final mark in section.childElements.where((e) => e.localName == 'milestone')) {
        final unit = mark.getAttribute('unit');
        final place = mark.getAttribute('n');
        if ((unit == 'creuzer_page' || unit == 'bardenhewer_page') && place != null) {
          result.pack.annotations.add(Annotation('page', start, start, {'n': place}));
        }
      }
    } else {
      for (final (i, p) in paragraphs.indexed) {
        addPassage(result.pack, '$n.${i + 1}', p);
      }
    }
  }
  if (result.pack.passageCount == 0) throw const FormatException('Empty historical witness');
  return result;
}

enum NeoplatonicRelation { proposition, primary, compare, excerpt, commentary }

class NeoplatonicLink {
  const NeoplatonicLink(this.id, this.ref, this.relation, {this.endRef});

  final String id, ref;
  final String? endRef;
  final NeoplatonicRelation relation;

  bool get requiresOpenBuild => id == 'tlg0059.tlg031.plato-eng';

  String get language => switch (id) {
    'neoplatonic.causis-ar' => 'ar',
    'neoplatonic.causis-la' => 'la',
    'neoplatonic.elements-creuzer' ||
    'vetera-novis.proclus-in-platonis-cratylum' ||
    'vetera-commentaries-a.proclus-in-platonis-cratylum-grc' ||
    'tlg0059.tlg031.plato-grc' => 'grc',
    _ => 'en',
  };

  String get title => switch (id) {
    'neoplatonic.causis-ar' || 'neoplatonic.causis-la' => 'Liber de causis',
    'neoplatonic.elements-creuzer' => 'Proclus · Creuzer',
    'neoplatonic.elements-taylor' => 'Proclus · Taylor',
    'neoplatonic.cratylus-taylor' => 'Cratylus · Taylor',
    'neoplatonic.timaeus-taylor' => 'Proclus · Timaeus',
    'tlg0059.tlg031.plato-grc' || 'tlg0059.tlg031.plato-eng' => 'Plato · Timaeus',
    _ => 'Cratylus · Pasquali',
  };
}

final _links = _buildLinks();

Map<(String, String), List<NeoplatonicLink>> _buildLinks() {
  final out = <(String, String), List<NeoplatonicLink>>{};
  String full(String id) => id.contains('.') ? id : 'neoplatonic.$id';
  void add(String a, String x, String b, String y, NeoplatonicRelation kind, [String? end]) {
    (out[(full(a), x)] ??= []).add(NeoplatonicLink(full(b), y, kind, endRef: end));
  }

  for (final line in neoplatonicRows.trim().split('\n')) {
    final [a, x, b, y, name] = line.split('\t');
    final kind = NeoplatonicRelation.values.byName(name);
    add(a, x, b, y, kind);
    // The section view is an additional entry point. Back links use the
    // narrower paragraph, avoiding two buttons for the same Greek bytes.
    if (!a.startsWith('vetera-commentaries-')) add(b, y, a, x, kind);
  }
  for (final line in neoplatonicTimaeusRows.trim().split('\n')) {
    final [ref, first, last] = line.split('\t');
    for (final id in ['tlg0059.tlg031.plato-grc', 'tlg0059.tlg031.plato-eng']) {
      const kind = NeoplatonicRelation.commentary;
      add('timaeus-taylor', ref, id, first, kind, last);
      // The generator checks adjacency in both actual editions.
      for (final column in [first, last]) {
        add(id, column, 'timaeus-taylor', ref, kind);
      }
    }
  }
  return out;
}

/// Only attested endpoints. Unsupported references, notes and unreviewed
/// paragraphs have no fallback based on order or string similarity.
List<NeoplatonicLink> neoplatonicLinks(String id, String ref, {required bool forStore}) {
  if (!id.startsWith('neoplatonic.') &&
      !id.startsWith('vetera-') &&
      !id.startsWith('tlg0059.tlg031.')) {
    return const [];
  }
  final links = _links[(id, ref)];
  if (links == null) return const [];
  return [
    for (final link in links)
      if (!forStore || !link.requiresOpenBuild) link,
  ];
}
