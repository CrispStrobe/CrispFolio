import 'latin_tables_vm.dart' if (dart.library.js_interop) 'latin_tables_web.dart' as latin_tables;

/// Whether the Latin morphology, name, analogy, and WORDS tables are loaded.
/// Always `true` on native/VM targets; becomes `true` on web once
/// [ensureLatinMorphologyLoaded] completes.
bool get latinMorphologyLoaded => latin_tables.latinMorphologyLoaded;

/// Ensures the deferred Latin morphology tables are loaded (no-op on VM).
Future<void> ensureLatinMorphologyLoaded() => latin_tables.ensureLatinMorphologyLoaded();

/// Runs portable Latin morphological analysis and returns its JSON document.
Map<String, Object?> analyzeLatinJson(String text) => latin_tables.sharedAnalyzeLatinJson(text);
