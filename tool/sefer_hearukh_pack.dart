/// Build the Sefer HeArukh (Lublin 1883, Sefaria Public Domain) pack.
library;
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) throw ArgumentError('Expected input.jsonl.gz output.folio.gz');
  final info = PackInfo(
    id: 'sefer-hearukh',
    title: 'Sefer HeArukh · הערוך (Rabbinic dictionary)',
    author: 'Rabbi Natan ben Yehiel',
    edition: 'Lublin 1883 · Sefaria Public Domain digitization',
    language: 'he',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Rabbi Natan ben Yehiel, Sefer HeArukh (the Arukh), Lublin 1883 edition. Digital text '
        'from Sefaria (https://www.sefaria.org/Sefer_HeArukh), version "Sefer HeArukh, Lublin 1883", '
        'marked Public Domain by Sefaria. Converted to plain text and packed by CrispFolio.',
    source: 'https://www.sefaria.org/Sefer_HeArukh',
    revision: 'Lublin 1883 · Sefaria Public Domain',
    references: 'lexicon',
    notes: const [
      'Earliest comprehensive dictionary of rabbinic literature (compiled c. 1100), covering Talmudic Hebrew, Aramaic and loanwords with German/Yiddish glosses in the Lublin 1883 edition.',
      'Plain-text conversion of the Sefaria Public Domain digitization; HTML markup/links removed, line breaks normalized. Check the printed edition before quoting.',
      'Raw JSONL with original HTML and metadata are mirrored under lexicons/a/sefer-hearukh/.',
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
    final id = (row['id'] as String).replaceAll(' ', '_');
    final start = pack.tokenCount;
    final ref = pack.passage('he-$id');
    pack.annotations.add(Annotation('head', start, start, {'text': head, 'articleLabel': head}));
    pack.token(head, after: '\n', layers: {'lemma': head});
    for (final l in text.split('\n')) {
      if (l.trim().isNotEmpty) pack.token(l.trim(), after: '\n');
    }
    final record = LexicalEntryRecord(
      id: ref, headword: head, language: 'he',
      senses: [LexicalSenseRecord(id: '$ref.s1', order: 1, definition: text)],
      notes: const ['Sefaria Lublin 1883 Public Domain digitization'],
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
