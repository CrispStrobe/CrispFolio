import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show localQuranSource, quranEditions;
import 'package:material_ui/material_ui.dart';

import '../data/notices.dart';
import '../data/shelf.dart';
import '../parts/status_bar.dart';
import '../parts/offers.dart';
import '../parts/quran_browser.dart';
import '../words/words.dart';
import 'library_page.dart' show ScriptureSources;
import 'reader_page.dart';
import 'reading_plan_dialog.dart';

/// Browse the complete table of contents before choosing or installing a text.
/// User action is required for every download, including parallel editions.
class QuranHomePage extends StatefulWidget {
  const QuranHomePage({super.key});

  @override
  State<QuranHomePage> createState() => _QuranHomePageState();
}

String _name(PackInfo info) {
  final credit = info.author == quranAuthor ? null : info.author;
  return '${trLanguage(info.language)} · ${info.shownEdition ?? credit ?? info.shownTitle}';
}

/// Prefer an installed Arabic text. If there is none, open an installed
/// translation before suggesting a private import.
PackInfo _primary(Shelf shelf, List<PackInfo> choices, String language) {
  final local = choices.where((p) => shelf.has(p.id));
  return choices.where((p) => p.id == shelf.quranReading).firstOrNull ??
      local.where((p) => p.id == 'quran').firstOrNull ??
      local.where((p) => p.language == 'ar').firstOrNull ??
      local.where((p) => p.language == language).firstOrNull ??
      local.firstOrNull ??
      choices.where((p) => p.id == 'quran').firstOrNull ??
      choices.where((p) => p.language == 'ar').firstOrNull ??
      choices.where((p) => p.language == language).firstOrNull ??
      choices.first;
}

PackInfo? _parallel(Shelf shelf, PackInfo base, List<PackInfo> choices, String language) {
  final selected = shelf.quranParallel;
  if (selected == '') return null;
  final other = choices.where((p) => p.id != base.id && shelf.has(p.id));
  return other.where((p) => p.id == selected).firstOrNull ??
      other.where((p) => p.id == shelf.beside[base.id]).firstOrNull ??
      other
          .where((p) => p.language != base.language && shelf.preferredSources.contains(p.id))
          .firstOrNull ??
      other.where((p) => p.language != base.language && p.language == language).firstOrNull;
}

class _QuranHomePageState extends State<QuranHomePage> {
  bool _busy = false;

