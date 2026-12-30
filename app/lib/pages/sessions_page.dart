import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry, catalogue, hadithEditions;
import 'package:material_ui/material_ui.dart';

import '../data/catalogue_cache.dart';
import '../data/corpus.dart';
import '../data/notices.dart';
import '../data/reading_view.dart';
import '../data/reading_workspace.dart';
import '../data/routes.dart';
import '../data/sessions.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart' show isText;
import '../parts/save_file.dart';
import '../parts/status_bar.dart';
import '../words/words.dart';
import 'reader_page.dart';

enum _MissingAssetAction { cancel, openInstalled, download }

/// Metadata resolved for an asset referenced by a session or favorite list.
class _ResolvedAsset {
  const _ResolvedAsset({required this.id, required this.title, this.entry, this.megabytes = 0});

  final String id;
  final String title;
  final CatalogueEntry? entry;
  final double megabytes;
}

Future<void> _queueResolved(
  Shelf shelf,
  Iterable<_ResolvedAsset> assets, {
  String? sessionId,
}) async {
  final entries = assets.map((asset) => asset.entry).whereType<CatalogueEntry>();
  if (entries.isEmpty) {
    shelf.notices.say(tr('Not offered for download'), kind: NoticeKind.warning);
    return;
  }
  final added = await shelf.sessions.enqueueMissing(entries, sessionId: sessionId);
  shelf.notices.say(
    added == 0
        ? tr('Already downloaded or in the queue')
        : trPlural(added, 'Added 1 download to the queue', 'Added {0} downloads to the queue'),
  );
}

Future<_ResolvedAsset> _resolveAsset(Shelf shelf, String id) async {
  if (shelf.packById(id) case final info?) {
    return _ResolvedAsset(id: id, title: info.shownTitle);
  }
  if (catalogueLookup()[id] case final hit?) {
    return _ResolvedAsset(
      id: id,
      title: hit.info.shownTitle,
      entry: hit.entry,
      megabytes: hit.entry.megabytes.toDouble(),
    );
  }
  try {
    final found = await knownText(shelf, id);
    if (found != null) {
      final (work, text) = found;
      if (text != null) {
        return _ResolvedAsset(
          id: id,
          title: text.info.shownTitle,
          entry: text.entry,
          megabytes: text.entry.megabytes.toDouble(),
        );
      }
      return _ResolvedAsset(id: id, title: work.shownTitle);
    }
  } catch (_) {
    // Offline or corpus index unavailable; fall back to the raw asset ID.
  }
  return _ResolvedAsset(id: id, title: id);
}

bool _readingText(Shelf shelf, String id) {
  if (shelf.packById(id) case final info?) return isText(info);
  if (catalogueLookup()[id] case final hit?) return isText(hit.info);
  // An uninstalled text in the extended corpus can still be downloaded.
  return true;
}

String _displayAssetTitle(Shelf shelf, String id) {
  if (shelf.packById(id) case final info?) return info.shownTitle;
  if (catalogueLookup()[id] case final hit?) return hit.info.shownTitle;
  for (final task in shelf.sessions.downloadQueue) {
    if (task.id == id && task.title.isNotEmpty) return trTitle(task.title);
  }
  return id;
}

/// Opens [session]. If any asset in the session is no longer installed on this
/// device, asks the user whether they want to download the missing asset(s).
Future<void> openStudySession(BuildContext context, StudySession session) async {
  final shelf = ShelfScope.read(context);
  final missing = shelf.sessions.missingAssets(session);

  if (missing.isNotEmpty) {
    final resolved = [for (final id in missing) await _resolveAsset(shelf, id)];
    if (!context.mounted) return;
    final downloadable = [
      for (final asset in resolved)
        if (asset.entry != null) asset,
    ];
    final canOpenInstalled = shelf.has(session.primaryId);
    final action = await showDialog<_MissingAssetAction>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Missing assets in session')),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Some assets in "{0}" are not on this device any more. Download them now?', [
                    session.name,
                  ]),
                ),
                const SizedBox(height: 12),
                for (final asset in resolved)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          asset.entry != null
                              ? Icons.cloud_download_outlined
                              : Icons.warning_amber_outlined,
                          size: 18,
                          color: asset.entry != null
                              ? Theme.of(dialogContext).colorScheme.primary
                              : Theme.of(dialogContext).colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                asset.title,
                                style: Theme.of(dialogContext).textTheme.bodyMedium,
                              ),
                              Text(
                                asset.entry != null
                                    ? '${asset.id} · ${decimal(asset.entry!.size)}'
                                    : tr('Not offered for download'),
                                style: Theme.of(dialogContext).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, _MissingAssetAction.cancel),
            child: Text(tr('Cancel')),
          ),
          if (canOpenInstalled)
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, _MissingAssetAction.openInstalled),
              child: Text(tr('Open installed only')),
            ),
          if (downloadable.isNotEmpty)
            FilledButton.icon(
              icon: const Icon(Icons.download, size: 18),
              onPressed: () => Navigator.pop(dialogContext, _MissingAssetAction.download),
              label: Text(
                trPlural(
                  downloadable.length,
                  'Download missing asset',
                  'Download {0} missing assets',
                ),
              ),
            ),
        ],
      ),
    );
    if (!context.mounted || action == null || action == _MissingAssetAction.cancel) return;
    if (action == _MissingAssetAction.download) {
      await _queueResolved(shelf, downloadable, sessionId: session.id);
      if (!context.mounted) return;
      if (!canOpenInstalled) {
        await openSessionsPage(context, initialTab: 1);
        return;
      }
    }
  }

  if (!shelf.has(session.primaryId)) return;
  if (session.view case final view?) {
    shelf.views[session.primaryId] = view;
  }
  await shelf.sessions.setActiveSession(session.id);
  if (!context.mounted) return;
  final installedCompared = [
    for (final id in session.comparedIds)
      if (shelf.has(id)) id,
  ];
  await openReader(
    context,
    session.primaryId,
    compared: installedCompared,
    ref: session.refFor(session.primaryId),
    endRef: session.endRef,
    parallelRef: installedCompared.length == 1 ? session.parallelRef : null,
    paneSessionId: session.id,
  );
}

