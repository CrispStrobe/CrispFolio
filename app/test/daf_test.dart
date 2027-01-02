import 'dart:convert';

import 'package:crispfolio/data/daf.dart';
import 'package:crispfolio/data/parsha.dart';
import 'package:crispfolio/data/routes.dart';
import 'package:crispfolio/pages/daf_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart' show PackBuilder;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart' show desktop, info, shelfWith, show, tapWord;

const text = {
  'mainText': {'hebrew': 'א ב ג ד'},
  'rashi': {
    'pieces': ['א - ב', 'ג ד'],
  },
  'tosafot': {'hebrew': '<span>א</span> ב'},
};
JsonObject layout(List<int> breaks) => {
  'printed': {
    'columns': {
      'main': {'words': 4, 'breaks': breaks},
      'inner': {
        'words': 5,
        'breaks': [1],
      },
      'outer': {
        'words': 2,
        'breaks': [0],
      },
    },
  },
};
JsonObject piece(JsonObject p) => {'parsed': p};
final pieces = {
  'argument': piece({
    'summary': 'A question about grain',
    'instances': [
      {
        'startSegIdx': 0,
        'endSegIdx': 2,
        'fields': {'title': 'Question', 'summary': 'Test'},
      },
      {
        'startSegIdx': 3,
        'endSegIdx': 3,
        'fields': {'title': 'Answer'},
      },
    ],
  }),
  'argument-overview.synthesis': piece({'synthesis': 'Prior discussion'}),
  'argument-overview.flow': piece({
    'connections': [
      {'from': 1, 'to': 0, 'kind': 'answers', 'note': 'Explanation'},
    ],
  }),
  'halacha': piece({
    'instances': [
      {
        'startSegIdx': 2,
        'fields': {'topic': 'Evidence'},
      },
    ],
  }),
  'halacha.codification::evidence': {
    'instanceLabel': 'Evidence',
    'parsed': {
      'mishnehTorah': {'ref': 'Mishneh Torah, Sanhedrin 1:1'},
    },
  },
  'daf-background.concepts': piece({
    'groups': [
      {
        'terms': [
          for (final t in ['alpha', 'beta', 'c', 'grain']) {'term': t, 'gloss': 'definition'},
        ],
      },
    ],
  }),
};

