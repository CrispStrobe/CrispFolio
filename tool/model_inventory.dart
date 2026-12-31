/// Prints the model catalogue used by the app without loading any weights.
/// Run from the repository root with `dart run tool/model_inventory.dart`.
library;

import 'dart:convert';

// Root CLI reads the Flutter app's pure-Dart catalogue without a Flutter dep.
// ignore: avoid_relative_lib_imports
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