/// Opens [SessionsPage], optionally selecting [initialTab] (`0` = Sessions,
/// `1` = Downloads, `2` = Favorites).
Future<void> openSessionsPage(BuildContext context, {int initialTab = 0}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/sessions'),
        builder: (_) => SessionsPage(initialTab: initialTab),
      ),
    );

/// Dialog for saving the reader's current texts, place, and view as a session.
Future<StudySession?> showSaveSessionDialog(
  BuildContext context, {
  required String primaryId,
  required String defaultName,
  List<String> comparedIds = const [],
  String? ref,
  String? endRef,
  Map<String, String> paneRefs = const {},
  ReadingView? view,
}) async {
  final shelf = ShelfScope.read(context);
  final result = await showDialog<(String, bool)>(
    context: context,
    builder: (_) => _SessionNameDialog(defaultName),
  );
  if (result == null || !context.mounted) return null;
  final session = await shelf.sessions.createSession(
    name: result.$1.isEmpty ? defaultName : result.$1,
    primaryId: primaryId,
    comparedIds: comparedIds,
    ref: ref,
    endRef: endRef,
    paneRefs: paneRefs,
    view: view,
    favorite: result.$2,
  );
  shelf.notices.say(tr('Session "{0}" saved', [session.name]));
  return session;
}

// The field stays mounted during the route's closing animation. Its state
// owns the controller until the field leaves the widget tree.
class _SessionNameDialog extends StatefulWidget {
  const _SessionNameDialog(this.name, {this.rename = false});

  final String name;
  final bool rename;

  @override
  State<_SessionNameDialog> createState() => _SessionNameDialogState();
}

class _SessionNameDialogState extends State<_SessionNameDialog> {
  late final _name = TextEditingController(text: widget.name);
  bool _favorite = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, (_name.text.trim(), _favorite));

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.rename ? tr('Rename session') : tr('Save session')),
    content: SizedBox(
      width: 400,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(labelText: tr('Session name')),
              onSubmitted: (_) => _save(),
            ),
            if (!widget.rename) ...[
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _favorite,
                onChanged: (v) => setState(() => _favorite = v ?? false),
                title: Text(tr('Mark as favorite')),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
      FilledButton(onPressed: _save, child: Text(tr('Save'))),
    ],
  );
}

/// AppBar button that opens [SessionsPage] and displays a badge when downloads
/// are active or paused.
class SessionsBarAction extends StatelessWidget {
  const SessionsBarAction({super.key});

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return ListenableBuilder(
      listenable: shelf.sessions,
      builder: (context, _) {
        final active = shelf.sessions.activeDownloadCount;
        final label = tr('Sessions');
        final icon = active > 0
            ? Badge.count(count: active, child: const Icon(Icons.layers_outlined, size: 20))
            : const Icon(Icons.layers_outlined, size: 20);
        final narrow =
            MediaQuery.sizeOf(context).width < MediaQuery.textScalerOf(context).scale(520);
        if (narrow) {
          return IconButton(
            tooltip: label,
            icon: icon,
            onPressed: () => unawaited(openSessionsPage(context, initialTab: active > 0 ? 1 : 0)),
          );
        }
        return TextButton.icon(
          icon: icon,
          label: Text(label),
          onPressed: () => unawaited(openSessionsPage(context, initialTab: active > 0 ? 1 : 0)),
        );
      },
    );
  }
}

