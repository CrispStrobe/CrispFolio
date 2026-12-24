import 'package:flutter/foundation.dart';

enum NoticeKind { info, warning, error }

/// Something the app has to say, shown in the bar at the bottom.
class Notice {
  Notice(this.text, {this.kind = NoticeKind.info, this.progress, this.onCancel});

  final String text;
  final NoticeKind kind;

  /// How much of the work it speaks of is done, for work under way: from 0 to
  /// 1, or null if that is not known.
  final double? Function()? progress;

  /// Stops the running work, if it can be cancelled.
  final VoidCallback? onCancel;

  bool get running => progress != null;

  /// How long it stays: long enough to be read without hurry.
  Duration get stays => Duration(milliseconds: (3000 + text.length * 60).clamp(4000, 12000));
}

/// What the app has to say. Messages leave the bar after some seconds, and can
/// be read again in the list of [past] ones.
class Notices extends ChangeNotifier {
  final _running = <Notice>[];
  Notice? _latest;

  final past = <Notice>[];

  /// What the bar shows now: news first, then the work under way.
  Notice? get current => _latest ?? _running.lastOrNull;

  void say(String text, {NoticeKind kind = NoticeKind.info}) {
    _latest = Notice(text, kind: kind);
    past.insert(0, _latest!);
    if (past.length > 30) past.removeLast();
    notifyListeners();
  }

  /// Takes the news from the bar.
  void clear() {
    if (_latest == null) return;
    _latest = null;
    notifyListeners();
  }

  /// Shows [text] for as long as [work] takes.
  Future<T> during<T>(
    String text,
    Future<T> work, {
    double? Function()? progress,
    VoidCallback? onCancel,
  }) async {
    final notice = Notice(text, progress: progress ?? () => null, onCancel: onCancel);
    _running.add(notice);
    notifyListeners();
    try {
      return await work;
    } finally {
      _running.remove(notice);
      notifyListeners();
    }
  }
}
