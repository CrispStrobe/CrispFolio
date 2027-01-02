import 'term_concordance.dart' show TermConcept;
import 'term_concordance_terms.dart';
import 'term_concordance_terms_extended.dart';
import 'term_concordance_terms_part3.dart';

bool get terminologyLoaded => true;

Future<void> ensureTerminologyLoaded() => Future<void>.value();

final List<TermConcept> pilotPhilosophicalTerms = List<TermConcept>.unmodifiable([
  ...pilotPhilosophicalTermsCore,
  ...pilotPhilosophicalTermsExtended,
  ...pilotPhilosophicalTermsPart3,
]);
