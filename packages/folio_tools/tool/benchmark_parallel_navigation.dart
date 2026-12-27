/// Usage: dart run packages/folio_tools/tool/benchmark_parallel_navigation.dart DIR
/// DIR contains the Genesis and Exodus USFM files named ID.usfm and ID.EXO.usfm.
library;

import 'dart:io';
import 'package:xml/xml.dart';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/src/parallel_navigation.dart';

const editions = <String, (String, String, String)>{
  'eng-kjv': ('en', 'eng', 'db880f1d6925387aed76d8f7736e830ba23f53d15add7198e9864c8028ca509c'),
  'eng-Brenton': (
    'en',
    'original',
    'e2a893272a94fafd20a0efdc7fda0e0c72a2d623ac9d40ca5fd8d29f7d06035a',
  ),
  'latVUC': ('la', 'vul', '90a382c75556ce15c4ba7b6e186f568573e50361ae6e9ac7ab12b45c3ebe9c5a'),
  'arb-vd': ('ar', 'eng', '66786072cb85e8459689f934bcfc8330f637b747d203792a25da942050fe1a76'),
  'grcbrent': (
    'grc',
    'original',
    'ca88d6a58ce9813390be40afad9f93b1b1756a1e010f1d5857d12209ffd30835',
  ),
  'deu1912': ('de', 'eng', '8da2ed271686a720def5d00b302cc7fc3e150200e333b2d065780bfb019b9f4b'),
  'fraLSG': ('fr', 'eng', '2d66ce1a0760fbf2ced54f6a099a69c996415bce41fa079d28c31642871031e0'),
};
const exodus = {
  'fraLSG': 'bf6055c03fcd1245ce59d19ec6b123ee9ef3e9863f9ffc59e6c0aabfc0e033de',
  'latVUC': '51d995d09949fafbd1f30bea0acd12faccb82323429a20ca67410b8f30d66a74',
  'arb-vd': '65c6dc6d3f5ef55c5709f02dd0c89919693b151e3d8a0b25938ace2e9b8811fc',
  'eng-Brenton': 'a542eeecb12694d47adbda782746dd8604ec27001a7ff386c81084a6a98bb31a',
  'deu1912': 'd006885c5c90d4f9a9a706e1626852e998d6d858ef73a654287b1b81df2fec5a',
  'eng-kjv': '33e401b47ac371534d6ff74015aea219fca572c7943a75fdef7c57d124654913',
  'grcbrent': 'a8a3255196adbf0382da118a62d618515dca4b09620adbfdb5004adfcfa53a22',
};
void main(List<String> args) {
  classics(args.single);
  for (final book in ['GEN', 'EXO']) {
    print(book);
    run(args.single, book);
  }
}

void run(String folder, String book) {
  final books = <String, Pack>{}, blind = <String, Pack>{};
  for (final MapEntry(key: id, value: (lang, numbering, digest)) in editions.entries) {
    final file = File(book == 'GEN' ? '$folder/$id.usfm' : '$folder/$id.EXO.usfm');
    if (sha256.convert(file.readAsBytesSync()).toString() !=
        (book == 'GEN' ? digest : exodus[id])) {
      throw FormatException('Changed input $id');
    }
    final info = PackInfo(
      id: id,
      title: id,
      language: lang,
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'eBible.org',
      source: 'https://ebible.org/details.php?id=$id',
      references: 'bible',
      numbering: book == 'EXO' && numbering == 'original' ? 'lxx' : numbering,
    );
    final pack = Pack.open(
      importUsfm([file.readAsStringSync()], info, strongs: false).pack.build(),
    );
    books[id] = pack;
    final copy = PackBuilder.from(
      pack,
      info: PackInfo.fromJson({...info.toJson(), 'references': 'plain'}),
    );
    var i = 0;
    copy.rename((_) => '$id-${i++}');
    blind[id] = Pack.open(copy.build());
  }
  void check(String a, String b) {
    final x = books[a]!, y = books[b]!;
    final index = ParallelIndex(blind[a]!, blind[b]!);
    final numbered = ParallelIndex(x, y);
    var n = 0, base = 0, hits = 0, near = 0, missing = 0, ordinal = 0;
    for (var i = 0; i < x.passageCount; i++) {
      final expected = alongside(x, i, y).where((p) => y.end(p) > y.start(p)).toList();
      final refs = numbered.at(i).choices.map((h) => h.passage).toList();
      if (x.start(i) == x.end(i) || expected.length != 1) {
        missing++;
        continue;
      }
      if (refs.length != 1 || refs.single != expected.single) {
        throw StateError('Reference mismatch');
      }
      final position = ((x.start(i) + x.end(i)) / 2 * y.tokenCount / x.tokenCount).round().clamp(
        0,
        y.tokenCount - 1,
      );
      if (expected.single == i) ordinal++;
      if (y.passageOf(position) == expected.single) base++;
      final choices = index.at(i).choices;
      if (choices.isNotEmpty && choices.first.passage == expected.single) hits++;
      if (choices.any((c) => c.passage == expected.single)) near++;
      n++;
    }
    print(
      '$a -> $b: $ordinal ordinal, $base position, $hits first, $near in previews of $n, $missing excluded',
    );
  }

  for (final id in editions.keys.where((id) => !id.startsWith('eng-'))) {
    final en = id == 'grcbrent' ? 'eng-Brenton' : 'eng-kjv';
    check(id, en);
    check(en, id);
  }
}

