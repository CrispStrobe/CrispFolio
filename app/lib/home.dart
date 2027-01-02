import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/routes.dart';
import 'data/shelf.dart';
import 'pages/library_page.dart';
import 'pages/learn_page.dart' if (dart.library.js_interop) 'pages/learn_web.dart';
import 'pages/lookup_page.dart' if (dart.library.js_interop) 'pages/lookup_web.dart';
import 'pages/quote_page.dart';
import 'pages/search_all_page.dart';
import 'pages/settings_page.dart' if (dart.library.js_interop) 'pages/settings_web.dart';

import 'parts/hits.dart';
import 'parts/status_bar.dart';
import 'words/words.dart';

class _SelectTabIntent extends Intent {
  const _SelectTabIntent(this.index);
  final int index;
}

/// The main pages, with their menu below on phones and beside them on
/// wider screens.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.initialTab = 0, this.initialSearch});

  final int initialTab;
  final String? initialSearch;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late int _page = widget.initialTab.clamp(0, 5);
  late final Set<int> _mounted = {_page};

  void _selectTab(int index) {
    if (_page == index) return;
    setState(() {
      _page = index;
      _mounted.add(index);
    });
    unawaited(
      SystemNavigator.routeInformationUpdated(uri: Uri.parse(tabRouteName(index)), replace: true),
    );
  }

  List<(IconData, IconData, String, Widget)> get _pages => [
    (Icons.menu_book_outlined, Icons.menu_book, tr('Texts'), const LibraryPage()),
    (
      Icons.search_outlined,
      Icons.search,
      tr('Search'),
      SearchAllPage(initialQuery: widget.initialSearch),
    ),
    (Icons.translate_outlined, Icons.translate, tr('Dictionaries'), const LookupPage()),
    (Icons.format_quote_outlined, Icons.format_quote, tr('Quotations'), const QuotePage()),
    (Icons.tune_outlined, Icons.tune, tr('Settings'), const SettingsPage()),
    (Icons.school_outlined, Icons.school, tr('Learn'), const LearnPage()),
  ];

  static const _shortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.keyK, control: true): _SelectTabIntent(1),
    SingleActivator(LogicalKeyboardKey.keyK, meta: true): _SelectTabIntent(1),
    SingleActivator(LogicalKeyboardKey.digit1, alt: true): _SelectTabIntent(0),
    SingleActivator(LogicalKeyboardKey.digit2, alt: true): _SelectTabIntent(1),
    SingleActivator(LogicalKeyboardKey.digit3, alt: true): _SelectTabIntent(2),
    SingleActivator(LogicalKeyboardKey.digit4, alt: true): _SelectTabIntent(3),
    SingleActivator(LogicalKeyboardKey.digit5, alt: true): _SelectTabIntent(4),
    SingleActivator(LogicalKeyboardKey.digit6, alt: true): _SelectTabIntent(5),
  };

  /// The letters of the names in the bar below: closer together than usual, or
  /// a phone would break the longer German and French ones.
  static TextStyle? _barStyle(BuildContext context) =>
      Theme.of(context).textTheme.labelMedium?.copyWith(fontSize: 11.5, letterSpacing: 0);

  (double, TextScaler, TextDirection, TextStyle?, String)? _namesFitKey;
  bool _namesFitValue = true;

  /// Whether the bar below has room for all [names]. Otherwise it shows only
  /// that of the open page.
  bool _namesFit(BuildContext context, List<String> names, String locale) {
    final width = MediaQuery.sizeOf(context).width;
    // The bar itself lets its letters grow no further.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final direction = Directionality.of(context);
    final style = _barStyle(context);
    final key = (width, scaler, direction, style, locale);
    if (_namesFitKey == key) return _namesFitValue;
    final room = width / names.length;
    final fits = names.every((name) {
      final painter = TextPainter(
        text: TextSpan(text: name, style: style),
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      final ok = painter.width <= room;
      painter.dispose();
      return ok;
    });
    _namesFitKey = key;
    return _namesFitValue = fits;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = FolioWords.of(context);
    final shelf = ShelfScope.read(context);
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final pages = _pages;
    final body = IndexedStack(
      index: _page,
      children: [
        for (var i = 0; i < pages.length; i++)
          _mounted.contains(i) ? pages[i].$4 : const SizedBox.shrink(),
      ],
    );
    final bar = ListenableBuilder(
      listenable: shelf.library,
      builder: (context, _) {
        final items = shelf.items.where((i) => isText(i.info));
        final words = items.fold(0, (n, i) => n + i.words);
        return StatusBar(
          facts: [
            if (items.isNotEmpty)
              Text(
                l10n.plural(
                  items.length,
                  '1 text, {0} words',
                  '{0} texts, {1} words',
                  oneValues: [l10n.grouped(words)],
                  otherValues: [items.length, l10n.grouped(words)],
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        );
      },
    );
    return Shortcuts(
      shortcuts: _shortcuts,
      child: Actions(
        actions: {
          _SelectTabIntent: CallbackAction<_SelectTabIntent>(
            onInvoke: (intent) {
              _selectTab(intent.index);
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          child: Scaffold(
            body: wide
                ? Row(
                    children: [
                      SafeArea(
                        child: NavigationRail(
                          selectedIndex: _page,
                          onDestinationSelected: _selectTab,
                          labelType: NavigationRailLabelType.all,
                          minWidth: 104,
                          destinations: [
                            for (final p in pages)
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
                        onDestinationSelected: _selectTab,
                        labelTextStyle: WidgetStatePropertyAll(_barStyle(context)),
                        labelBehavior:
                            _namesFit(context, [for (final p in pages) p.$3], l10n.language)
                            ? NavigationDestinationLabelBehavior.alwaysShow
                            : NavigationDestinationLabelBehavior.onlyShowSelected,
                        destinations: [
                          for (final p in pages)
                            NavigationDestination(
                              icon: Icon(p.$1),
                              selectedIcon: Icon(p.$2),
                              label: p.$3,
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
