import 'dart:convert';

import 'package:folio_core/folio_core.dart';

/// Adds the structured lexical record beside a dictionary article's tokens.
/// The raw article remains the source of truth and older readers ignore it.
void addLexicalAnnotation(
  PackBuilder pack, {
  required int start,
  required String ref,
  required String headword,
  String? partOfSpeech,
  List<LexicalSenseRecord> senses = const [],
  List<LexicalFormRecord> forms = const [],
  List<String> notes = const [],
  String structure = 'explicit',
  bool provisional = false,
}) {
  if (senses.isEmpty && forms.isEmpty) return;
  final record = LexicalEntryRecord(
    id: ref,
    headword: headword,
    language: pack.info.language,
    partOfSpeech: partOfSpeech,
    senses: senses,
    forms: forms,
    notes: notes,
    structure: structure,
    provisional: provisional,
  );
  pack.annotations.add(
    Annotation('lexical', start, pack.tokenCount, {'json': jsonEncode(record.toJson())}),
  );
}
