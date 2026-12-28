import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

const revision = '66a42196eb9a4911fad56a3f22ddbbc9df1e4715';
const String? supplementRevision = null;
const prefix = 'learning/tier-b/gltp';
const base = 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve';
const vocabulary = 'gltp-stoffel-epitome-vocabulary';
const translations = {
  'gltp-epictetus-handbook-long': 'George Long',
  'gltp-epictetus-handbook-higginson': 'Thomas Wentworth Higginson',
};

void main() {
  test('GLTP entries are optional Tier B and reject a corrupt source', () async {
    final entries = catalogue.where(
      (entry) => entry.info().source.contains('/$prefix/') || entry.info().id.startsWith('gltp-'),
    );
    if (storeBuild) {
      expect(entries, isEmpty);
      return;
    }
    expect(entries, hasLength(35));
    expect(entries.map((entry) => entry.info().id).toSet(), hasLength(35));
    expect(entries.where((entry) => entry.info().id.startsWith('gltp-')), hasLength(16));
    expect(entries.where((entry) => entry.info().language == 'en'), hasLength(2));
    for (final entry in entries) {
      final info = entry.info();
      final pin = info.id.startsWith('gltp-') ? supplementRevision : revision;
      if (pin == null) {
        expect(info.source, endsWith('/tree/${info.revision}'));
        expect(info.revision, matches(RegExp(r'^[0-9a-f]{40}$')));
      } else {
        expect(info.revision, pin);
        expect(info.source, '$base/$pin/$prefix/${info.id}/source.json');
      }
      expect(info.language, translations.containsKey(info.id) ? 'en' : 'grc');
      if (translations.containsKey(info.id)) expect(info.translator, translations[info.id]);
      expect(info.references, info.id == vocabulary ? 'lexicon' : 'plain');
      expect(info.licence.corpusTier, CorpusTier.b);
      expect(info.licence.availableInCorpus(forStore: true), isFalse);
      final visited = <Uri>[];
      await expectLater(
        entry.build((uri, {range}) async {
          visited.add(uri);
          return Uint8List.fromList(utf8.encode('1.1 λόγος'));
        }),
        throwsFormatException,
      );
      if (pin == null) {
        expect(visited.single.host, 'raw.githubusercontent.com');
        expect(visited.single.pathSegments[2], info.revision);
      } else {
        expect(visited.single.toString(), startsWith('$base/$pin/$prefix/${info.id}/'));
      }
    }
  });

  for (final batch in const [
    (env: 'GLTP_FIXTURE', name: 'sources', pin: revision, count: 19, passages: 3534),
    (
      env: 'GLTP_SUPPLEMENT_FIXTURE',
      name: 'supplement',
      pin: supplementRevision,
      count: 16,
      passages: 18524,
    ),
  ]) {
    final fixture = Platform.environment[batch.env];
    test('GLTP ${batch.name}: reopen every verified edition and preserve each record', () async {
      final registry = File('${fixture!}/learning_gltp_${batch.name}.json');
      final manifest = (jsonDecode(registry.readAsStringSync()) as List<dynamic>)
          .cast<Map<String, dynamic>>();
      expect(manifest, hasLength(batch.count));
      expect(manifest.map((edition) => edition['id']).toSet(), hasLength(batch.count));
      var passages = 0;
      for (final source in manifest) {
        final id = source['id'] as String;
        final files = (source['files'] as List<dynamic>).cast<Map<String, dynamic>>();
        final entry = catalogue.singleWhere((entry) => entry.info().id == id);
        final loaded = <String>[];
        File fixtureFile(Map<String, dynamic> file) => File('$fixture/${file['blob']}.txt');
        final result = await entry.build((uri, {range}) async {
          final name = uri.pathSegments.last;
          loaded.add(name);
          final file = files.singleWhere((file) => file['filename'] == name);
          expect(
            uri.toString(),
            batch.pin == null
                ? 'https://raw.githubusercontent.com/${source['repo']}/${source['source_revision']}/${file['path']}'
                : '$base/${batch.pin}/$prefix/$id/$name',
          );
          final bytes = await fixtureFile(file).readAsBytes();
          expect(sha256.convert(bytes).toString(), file['sha256']);
          expect(bytes.length, file['bytes']);
          return bytes;
        });
        expect(loaded, files.map((file) => file['filename']));
        final pack = Pack.open(result.pack.build());
        final info = pack.info;
        expect(info.revision, batch.pin ?? source['source_revision']);
        expect(
          info.source,
          batch.pin == null
              ? 'https://github.com/${source['repo']}/tree/${source['source_revision']}'
              : '$base/${batch.pin}/$prefix/$id/source.json',
        );
        expect(info.licence.id, source['licence']);
        expect(info.language, source['language']);
        expect(info.author, source['author']);
        expect(info.edition, source['edition']);
        expect(info.title, source['title']);
        if (source.containsKey('translator')) expect(info.translator, source['translator']);
        expect(info.attribution, '${source['credit']}, CC BY-SA 4.0');
        expect(info.notes, contains(source['note']));
        expect(
          info.notes,
          contains(
            'Source: https://github.com/${source['repo']}/tree/${source['source_revision']}',
          ),
        );
        final seen = <String, int>{};
        var i = 0;
        for (final file in files) {
          final lines = fixtureFile(file).readAsLinesSync();
          expect(lines, hasLength(file['rows'] as int));
          if (id == vocabulary) {
            _checkVocabulary(pack, lines);
            i = lines.length - 2;
            continue;
          }
          for (final line in lines) {
            if (line.isEmpty && id == 'gltp-rouse-greek-boy-1909') continue;
            final split = line.indexOf(' ');
            final ref = line.substring(0, split);
            final count = seen.update(ref, (value) => value + 1, ifAbsent: () => 1);
            expect(pack.refs[i], count == 1 ? ref : '$ref~$count', reason: id);
            // The reader trims trailing space. Verify the raw layers too.
            final reconstructed = StringBuffer(pack.lead(i));
            for (var t = pack.start(i); t < pack.end(i); t++) {
              reconstructed
                ..write(pack.layer('text')!.value(t))
                ..write(pack.layer('after')!.value(t));
            }
            expect(reconstructed.toString(), line.substring(split + 1), reason: '$id/$ref');
            i++;
          }
        }
        if (source.containsKey('passages')) expect(i, source['passages']);
        expect(pack.passageCount, i, reason: id);
        passages += i;
        // A byte flip leaves length unchanged. Verify the reader checks the digest.
        await expectLater(
          entry.build((uri, {range}) async {
            final bytes = await fixtureFile(files.first).readAsBytes();
            bytes[0] ^= 1;
            return bytes;
          }),
          throwsFormatException,
        );
      }
      expect(passages, batch.passages);
    }, skip: fixture == null || storeBuild ? 'Supply ${batch.env} in a non-store build.' : false);
  }
}

void _checkVocabulary(Pack pack, List<String> lines) {
  expect(pack.passageCount, 2497);
  expect(pack.tokenCount, 2497);
  final missing = <String>[];
  for (final (i, line) in lines.skip(2).indexed) {
    final cells = line.split('|');
    final lemma = cells[1].trim(), gloss = cells[2].trim();
    expect(pack.refs[i], 'L${i + 3}');
    expect(pack.start(i), i);
    expect(pack.end(i), i + 1);
    expect(pack.layer('text')!.value(i), lemma);
    expect(pack.layer('lemma')!.value(i), lemma);
    expect(pack.layer('gloss')!.value(i), gloss);
    if (gloss.isEmpty) missing.add(lemma);
  }
  expect(missing, ['Ῥώμη, -ης, ἡ']);
  expect(LearningDeck(pack).analysed, 2497);
}
