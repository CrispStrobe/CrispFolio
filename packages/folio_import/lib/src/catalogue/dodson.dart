part of '../catalogue.dart';

const _dodsonRepo = 'biblicalhumanities/Dodson-Greek-Lexicon';
const _dodsonRevision = '74f70358d4acfaf2f980bf2feb58ab7115cbbcbc';
const _dodsonBytes = 1315372;
const _dodsonDigest = '39c6cb8053ef0adeffac7bbec1d1bc4f96c69424f8e6668f19b4244d3f234639';
const _dodsonHf = 'b7d73c0eb3aa74f38e58e0106227c2fc009a7053';
final _dodsonSource = Uri.parse(
  'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
  '$_dodsonHf/learning/tier-a/dodson-greek-lexicon/dodson.xml',
);

final _dodsonLexicon = CatalogueEntry(
  _dodsonBytes / 1000000,
  () => PackInfo(
    id: 'dodson-greek-lexicon',
    title: 'Greek–English Lexicon of the New Testament',
    author: 'John Jeffrey Dodson',
    edition: 'Dodson 2010, Sandborg-Petersen 2012, Biblical Humanities XML',
    language: 'grc',
    references: 'lexicon',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'John Jeffrey Dodson, Ulrik Sandborg-Petersen and Biblical Humanities, CC0 1.0',
    source: _dodsonSource.toString(),
    revision: _dodsonHf,
    notes: const [
      'The compiler cites Abbott-Smith 1922, Berry 1897, Souter 1917 and Strong 1890.',
      'Greek lemmas and Strong numbers come from the XML entry labels. Repeated numbers receive a ~2 reference suffix.',
      'Each Greek headword has a brief English gloss and a full definition. Only the headword is a learning token.',
      'https://github.com/$_dodsonRepo/blob/$_dodsonRevision/README-ulrikp.txt',
      'https://github.com/$_dodsonRepo/blob/$_dodsonRevision/LICENSE',
    ],
  ),
  (info, fetch) async {
    final bytes = await fetch.bytes(_dodsonSource);
    if (bytes.length != _dodsonBytes || sha256.convert(bytes).toString() != _dodsonDigest) {
      throw const FormatException('Unverified Dodson XML');
    }
    final root = XmlDocument.parse(utf8.decode(bytes)).rootElement;
    final pack = PackBuilder(info);
    final label = RegExp(r'^(.+) \| ([0-9]{4})$');
    final whitespace = RegExp(r'\s+');
    for (final entry in root.findElements('entry')) {
      final n = entry.getAttribute('n') ?? '';
      final match = label.firstMatch(n);
      final orth = entry.getElement('orth')?.innerText ?? '';
      String definition(String role) =>
          entry
              .findElements('def')
              .where((node) => node.getAttribute('role') == role)
              .singleOrNull
              ?.innerText ??
          '';
      final brief = definition('brief'), full = definition('full');
      if (match == null ||
          !orth.startsWith(match[1]!) ||
          brief.trim().isEmpty ||
          full.trim().isEmpty) {
        throw FormatException('Incomplete Dodson entry: $n');
      }
      final strong = 'G${match[2]}';
      pack.passage(strong);
      // Keep the original cells intact. Only the displayed definition loses
      // XML line wrapping. English prose must not inflate Greek coverage.
      pack.token(
        orth,
        after: '\n${full.replaceAll(whitespace, ' ').trim()}',
        layers: {
          'n': n,
          'orth': orth,
          'lemma': match[1]!,
          'strong': strong,
          'gloss': brief,
          'definition': full,
        },
      );
    }
    if (pack.passageCount != 5410) throw const FormatException('Incomplete Dodson lexicon');
    return ImportResult(pack);
  },
);