/// Summary tile on [LibraryPage] leading to saved sessions, favorites, and the
/// download queue.
class SessionsTile extends StatelessWidget {
  const SessionsTile({super.key});

  @override
  Widget build(BuildContext context) {
    final words = FolioWords.of(context);
    final shelf = ShelfScope.of(context);
    return ListenableBuilder(
      listenable: shelf.sessions,
      builder: (context, _) {
        final store = shelf.sessions;
        final sessionCount = store.sessions.length;
        final favCount = store.favoriteAssets.length;
        final active = store.activeDownloadCount;
        final parts = <String>[
          words.plural(sessionCount, '1 session', '{0} sessions'),
          if (favCount > 0) words.plural(favCount, '1 favorite', '{0} favorites'),
          if (active > 0) words.plural(active, '1 active download', '{0} active downloads'),
        ];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: active > 0
              ? Badge.count(count: active, child: const Icon(Icons.layers_outlined))
              : const Icon(Icons.layers_outlined),
          title: Text(words.tr('Sessions and downloads')),
          subtitle: Text(parts.join(' · ')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => unawaited(openSessionsPage(context)),
        );
      },
    );
  }
}

/// Full session manager: saved sessions, persistent download queue (pause,
/// restart, remove, add), asset management, and favorites.
class SessionsPage extends StatelessWidget {
  const SessionsPage({super.key, this.initialTab = 0});

  final int initialTab;

