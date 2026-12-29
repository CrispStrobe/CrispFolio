import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../words/words.dart';

/// Shows the app in [language], or in that of the device if it is empty.
void speakIn(Shelf shelf, String language) {
  shelf.language = language.isEmpty ? null : language;
  shelf
    ..speak()
    ..saveSettings(quiet: true);
}

/// The languages of the app, as in the settings.
List<(String, String)> languageChoices() => [
  ('', tr('As on this device')),
  for (final MapEntry(:key, :value) in appLanguages.entries) (key, value),
];

/// A button that shows the language of the app and opens the list of all.
class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return PopupMenuButton<String>(
      tooltip: tr('Language of the app'),
      onSelected: (language) => speakIn(shelf, language),
      itemBuilder: (_) => languageItems(shelf),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language, size: 20),
            const SizedBox(width: 4),
            Text(
              shelf.appearance.language.toUpperCase(),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
  }

  static List<PopupMenuEntry<String>> languageItems(Shelf shelf) => [
    for (final (code, name) in languageChoices())
      CheckedPopupMenuItem(value: code, checked: (shelf.language ?? '') == code, child: Text(name)),
  ];
}

/// The same choice where a menu leads to it and there is no room for a button.
Future<void> chooseLanguage(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) {
    final shelf = ShelfScope.of(context);
    return SimpleDialog(
      title: Text(tr('Language of the app')),
      children: [
        for (final (code, name) in languageChoices())
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(context);
              speakIn(shelf, code);
            },
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: (shelf.language ?? '') == code
                      ? Icon(Icons.check, size: 20, semanticLabel: tr('Chosen'))
                      : null,
                ),
                Expanded(child: Text(name)),
              ],
            ),
          ),
      ],
    );
  },
);