  Future<void> _act(Future<void> Function(Shelf) action) async {
    if (_busy) return;
    final shelf = ShelfScope.read(context);
    _busy = true;
    try {
      await action(shelf);
    } catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      _busy = false;
    }
  }

  Future<bool> _ensure(Shelf shelf, PackInfo info) async {
    if (!shelf.has(info.id)) {
      final item = quranEditions.singleWhere((entry) => entry.info().id == info.id);
      if (shelf.offlineOnly && localQuranSource(info.id) == null) {
        shelf.notices.say(tr('Offline-only mode is enabled'));
        return false;
      }
      await getScriptureEdition(context, shelf, item);
    }
    return mounted && shelf.has(info.id);
  }

  Future<void> _pick(
    Shelf shelf,
    List<PackInfo> choices,
    String? current, {
    required bool translation,
  }) async {
    final id = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(translation ? tr('Translation') : tr('Reading edition')),
        children: [
          if (translation)
            ListTile(
              selected: current == null,
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(tr('Only this text')),
              onTap: () => Navigator.pop(context, ''),
            ),
          for (final p in choices)
            ListTile(
              selected: p.id == current,
              leading: Icon(
                p.id == current
                    ? Icons.check
                    : shelf.has(p.id)
                    ? Icons.menu_book_outlined
                    : localQuranSource(p.id) == null
                    ? Icons.download
                    : Icons.file_open_outlined,
              ),
              title: Text(_name(p)),
              subtitle: Text(
                shelf.has(p.id)
                    ? tr('Downloaded')
                    : localQuranSource(p.id) == null
                    ? tr('Download')
                    : tr('Import'),
              ),
              onTap: () => Navigator.pop(context, p.id),
            ),
        ],
      ),
    );
    if (!mounted || id == null) return;
    if (id.isNotEmpty && !await _ensure(shelf, choices.firstWhere((p) => p.id == id))) return;
    if (translation) {
      shelf.quranParallel = id;
    } else {
      shelf.quranReading = id;
      if (shelf.quranParallel == id) shelf.quranParallel = null;
    }
    await shelf.saveSettings();
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final language = FolioWords.of(context).language;
    final restricted = shelf.forStore || storeBuild;
    final choices = <String, PackInfo>{
      for (final entry in quranEditions)
        if (!restricted || entry.info().licence.storeSafe) entry.info().id: entry.info(),
      for (final p in shelf.packs)
        if (!Shelf.isMachine(p.id) &&
            (p.id == 'quran' || p.id.startsWith('quran-') && !p.id.contains('.')) &&
            p.references == 'plain' &&
            (!restricted || p.licence.storeSafe))
          p.id: p,
    }.values.toList();
    choices.sort((a, b) {
      final installed = (shelf.has(a.id) ? 0 : 1).compareTo(shelf.has(b.id) ? 0 : 1);
      return installed != 0 ? installed : _name(a).compareTo(_name(b));
    });
    final base = _primary(shelf, choices, language);
    final translation = _parallel(shelf, base, choices, language);
    final resume = quranDestination(shelf.places[base.id] ?? '');

    Future<void> read(Shelf shelf, String ref) async {
      if (!await _ensure(shelf, base)) return;
      if (!context.mounted) return;
      if (translation == null && shelf.quranParallel == '') {
        shelf.beside.remove(base.id);
      }
      await openReader(
        context,
        base.id,
        ref: ref,
        compared: [if (translation != null) translation.id],
      );
    }

    Future<void> plan(Shelf shelf) async {
      if (!await _ensure(shelf, base)) return;
      final pack = await shelf.open(base.id);
      if (!context.mounted) return;
      final ref = await showReadingPlan(context, shelf, pack);
      if (mounted && ref != null) await read(shelf, ref);
    }

    final marks = shelf.marks.where((mark) => mark.text == base.id).toList();
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, info, second) in [
          (tr('Reading edition'), base, false),
          (tr('Translation'), translation, true),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(second ? Icons.translate : Icons.menu_book_outlined),
            title: Text(label),
            subtitle: Text(
              info == null
                  ? tr('Only this text')
                  : [
                      _name(info),
                      if (!shelf.has(info.id))
                        localQuranSource(info.id) == null ? tr('Download') : tr('Import'),
                    ].join(' · '),
            ),
            trailing: const Icon(Icons.arrow_drop_down),
            onTap: () => _act(
              (s) => _pick(
                s,
                [
                  for (final p in choices)
                    if (!second || p.id != base.id) p,
                ],
                info?.id,
                translation: second,
              ),
            ),
          ),
        if (resume case (final sura, final ayah)) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.bookmark_border),
            title: Text(tr('Continue at {0}', ['${suras[sura - 1].name} $sura:$ayah'])),
            subtitle: Text(
              [
                for (final d in QuranDivision.values)
                  '${divisionLabel(d)} ${d.numberAt(sura, ayah)}',
              ].join(' · '),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _act((s) => read(s, '$sura.$ayah')),
          ),
          LinearProgressIndicator(
            value: ayah / suras[sura - 1].verses,
            semanticsLabel: tr('Ayah {0} of {1}', [ayah, suras[sura - 1].verses]),
          ),
        ],
        if (marks.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            leading: const Icon(Icons.bookmarks_outlined),
            title: Text('${tr('Bookmarks and notes')} (${marks.length})'),
            children: [
              for (final mark in marks)
                ListTile(
                  title: Text(mark.place),
                  subtitle: Text(
                    mark.note.isEmpty ? mark.words : mark.note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => _act((s) => read(s, mark.ref)),
                ),
            ],
          ),
        const SizedBox(height: 8),
      ],
    );
    return Scaffold(
      bottomNavigationBar: const StatusBar(),
      appBar: AppBar(
        title: Text(tr("Qur'an")),
        actions: [
          IconButton(
            tooltip: tr('Reading plan'),
            icon: const Icon(Icons.calendar_today),
            onPressed: () => _act(plan),
          ),
          IconButton(
            tooltip: tr('Translations and other editions'),
            icon: const Icon(Icons.library_books_outlined),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const ScriptureSources(type: 'quran'))),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: QuranBrowser(
                current: shelf.places[base.id],
                header: header,
                open: (ref) {
                  final target = quranDestination(ref);
                  if (target == null) return false;
                  unawaited(_act((s) => read(s, '${target.$1}.${target.$2}')));
                  return true;
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
