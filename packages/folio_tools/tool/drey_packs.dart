import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_core/folio_core.dart';

/// Rebuild the two catalogue downloads from a verified Drey edition directory.
void main(List<String> args) {
  final edition = Directory(args.single);
  final target = Directory('build/drey')..createSync(recursive: true);

  for (final reading in [true, false]) {
    final name = reading ? 'reading' : 'diplomatic';
    final contents = File(
      '${edition.path}/${reading ? 'reading.json' : 'drey.alto.xml'}',
    ).readAsStringSync();
    final info =
        catalogue.singleWhere((entry) => entry.info().id == 'drey-1819-unified-$name').info()
          ..revision = 'sha256:${sha256.convert(utf8.encode(contents))}';
    final pack = reading ? PackBuilder(info) : importAlto(contents, info).pack;
    if (reading) {
      String pg = '';
      int no = 0, anchor = 0;
      for (final item in (jsonDecode(contents) as List<Object?>).cast<Map<String, Object?>>()) {
        final page = item['start'].toString();
        final text = item['text'] as String;
        if (item['type'] == 'footnote') {
          pack.annotations.add(
            Annotation('note', anchor, anchor, {'kind': 'footnote', 'folio': page, 'text': text}),
          );
          continue;
        }
        anchor = pack.tokenCount;
        if (page != pg) {
          pg = page;
          no = 0;
          pack.annotations.add(Annotation('page', anchor, anchor, {'n': page}));
        }
        addPassage(pack, '$page.${++no}', text);
        pack.annotations.add(
          Annotation('line', anchor, pack.tokenCount, {
            'id': (item['blocks'] as List<Object?>).join(' '),
            'region': item['type'] as String,
          }),
        );
      }
    }
    final bytes = pack.build();
    final re = Pack.open(bytes);
    if (re.refs.length != (reading ? 816 : 6792) || re.tokenCount != (reading ? 50010 : 51812)) {
      throw StateError('Unexpected Drey edition size for $name');
    }
    if (reading &&
        (re.annotations.where((a) => a.type == 'note').length != 153 ||
            !List.generate(
              re.passageCount,
              (i) => re.refs[i],
            ).toSet().containsAll(['title.1', '14.1', '216.1']))) {
      throw StateError('Missing notes or restored Drey passages');
    }
    final file = File('${target.path}/${info.id}.folio.gz')..writeAsBytesSync(gzip.encode(bytes));
    print('${file.path} ${file.lengthSync()}');
  }
}
