import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/service_settings.dart';
import '../theme.dart';
import 'about_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return PageFrame(
      title: 'Settings',
      children: [
        const SectionTitle('Text size'),
        Slider(
          value: shelf.textSize.clamp(14, 34),
          min: 14,
          max: 34,
          divisions: 20,
          label: '${shelf.textSize.round()}',
          semanticFormatterCallback: (v) => 'Text size ${v.round()}',
          onChanged: (v) {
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
        const SectionTitle('Languages you read, for translations and dictionaries'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(key: code, value: name) in readerLanguages.entries)
              FilterChip(
                label: Text(shelf.readers.firstOrNull == code ? '$name, first' : name),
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
        const SectionTitle('Translation service'),
        const ServiceSettings(),
        const SectionTitle('Appearance'),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('As on this device')),
            ButtonSegment(value: ThemeMode.light, label: Text('Light')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
          ],
          selected: {shelf.theme},
          showSelectedIcon: false,
          onSelectionChanged: (s) {
            shelf.theme = s.single;
            shelf.saveSettings();
          },
        ),
        const SectionTitle('About'),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.info_outline),
          title: const Text('About CrispFolio and Impressum'),
          subtitle: const Text('Provider, contact, privacy, licences, version'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openAbout(context),
        ),
      ],
    );
  }
}
