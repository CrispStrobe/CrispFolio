import 'package:flutter/foundation.dart';
import 'package:folio_tools/folio_tools.dart' show AidKind;
import 'package:material_ui/material_ui.dart' show ThemeMode;

/// Notifies [MaterialApp] only when app-level [ThemeMode] or UI language changes.
class AppearanceNotifier extends ChangeNotifier {
  AppearanceNotifier(this._theme, this._language);

  ThemeMode _theme;
  String _language;

  ThemeMode get theme => _theme;
  String get language => _language;

  void update(ThemeMode theme, String language) {
    if (_theme == theme && _language == language) return;
    _theme = theme;
    _language = language;
    notifyListeners();
  }
}

/// Notifies widgets that depend only on the installed texts or models list.
class LibraryNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Notifies widgets that depend only on bookmarks and notes.
class MarksNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Tracks live progress ticks for background jobs via per-task [ValueNotifier]s
/// so progress updates never trigger full [Shelf] or [MaterialApp] rebuilds.
class TaskProgressNotifier extends ChangeNotifier {
  final _downloads = <String, ValueNotifier<int?>>{};
  final _models = <String, ValueNotifier<double?>>{};
  final _linking = <(String, String), ValueNotifier<double?>>{};
  final _adding = <(String, AidKind), ValueNotifier<double?>>{};
  final _translating = <String, ValueNotifier<(int, int)?>>{};
  final _preparing = <String, ValueNotifier<(int, int)?>>{};

  ValueListenable<int?> download(String id) =>
      _downloads.putIfAbsent(id, () => ValueNotifier(null));

  ValueListenable<double?> model(String id) => _models.putIfAbsent(id, () => ValueNotifier(null));

  ValueListenable<double?> linking(String source, String translation) =>
      _linking.putIfAbsent((source, translation), () => ValueNotifier(null));

  ValueListenable<double?> adding(String id, AidKind kind) =>
      _adding.putIfAbsent((id, kind), () => ValueNotifier(null));

  ValueListenable<(int, int)?> translating(String source) =>
      _translating.putIfAbsent(source, () => ValueNotifier(null));

  ValueListenable<(int, int)?> preparing(String key) =>
      _preparing.putIfAbsent(key, () => ValueNotifier(null));

  void setDownload(String id, int? bytes) {
    _downloads.putIfAbsent(id, () => ValueNotifier(null)).value = bytes;
    notifyListeners();
  }

  void setModel(String id, double? done) {
    _models.putIfAbsent(id, () => ValueNotifier(null)).value = done;
    notifyListeners();
  }

  void setLinking((String, String) key, double? done) {
    _linking.putIfAbsent(key, () => ValueNotifier(null)).value = done;
    notifyListeners();
  }

  void setAdding((String, AidKind) key, double? done) {
    _adding.putIfAbsent(key, () => ValueNotifier(null)).value = done;
    notifyListeners();
  }

  void setTranslating(String source, (int, int)? done) {
    _translating.putIfAbsent(source, () => ValueNotifier(null)).value = done;
    notifyListeners();
  }

  void setPreparing(String key, (int, int)? done) {
    _preparing.putIfAbsent(key, () => ValueNotifier(null)).value = done;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final n in _downloads.values) {
      n.dispose();
    }
    for (final n in _models.values) {
      n.dispose();
    }
    for (final n in _linking.values) {
      n.dispose();
    }
    for (final n in _adding.values) {
      n.dispose();
    }
    for (final n in _translating.values) {
      n.dispose();
    }
    for (final n in _preparing.values) {
      n.dispose();
    }
    super.dispose();
  }
}
