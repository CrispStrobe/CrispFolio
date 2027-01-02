import 'package:folio_tools/folio_tools.dart' show Json;
import 'package:folio_tools/folio_tools.dart' deferred as catalogue;

import '../data/shelf.dart';

Future<Json> runCatalogueCommand(Shelf shelf, String name, Json arguments) async {
  await catalogue.loadLibrary();
  return catalogue.commands.firstWhere((c) => c.name == name)(shelf, arguments);
}
