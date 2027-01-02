import 'package:folio_tools/folio_tools.dart' show Json, commands;

import '../data/shelf.dart';

// Native builds already contain the command table. Waiting for a deferred
// library here also leaves widget tests waiting on real isolate events.
Future<Json> runCatalogueCommand(Shelf shelf, String name, Json arguments) =>
    commands.firstWhere((c) => c.name == name)(shelf, arguments);
