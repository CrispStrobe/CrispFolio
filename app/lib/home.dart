import 'package:material_ui/material_ui.dart';

import 'data/shelf.dart';
import 'pages/library_page.dart';
import 'pages/lookup_page.dart';
import 'pages/quote_page.dart';
import 'pages/search_all_page.dart';
import 'pages/settings_page.dart';

import 'parts/common.dart';
import 'parts/hits.dart';
import 'parts/status_bar.dart';

/// The main pages, with their menu below on phones and beside them on
/// wider screens.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _page = 0;

  static const _pages = [
    (Icons.menu_book_outlined, Icons.menu_book, 'Texts', LibraryPage()),
    (Icons.search_outlined, Icons.search, 'Search', SearchAllPage()),
    (Icons.translate_outlined, Icons.translate, 'Dictionaries', LookupPage()),
    (Icons.format_quote_outlined, Icons.format_quote, 'Quotations', QuotePage()),
    (Icons.tune_outlined, Icons.tune, 'Settings', SettingsPage()),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final body = IndexedStack(index: _page, children: [for (final p in _pages) p.$4]);
    final items = ShelfScope.of(context).items.where((i) => isText(i.info));
    final words = items.fold(0, (n, i) => n + i.words);
    final bar = StatusBar(
      facts: [
        if (items.isNotEmpty)
          Text(
            '${items.length} ${items.length == 1 ? 'text' : 'texts'}, ${grouped(words)} words',
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
    return Scaffold(
      body: wide
          ? Row(
              children: [
                SafeArea(
                  child: NavigationRail(
                    selectedIndex: _page,
                    onDestinationSelected: (i) => setState(() => _page = i),
                    labelType: NavigationRailLabelType.all,
                    minWidth: 104,
                    destinations: [
                      for (final p in _pages)
                        NavigationRailDestination(
                          icon: Icon(p.$1),
                          selectedIcon: Icon(p.$2),
                          label: Text(p.$3),
                        ),
                    ],
                  ),
                ),
                const VerticalDivider(),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: wide
          ? bar
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The menu below keeps clear of the edge of the screen.
                MediaQuery.removePadding(context: context, removeBottom: true, child: bar),
                NavigationBar(
                  selectedIndex: _page,
                  onDestinationSelected: (i) => setState(() => _page = i),
                  destinations: [
                    for (final p in _pages)
                      NavigationDestination(
                        icon: Icon(p.$1),
                        selectedIcon: Icon(p.$2),
                        label: p.$3,
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}
