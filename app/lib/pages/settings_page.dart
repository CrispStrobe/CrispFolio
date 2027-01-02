import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:folio_translate/folio_translate.dart' show HtrRecognizerKind;
import 'package:material_ui/material_ui.dart';

import '../data/arabic_letters.dart';
import '../data/diacritics_fonts.dart';
import '../data/ocr_weights.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/language_menu.dart';
import '../parts/service_settings.dart';
import '../theme.dart';
import '../words/words.dart';
import 'about_page.dart';
import 'asset_manager_page.dart';
import 'marks_page.dart';
import 'model_catalogue_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  /// The one chosen last comes last, so the order can be made.
  static void _read(Shelf shelf, String language, bool on) {
    shelf.readers = [
      for (final reader in shelf.readers)
        if (reader != language) reader,
      if (on) language,
    ];
    shelf.saveSettings();
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return PageFrame(
      title: tr('Settings'),
      children: [
        if (kIsWeb) ...[
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => reloadReader(context, reset: true),
                icon: const Icon(Icons.restart_alt),
                label: Text(tr('Hard reset')),
              ),
              Text(readerBuild, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          Text(
            tr('Reinstall the web app and keep your texts, notes and settings.'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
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
        SectionTitle(tr('Result text size')),
        Slider(
          key: const ValueKey('settings-result-text-size'),
          value: shelf.resultTextSize.clamp(13, 28),
          min: 13,
          max: 28,
          divisions: 15,
          label: '${shelf.resultTextSize.round()}',
          semanticFormatterCallback: (v) => tr('Result text size {0}', [v.round()]),
          onChanged: shelf.previewResultTextSize,
          onChangeEnd: (v) {
            shelf.resultTextSize = v.clamp(13, 28);
            shelf.saveSettings();
          },
        ),
        Text(
          'العقل والبرهان · Ἐν ἀρχῇ',
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.left,
          style: readingStyle(context, 'ar', shelf.resultTextSize),
        ),
        SectionTitle(tr('Crisp Diacritics fonts')),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: shelf.arabicLetters == ArabicLetters.vowels,
          title: Text(tr('Vowel signs by the font')),
          subtitle: const Text('Tashkeel Kitab · Arabic (bundled, SIL OFL 1.1)'),
          onChanged: (on) =>
              unawaited(shelf.showArabicIn(on ? ArabicLetters.vowels : ArabicLetters.plain)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: shelf.arabicLetters == ArabicLetters.prose,
          title: Text(tr('Classical prose vowels by the font')),
          subtitle: const Text('Crisp Tashkeel Prose · Classical Arabic (11 MB, SIL OFL 1.1)'),
          onChanged: (on) =>
              unawaited(shelf.showArabicIn(on ? ArabicLetters.prose : ArabicLetters.plain)),
        ),
        if (shelf.arabicLetters.addsVowels) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'عن أبان بن عثمان',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.left,
                  style: readingStyle(context, 'ar', shelf.textSize),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilterChip(
                      label: Text(tr('Case endings')),
                      selected: shelf.showCaseEndings,
                      onSelected: (on) {
                        shelf.showCaseEndings = on;
                        unawaited(shelf.saveSettings());
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: shelf.hebrewLetters == HebrewLetters.niqqud,
          title: Text(tr('Niqqud by the font')),
          subtitle: const Text('Niqqud Noto · Hebrew & Aramaic (15 MB, SIL OFL 1.1)'),
          onChanged: (on) =>
              unawaited(shelf.showHebrewIn(on ? HebrewLetters.niqqud : HebrewLetters.plain)),
        ),
        if (shelf.hebrewLetters == HebrewLetters.niqqud) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'בראשית ברא אלהים את השמים ואת הארץ',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.left,
                  style: readingStyle(context, 'hbo', shelf.textSize),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilterChip(
                      label: Text(tr('Vowels only (hide dagesh)')),
                      selected: shelf.hebrewNoDagesh,
                      onSelected: (on) {
                        shelf.hebrewNoDagesh = on;
                        unawaited(shelf.saveSettings());
                      },
                    ),
                    FilterChip(
                      label: Text(tr('Known lexicon words only')),
                      selected: shelf.hebrewKnownOnly,
                      onSelected: (on) {
                        shelf.hebrewKnownOnly = on;
                        unawaited(shelf.saveSettings());
                      },
                    ),
                    FilterChip(
                      label: Text(tr('Leave YHWH bare')),
                      selected: shelf.hebrewBareYhwh,
                      onSelected: (on) {
                        shelf.hebrewBareYhwh = on;
                        unawaited(shelf.saveSettings());
                      },
                    ),
                    FilterChip(
                      label: Text(tr('Dagesh and shin dots only')),
                      selected: shelf.hebrewDotsOnly,
                      onSelected: (on) {
                        shelf.hebrewDotsOnly = on;
                        unawaited(shelf.saveSettings());
                      },
                    ),
                    FilterChip(
                      label: Text(tr('Mishnah as in the Kaufmann manuscript')),
                      selected: shelf.hebrewMishnah,
                      onSelected: (on) {
                        shelf.hebrewMishnah = on;
                        unawaited(shelf.saveSettings());
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: shelf.greekLetters == GreekLetters.polytonic,
          title: Text(tr('Polytonic accents by the font')),
          subtitle: const Text('Polytonic Gentium · Ancient Greek (7.5 MB, SIL OFL 1.1)'),
          onChanged: (on) =>
              unawaited(shelf.showGreekIn(on ? GreekLetters.polytonic : GreekLetters.plain)),
        ),
        if (shelf.greekLetters == GreekLetters.polytonic) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('εν αρχη ην ο λογος', style: readingStyle(context, 'grc', shelf.textSize)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilterChip(
                      label: Text(tr('Breathings and iota only')),
                      selected: shelf.greekBreathingsOnly,
                      onSelected: (on) {
                        shelf.greekBreathingsOnly = on;
                        unawaited(shelf.saveSettings());
                      },
                    ),
                    FilterChip(
                      label: Text(tr('Acute instead of grave')),
                      selected: shelf.greekAcuteOnly,
                      onSelected: (on) {
                        shelf.greekAcuteOnly = on;
                        unawaited(shelf.saveSettings());
                      },
                    ),
                    FilterChip(
                      label: Text(tr('Leave accented words as they are')),
                      selected: shelf.greekBareOnly,
                      onSelected: (on) {
                        shelf.greekBareOnly = on;
                        unawaited(shelf.saveSettings());
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        SectionTitle(tr('Languages you read, for translations and dictionaries')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, code) in shelf.readers.indexed)
              Chip(
                label: Text(switch (readerLanguages[code] ?? trLanguage(code)) {
                  final name when i == 0 && shelf.readers.length > 1 => tr('{0}, first', [name]),
                  final name => name,
                }),
                deleteButtonTooltipMessage: tr('Remove'),
                onDeleted: shelf.readers.length < 2 ? null : () => _read(shelf, code, false),
              ),
            if (readerLanguages.keys.any((code) => !shelf.readers.contains(code)))
              MenuAnchor(
                menuChildren: [
                  for (final MapEntry(key: code, value: name) in readerLanguages.entries)
                    if (!shelf.readers.contains(code))
                      MenuItemButton(
                        onPressed: () => _read(shelf, code, true),
                        child: MenuText(name),
                      ),
                ],
                builder: (context, menu, _) => IconButton(
                  tooltip: tr('Add a language'),
                  icon: const Icon(Icons.add),
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                ),
              ),
          ],
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.storage_outlined),
          title: Text(tr('Asset manager')),
          subtitle: const Text('CrispASR · GGUF'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const AssetManagerPage())),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.download_outlined),
          title: Text(tr('Model catalogue')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/models'),
              builder: (_) => const ModelCataloguePage(),
            ),
          ),
        ),
        SectionTitle(tr('Translation service')),
        const ServiceSettings(),
        SectionTitle(tr('Two-pass LLM OCR')),
        const LlmOcrSettings(),
        // Few need it, so it takes one line until it is opened.
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.symmetric(vertical: 8),
          shape: const Border(),
          title: Text(tr('Contribution & OCR server')),
          children: [_ServerEndpointSettings(shelf: shelf)],
        ),
        SectionTitle(tr('Language of the app')),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ChoiceMenu<String>(
            label: tr('Language of the app'),
            icon: Icons.language,
            value: shelf.language ?? '',
            onChanged: (language) => speakIn(shelf, language),
            options: languageChoices(),
          ),
        ),
        SectionTitle(tr('Appearance')),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ChoiceMenu<ThemeMode>(
            label: tr('Appearance'),
            icon: Icons.contrast,
            value: shelf.theme,
            onChanged: (theme) {
              shelf.theme = theme;
              shelf.saveSettings();
            },
            options: [
              (ThemeMode.system, tr('As on this device')),
              (ThemeMode.light, tr('Light')),
              (ThemeMode.dark, tr('Dark')),
            ],
          ),
        ),
        SectionTitle(tr('Privacy')),
        SwitchListTile(
          key: const ValueKey('offline-only-switch'),
          contentPadding: EdgeInsets.zero,
          value: shelf.offlineOnly,
          title: Text(tr('Offline-only mode')),
          subtitle: Text(
            tr('Block all outbound downloads and network requests; keep reading local'),
          ),
          onChanged: (on) => unawaited(shelf.setOfflineOnly(on)),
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

class _ServerEndpointSettings extends StatefulWidget {
  const _ServerEndpointSettings({required this.shelf});

  final Shelf shelf;

  @override
  State<_ServerEndpointSettings> createState() => _ServerEndpointSettingsState();
}

class _ServerEndpointSettingsState extends State<_ServerEndpointSettings> {
  late final TextEditingController _hub = TextEditingController(text: widget.shelf.hubEndpoint);
  late final TextEditingController _ocr = TextEditingController(text: widget.shelf.ocrEndpoint);
  late final TextEditingController _iiif = TextEditingController(
    text: widget.shelf.iiifProxyEndpoint,
  );
  late final TextEditingController _seg = TextEditingController(
    text: widget.shelf.htrSegmenterPath,
  );
  late final TextEditingController _rec = TextEditingController(
    text: widget.shelf.htrRecognizerPath,
  );
  late final _layout = TextEditingController(text: widget.shelf.htrLayoutPath);
  late final _compare = TextEditingController(text: widget.shelf.htrComparePath);
  late HtrRecognizerKind _htrKind = widget.shelf.htrKind;
  Timer? _saveTimer;
  bool _dirty = false;

  @override
  void dispose() {
    if (_dirty || _saveTimer != null) _flushSave();
    _hub.dispose();
    _ocr.dispose();
    _iiif.dispose();
    _seg.dispose();
    _rec.dispose();
    _layout.dispose();
    _compare.dispose();
    super.dispose();
  }

  void _applyToShelf() {
    widget.shelf
      ..hubEndpoint = _hub.text.trim()
      ..ocrEndpoint = _ocr.text.trim()
      ..iiifProxyEndpoint = _iiif.text.trim()
      ..htrSegmenterPath = _seg.text.trim()
      ..htrRecognizerPath = _rec.text.trim()
      ..htrComparePath = _compare.text.trim()
      ..htrLayoutPath = _layout.text.trim()
      ..htrKind = _htrKind;
  }

  void _scheduleSave() {
    _applyToShelf();
    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), _flushSave);
  }

  void _flushSave() {
    _saveTimer?.cancel();
    _saveTimer = null;
    _dirty = false;
    _applyToShelf();
    unawaited(widget.shelf.saveSettings(quiet: true));
  }

  Future<void> _pickGguf(TextEditingController target) async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(extensions: ['gguf']),
      ],
    );
    if (file == null || file.path.isEmpty || !mounted) return;
    setState(() => target.text = file.path);
    _flushSave();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _hub,
        decoration: InputDecoration(
          labelText: tr('Contribution upload URL'),
          hintText: 'https://crispstro.be/api/contributions',
        ),
        onChanged: (_) => _scheduleSave(),
        onSubmitted: (_) => _flushSave(),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _ocr,
        decoration: InputDecoration(
          labelText: tr('OCR server URL'),
          hintText: 'https://folio.crispstro.be/api/ocr',
        ),
        onChanged: (_) => _scheduleSave(),
        onSubmitted: (_) => _flushSave(),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _iiif,
        decoration: InputDecoration(
          labelText: tr('IIIF proxy URL'),
          hintText: 'https://folio.crispstro.be/api/iiif-proxy',
        ),
        onChanged: (_) => _scheduleSave(),
        onSubmitted: (_) => _flushSave(),
      ),
      if (widget.shelf.supportsLocalOcr && !kIsWeb) ...[
        if (widget.shelf.ocrFolder case final folder?)
          OutlinedButton.icon(
            icon: const Icon(Icons.download),
            label: Text(tr('OCR models')),
            onPressed: () async {
              final choice = await Navigator.push<(OcrWeight, bool)>(
                context,
                MaterialPageRoute<(OcrWeight, bool)>(
                  settings: const RouteSettings(name: '/models/ocr'),
                  builder: (_) => ModelCataloguePage(
                    pickOcr: true,
                    protectedOcrPaths: {
                      for (final controller in [_rec, _compare, _layout, _seg])
                        controller.text.trim(),
                    },
                  ),
                ),
              );
              if (!mounted || choice == null) return;
              final (weight, compare) = choice;
              setState(() {
                if (compare) {
                  _compare.text = weight.path(folder);
                } else if (weight.kind == null) {
                  _layout.text = weight.path(folder);
                } else {
                  _rec.text = weight.path(folder);
                  _htrKind = weight.kind!;
                }
              });
              _flushSave();
            },
          ),
        for (final (target, label) in [
          (_layout, 'Heron GGUF'),
          (_compare, tr('Second recognizer GGUF (optional)')),
        ])
          TextField(
            controller: target,
            decoration: InputDecoration(
              labelText: label,
              suffixIcon: IconButton(
                tooltip: tr('Choose file'),
                icon: const Icon(Icons.folder_open_outlined),
                onPressed: () => _pickGguf(target),
              ),
            ),
            onChanged: (_) => _scheduleSave(),
            onSubmitted: (_) => _flushSave(),
          ),
        const SizedBox(height: 14),
        Text(tr('On-device OCR (CrispEmbed GGUF)'), style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        TextField(
          controller: _rec,
          decoration: InputDecoration(
            labelText: tr('Recognizer GGUF'),
            helperMaxLines: 5,
            helperText: _htrKind == HtrRecognizerKind.greekCompact
                ? tr(
                    'Greek Compact x1 reads polytonic Greek one line at a time. It does not report confidence scores.',
                  )
                : null,
            suffixIcon: IconButton(
              tooltip: tr('Choose file'),
              icon: const Icon(Icons.folder_open_outlined),
              onPressed: () => unawaited(_pickGguf(_rec)),
            ),
          ),
          onChanged: (_) => _scheduleSave(),
          onSubmitted: (_) => _flushSave(),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _seg,
          decoration: InputDecoration(
            labelText: tr('Line segmenter GGUF'),
            helperMaxLines: 5,
            helperText: _htrKind.isFullPageVlm
                ? null
                : tr(
                    'For page scans, choose Kraken BLLA or Eynollah. Skip this if you supply line boxes.',
                  ),
            suffixIcon: IconButton(
              tooltip: tr('Choose file'),
              icon: const Icon(Icons.folder_open_outlined),
              onPressed: () => unawaited(_pickGguf(_seg)),
            ),
          ),
          onChanged: (_) => _scheduleSave(),
          onSubmitted: (_) => _flushSave(),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<HtrRecognizerKind>(
          key: ValueKey(_htrKind),
          initialValue: _htrKind,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr('CrispEmbed OCR engine')),
          items: [
            DropdownMenuItem(value: HtrRecognizerKind.auto, child: Text(tr('Automatic (GGUF)'))),
            const DropdownMenuItem(
              value: HtrRecognizerKind.lighton4b,
              child: Text('Lector-4B-v2 (Latin & print)'),
            ),
            const DropdownMenuItem(
              value: HtrRecognizerKind.lector2b,
              child: Text('Lector-2B-v1 (Latin print, compact)'),
            ),
            const DropdownMenuItem(
              value: HtrRecognizerKind.qwen2vl,
              child: Text('PaddleOCR-VL / Qari-OCR / Qwen2-VL'),
            ),
            const DropdownMenuItem(
              value: HtrRecognizerKind.minicpm,
              child: Text('MiniCPM-OCR 1.0'),
            ),
            const DropdownMenuItem(
              value: HtrRecognizerKind.tesseract,
              child: Text('Tesseract LSTM (Fraktur frk/GT4HistOCR, ara, grc)'),
            ),
            const DropdownMenuItem(
              value: HtrRecognizerKind.eynollah,
              child: Text('Eynollah (historical print, Fraktur)'),
            ),
            const DropdownMenuItem(
              value: HtrRecognizerKind.ppocrv6,
              child: Text('PP-OCRv6 / Kraken CTC'),
            ),
            const DropdownMenuItem(
              value: HtrRecognizerKind.greekCompact,
              child: Text('Greek Compact x1 (grc)'),
            ),
            const DropdownMenuItem(value: HtrRecognizerKind.trocr, child: Text('TrOCR (medieval)')),
            const DropdownMenuItem(
              value: HtrRecognizerKind.qwen35,
              child: Text('Qwen3.5-VL / Medusa'),
            ),
          ],
          onChanged: (v) {
            if (v == null) return;
            setState(() => _htrKind = v);
            _flushSave();
          },
        ),
      ],
    ],
  );
}
