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
  test('paged lookup has stable totals, order and empty terminal page', () async {
    final pack = await CompactLexicalPack.fromBytes(base64Decode(compactFixtureA));
    final all = await pack.lookup('ar', 'كتب', field: CompactLexicalQuery.root);
    final first = await pack.lookupPage('ar', 'كتب', field: CompactLexicalQuery.root, limit: 1);
    final last = await pack.lookupPage(
      'ar',
      'كتب',
      field: CompactLexicalQuery.root,
      offset: 1,
      limit: 1,
    );
    expect(first.total, 2);
    expect(first.hasMore, isTrue);
    expect(last.hasMore, isFalse);
    expect([...first.entries, ...last.entries], all);
    final beyond = await pack.lookupPage('ar', 'كتب', field: CompactLexicalQuery.root, offset: 999);
    expect(beyond.entries, isEmpty);
    expect(beyond.hasMore, isFalse);
    expect(() => pack.lookupPage('ar', 'كتب', offset: -1), throwsArgumentError);
    expect(() => pack.lookupPage('ar', 'كتب', limit: 0), throwsArgumentError);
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
