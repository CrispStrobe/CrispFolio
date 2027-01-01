import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('Arabic conjugation opens to the selected aspect and separates edition forms', (
    tester,
  ) async {
    final text = PackBuilder(info('munqidh', 'ar', 'plain'))
      ..passage('1.7')
      ..token(
        'يكتب',
        after: ' ',
        layers: {
          'camelCandidates': jsonEncode([
            {
              'lex': 'كَتَب',
              'root': 'ك.ت.ب',
              'diac': 'يَكْتُبُ',
              'pos': 'verb',
              'asp': 'i',
              'mod': 'i',
              'vox': 'a',
              'gen': 'm',
              'num': 's',
              'per': '3',
            },
          ]),
        },
      )
      ..token('رسالة', after: '.');
    final shelf = await shelfWith([ImportResult(text)]);
    await show(tester, shelf, desktop, route: '/read/munqidh/1.7');
    await tapWord(tester, 'يكتب');
    await tapVisible(tester, find.byTooltip('Conjugation'));
    expect(find.text('Active · generated'), findsOneWidget);
    expect(find.byType(DataTable), findsNWidgets(2));
    final tabs = find.descendant(of: find.byType(AlertDialog), matching: find.byType(ChoiceChip));
    expect(tabs, findsNWidgets(3));
    expect(tester.widget<ChoiceChip>(tabs.at(1)).selected, isTrue);
    await tapVisible(tester, tabs.first);
    expect(tester.widget<ChoiceChip>(tabs.first).selected, isTrue);
    expect(find.text('CAMeL Morph · forms in this edition'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));
    expect(tester.takeException(), isNull);
  });
}
