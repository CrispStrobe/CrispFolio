// Run from app/ with "flutter test tool/reader_profile_test.dart" in two
// checkouts. Use the same test file, an empty temporary FOLIO_PROFILE_DIR
// and FOLIO_PROFILE_STEP=seed in the old checkout, then =reopen in the new.
// Only the seed step downloads published editions. Never use a real profile.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crispfolio/data/storage_io.dart' show openFolderStorage;
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import '../test/support.dart' show shelfWith;

const _editions = {
  'otzar-etext-b.sefer-ha-riqmah-wikisource': 'he',
  'otzar-etext-b.mikhlol-wikisource': 'he',
  'otzar-etext-b.sefer-ha-shorashim-wikisource': 'he',
  'judaica-etext-b.kaufmann-2017-mishnah-berakhot': 'he',
  'ref-transcriptions.f004': 'de',
};

Future<ImportResult> _download(String id) async {
  final collection = collections.singleWhere((c) => c.id == id.split('.').first);
  final work = (await worksOf(collection)).singleWhere((w) => w.id == id);
  final client = HttpClient();
  try {
    return await collection.entry(work).build((uri, {range}) async {
      expect(uri.scheme, 'https');
      expect(range, isNull);
      final response = await (await client.getUrl(uri)).close();
      expect(response.statusCode, HttpStatus.ok, reason: id);
      final bytes = BytesBuilder(copy: false);
      await response.forEach(bytes.add);
      return bytes.takeBytes();
    });
  } finally {
    client.close(force: true);
  }
}

void main() {
  final step = Platform.environment['FOLIO_PROFILE_STEP'];
  final path = Platform.environment['FOLIO_PROFILE_DIR'];
  test('published editions and review settings on disk ($step)', () async {
    expect(step, anyOf('seed', 'reopen'));
    expect(path, isNotNull);
    expect(path, isNotEmpty);
    final root = Directory(path!);
    final folder = Directory('$path/reader-profile');
    final snapshot = File('$path/expected.json');
    final seed = step == 'seed';
    if (seed) {
      expect(await root.list().isEmpty, isTrue, reason: 'Use an empty temporary directory');
      await folder.create();
    } else {
      expect(await snapshot.exists(), isTrue);
    }
    // Fetch first. The Flutter binding blocks real HTTP for the remainder
    // of the test, including the entire reopen step.
    final books = <ImportResult>[];
    if (seed) {
      for (final id in _editions.keys) {
        books.add(await _download(id));
      }
    }
    TestWidgetsFlutterBinding.ensureInitialized();
    final shelf = await shelfWith(books, storage: openFolderStorage(folder));
    addTearDown(shelf.dispose);
    if (seed) {
      await shelf.selectLearner('Reader');
      await shelf.updateLearningProfile(
        (p) =>
            p.setPreferences(const LearningPreferences(skill: LearningSkill.syntax, newLimit: 8)),
      );
    }
    final prefs = (await shelf.openLearningProfile()).preferences;
    expect(shelf.activeLearner, 'Reader');
    expect(prefs.newLimit, 8);
    expect(prefs.skill, LearningSkill.syntax);
    final result = <String, Object>{};
    for (final MapEntry(key: id, value: language) in _editions.entries) {
      expect(shelf.has(id), isTrue, reason: id);
      final pack = await shelf.open(id);
      expect(pack.info.language, language);
      expect(pack.passageCount, greaterThan(0));
      final text = List.generate(pack.passageCount, pack.passageText);
      expect(text.any((s) => s.trim().isNotEmpty), isTrue);
      result[id] = text;
      // ignore: avoid_print
      print('$step $id ${text.length} passages');
    }
    if (seed) {
      await snapshot.writeAsString(jsonEncode(result));
    } else {
      expect(result, jsonDecode(await snapshot.readAsString()));
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}
