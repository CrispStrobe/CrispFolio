import 'term_concordance.dart' show TermConcept;
import 'term_concordance_terms.dart' deferred as terms_core_lib;
import 'term_concordance_terms_extended.dart' deferred as terms_extended_lib;
import 'term_concordance_terms_part3.dart' deferred as terms_part3_lib;

bool _loaded = false;
Future<void>? _loading;
List<TermConcept> _terms = const [];

bool get terminologyLoaded => _loaded;

/// Loads the deferred philosophical terminology registry on web builds.
/// Safe to call repeatedly; concurrent callers share one load future.
Future<void> ensureTerminologyLoaded() {
  if (_loaded) return Future<void>.value();
  return _loading ??=
      Future.wait([
        terms_core_lib.loadLibrary(),
        terms_extended_lib.loadLibrary(),
        terms_part3_lib.loadLibrary(),
      ]).then(
        (_) {
          _terms = List<TermConcept>.unmodifiable([
            ...terms_core_lib.pilotPhilosophicalTermsCore,
            ...terms_extended_lib.pilotPhilosophicalTermsExtended,
            ...terms_part3_lib.pilotPhilosophicalTermsPart3,
          ]);
          _loaded = true;
        },
        onError: (Object error, StackTrace stack) {
          _loading = null;
          Error.throwWithStackTrace(error, stack);
        },
      );
}

List<TermConcept> get pilotPhilosophicalTerms => _terms;
