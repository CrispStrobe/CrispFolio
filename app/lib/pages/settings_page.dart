import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/service_settings.dart';
import '../theme.dart';
import '../words/words.dart';
import 'about_page.dart';
import 'marks_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return PageFrame(
      title: tr('Settings'),
      children: [
        SectionTitle(tr('Text size')),
        Slider(
          value: shelf.textSize.clamp(14, 34),
          min: 14,
          max: 34,
          divisions: 20,
          label: '${shelf.textSize.round()}',
          semanticFormatterCallback: (v) => tr('Text size {0}', [v.round()]),
          onChanged: shelf.previewTextSize,
          onChangeEnd: (v) {
            shelf.textSize = v;
            shelf.saveSettings();
          },
        ),
        Text('Ἐν ἀρχῇ ἦν ὁ λόγος', style: readingStyle(context, 'grc', shelf.textSize)),
        Text(
          'בְּרֵאשִׁ֖ית בָּרָ֣א אֱלֹהִ֑ים',
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.left,
          style: readingStyle(context, 'hbo', shelf.textSize),
        ),
        Text(
          'بشنو این نی چون شکایت می‌کند',
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.left,
          style: readingStyle(context, 'fa', shelf.textSize),
        ),
        SectionTitle(tr('Languages you read, for translations and dictionaries')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(key: code, value: name) in readerLanguages.entries)
              FilterChip(
                label: Text(shelf.readers.firstOrNull == code ? tr('{0}, first', [name]) : name),
                selected: shelf.readers.contains(code),
                onSelected: (on) {
                  // The one chosen last comes last, so the order can be made.
                  final readers = [...shelf.readers]..remove(code);
                  if (on) readers.add(code);
                  if (readers.isEmpty) return;
                  shelf.readers = readers;
                  shelf.saveSettings();
                },
              ),
          ],
        ),
        SectionTitle(tr('Translation service')),
        const ServiceSettings(),
        SectionTitle(tr('Language of the app')),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: '', label: Text(tr('As on this device'))),
            for (final MapEntry(:key, :value) in appLanguages.entries)
              ButtonSegment(value: key, label: Text(value)),
          ],
          selected: {shelf.language ?? ''},
          showSelectedIcon: false,
          onSelectionChanged: (s) {
            shelf.language = s.single.isEmpty ? null : s.single;
            shelf
              ..speak()
              ..saveSettings(quiet: true);
          },
        ),
        SectionTitle(tr('Appearance')),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(value: ThemeMode.system, label: Text(tr('As on this device'))),
            ButtonSegment(value: ThemeMode.light, label: Text(tr('Light'))),
            ButtonSegment(value: ThemeMode.dark, label: Text(tr('Dark'))),
          ],
          selected: {shelf.theme},
          showSelectedIcon: false,
          onSelectionChanged: (s) {
            shelf.theme = s.single;
            shelf.saveSettings();
          },
        ),
        SectionTitle(tr('Backup and restore')),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.bookmarks_outlined),
          title: Text(tr('Bookmarks and notes')),
          subtitle: Text(tr('Save or restore bookmarks, notes and reading places')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/marks'),
              builder: (_) => const MarksPage(),
            ),
          ),
        ),
        SectionTitle(tr('About')),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.info_outline),
          title: Text(tr('About CrispFolio and Impressum')),
          subtitle: Text(tr('Provider, contact, privacy, licences, version')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openAbout(context),
        ),
      ],
    );
  }
}
