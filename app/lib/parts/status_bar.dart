import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/notices.dart';
import '../data/shelf.dart';
import '../pages/about_page.dart';
import '../pages/sessions_page.dart';
import '../words/words.dart';

/// Lets each message leave the bar after a while. Stands once above all pages.
class NoticeClock extends StatefulWidget {
  const NoticeClock({super.key, required this.notices, required this.child});

  final Notices notices;
  final Widget child;

  @override
  State<NoticeClock> createState() => _NoticeClockState();
}

class _NoticeClockState extends State<NoticeClock> {
  Timer? _timer;
  Notice? _shown;

  @override
  void initState() {
    super.initState();
    widget.notices.addListener(_look);
  }

  void _look() {
    final notice = widget.notices.current;
    if (identical(notice, _shown)) return;
    _shown = notice;
    _timer?.cancel();
    if (notice == null || notice.running) return;
    // People who use a screen reader or a switch need more time.
    final slow = MediaQuery.maybeAccessibleNavigationOf(context) ?? false;
    _timer = Timer(notice.stays * (slow ? 3 : 1), widget.notices.clear);
  }

  @override
  void dispose() {
    widget.notices.removeListener(_look);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The bar at the bottom of every page: controls and facts of the page, and
/// for some seconds at a time what the app has to say.
class StatusBar extends StatelessWidget {
  const StatusBar({super.key, this.controls = const [], this.facts = const [], this.compact});

  /// Always visible, on the left.
  final List<Widget> controls;

  /// On the right, where there is room; they become smaller if there is too
  /// little, unless one is [Flexible]. A message takes their place.
  final List<Widget> facts;

  /// Whether messages stand above the controls. By default, on narrow pages.
  final bool? compact;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final notices = shelf.notices;
    return ListenableBuilder(
      listenable: notices,
      builder: (context, _) {
        final theme = Theme.of(context), notice = notices.current;
        final wide = !(compact ?? MediaQuery.sizeOf(context).width < 720);
        // On phones the message gets a line of its own, so that the controls
        // stay within reach. Also keep offline-only availability visible.
        if (!wide && controls.isEmpty && notice == null && !shelf.offlineOnly) {
          return const SizedBox.shrink();
        }
        return Material(
          color: theme.colorScheme.surfaceContainer,
          child: Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!wide && notice != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                      child: _NoticeLine(notice, lines: 3),
                    ),
                  if (wide)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Row(
                          children: [
                            ...controls,
                            const SizedBox(width: 12),
                            Expanded(
                              child: notice != null
                                  ? _NoticeLine(notice, lines: 1)
                                  : facts.any((f) => f is Flexible)
                                  ? Row(mainAxisAlignment: MainAxisAlignment.end, children: facts)
                                  : FittedBox(
                                      // Long references and titles may need more room than there is.
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Row(children: facts),
                                    ),
                            ),
                            const _AvailabilityStatusButton(),
                            const _QueueStatusButton(),
                            if (notices.past.isNotEmpty) const _PastNotices(),
                            TextButton(
                              onPressed: () => openAbout(context),
                              child: Text(tr('Impressum')),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (controls.isNotEmpty || shelf.offlineOnly)
                    Row(
                      children: [
                        ...controls,
                        if (shelf.offlineOnly) ...[
                          const Spacer(),
                          const _AvailabilityStatusButton(),
                        ],
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AvailabilityStatusButton extends StatelessWidget {
  const _AvailabilityStatusButton();

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final offline = shelf.offlineOnly;
    final label = offline ? tr('Offline-only') : tr('Online');
    final tooltip = offline ? tr('Switch to online mode') : tr('Switch to offline-only mode');
    final color = offline
        ? Theme.of(context).colorScheme.tertiary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      label: '$label · $tooltip',
      child: Tooltip(
        message: tooltip,
        child: TextButton.icon(
          key: const ValueKey('status-bar-availability'),
          style: TextButton.styleFrom(
            foregroundColor: color,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          onPressed: () {
            final next = !offline;
            unawaited(shelf.setOfflineOnly(next));
            shelf.notices.say(
              next ? tr('Offline-only mode is enabled') : tr('Online access enabled'),
            );
          },
          icon: Icon(offline ? Icons.cloud_off_outlined : Icons.cloud_done_outlined, size: 16),
          label: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
        ),
      ),
    );
  }
}

class _NoticeLine extends StatelessWidget {
  const _NoticeLine(this.notice, {required this.lines});

  final Notice notice;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), shelf = ShelfScope.read(context);
    final (icon, color) = _look(theme, notice.kind);
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          if (notice.running)
            SizedBox.square(
              dimension: 18,
              child: ListenableBuilder(
                listenable: shelf.progress,
                builder: (_, _) => CircularProgressIndicator(
                  strokeWidth: 2.5,
                  value: notice.progress!(),
                  semanticsLabel: tr('Working'),
                ),
              ),
            )
          else
            Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Tooltip(
              message: lines == 1 ? notice.text : '',
              excludeFromSemantics: true,
              child: Text(
                notice.text,
                maxLines: lines,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(color: color),
              ),
            ),
          ),
          if (notice.running && notice.onCancel != null)
            IconButton(
              tooltip: tr('Cancel'),
              icon: const Icon(Icons.close, size: 18),
              onPressed: notice.onCancel,
            )
          else if (!notice.running)
            IconButton(
              tooltip: tr('Close this message'),
              icon: const Icon(Icons.close, size: 18),
              onPressed: shelf.notices.clear,
            ),
        ],
      ),
    );
  }
}

(IconData, Color) _look(ThemeData theme, NoticeKind kind) => switch (kind) {
  NoticeKind.info => (Icons.info_outline, theme.colorScheme.onSurface),
  NoticeKind.warning => (Icons.warning_amber, theme.colorScheme.tertiary),
  NoticeKind.error => (Icons.error_outline, theme.colorScheme.tertiary),
};

class _QueueStatusButton extends StatelessWidget {
  const _QueueStatusButton();

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.of(context)?.settings.name == '/sessions') return const SizedBox.shrink();
    final sessions = ShelfScope.read(context).sessions;
    return ListenableBuilder(
      listenable: sessions,
      builder: (context, _) {
        final active = sessions.activeDownloadCount;
        final paused = sessions.hasPausedDownloads;
        if (active == 0 && !paused) return const SizedBox.shrink();
        final label = active > 0
            ? trPlural(active, '1 active download', '{0} active downloads')
            : '${tr('Download queue')} · ${tr('Paused')}';
        final icon = Icon(active > 0 ? Icons.downloading : Icons.pause_circle_outline, size: 16);
        void openQueue() => unawaited(openSessionsPage(context, initialTab: 1));
        if (MediaQuery.sizeOf(context).width < 1000 ||
            MediaQuery.textScalerOf(context).scale(14) > 18) {
          return IconButton(tooltip: label, icon: icon, onPressed: openQueue);
        }
        return TextButton.icon(icon: icon, label: Text(label), onPressed: openQueue);
      },
    );
  }
}

/// The way back to messages that have left the bar.
class _PastNotices extends StatelessWidget {
  const _PastNotices();

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr('Earlier messages'),
    icon: const Icon(Icons.history, size: 20),
    onPressed: () => showNotices(context),
  );
}

Future<void> showNotices(BuildContext context) {
  final past = ShelfScope.of(context).notices.past;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('Earlier messages')),
      content: SizedBox(
        width: 480,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final n in past)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(_look(Theme.of(context), n.kind).$1),
                title: Text(n.text, style: Theme.of(context).textTheme.bodyMedium),
              ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
    ),
  );
}
