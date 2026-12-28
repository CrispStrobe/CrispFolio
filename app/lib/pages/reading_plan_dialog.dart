import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../words/words.dart';

/// The plan is private, edition-local and explicitly completed by the reader.
Future<String?> showReadingPlan(BuildContext context, Shelf shelf, Pack pack) => showDialog<String>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _ReadingPlanDialog(shelf, pack),
);

class _ReadingPlanDialog extends StatefulWidget {
  const _ReadingPlanDialog(this.shelf, this.pack);
  final Shelf shelf;
  final Pack pack;

  @override
  State<_ReadingPlanDialog> createState() => _ReadingPlanDialogState();
}

class _ReadingPlanDialogState extends State<_ReadingPlanDialog> {
  late final String _fingerprint = sha256.convert(widget.pack.bytes).toString();
  ReadingProgress? _progress;
  int _requested = 30;
  bool _loading = true, _stale = false;
  String? _error;

  ReadingPlan _plan(int days) => ReadingPlan.forPack(widget.pack, days, _fingerprint);

  @override
  void initState() {
    super.initState();
    unawaited(_restore());
  }

  Future<void> _restore() async {
    try {
      final saved = await widget.shelf.readReadingProgress(widget.pack.info.id);
      if (!mounted) return;
      final days = saved?['days'];
      final progress = days is int && days > 0 && days <= 366
          ? ReadingProgress.restore(_plan(days), saved)
          : null;
      setState(() {
        _progress = progress;
        _stale = saved != null && progress == null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _start() async {
    try {
      await _save(ReadingProgress(_plan(_requested), DateTime.now()));
    } on ArgumentError {
      if (mounted) setState(() => _error = tr('This edition has ambiguous passage references.'));
    }
  }

  Future<void> _save(ReadingProgress next) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.shelf.writeReadingProgress(widget.pack.info.id, next.toJson());
      if (mounted) {
        setState(() {
          _progress = next;
          _stale = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    final days = progress?.plan.days ?? const <ReadingDay>[];
    final today = progress?.scheduledDay(DateTime.now()) ?? -1;
    return AlertDialog(
      title: Text(tr('Reading plan')),
      content: SizedBox(
        width: 520,
        height: 440,
        child: ListView(
          children: [
            Text(widget.pack.info.title),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null) Text(tr('Could not save or load reading progress: {0}', [_error])),
            if (progress == null) ...[
              if (_stale)
                Text(
                  tr(
                    'Starting a new plan replaces previous progress; changed editions cannot reuse it.',
                  ),
                ),
              Text(tr('Read the sections present in this edition, in source order.')),
              DropdownButton<int>(
                value: _requested,
                items: [
                  for (final n in [7, 14, 30, 90, 180, 365])
                    DropdownMenuItem(value: n, child: Text(tr('{0} days', [n]))),
                ],
                onChanged: _loading ? null : (n) => setState(() => _requested = n!),
              ),
              FilledButton(
                onPressed: _loading || widget.pack.passageCount == 0 ? null : _start,
                child: Text(tr('Start reading plan')),
              ),
            ] else ...[
              Text(tr('{0} of {1} reading days completed', [progress.completed, days.length])),
              LinearProgressIndicator(value: days.isEmpty ? 0 : progress.completed / days.length),
              if (today >= 0 && today < days.length && today != progress.next)
                TextButton(
                  onPressed: _loading ? null : () => Navigator.pop(context, days[today].first),
                  child: Text(tr('Today’s reading')),
                ),
              if (progress.next < days.length)
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.pop(context, days[progress.next].first),
                  child: Text(tr('Continue reading')),
                ),
              for (var i = 0; i < days.length; i++)
                Builder(
                  builder: (_) {
                    final day = days[i];
                    final completed = progress.completions[i] ?? 0;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Checkbox(
                        value: completed > 0,
                        onChanged: _loading
                            ? null
                            : (value) =>
                                  _save(value == true ? progress.mark(i) : progress.clear(i)),
                      ),
                      title: Text(
                        tr('Day {0}: {1}', [
                          i + 1,
                          day.first == day.last ? day.first : '${day.first} – ${day.last}',
                        ]),
                      ),
                      subtitle: Text(tr('{0} words · about {1} min', [day.words, day.minutes()])),
                      onTap: _loading ? null : () => Navigator.pop(context, day.first),
                      trailing: completed == 0
                          ? null
                          : IconButton(
                              tooltip: tr('Mark as read again ({0})', [completed]),
                              onPressed: _loading ? null : () => _save(progress.mark(i)),
                              icon: const Icon(Icons.replay),
                            ),
                    );
                  },
                ),
            ],
          ],
        ),
      ),
      actions: [
        if (progress != null)
          TextButton(
            onPressed: _loading
                ? null
                : () async {
                    await Clipboard.setData(
                      ClipboardData(
                        text: const JsonEncoder.withIndent(
                          '  ',
                        ).convert({'plan': progress.plan.toJson(), 'progress': progress.toJson()}),
                      ),
                    );
                    if (context.mounted)
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(tr('Reading progress copied'))));
                  },
            child: Text(tr('Copy progress')),
          ),
        if (progress != null)
          TextButton(
            onPressed: _loading
                ? null
                : () => setState(() {
                    _progress = null;
                    _stale = true;
                  }),
            child: Text(tr('New plan')),
          ),
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context),
          child: Text(tr('Close')),
        ),
      ],
    );
  }
}
