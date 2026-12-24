import 'package:crispfolio/data/mark.dart';
import 'package:crispfolio/pages/about_page.dart';
import 'package:crispfolio/pages/collections_page.dart';
import 'package:crispfolio/pages/export_page.dart';
import 'package:crispfolio/pages/import_page.dart';
import 'package:crispfolio/pages/lookup_page.dart';
import 'package:crispfolio/pages/marks_page.dart';
import 'package:crispfolio/pages/meaning_page.dart';
import 'package:crispfolio/pages/names_page.dart';
import 'package:crispfolio/pages/quote_page.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:crispfolio/pages/search_page.dart';
import 'package:crispfolio/pages/settings_page.dart';
import 'package:crispfolio/pages/statistics_page.dart';
import 'package:crispfolio/pages/translate_page.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// Every text on the pages that are open, also below the topmost.
Set<String> _texts(WidgetTester tester) {
  final all = <String>{};
  void visit(Element e) {
    if (e.widget case RichText(:final text)) all.add(text.toPlainText());
    if (e.widget case Tooltip(:final message?)) all.add(message);
    e.visitChildren(visit);
  }

  visit(tester.binding.rootElement!);
  return all;
}

void main() {
  testWidgets('nothing stays in the old language, on any page', (tester) async {
    final shelf = await shelfWith([greek(), lexicon()]);
    final pack = await shelf.open('gnt');
    await shelf.setMark(Mark.at(pack, 0, 'A note'));
    await show(tester, shelf, desktop);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    // All are open at once, one above the other. The start is below them.
    for (final page in [
      const AboutPage(),
      const CollectionsPage(),
      ExportPage(pack.info),
      const ImportPage(),
      const LookupPage(),
      const MarksPage(),
      MeaningPage(pack: pack),
      NamesPage(pack: pack),
      const QuotePage(),
      ReaderPage(id: pack.info.id),
      SearchPage(pack: pack, query: 'λογος'),
      const SettingsPage(),
      StatisticsPage(pack: pack),
      TranslatePage(pack: pack, passage: 0),
    ]) {
      navigator.push(MaterialPageRoute<void>(builder: (_) => page)).ignore();
      await tester.pumpAndSettle();
    }
    final english = _texts(tester);
    expect(english, containsAll(['Settings', 'Find a work in the collections', 'Choose files']));

    addTearDown(() => appLanguage = 'en');
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    for (final lang in ['de', 'fr']) {
      shelf.language = lang;
      shelf.speak();
      await tester.pumpAndSettle();
      final shown = _texts(tester);
      rebuild(tester.binding.rootElement!);
      await tester.pumpAndSettle();
      expect(shown.difference(_texts(tester)), isEmpty, reason: lang);
    }
    expect(
      _texts(tester),
      containsAll(['Paramètres', 'Trouver une œuvre dans les collections', 'Choisir des fichiers']),
    );
  });
}
