import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../theme.dart';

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
        Text(
          'CrispFolio is free software under the MIT licence. Each text names its own source and '
          'licence under Texts, in the menu beside it.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => showLicensePage(context: context, applicationName: 'CrispFolio'),
            child: const Text('Software and font licences'),
          ),
        ),
      ],
    );
  }
}
