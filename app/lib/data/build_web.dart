import 'build.dart';

/// Browsers have no isolates: the page stands still while a pack is built.
Future<Built> downloadPack(String id, void Function(int bytes) onBytes) =>
    buildFromCatalogue(id, onBytes);
