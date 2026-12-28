/// Prints the model catalogue used by the app without loading any weights.
/// Run from the repository root with `dart run tool/model_inventory.dart`.
library;

import 'dart:convert';

import '../app/lib/data/model_catalogue.dart';

void main() {
  const encoder = JsonEncoder.withIndent('  ');
  print(
    encoder.convert({
      'schemaVersion': 1,
      'models': [for (final entry in modelCatalogue) entry.toJson()],
    }),
  );
}
