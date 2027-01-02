import 'chabad_notes.g.dart' deferred as chabad_notes_lib;

bool _loaded = false;
Future<void>? _loading;

bool get chabadNotesLoaded => _loaded;

/// Loads the deferred Chabad commentary note address tables on web builds.
Future<void> ensureChabadNotesLoaded() {
  if (_loaded) return Future<void>.value();
  return _loading ??= chabad_notes_lib.loadLibrary().then(
    (_) {
      _loaded = true;
    },
    onError: (Object error, StackTrace stack) {
      _loading = null;
      Error.throwWithStackTrace(error, stack);
    },
  );
}

String? chabadNotePayload(String baseId) =>
    _loaded ? chabad_notes_lib.chabadNoteEntries[baseId]?.$2 : null;
