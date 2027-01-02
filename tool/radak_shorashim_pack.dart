/// Build the Radak Sefer HaShorashim pack from the Sefaria JSONL.gz.
library;
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) throw ArgumentError('Expected input.jsonl.gz output.folio.gz');
  final info = PackInfo(
    id: 'radak-shorashim',
    title: 'Radak · Sefer HaShorashim (ספר השרשים)',
    author: 'Rabbi David Kimchi (Radak)',
    edition: 'Berlin 1847 · Sefaria Public Domain digitization',
    language: 'he',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Rabbi David Kimchi (Radak), Sefer HaShorashim (The Book of Roots), Berlin 1847 edition. '
        'Digital text from Sefaria (https://www.sefaria.org/Sefer_HaShorashim), version '
        '"Sefer HaShorashim, Berlin 1847", source https://www.nli.org.il/he/books/NNL_ALEPH001750891/NLI, '
        'marked Public Domain by Sefaria. Converted to plain text and packed by CrispFolio.',
    source: 'https://www.sefaria.org/Sefer_HaShorashim',
    revision: 'Berlin 1847 · Sefaria Public Domain',
    references: 'lexicon',
    notes: const [
      'Medieval Hebrew root dictionary by Radak (13th c.), covering Biblical and Rabbinic Hebrew and Biblical Aramaic roots.',
      'Faithful plain-text conversion of the Sefaria Berlin 1847 digitization; HTML markup and links removed, line breaks normalized. Entries are roots/headwords with commentary; check the printed edition before quoting.',
      'Raw JSONL with original HTML and derived plain JSONL are mirrored under lexicons/a/radak-shorashim/.',
    ],
  );
  final pack = PackBuilder(info);
  var count = 0;
  final lines = File(args[0]).openRead().transform(gzip.decoder).transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in lines) {
    if (line.trim().isEmpty) continue;
    final row = jsonDecode(line) as Map<String, dynamic>;
    final head = (row['headword'] as String).trim();
    final text = (row['text'] as String).trim();
    if (head.isEmpty || text.isEmpty) continue;
    final id = (row['ref'] as String).replaceAll(' ', '_');
    final start = pack.tokenCount;
    final ref = pack.passage(id);
    pack.annotations.add(Annotation('head', start, start, {'text': head, 'articleLabel': head}));
    pack.token(head, after: '\n', layers: {'lemma': head});
    for (final l in text.split('\n')) {
      if (l.trim().isNotEmpty) pack.token(l.trim(), after: '\n');
    }
    final record = LexicalEntryRecord(
      id: ref,
      headword: head,
      language: 'he',
      senses: [LexicalSenseRecord(id: '$ref.s1', order: 1, definition: text)],
      notes: const ['Sefaria Berlin 1847 Public Domain digitization'],
      structure: 'explicit',
    );
    pack.annotations.add(Annotation('lexical', start, pack.tokenCount, {'json': jsonEncode(record.toJson())}));
    count++;
  }
  final raw = pack.build();
  final open = Pack.open(raw);
  if (open.passageCount != count) throw StateError('passage count mismatch');
  final gz = gzip.encode(raw);
  File(args[1]).writeAsBytesSync(gz);
  stdout.writeln('$count articles · ${raw.length} raw · ${gz.length} gz · ${sha256.convert(gz)}');
}
