import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

const id = 'dodson-greek-lexicon';
const revision = 'b7d73c0eb3aa74f38e58e0106227c2fc009a7053';
const url =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    '$revision/learning/tier-a/dodson-greek-lexicon/dodson.xml';

void main() {
  final entry = catalogue.singleWhere((entry) => entry.info().id == id);

  test('Dodson is a pinned CC0 lexicon available in store builds', () async {
    final info = entry.info();
    expect(info.licence.id, 'CC0-1.0');
    expect(info.licence.availableInCorpus(forStore: true), isTrue);
    expect(info.language, 'grc');
    expect(info.references, 'lexicon');
    expect(info.source, url);
    expect(info.revision, revision);
    expect(info.attribution, contains('Sandborg-Petersen'));
    expect(
      info.notes.join(' '),
      contains('/74f70358d4acfaf2f980bf2feb58ab7115cbbcbc/README-ulrikp.txt'),
    );
    final requested = <String>[];
    await expectLater(
      entry.build((uri, {range}) async {
        requested.add(uri.toString());
        // Correct size but wrong hash must fail before XML parsing.
        return Uint8List(1315372);
      }),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', 'Unverified Dodson XML')),
    );
    expect(requested, [url]);
  });

  final fixture = Platform.environment['DODSON_XML'];
  test('reopen all Dodson entries with their exact labels and distinct learning keys', () async {
    final bytes = await File(fixture!).readAsBytes();
    final result = await entry.build((uri, {range}) async => bytes);
    final pack = Pack.open(result.pack.build());
    expect(pack.info.source, url);
    expect(pack.info.revision, revision);
    expect(pack.passageCount, 5410);
    expect(pack.tokenCount, 5410);
    final entries = XmlDocument.parse(utf8.decode(bytes)).findAllElements('entry');
    final seen = <String>{};
    final repeated = <String>[];
    final spaces = RegExp(r'\s+');
    for (final (i, element) in entries.indexed) {
      final n = element.getAttribute('n')!;
      final parts = n.split(' | ');
      final strong = 'G${parts.last}';
      final orth = element.getElement('orth')!.innerText;
      final definitions = {
        for (final def in element.findElements('def')) def.getAttribute('role')!: def.innerText,
      };
      final full = definitions['full']!;
      final duplicate = !seen.add(strong);
      if (duplicate) repeated.add(strong);
      expect(pack.refs[i], duplicate ? '$strong~2' : strong);
      expect(pack.start(i), i);
      expect(pack.end(i), i + 1);
      expect(pack.layer('n')!.value(i), n);
      expect(pack.layer('orth')!.value(i), orth);
      expect(pack.layer('text')!.value(i), orth);
      expect(pack.layer('lemma')!.value(i), parts.first);
      expect(pack.layer('strong')!.value(i), strong);
      expect(pack.layer('gloss')!.value(i), definitions['brief']);
      expect(pack.layer('definition')!.value(i), full);
      expect(pack.passageText(i), '$orth\n${full.replaceAll(spaces, ' ').trim()}');
    }
    expect(repeated, ['G0030', 'G0518']);
    final deck = LearningDeck(pack);
    expect(deck.total, 5410);
    expect(deck.analysed, 5410);
    expect(deck.words, hasLength(5410));
    expect(deck.words.every((word) => word.gloss.isNotEmpty), isTrue);
  }, skip: fixture == null ? 'Set DODSON_XML to the pinned source file.' : false);
}
