import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/src/cancel.dart';
import 'package:folio_tools/src/compact_lexical_examples.dart';
import 'package:folio_tools/src/library.dart';
import 'package:test/test.dart';

PackInfo _info(
  String id, {
  String language = 'ar',
  String licence = 'CC-BY-4.0',
  String references = 'plain',
  String attribution = 'Editor',
  String source = 'https://example.org/edition',
}) => PackInfo(
  id: id,
  title: 'Book $id',
  author: 'Writer',
  language: language,
  licence: Licence.parse(licence),
  references: references,
  attribution: attribution,
  source: source,
  edition: 'Second edition',
  revision: 'r2',
);

Pack _book(PackInfo info, [List<String> passages = const ['كتب رسالة.']]) {
  final builder = PackBuilder(info);
  for (final (p, text) in passages.indexed) {
    addPassage(builder, '1.${p + 1}', text);
  }
  return Pack.open(builder.build());
}

Pack _pair({
  PackInfo? metadata,
  bool indexed = false,
  bool reverse = false,
  String sourceAuthor = 'Faris',
  String targetAuthor = 'Ben',
  String targetLicence = 'CC-BY-2.0-FR',
  String? wrongLink,
}) {
  final ar = '17\tara\tكتب رسالة.\t$sourceAuthor\t\\N\t\\N\tCC-BY-2.0-FR';
  final en = '27\teng\tHe wrote a letter.\t$targetAuthor\t\\N\t\\N\t$targetLicence';
  final builder = importTatoeba(
    metadata ??
        _info(
          reverse ? 'tatoeba-en-ar' : 'tatoeba-ar-en',
          language: reverse ? 'en' : 'ar',
          licence: 'CC-BY-2.0-FR',
          source: 'https://tatoeba.org',
        ),
    source: reverse ? en : ar,
    translation: reverse ? ar : en,
    links: '17\t27',
    sourceLanguage: reverse ? 'en' : 'ar',
    translationLanguage: reverse ? 'ar' : 'en',
  ).pack;
  if (wrongLink != null) builder.annotations.first.data['links'] = wrongLink;
  if (indexed) {
    final values = List.filled(builder.tokenCount, '');
    for (final a in builder.annotations) {
      values[a.start] = jsonEncode(a.data);
    }
    builder.layer('tatoeba-credit~', values);
    // The lookup must not need to decode the full annotations table.
    builder.annotations.clear();
  }
  return Pack.open(builder.build());
}

class _Shelf implements TransientLibrary {
  _Shelf(this.packs, this.read);
  @override
  final List<PackInfo> packs;
  final Pack Function(String) read;
  final opened = <String>[];

  @override
  Future<Pack> open(String id) => throw StateError('Should use transient access');
  @override
  Future<Pack> openTransient(String id) async {
    opened.add(id);
    return read(id);
  }
}