void main() {
  testWidgets('Bavli roots and online lookups respect separate study pane settings', (
    tester,
  ) async {
    final shelf = await shelfWith([]);
    const id = 'sefaria.bavli.shabbat';
    final b = PackBuilder(info(id, 'he', 'plain'))
      ..passage('31a.1')
      ..token('איתמר')
      ..token('אמר');
    await shelf.add(b.build());
    shelf.studyLayouts['word'] = {'word': 'closed', 'sources': 'hidden'};
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of $id'));
    await tester.pumpAndSettle();
    await tapWord(tester, 'איתמר');
    final root = find.textContaining('Root · אמר');
    expect(root, findsNothing);
    await tester.tap(find.text('Word analysis'));
    await tester.pumpAndSettle();
    expect(root, findsOneWidget);
    await tapWord(tester, 'אמר');
    expect(find.textContaining('Send word to talmud.dev'), findsNothing);
    expect(root, findsNothing);
  });

  test('Common forms, ambiguous words, and opt-in word lookup', () async {
    expect(knownDafWord('דִּכְתִיב:'), ('arc', 'כתב'));
    expect(knownDafWord('אמר'), isNull);
    final client = MockClient((request) async {
      expect(request.url.path, '/api/word-info');
      expect(fields(jsonDecode(utf8.decode(request.bodyBytes)))['word'], 'אמר');
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'info': {'root': 'אמר', 'language': 'hebrew'},
          }),
        ),
        200,
      );
    });
    addTearDown(client.close);
    expect(
      (await DafClient(client, const Daf('shabbat', '31a')).word('אמר', '', ''))['root'],
      'אמר',
    );
  });

  testWidgets('A partial layout falls back to local reading on a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = MockClient((_) async => http.Response('{}', 200));
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: DafPage(daf: const Daf('shabbat', '31a'), local: const ['א ב ג'], client: client),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vilna page'));
    await tester.pumpAndSettle();
    expect(find.text('א ב ג'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('Daf links preserve multi-word names, page side and local pack ID', () {
    for (final name in ['Shabbat', 'Bava Metzia']) {
      final d = Daf.parse(name, '31a')!;
      final r = parseFolioRoute('#${d.route}') as ReadRoute;
      expect(r.id, d.id);
      expect(r.ref, '31a');
    }
    expect(parseFolioRoute('/daf/Shabbat/31c'), isA<HomeTabRoute>());
    expect((parseFolioRoute('/tanach') as ReadRoute).id, 'wlc');
  });
  test('Weekly reading includes Saturday, festival gaps, doubles and regional divergence', () {
    expect(weeklyPortion(DateTime(2026, 12, 26)), 'GEN.47.28');
    expect(weeklyPortion(DateTime(2026, 12, 27)), 'EXO.1.1');
    expect(weeklyPortion(DateTime(2026, 9, 26)), 'GEN.1.1');
    expect(weeklyPortion(DateTime(2022, 4, 30)), 'LEV.16.1');
    expect(weeklyPortion(DateTime(2022, 4, 30), israel: true), 'LEV.19.1');
    expect(weeklyPortion(DateTime(2026, 9, 5)), 'DEU.29.9');
  });
  test('Print plans are inclusive and fail as a unit on mismatched editions', () {
    final page = PrintedDaf.read(text, layout([1]))!;
    expect(page.columns['main'], [
      ['א', 'ב'],
      ['ג', 'ד'],
    ]);
    expect(page.columns['inner']!.last, ['ב', 'ג', 'ד']);
    for (final bad in [
      [-1],
      [3],
      [2, 1],
      [1, 1],
    ]) {
      expect(PrintedDaf.read(text, layout(bad)), isNull);
    }
    expect(
      PrintedDaf.read({
        ...text,
        'rashi': {'hebrew': 'א'},
      }, layout([1])),
      isNull,
    );
  });
  test('Period hints require evidence, and overlap is inclusive', () {
    final n = DafNotes(pieces);
    expect(n.laws(n.sections.last), isEmpty);
    expect(eraOf(n.codes(n.laws(n.sections.first).single['topic']! as String)), 'court');
    expect(
      eraOf({
        'tur': {'ref': 'Tur, Yoreh Deah'},
      }),
      'today',
    );
    expect(eraOf({}), 'unknown');
  });
  testWidgets('Study controls are separate, use only cached notes and defer print', (tester) async {
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      expect(request.url.query, isEmpty);
      return http.Response.bytes(
        utf8.encode(
          jsonEncode(switch (request.url.pathSegments[1]) {
            'daf-view' => {'tractate': 'Shabbat', 'page': '31a', 'pieces': pieces},
            'daf-layout' => {
              'tractate': 'Shabbat',
              'page': '31a',
              ...layout([1]),
            },
            _ => text,
          }),
        ),
        200,
      );
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: DafPage(daf: const Daf('shabbat', '31a'), local: const [], client: client),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Prior discussion'), findsOneWidget);
    expect(paths, ['/api/daf-view/Shabbat/31a']);
    await tester.tap(find.text('Argument map'));
    await tester.pumpAndSettle();
    expect(find.textContaining('answers §1'), findsOneWidget);
    await tester.tap(find.text('Halacha'));
    await tester.pumpAndSettle();
    expect(find.text('Sanhedrin era'), findsOneWidget);
    await tester.tap(find.text('Background'));
    await tester.pumpAndSettle();
    expect(find.text('grain'), findsOneWidget);
    expect(find.text('c'), findsNothing);
    await tester.tap(find.text('More concepts'));
    await tester.pumpAndSettle();
    expect(find.text('c'), findsOneWidget);
    await tester.tap(find.text('Vilna page'));
    await tester.pumpAndSettle();
    expect(find.text('Gemara'), findsOneWidget);
    expect(paths.length, 3);
    expect(tester.takeException(), isNull);
  });
}