const teiHashes = {
  'phi0448.phi001.perseus-lat2': '56a4e44f8a0ba3416980ed6b8ae82d51a621b9c5288658fe7fa63d6d50e1edab',
  'phi0448.phi001.perseus-eng2': 'fa4aa7c8892d986e6a12660c39ff2906d7295a7fee915fc2e23cf54d65b52d7c',
  'tlg0012.tlg001.perseus-eng3': '25dd23bced50680e2a4b62ed5a7b4f217fb4543745406557509ef2fb2c8ad53f',
  'tlg0012.tlg001.perseus-grc2': '16c9c6cf77748fc6a1cf7fa97fce788d1c71a61642271de02aaca7dadaa8f2bd',
};

Map<String, String> sections(String folder, String id) {
  final file = File('$folder/$id.xml');
  if (sha256.convert(file.readAsBytesSync()).toString() != teiHashes[id]) {
    throw FormatException('Changed input $id');
  }
  final root = XmlDocument.parse(file.readAsStringSync());
  final out = <String, String>{};
  for (final book
      in root
          .findAllElements('div')
          .where((e) => e.getAttribute('subtype')?.toLowerCase() == 'book')) {
    String key(XmlElement e) => '${book.getAttribute('n')}.${e.getAttribute('n')}';
    if (id.endsWith('grc2')) {
      String? card;
      for (final e in book.descendantElements) {
        if (e.getAttribute('unit') == 'card') card = key(e);
        if (e.name.local == 'l' && card != null) out[card] = '${out[card] ?? ''} ${e.innerText}';
      }
    } else {
      for (final d in book.findAllElements('div')) {
        if (['chapter', 'card'].contains(d.getAttribute('subtype'))) out[key(d)] = d.innerText;
      }
    }
  }
  return out;
}

void classics(String folder) {
  for (final (id, lang, english) in [
    ('phi0448.phi001.perseus-lat2', 'la', 'phi0448.phi001.perseus-eng2'),
    ('tlg0012.tlg001.perseus-grc2', 'grc', 'tlg0012.tlg001.perseus-eng3'),
  ]) {
    final a = sections(folder, id), b = sections(folder, english);
    Pack build(String language, Map<String, String> parts) {
      final info = PackInfo(
        id: language,
        title: language,
        language: language,
        licence: Licence.parse('LicenseRef-Unknown'),
        attribution: 'Perseus Digital Library',
        source: 'local',
      );
      return Pack.open(
        importPlain(
          parts.values.map((t) => t.replaceAll(RegExp(r'\s+'), ' ').trim()).join('\n\n'),
          info,
        ).pack.build(),
      );
    }

    for (final drop in [false, true]) {
      final other = {
        for (final (i, e) in b.entries.indexed)
          if (!drop || (i + 1) % 37 != 0) e.key: e.value,
      };
      final x = build(lang, a), y = build('en', other);
      if (x.passageCount != a.length || y.passageCount != other.length || a.isEmpty || b.isEmpty) {
        throw StateError('Unexpected divisions');
      }
      for (final (src, dst, left, right) in [
        (x, y, a.keys.toList(), other.keys.toList()),
        (y, x, other.keys.toList(), a.keys.toList()),
      ]) {
        final index = ParallelIndex(src, dst);
        var n = 0, hits = 0, base = 0, any = 0, ordinal = 0;
        for (final (i, ref) in left.indexed) {
          final expected = right.indexOf(ref);
          if (expected < 0) continue;
          if (expected == i) ordinal++;
          final choices = index.at(i).choices;
          if (choices.isNotEmpty && choices.first.passage == expected) hits++;
          if (choices.any((c) => c.passage == expected)) any++;
          if (dst.passageOf(
                ((src.start(i) + src.end(i)) / 2 * dst.tokenCount / src.tokenCount).round().clamp(
                  0,
                  dst.tokenCount - 1,
                ),
              ) ==
              expected) {
            base++;
          }
          n++;
        }
        print(
          '$id drop=$drop $ordinal ordinal ${src.info.language} -> ${dst.info.language}: $base position, $hits first, $any in previews of $n, ${left.length - n} excluded',
        );
      }
    }
  }
}
