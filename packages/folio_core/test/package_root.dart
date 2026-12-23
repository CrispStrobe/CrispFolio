import 'dart:io';
import 'dart:isolate';

/// The directory of this package, wherever the test is started from.
Future<Directory> packageRoot() async {
  final uri = await Isolate.resolvePackageUri(Uri.parse('package:folio_core/folio_core.dart'));
  return Directory.fromUri(uri!.resolve('../'));
}