  Future<void> _exportSessions(BuildContext context) async {
    final shelf = ShelfScope.read(context);
    final box = context.findRenderObject() as RenderBox?;
    try {
      await saveFile(
        'crispfolio-sessions.json',
        utf8.encode(shelf.sessions.exportJson()),
        from: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Future<void> _importSessions(BuildContext context) async {
    final shelf = ShelfScope.read(context);
    try {
      final file = await openFile();
      if (file == null) return;
      final raw = utf8.decode(await file.readAsBytes());
      final imported = await shelf.sessions.importJson(raw);
      shelf.notices.say(
        imported.sessions == 0 && imported.favorites == 0
            ? tr('Nothing new in this backup')
            : tr('Imported {0} sessions and {1} favorites', [
                imported.sessions,
                imported.favorites,
              ]),
      );
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    final shelf = ShelfScope.of(context);
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab.clamp(0, 2),
      child: ListenableBuilder(
        listenable: shelf.sessions,
        builder: (context, _) {
          final store = shelf.sessions;
          final activeCount = store.activeDownloadCount;
          final queueCount = store.downloadQueue.length;
          return Scaffold(
            appBar: AppBar(
              title: Text(tr('Sessions and downloads')),
              actions: [
                BarAction(
                  label: tr('Import'),
                  icon: Icons.file_upload_outlined,
                  onPressed: () => unawaited(_importSessions(context)),
                ),
                BarAction(
                  label: tr('Export'),
                  icon: Icons.save_alt,
                  onPressed: () => unawaited(_exportSessions(context)),
                ),
                const SizedBox(width: 8),
              ],
              bottom: TabBar(
                tabs: [
                  Tab(
                    icon: const Icon(Icons.layers_outlined),
                    text: store.sessions.isEmpty
                        ? tr('Sessions')
                        : '${tr('Sessions')} (${store.sessions.length})',
                  ),
                  Tab(
                    icon: activeCount > 0
                        ? Badge.count(count: activeCount, child: const Icon(Icons.download))
                        : const Icon(Icons.download),
                    text: queueCount == 0
                        ? tr('Download queue')
                        : '${tr('Download queue')} ($queueCount)',
                  ),
                  Tab(
                    icon: const Icon(Icons.star_outline),
                    text: store.favoriteAssets.isEmpty
                        ? tr('Favorites')
                        : '${tr('Favorites')} (${store.favoriteAssets.length})',
                  ),
                ],
              ),
            ),
            bottomNavigationBar: const StatusBar(),
            body: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: const TabBarView(
                  children: [_SessionsTab(), _DownloadsTab(), _FavoritesTab()],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SessionsTab extends StatefulWidget {
  const _SessionsTab();

  @override
  State<_SessionsTab> createState() => _SessionsTabState();
}

class _SessionsTabState extends State<_SessionsTab> {
  final _filterController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _createNewSession(BuildContext context) async {
    final picked = await _pickAsset(context, title: tr('Choose primary asset'), onlyTexts: true);
    if (picked == null || !context.mounted) return;
    await showSaveSessionDialog(context, primaryId: picked.id, defaultName: picked.title);
  }

  Future<void> _renameSession(BuildContext context, StudySession session) async {
    final shelf = ShelfScope.read(context);
    final result = await showDialog<(String, bool)>(
      context: context,
      builder: (_) => _SessionNameDialog(session.name, rename: true),
    );
    if (context.mounted && result != null && result.$1.isNotEmpty) {
      await shelf.sessions.renameSession(session.id, result.$1);
    }
  }

  Future<void> _addAsset(BuildContext context, StudySession session) async {
    final shelf = ShelfScope.read(context);
    final picked = await _pickAsset(
      context,
      title: tr('Add asset to session'),
      excludeIds: session.assetIds.toSet(),
    );
    if (picked == null) return;
    await shelf.sessions.addAssetToSession(
      session.id,
      picked.id,
      parallel: _readingText(shelf, picked.id),
    );
  }

  Future<void> _downloadMissing(BuildContext context, StudySession session) async {
    final shelf = ShelfScope.read(context);
    final missing = shelf.sessions.missingAssets(session);
    if (missing.isEmpty) return;
    final resolved = [for (final id in missing) await _resolveAsset(shelf, id)];
    await _queueResolved(shelf, resolved, sessionId: session.id);
  }

  bool _matches(Shelf shelf, StudySession session, String q) {
    if (q.isEmpty) return true;
    if (session.name.toLowerCase().contains(q)) return true;
    if (session.ref != null && session.ref!.toLowerCase().contains(q)) return true;
    for (final id in session.assetIds) {
      if (id.toLowerCase().contains(q) || _displayAssetTitle(shelf, id).toLowerCase().contains(q)) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final store = shelf.sessions;
    final sessions = store.sessions;
    final q = _query.trim().toLowerCase();
    final layouts = shelf.workspaces;
    final visibleLayouts = [
      for (final item in layouts)
        if (q.isEmpty ||
            [
              item.name,
              item.ref,
              ?item.start,
              ?item.end,
              item.source,
              ...item.editions,
            ].any((v) => v.toLowerCase().contains(q)) ||
            [
              item.source,
              ...item.editions,
            ].any((id) => _displayAssetTitle(shelf, id).toLowerCase().contains(q)))
          item,
    ];
    final visible = q.isEmpty
        ? sessions
        : [
            for (final session in sessions)
              if (_matches(shelf, session, q)) session,
          ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text(tr('New session')),
              onPressed: () => unawaited(_createNewSession(context)),
            ),
          ],
        ),
        if (layouts.isNotEmpty || sessions.length >= 3 || q.isNotEmpty) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _filterController,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              labelText: layouts.isEmpty
                  ? tr('Filter sessions')
                  : tr('Filter sessions and workspaces'),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: q.isEmpty
                  ? null
                  : IconButton(
                      tooltip: tr('Clear'),
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _filterController.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (visibleLayouts.isNotEmpty) ...[
          Semantics(
            header: true,
            child: Text(tr('Reading workspaces'), style: Theme.of(context).textTheme.titleMedium),
          ),
          const SizedBox(height: 8),
          for (final item in visibleLayouts) _WorkspaceCard(item),
          if (visible.isNotEmpty) ...[
            const SizedBox(height: 12),
            Semantics(
              header: true,
              child: Text(tr('Sessions'), style: Theme.of(context).textTheme.titleMedium),
            ),
            const SizedBox(height: 8),
          ],
        ],
        if (sessions.isEmpty && layouts.isEmpty)
          Message(
            tr(
              'No saved sessions yet. Create one here or save your current reading layout from the reader menu.',
            ),
            icon: Icons.layers_outlined,
          )
        else if (visible.isEmpty && visibleLayouts.isEmpty)
          Message(
            layouts.isEmpty ? tr('No matching sessions') : tr('No matching sessions or workspaces'),
            icon: Icons.search_off,
          ),
        for (final session in visible)
          _SessionCard(
            session: session,
            active: store.activeSessionId == session.id,
            onOpen: () => unawaited(openStudySession(context, session)),
            onDownloadMissing: () => unawaited(_downloadMissing(context, session)),
            onToggleFavorite: () => unawaited(store.toggleSessionFavorite(session.id)),
            onAddAsset: () => unawaited(_addAsset(context, session)),
            onRemoveAsset: (id) => unawaited(store.removeAssetFromSession(session.id, id)),
            onPromoteAsset: (id) => unawaited(store.setPrimaryAsset(session.id, id)),
            onRename: () => unawaited(_renameSession(context, session)),
            onDelete: () => unawaited(store.deleteSession(session.id)),
          ),
      ],
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  const _WorkspaceCard(this.item);
  final ReadingWorkspace item;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final source = shelf.packById(item.source);
    final ref = item.start == null
        ? item.ref
        : item.end == null || item.end == item.start
        ? item.start!
        : '${item.start}-${item.end}';
    final label = [
      _displayAssetTitle(shelf, item.source),
      source == null ? ref : shownRef(ref, source.references),
      for (final id in item.editions) _displayAssetTitle(shelf, id),
      if (source == null) tr('Not installed'),
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(item.name),
        subtitle: Text(label),
        onTap: () => openReader(
          context,
          item.source,
          compared: item.editions,
          ref: item.start ?? item.ref,
          endRef: item.end,
          workspace: item,
        ),
        trailing: IconButton(
          tooltip: tr('Remove workspace'),
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            if (await confirmRemoveWorkspace(context, item.name) != true || !context.mounted) {
              return;
            }
            try {
              await shelf.deleteWorkspace(item);
            } on Exception catch (e) {
              if (context.mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
            }
          },
        ),
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.session,
    required this.active,
    required this.onOpen,
    required this.onDownloadMissing,
    required this.onToggleFavorite,
    required this.onAddAsset,
    required this.onRemoveAsset,
    required this.onPromoteAsset,
    required this.onRename,
    required this.onDelete,
  });

  final StudySession session;
  final bool active;
  final VoidCallback onOpen;
  final VoidCallback onDownloadMissing;
  final VoidCallback onToggleFavorite;
  final VoidCallback onAddAsset;
  final ValueChanged<String> onRemoveAsset;
  final ValueChanged<String> onPromoteAsset;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final missing = shelf.sessions.missingAssets(session).toSet();
    final promotable = session.comparedIds.where((id) => _readingText(shelf, id)).toSet();
    final primaryInfo = shelf.packById(session.primaryId);
    final refText = session.ref == null
        ? null
        : primaryInfo != null
        ? shownRef(
            session.endRef != null && session.endRef != session.ref
                ? '${session.ref}-${session.endRef}'
                : session.ref!,
            primaryInfo.references,
          )
        : session.ref;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: session.favorite ? tr('Remove favorite') : tr('Mark as favorite'),
                  icon: Icon(
                    session.favorite ? Icons.star : Icons.star_border,
                    color: session.favorite ? colors.primary : null,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: onToggleFavorite,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(session.name, style: theme.textTheme.titleMedium),
                      if (refText != null || active)
                        Text(
                          [if (active) tr('Active session'), ?refText].join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(color: colors.primary),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: tr('Copy link'),
                  icon: const Icon(Icons.link, size: 20),
                  onPressed: () async {
                    final link = readerRouteName(
                      session.primaryId,
                      compared: session.comparedIds,
                      ref: session.refFor(session.primaryId),
                      endRef: session.endRef,
                      parallelRef: session.parallelRef,
                    );
                    await Clipboard.setData(ClipboardData(text: link));
                    if (!context.mounted) return;
                    shelf.notices.say(tr('Link copied'));
                  },
                ),
                IconButton(
                  tooltip: tr('Rename session'),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: onRename,
                ),
                IconButton(
                  tooltip: tr('Delete session'),
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final id in session.assetIds)
                  InputChip(
                    selected: id == session.primaryId,
                    showCheckmark: false,
                    tooltip: id == session.primaryId
                        ? tr('Primary asset')
                        : promotable.contains(id)
                        ? tr('Make primary asset')
                        : null,
                    avatar: Icon(
                      missing.contains(id) ? Icons.cloud_off_outlined : Icons.check_circle_outline,
                      size: 16,
                      color: missing.contains(id) ? colors.error : colors.primary,
                    ),
                    label: Text(
                      [
                        _displayAssetTitle(shelf, id),
                        if (session.paneRefs[id] case final position?) position,
                      ].join(' · '),
                    ),
                    onPressed: promotable.contains(id) ? () => onPromoteAsset(id) : null,
                    deleteButtonTooltipMessage: tr('Remove asset from session'),
                    onDeleted:
                        id == session.primaryId && promotable.isEmpty && session.assetIds.length > 1
                        ? null
                        : () => onRemoveAsset(id),
                  ),
              ],
            ),
            if (missing.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                trPlural(
                  missing.length,
                  '1 asset is not installed on this device',
                  '{0} assets are not installed on this device',
                ),
                style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilledButton.tonalIcon(
                  icon: Icon(
                    missing.isNotEmpty ? Icons.cloud_download_outlined : Icons.menu_book_outlined,
                    size: 18,
                  ),
                  label: Text(tr('Open')),
                  onPressed: onOpen,
                ),
                if (missing.isNotEmpty)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.download, size: 18),
                    label: Text(tr('Download missing')),
                    onPressed: onDownloadMissing,
                  ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(tr('Add asset')),
                  onPressed: onAddAsset,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DownloadsTab extends StatelessWidget {
  const _DownloadsTab();

  Future<void> _addDownload(BuildContext context) async {
    final shelf = ShelfScope.read(context);
    final picked = await _pickAsset(
      context,
      title: tr('Add to download queue'),
      onlyDownloadable: true,
    );
    if (picked == null) return;
    if (picked.entry != null) {
      await shelf.sessions.enqueue(picked.entry!);
    } else {
      await shelf.sessions.enqueueById(picked.id, title: picked.title, megabytes: picked.megabytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final store = shelf.sessions;
    final tasks = store.downloadQueue;
    final canResume = tasks.any(
      (t) => t.status == DownloadStatus.paused || t.status == DownloadStatus.failed,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text(tr('Add download')),
              onPressed: () => unawaited(_addDownload(context)),
            ),
            if (store.activeDownloadCount > 0)
              OutlinedButton.icon(
                icon: const Icon(Icons.pause),
                label: Text(tr('Pause all')),
                onPressed: () => unawaited(store.pauseAllDownloads()),
              ),
            if (canResume)
              OutlinedButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: Text(tr('Resume all')),
                onPressed: () => unawaited(store.resumeAllDownloads()),
              ),
            if (store.hasCompletedDownloads)
              TextButton.icon(
                icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                label: Text(tr('Clear completed')),
                onPressed: () => unawaited(store.clearCompletedDownloads()),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (tasks.isEmpty)
          Message(
            tr(
              'The download queue is empty. Add assets here or open a session with missing texts.',
            ),
            icon: Icons.download_outlined,
          ),
        for (final task in tasks) _DownloadTaskCard(task),
      ],
    );
  }
}

class _DownloadTaskCard extends StatelessWidget {
  const _DownloadTaskCard(this.task);

  final DownloadTask task;

  String _statusLabel(DownloadStatus status) => switch (status) {
    DownloadStatus.queued => tr('Queued'),
    DownloadStatus.downloading => tr('Downloading'),
    DownloadStatus.paused => tr('Paused'),
    DownloadStatus.completed => tr('Completed'),
    DownloadStatus.failed => tr('Failed'),
  };

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final store = shelf.sessions;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fav = store.isFavoriteAsset(task.id);
    final active =
        task.status == DownloadStatus.queued || task.status == DownloadStatus.downloading;
    final canRestart =
        task.status == DownloadStatus.paused ||
        task.status == DownloadStatus.failed ||
        task.status == DownloadStatus.downloading;

    final statusColor = switch (task.status) {
      DownloadStatus.failed => colors.error,
      DownloadStatus.completed => colors.primary,
      DownloadStatus.paused => colors.tertiary,
      _ => colors.onSurfaceVariant,
    };

    final linkedSession = task.sessionId == null ? null : store.sessionById(task.sessionId!);
    final canOpenLinkedSession =
        linkedSession != null &&
        task.status == DownloadStatus.completed &&
        store.missingAssets(linkedSession).isEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: fav ? tr('Remove favorite') : tr('Mark as favorite'),
                  icon: Icon(
                    fav ? Icons.star : Icons.star_border,
                    color: fav ? colors.primary : null,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => unawaited(store.toggleFavoriteAsset(task.id)),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(trTitle(task.title), style: theme.textTheme.titleSmall),
                      Text(
                        [
                          task.id,
                          _statusLabel(task.status),
                          if (linkedSession != null) linkedSession.name,
                        ].join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(color: statusColor),
                      ),
                    ],
                  ),
                ),
                if (active)
                  IconButton(
                    tooltip: tr('Pause'),
                    icon: const Icon(Icons.pause),
                    onPressed: () => unawaited(store.pauseDownload(task.id)),
                  ),
                if (canRestart)
                  IconButton(
                    tooltip: tr('Restart'),
                    icon: Icon(
                      task.status == DownloadStatus.paused ? Icons.play_arrow : Icons.refresh,
                    ),
                    onPressed: () => unawaited(store.restartDownload(task.id)),
                  ),
                if (canOpenLinkedSession)
                  IconButton(
                    tooltip: tr('Open session'),
                    icon: const Icon(Icons.layers_outlined),
                    onPressed: () => unawaited(openStudySession(context, linkedSession)),
                  )
                else if (task.status == DownloadStatus.completed && shelf.has(task.id))
                  IconButton(
                    tooltip: tr('Read {0}', [trTitle(task.title)]),
                    icon: const Icon(Icons.menu_book_outlined),
                    onPressed: () => unawaited(openReader(context, task.id)),
                  ),
                IconButton(
                  tooltip: tr('Remove from queue'),
                  icon: const Icon(Icons.close),
                  onPressed: () => unawaited(store.removeDownload(task.id)),
                ),
              ],
            ),
            if (task.status == DownloadStatus.downloading || task.status == DownloadStatus.queued)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ValueListenableBuilder<int?>(
                  valueListenable: shelf.progress.download(task.id),
                  builder: (_, liveBytes, _) {
                    final bytes = liveBytes ?? task.bytesReceived;
                    final share = task.megabytes > 0 && bytes > 0
                        ? (bytes / 1e6 / task.megabytes).clamp(0.0, 0.98)
                        : null;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LinearProgressIndicator(value: share),
                        if (task.status == DownloadStatus.downloading) ...[
                          const SizedBox(height: 4),
                          Text(
                            share == null
                                ? tr('Preparing for reading and search')
                                : tr('{0} of {1}', [
                                    decimal(CatalogueEntry.sizeOf(bytes / 1e6)),
                                    decimal(CatalogueEntry.sizeOf(task.megabytes)),
                                  ]),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            if (task.error case final err? when task.status == DownloadStatus.failed)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  explain(err),
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab();

  Future<void> _addFavorite(BuildContext context) async {
    final shelf = ShelfScope.read(context);
    final picked = await _pickAsset(
      context,
      title: tr('Mark asset as favorite'),
      excludeIds: shelf.sessions.favoriteAssets,
    );
    if (picked == null) return;
    await shelf.sessions.toggleFavoriteAsset(picked.id);
  }

  Future<void> _downloadFavorite(BuildContext context, String id) async {
    final shelf = ShelfScope.read(context);
    final resolved = await _resolveAsset(shelf, id);
    if (resolved.entry != null) {
      await shelf.sessions.enqueue(resolved.entry!);
      shelf.notices.say(tr('Added 1 download to the queue'));
    } else {
      shelf.notices.say(
        tr('Nobody offers the text "{0}" for download.', [id]),
        kind: NoticeKind.warning,
      );
    }
  }

  Future<void> _downloadAllMissingFavorites(BuildContext context, List<String> missingIds) async {
    final shelf = ShelfScope.read(context);
    final resolved = [for (final id in missingIds) await _resolveAsset(shelf, id)];
    await _queueResolved(shelf, resolved);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final store = shelf.sessions;
    final favAssets = store.favoriteAssets.toList()..sort();
    final missingFavorites = [
      for (final id in favAssets)
        if (!shelf.has(id)) id,
    ];
    final favSessions = [
      for (final s in store.sessions)
        if (s.favorite) s,
    ];
    final sessions = store.sessions;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              icon: const Icon(Icons.star_outline),
              label: Text(tr('Add favorite asset')),
              onPressed: () => unawaited(_addFavorite(context)),
            ),
            if (missingFavorites.isNotEmpty)
              OutlinedButton.icon(
                icon: const Icon(Icons.download),
                label: Text(tr('Download missing')),
                onPressed: () => unawaited(_downloadAllMissingFavorites(context, missingFavorites)),
              ),
          ],
        ),
        if (favSessions.isNotEmpty) ...[
          SectionTitle(tr('Favorite sessions')),
          for (final session in favSessions)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.star, color: Theme.of(context).colorScheme.primary),
              title: Text(session.name),
              subtitle: Text(
                [for (final id in session.assetIds) _displayAssetTitle(shelf, id)].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: FilledButton.tonal(
                onPressed: () => unawaited(openStudySession(context, session)),
                child: Text(tr('Open')),
              ),
            ),
        ],
        SectionTitle(tr('Favorite assets')),
        if (favAssets.isEmpty)
          Message(
            tr(
              'No favorite assets yet. Star texts in the library or add them here for quick reuse.',
            ),
            icon: Icons.star_border,
          ),
        for (final id in favAssets)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              shelf.has(id) ? Icons.check_circle_outline : Icons.cloud_outlined,
              color: shelf.has(id)
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            title: Text(_displayAssetTitle(shelf, id)),
            subtitle: Text(
              shelf.has(id) ? '$id · ${tr('Installed')}' : '$id · ${tr('Not installed')}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (shelf.has(id))
                  IconButton(
                    tooltip: tr('Read {0}', [_displayAssetTitle(shelf, id)]),
                    icon: const Icon(Icons.menu_book_outlined),
                    onPressed: () => unawaited(openReader(context, id)),
                  )
                else
                  IconButton(
                    tooltip: tr('Download'),
                    icon: const Icon(Icons.download),
                    onPressed: () => unawaited(_downloadFavorite(context, id)),
                  ),
                if (sessions.isNotEmpty)
                  PopupMenuButton<String>(
                    tooltip: tr('Add to session'),
                    icon: const Icon(Icons.playlist_add),
                    onSelected: (sessionId) => unawaited(
                      store.addAssetToSession(sessionId, id, parallel: _readingText(shelf, id)),
                    ),
                    itemBuilder: (_) => [
                      for (final s in sessions) PopupMenuItem(value: s.id, child: Text(s.name)),
                    ],
                  ),
                IconButton(
                  tooltip: tr('Remove favorite'),
                  icon: Icon(Icons.star, color: Theme.of(context).colorScheme.primary),
                  onPressed: () => unawaited(store.toggleFavoriteAsset(id)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Searchable picker for installed texts, favorite assets, and catalogue offers.
Future<_ResolvedAsset?> _pickAsset(
  BuildContext context, {
  required String title,
  Set<String> excludeIds = const {},
  bool onlyDownloadable = false,
  bool onlyTexts = false,
}) => showDialog<_ResolvedAsset>(
  context: context,
  builder: (_) => _AssetPickerDialog(
    title: title,
    excludeIds: excludeIds,
    onlyDownloadable: onlyDownloadable,
    onlyTexts: onlyTexts,
  ),
);

class _AssetPickerDialog extends StatefulWidget {
  const _AssetPickerDialog({
    required this.title,
    this.excludeIds = const {},
    this.onlyDownloadable = false,
    this.onlyTexts = false,
  });

  final String title;
  final Set<String> excludeIds;
  final bool onlyDownloadable;
  final bool onlyTexts;

  @override
  State<_AssetPickerDialog> createState() => _AssetPickerDialogState();
}

class _AssetPickerDialogState extends State<_AssetPickerDialog> {
  String _query = '';
  late Shelf _shelf;
  List<({_ResolvedAsset asset, String titleLower, String idLower})> _candidates = const [];
  Set<String> _favs = const {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    FolioWords.of(context);
    _shelf = ShelfScope.of(context);
    _rebuildCandidates();
  }

  @override
  void didUpdateWidget(_AssetPickerDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onlyDownloadable != widget.onlyDownloadable ||
        oldWidget.onlyTexts != widget.onlyTexts ||
        !setEquals(oldWidget.excludeIds, widget.excludeIds)) {
      _rebuildCandidates();
    }
  }

  void _rebuildCandidates() {
    final shelf = _shelf;
    final candidates = <_ResolvedAsset>[];
    final seen = <String>{...widget.excludeIds};

    if (!widget.onlyDownloadable) {
      for (final info in shelf.packs) {
        if ((!widget.onlyTexts || isText(info)) && seen.add(info.id)) {
          candidates.add(_ResolvedAsset(id: info.id, title: info.shownTitle));
        }
      }
    }
    for (final entry in catalogue.followedBy(hadithEditions)) {
      final info = cachedEntryInfo(entry);
      if (widget.onlyDownloadable && shelf.has(info.id)) continue;
      if ((storeBuild || shelf.forStore) && !info.licence.storeSafe) continue;
      if ((!widget.onlyTexts || isText(info)) && seen.add(info.id)) {
        candidates.add(
          _ResolvedAsset(
            id: info.id,
            title: info.shownTitle,
            entry: entry,
            megabytes: entry.megabytes.toDouble(),
          ),
        );
      }
    }

    final favs = shelf.sessions.favoriteAssets;
    candidates.sort((a, b) {
      final aFav = favs.contains(a.id);
      final bFav = favs.contains(b.id);
      if (aFav != bFav) return aFav ? -1 : 1;
      final aHas = shelf.has(a.id);
      final bHas = shelf.has(b.id);
      if (aHas != bHas) return aHas ? -1 : 1;
      return a.title.compareTo(b.title);
    });

    _favs = favs;
    _candidates = [
      for (final item in candidates)
        (asset: item, titleLower: item.title.toLowerCase(), idLower: item.id.toLowerCase()),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final shelf = _shelf;
    final favs = _favs;
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? [for (final c in _candidates) c.asset]
        : [
            for (final c in _candidates)
              if (c.titleLower.contains(q) || c.idLower.contains(q)) c.asset,
          ];

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 480,
        height: 440,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                labelText: tr('Filter assets'),
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? Center(child: Text(tr('No matching assets')))
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final installed = shelf.has(item.id);
                        final isFav = favs.contains(item.id);
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            isFav
                                ? Icons.star
                                : installed
                                ? Icons.check_circle_outline
                                : Icons.cloud_download_outlined,
                            size: 20,
                            color: isFav || installed
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                          title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            installed
                                ? '${item.id} · ${tr('Installed')}'
                                : item.entry != null
                                ? '${item.id} · ${decimal(item.entry!.size)}'
                                : item.id,
                          ),
                          onTap: () => Navigator.pop(context, item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel')))],
    );
  }
}
