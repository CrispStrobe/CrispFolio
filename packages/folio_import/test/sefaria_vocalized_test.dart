import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final collection = collections.singleWhere((c) => c.id == 'sefaria-vocalized');
  test('the pointed collection keeps per-edition rights and searchable translator names', () async {
    final works = await worksOf(collection);
    expect(works, hasLength(37));
    expect(works.map((work) => work.id).toSet(), hasLength(37));
    for (final commentary in ['Kli Yakar', 'Or HaChaim', 'Ramban', 'Sforno']) {
      expect(works.where((work) => work.title.startsWith('$commentary on ')), hasLength(5));
    }
    expect(collection.closedToBrowsers, isFalse);
    expect(worksWith(works, 'Solomon ibn Gabirol'), hasLength(2));
    expect(worksWith(works, 'Warsaw 1885').single.title, 'The Wisdom of Solomon');
    const publicDomain = {
      'pirkei-derabbi-eliezer',
      'azharot-of-solomon-ibn-gabirol',
      'keter-malkhut',
      'sefer-hamitzvot-of-rasag',
      'the-wisdom-of-solomon',
      'pesach-haggadah',
    };
    expect(worksWith(works, 'Judah ibn Tibbon').single.title, 'Duties of the Heart');
    expect(worksWith(works, 'חובות הלבבות').single.title, 'Duties of the Heart');
    for (final work in works) {
      final entry = entryOf(collection.entry(work).ticket);
      final info = entry.info();
      expect(info.language, 'he');
      expect(info.licence.storeSafe, isTrue);
      expect(
        info.licence.id,
        publicDomain.contains(work.id.split('.').last) ? 'LicenseRef-Public-Domain' : 'CC0-1.0',
      );
      final [path, digest, source] = work.place.split('|');
      expect(path, endsWith('/sefaria-vocalized/he-json.json'));
      expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(source, contains('/Hebrew/'));
      expect(info.attribution, contains('Sefaria'));
      // Reject changed bytes before attempting to interpret the contents.
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.host, 'huggingface.co');
          expect(
            uri.path,
            '/datasets/cstr/crispfolio-sources/resolve/'
            'd11db1a9ffda71abe68f26daa5afb88e03022364/$path',
          );
          return utf8.encode('{"text":["אחר"]}');
        }),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains(work.title))),
      );
    }
  });

  test('pointed Sefaria files preserve vowels in named and numbered sections', () async {
    for (final (source, ref) in [
      ('{"text":{"Preface":["<b>חֹכְמָה</b>"]}}', 'Preface.1'),
      ('{"text":[["חֹכְמָה"]]}', '1.1'),
    ]) {
      final bytes = utf8.encode(source);
      final digest = sha256.convert(bytes);
      final work = Work('sefaria-vocalized.test\the\t1\t\tTest\t\tauthors/a.json|$digest|a.json');
      final result = await collection.entry(work).build((uri, {range}) async => bytes);
      final pack = Pack.open(result.pack.build());
      expect(pack.passageCount, 1);
      expect(pack.refs[0], ref);
      expect(pack.passageText(0), 'חֹכְמָה');
    }
  });

  test('nested pointed passages keep their tokens and original line numbers', () async {
    // Rasag has unnamed sections and initials styled separately from the
    // word. Other editions wrap whole verses in small type or use dividers.
    final source = jsonEncode({
      'text': {
        'Positive Commandments': {
          '': ['<big><strong>אֶ</strong></big>ת יְיָ'],
        },
        'Magid': {
          'The Ten Plagues': ['<small>דָּם</small>', '-----', 'בָּרָד<br/>אַרְבֶּה'],
        },
      },
    });
    final bytes = utf8.encode(source);
    final digest = sha256.convert(bytes);
    final work = Work('sefaria-vocalized.test\the\t1\t\tTest\t\tauthors/a.json|$digest|a.json');
    final result = await collection.entry(work).build((uri, {range}) async => bytes);
    final pack = Pack.open(result.pack.build());
    expect(result.warnings, {'part without words left out': 1});
    expect(pack.passageCount, 3);
    expect(pack.refs[0], 'Positive Commandments.1');
    expect(pack.refs[1], 'Magid.The Ten Plagues.1');
    expect(pack.refs[2], 'Magid.The Ten Plagues.3');
    expect(pack.tokenCount, 5);
    expect(pack.layer('text')!.value(0), 'אֶת');
    expect(pack.passageText(1), 'דָּם');
    // As the edition has them, each on its line.
    expect(pack.passageText(2), 'בָּרָד\nאַרְבֶּה');
  });
}
