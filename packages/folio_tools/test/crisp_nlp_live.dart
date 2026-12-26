// Explicit integration test. Set CRISPNLP_EXECUTABLE and FOLIO_HOME to a
// helper and library containing the five pinned models before running it.
import 'dart:convert';
import 'dart:io';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

void main() {
  final library = FolderLibrary.standard();
  for (final sample in const {
    'ar': 'الكتاب على الطاولة.',
    'grc': 'Ὁ παῖς γράφει.',
    'he': 'הכנסת דנה בהצעה.',
    'la': 'In principio erat verbum.',
    'fa': 'این کتاب است.',
  }.entries) {
    final model = crispNlpFor(sample.key)!;
    test('native ${model.id} preserves source spans and returns tags', () async {
      final result = await predictCrispNlp(model, library.modelFile(model.id), sample.value);
      expect(result['text'], sample.value);
      final words = (result['tokens']! as List<Object?>).cast<Json>();
      expect(words.where((t) => t['pos'] != 'X' && t['pos'] != 'PUNCT'), isNotEmpty);
    });
  }
  test('CLI forwards piped vocalized Arabic to the real helper', () async {
    const source = 'قُلْ هُوَ اللَّهُ أَحَدٌ';
    final cli = File('bin/folio.dart').existsSync()
        ? 'bin/folio.dart'
        : 'packages/folio_tools/bin/folio.dart';
    final child = await Process.start(Platform.resolvedExecutable, [cli, 'nlp', 'ar']);
    final errors = child.stderr.transform(utf8.decoder).join();
    final output = child.stdout.transform(utf8.decoder).join();
    child.stdin.add(utf8.encode(source));
    await child.stdin.close();
    expect(await child.exitCode, 0, reason: await errors);
    expect(parseCrispNlp(source, await output)['tokens'], hasLength(4));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
