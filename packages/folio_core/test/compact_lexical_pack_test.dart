import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import 'compact_lexical_fixture.dart';

void main() {
  test('native fixture retains exact/folded evidence, relations, and examples', () async {
    final pack = await CompactLexicalPack.fromBytes(base64Decode(compactFixtureA));
    final result = await pack.lookup('ar', 'يكتب');
    expect(result.single['lemma'], 'كَتَبَ');
    expect(result.single['match'], 'folded');
    expect((result.single['forms'] as List).single['evidence'], 'generated');
    expect((result.single['relations'] as List).single['targetLemma'], 'كِتَابَة');
    expect((result.single['examples'] as List).single['reference'], 'r6');
    expect(await pack.lookup('ar', 'كتب', field: CompactLexicalQuery.root), hasLength(2));
    expect(await pack.lookup('ar', 'كَتَبَ', fold: false), hasLength(1));
    expect(await pack.lookup('ar', 'كتب', fold: false), isEmpty);
    expect(await pack.lookup('ar', 'غغغغ'), isEmpty);
    expect(await pack.lookup('grc', 'كتب'), isEmpty);
  });
  test('a paged root lookup preserves the complete native order and limits', () async {
    final pack = await CompactLexicalPack.fromBytes(base64Decode(compactFixtureA));
    const root = CompactLexicalQuery.root;
    final all = await pack.lookup('ar', 'كتب', field: root);
    Future<CompactLexicalPage> page(int offset, {int limit = 1}) =>
        pack.lookupPage('ar', 'كتب', field: root, offset: offset, limit: limit);
    final first = await page(0), last = await page(1), past = await page(99);
    expect(first.total, 2);
    expect(first.hasMore, isTrue);
    expect(last.hasMore, isFalse);
    expect(past.entries, isEmpty);
    expect(past.hasMore, isFalse);
    expect([...first.entries, ...last.entries], all);
    expect(() => page(-1), throwsArgumentError);
    expect(() => page(0, limit: 0), throwsArgumentError);
    expect(() => page(0, limit: 1001), throwsArgumentError);
  });
  test('licence gate and truncation fail closed', () async {
    final b = base64Decode(compactFixtureB);
    await expectLater(CompactLexicalPack.fromBytes(b), throwsFormatException);
    if (!storeBuild) {
      final pack = await CompactLexicalPack.fromBytes(b, allowTierB: true);
      expect(pack.source.licence.corpusTier, CorpusTier.b);
    }
    final a = base64Decode(compactFixtureA);
    await expectLater(
      CompactLexicalPack.fromBytes(Uint8List.sublistView(a, 0, a.length - 1)),
      throwsFormatException,
    );
    final broken = Uint8List.fromList(a)..[8] = 3;
    await expectLater(CompactLexicalPack.fromBytes(broken), throwsFormatException);
  });
  test('compact fold does not collapse hamza, weak letters or ta marbuta', () {
    expect(compactLexicalFold('ar', 'ٱِسْتَغْفَر'), 'استغفر');
    expect(compactLexicalFold('ar', 'سُؤَال'), 'سؤال');
    expect(compactLexicalFold('ar', 'عَلَى'), 'على');
    expect(compactLexicalFold('ar', 'مَدْرَسَة'), 'مدرسة');
    expect(compactLexicalFold('grc', 'λόγος'), 'λόγος');
    expect(() => compactLexicalFold('ar', '\u0000'), throwsFormatException);
  });
}
