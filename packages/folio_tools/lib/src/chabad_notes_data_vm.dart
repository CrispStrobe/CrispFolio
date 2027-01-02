import 'chabad_notes.g.dart';

bool get chabadNotesLoaded => true;

Future<void> ensureChabadNotesLoaded() => Future<void>.value();

String? chabadNotePayload(String baseId) => chabadNoteEntries[baseId]?.$2;
