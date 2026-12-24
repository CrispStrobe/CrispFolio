import 'package:folio_core/folio_core.dart';

/// What an importer produced and what it could not interpret. Nothing is
/// dropped silently: every loss is counted here.
class ImportResult {
  ImportResult(this.pack, [Map<String, int>? warnings]) : warnings = warnings ?? {};

  final PackBuilder pack;

  /// Problem to number of occurrences.
  final Map<String, int> warnings;

  void warn(String problem, [int times = 1]) =>
      warnings.update(problem, (n) => n + times, ifAbsent: () => times);
}