void main() {
  test('exact spelling first, then conservative folding, preserving original text', () async {
    final book = _book(_info('prose'), [
      'أين القلم؟ كَتَبَ زيدٌ رسالة. ذهب زيد.',
      'كتب جملة! ثم كتب جملتين.',
      'كتب جملة!',
      'كتبت رسالة.',
    ]);
    final results = await compactLexicalExamples(MemoryLibrary([book]), ' كتب ');
    expect(results.map((e) => e.text), ['كتب جملة!', 'كَتَبَ زيدٌ رسالة.']);
    final strict = await compactLexicalExamples(MemoryLibrary([book]), 'كتب', exact: true);
    expect(strict.map((e) => e.text), ['كتب جملة!']);
    final hit = results.first;
    expect((hit.id, hit.ref, hit.passage), ('prose', '1.2', 1));
    expect(hit.credit, 'Editor · CC BY 4.0 · https://example.org/edition');
    expect(hit.citation, 'Writer · Book prose · Second edition · 1.2 · r2');
    expect(hit.translation, isNull);
  });

  test('does not conflate hamza seats, maqsura, or ta marbuta', () async {
    final library = MemoryLibrary([
      _book(_info('ar'), ['أمن علي في هذه المدرسة.']),
    ]);
    for (final query in ['امن', 'على', 'المدرسه']) {
      expect(await compactLexicalExamples(library, query), isEmpty, reason: query);
    }
    expect(await compactLexicalExamples(library, 'أَمِنَ'), hasLength(1));
  });

  test('bounds unpunctuated passages and stops at passage boundaries', () async {
    final extra = List.filled(90, 'هنا').join(' ');
    final library = MemoryLibrary([
      _book(_info('long'), ['$extra كتب $extra', 'بداية أخرى.']),
    ]);
    final hit = (await compactLexicalExamples(library, 'كتب')).single;
    expect(hit.text, startsWith('… هنا'));
    expect(hit.text, endsWith('هنا …'));
    expect(hit.text, contains(' كتب '));
    expect(hit.text.split(' '), hasLength(35));
  });

  test('queries only eligible editions and rechecks the opened pack', () async {
    final library = _Shelf(
      [
        _info('dictionary', references: 'lexicon'),
        _info('paradigm', references: 'forms'),
        _info('fr', language: 'fr'),
        _info('translated-machine'),
        _info('uncredited', attribution: ''),
        _info('no-source', source: ''),
        _info('unknown', licence: 'LicenseRef-Unknown'),
        _info('nd', licence: 'LicenseRef-Tanzil-Verbatim'),
        _info('tier-b', licence: 'CC-BY-SA-4.0'),
        _info('changed'),
        _info('missing'),
        _info('wrong-id'),
        _info('ok', language: 'ar-EG'),
      ],
      (id) => switch (id) {
        'missing' => throw const FormatException('bad file'),
        'wrong-id' => _book(_info('different')),
        'changed' => _book(_info(id, licence: 'CC-BY-SA-4.0')),
        _ => _book(_info(id)),
      },
    );
    final result = await compactLexicalExamples(library, 'كتب');
    expect(result.single.id, 'ok');
    expect(library.opened, ['changed', 'missing', 'wrong-id', 'ok']);
  });

  test('tier B requires opt-in and remains excluded from store builds', () async {
    final library = MemoryLibrary([
      _book(_info('nc', licence: 'CC-BY-NC-4.0')),
      _book(_info('nd', licence: 'LicenseRef-QuranEnc')),
    ]);
    expect(await compactLexicalExamples(library, 'كتب'), isEmpty);
    final results = await compactLexicalExamples(library, 'كتب', allowTierB: true);
    expect(results.map((e) => e.id), storeBuild ? <String>[] : ['nc']);
  });

  test('prefers the open edition, diversifies, and respects both limits', () async {
    final library = _Shelf([
      _info('a'),
      _info('b'),
      _info('c'),
    ], (id) => _book(_info(id), ['كتب هنا $id.', 'كتب جيدا $id.']));
    for (final query in ['', 'write', 'كتب رسالة', 'كتب!', 'ـ']) {
      expect(await compactLexicalExamples(library, query), isEmpty);
    }
    expect(await compactLexicalExamples(library, 'كتب', limit: 0), isEmpty);
    expect(library.opened, isEmpty);
    final result = await compactLexicalExamples(library, 'كتب', preferredId: 'c', maxPacks: 2);
    expect(library.opened, ['c', 'a']);
    expect(result.map((e) => e.id), ['c', 'a', 'c']);
  });

  test('propagates cancellation before and during reads', () async {
    final token = CancellationToken();
    final library = _Shelf([_info('a'), _info('b')], (id) {
      token.cancel();
      return _book(_info(id));
    });
    await expectLater(
      compactLexicalExamples(library, 'كتب', cancel: token),
      throwsA(isA<CancelledException>()),
    );
    await expectLater(
      runWithCancellation(token, () => compactLexicalExamples(library, 'كتب')),
      throwsA(isA<CancelledException>()),
    );
    expect(library.opened, ['a']);
  });

  for (final indexed in [true, false]) {
    test('direct Tatoeba links retain both credits (indexed = $indexed)', () async {
      final pair = _pair(indexed: indexed);
      final result = await compactLexicalExamples(MemoryLibrary([pair]), 'كتب');
      final hit = result.single;
      expect((hit.text, hit.translation), ('كتب رسالة.', 'He wrote a letter.'));
      expect(
        (hit.ref, hit.sentenceId, hit.translationId, hit.translationLanguage),
        ('17.ar', '17', '27', 'en'),
      );
      expect(hit.source, 'https://tatoeba.org/en/sentences/show/17');
      expect(hit.credit, contains('Faris · ${hit.source}'));
      expect(
        hit.credit,
        contains('CC-BY-2.0-FR · https://creativecommons.org/licenses/by/2.0/fr/'),
      );
      expect(hit.translationCredit, contains('Ben · https://tatoeba.org/en/sentences/show/27'));
    });
  }

  test('Arabic can be the translation, with CC0 on the other side', () async {
    final pair = _pair(reverse: true, targetAuthor: r'\N', targetLicence: 'CC0-1.0');
    final hit = (await compactLexicalExamples(MemoryLibrary([pair]), 'كتب')).single;
    expect(hit.passage, 1);
    expect(hit.credit, contains('Faris'));
    expect(
      hit.translationCredit,
      contains('CC0-1.0 · https://creativecommons.org/publicdomain/zero/1.0/'),
    );
  });

  test('a renamed indexed Tatoeba pack still needs both sentence credits', () async {
    final renamed = _pair(metadata: _info('local-copy'), indexed: true, targetAuthor: '');
    expect(renamed.hasLayer('tatoeba-credit~'), isTrue);
    final library = MemoryLibrary([renamed]);
    expect(await compactLexicalExamples(library, 'كتب'), isEmpty);
  });

  test('cannot fall back to pack-level credit for a broken sentence pair', () async {
    for (final pack in [
      _pair(sourceAuthor: r'\N'),
      _pair(targetAuthor: '', indexed: true),
      _pair(targetLicence: 'CC-BY-NC-4.0'),
      _pair(targetLicence: 'Unknown'),
      _pair(wrongLink: '37'),
      _book(_info('tatoeba-ar-de')),
    ]) {
      expect(await compactLexicalExamples(MemoryLibrary([pack]), 'كتب', allowTierB: true), isEmpty);
    }
  });
}
