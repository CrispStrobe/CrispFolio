import 'package:material_ui/material_ui.dart';

import 'pages/library_page.dart';
import 'pages/lookup_page.dart';
import 'pages/quote_page.dart';
import 'pages/search_all_page.dart';
import 'pages/settings_page.dart';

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
          ? null
          : NavigationBar(
              selectedIndex: _page,
              onDestinationSelected: (i) => setState(() => _page = i),
              destinations: [
                for (final p in _pages)
                  NavigationDestination(icon: Icon(p.$1), selectedIcon: Icon(p.$2), label: p.$3),
              ],
            ),
    );
  }
}
