import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'library.dart';

/// Formats a user can import, with their names.
const importFormats = {
  'tei': 'TEI XML',
  'tustep': 'TUSTEP export',
  'openiti': 'OpenITI mARkdown',
  'text': 'Plain text',
};

/// Imports a user's own text. [entities] is a table of character entities,
/// [codes] a table of further TUSTEP codes, both as file contents.
ImportResult importText(
  String format,
  String source,
  PackInfo info, {
  String? entities,
  String? codes,
}) {
  final characters = entities == null
      ? const <String, String>{}
      : parseEntities(entities, hexWithoutX: true);
  final result = switch (format) {
    'tei' => importTei(source, info, entities: characters),
    'tustep' => importTustep(
      source,
      info,
      entities: characters,
      codes: codes == null ? const TustepCodes() : TustepCodes.parse(codes),
    ),
    'openiti' => importOpenIti(source, info),
    'text' => importPlain(source, info),
    _ => throw UserError('Unknown format "$format"'),
  };
  if (result.pack.tokenCount == 0) throw UserError('No text found in this file');
  return result;
}

/// The format a file most likely has. TUSTEP exports of XML look like TEI and
/// are told apart by their codes.
String guessFormat(String source) {
  if (source.startsWith('######OpenITI#')) return 'openiti';
  final tustep = RegExp(r'%[/\\:<>]\p{L}|#[a-z/]{1,2}[+-]', unicode: true).hasMatch(source);
  if (tustep) return 'tustep';
  return RegExp(r'<TEI[\s>.]|<text[\s>]').hasMatch(source) ? 'tei' : 'text';
}
