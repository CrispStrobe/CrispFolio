import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart'
    show
        CorpusText,
        Work,
        commentariesFor,
        noteSourceOf,
        collections,
        corpusTexts,
        datasetEtextCollection,
        datasetReaderWorks,
        manuscriptBooks,
        manuscriptCredit,
        manuscriptReadings,
        manuscriptVerse,
        manuscriptTranscriptAddress,
        manuscriptTranscripts,
        manuscriptsAddress,
        noteOf,
        worksOf,
        worksWith,
        translatorOfPack,
        volumeContents,
        landmarkQuranCodicesFor,
        parseQuranManuscriptUri,
        quranEditionRegistry,
        quranLocalPresets,
        crossTraditionCorpusRegistry,
        parseBiblindexCsv,
        parseCorpusCoranicumTukTei,
        parseSefariaLinks;
import 'package:http/http.dart' as http;

import 'alignment_semantics.dart';
import 'aids.dart';
import 'analysis.dart';
import 'cancel.dart';
import 'commentary_map_store.dart';
import 'edition_concordance_store.dart';
import 'script_runner.dart' show FolioScriptSession;
import 'sidecar_manager.dart';
import 'standoff_alignment_remote.dart';
import 'standoff_alignment_store.dart';
import 'statistics_receipt.dart';
import 'study_job_store.dart';
import 'version.dart';
import 'columns.dart';
import 'compact_lexical_assets.dart';
import 'corpus_doc.dart';
import 'corrections.dart';
import 'crisp_nlp.dart' show editionWordSpans;
import 'lemmas.dart';
import 'lexical_structure.dart';
import 'meanings.dart';
import 'library.dart';
import 'link_models.dart';
import 'machine.dart';
import 'marks.dart';
import 'mcp.dart'
    show
        currentCancellationToken,
        isMcpPrivateHistoryAllowed,
        isMcpRequest,
        isMcpStoreMode,
        isRequestCancelled,
        reportProgress;
import 'meaning.dart';
import 'models.dart';
import 'parallel_navigation.dart' show hasBibleNotes, judaicaVerse;
import 'parallels.dart';
import 'research_semantic.dart';
import 'services.dart';
import 'translation.dart';
import 'whole_texts.dart';
import 'commands/arabic_paradigms.g.dart' deferred as arabic_paradigms_lib;
import 'commands/wordnet_ili_data.dart' deferred as wordnet_ili_lib;

part 'commands/inspect.dart';
part 'commands/reading.dart';
part 'commands/research.dart';
part 'commands/research_checks.dart';
part 'commands/research_methods.dart';
part 'commands/standoff_alignment_commands.dart';
part 'commands/study_job_commands.dart';
part 'commands/words.dart';
part 'commands/arabic_inflection.dart';
part 'commands/arabic_adverbs.dart';
part 'commands/arabic_clauses.dart';
part 'commands/arabic_demonstratives.dart';
part 'commands/arabic_quantifiers.dart';
part 'commands/classical_layer.dart';
part 'commands/munqidh_review.dart';
part 'commands/arabic_verbs.dart';
part 'commands/meaning.dart';
part 'commands/reference.dart';
part 'commands/wordnet_links.dart';
part 'commands/concordance.dart';
part 'commands/browse.dart';
part 'commands/editorial.dart';
part 'commands/text_commands.dart';
part 'commands/study_commands.dart';
part 'commands/learning_commands.dart';
part 'commands/dh_commands.dart';
part 'commands/graph_commands.dart';
part 'commands/philology_commands.dart';
part 'commands/benchmark_commands.dart';
part 'commands/reuse_budget_commands.dart';
part 'commands/commentary_map_commands.dart';
part 'commands/edition_concordance_commands.dart';
part 'commands/quran_commands.dart';
part 'commands/intertext_commands.dart';

typedef Json = Map<String, Object?>;

/// One argument of a command.
class Param {
  const Param(
    this.name,
    this.help, {
    this.type = 'string',
    this.required = false,
    this.fallback,
    this.table = false,
  });

  final String name;
  final String help;

  /// `string` or `integer`.
  final String type;
  final bool required;
  final Object? fallback;

  /// Whether the command line reads the value from a file.
  final bool table;
}

/// Something a reader can ask for. The command line, the MCP server and the
/// app all offer exactly these, so they cannot drift apart.
class Command {
  const Command(
    this.name,
    this.tool,
    this.help,
    this.params,
    this.run,
    this.show, {
    this.online = false,
    this.stores = false,
  });

  /// Name on the command line.
  final String name;

  /// Name as an MCP tool.
  final String tool;
  final String help;
  final List<Param> params;

  /// Whether it asks a server on the internet.
  final bool online;

  /// Whether it changes the library.
  final bool stores;

  final Future<Json> Function(Library library, Json arguments) run;

  /// Text form of a result, for people.
  final String Function(Json result) show;

  /// Checks [arguments], fills in defaults and runs the command.
  Future<Json> call(Library library, Json arguments) {
    final checked = <String, Object?>{};
    for (final name in arguments.keys) {
      if (!params.any((p) => p.name == name)) throw UserError('Unknown argument "$name"');
    }
    for (final p in params) {
      var value = arguments[p.name] ?? p.fallback;
      if (value == null) {
        if (p.required) throw UserError('Missing argument "${p.name}": ${p.help}');
        continue;
      }
      if (p.type == 'integer' && value is String) value = int.tryParse(value);
      if (p.type == 'integer' ? value is! int || value < 0 : value is! String) {
        throw UserError('"${p.name}" must be ${p.type == 'integer' ? 'a whole number' : 'text'}');
      }
      checked[p.name] = value;
    }
    return run(library, checked);
  }

  Json get inputSchema => {
    'type': 'object',
    'properties': {
      for (final p in params)
        p.name: {'type': p.type, 'description': p.help, 'default': ?p.fallback},
    },
    'required': [
      for (final p in params)
        if (p.required) p.name,
    ],
    'additionalProperties': false,
  };
}

const _text = Param('text', 'Id of the text, from the list of texts', required: true);
const _counted = Param(
  'numbering',
  'Whose verse numbers the reference uses: original (Hebrew and Greek), eng, lxx or vul',
  fallback: 'original',
);
const _ref = Param(
  'ref',
  'Place in the text: "Mk 1,1-8", "Mark 1" or "MRK.1.1" in the Bible, "1.35" in numbered texts',
  required: true,
);
const _withMarks = Param(
  'marks',
  'yes: also with the vowel points or accents that add-marks stored. A program chose them.',
  fallback: 'no',
);
const _withCaseEndings = Param(
  'case_endings',
  'no: leave out Arabic case and mood endings',
  fallback: 'yes',
);

const _markModelParam = Param(
  'model',
  'no: only from texts, without a model; or the id of a model, such as marks-hebrew for modern '
      'Hebrew. Use mishnah for Kaufmann readings with marks-older-hebrew-rules. '
      'Use marks-tashkeel for experimental Arabic vowel signs without confidence estimates.',
  fallback: 'yes',
);

/// Commands invoked directly by the interactive reader UI. Keeping this list
/// separate from [commands] lets web builds tree-shake CLI-only and DH
/// workbench commands into deferred chunks.
final List<Command> readerCommands = [
  _defineCommand,
  _lexiconSearchCommand,
  _lexiconSensesCommand,
  _notesCommand,
  _quoteCommand,
  _manuscriptsCommand,
  _woerterbuchCommand,
];

final List<Command> commands = [
  ..._textCommands,
  standoffAlignmentCommand,
  researchCommand,
  studyJobCommand,
  ..._studyCommands,
  ..._inspectionCommands,
  ..._learningCommands,
  ..._dhCommands,
  ..._graphCommands,
  ..._philologyCommands,
  ..._benchmarkCommands,
  ..._reuseBudgetCommands,
  ..._commentaryMapCommands,
  ..._editionConcordanceCommands,
  ..._quranCommands,
  ..._intertextCommands,
];

List<Json> _list(Json j, String key) => ((j[key] as List<Object?>?) ?? const []).cast<Json>();

/// Texts of one passage, each with those that have it.
List<String> _versionLines(List<Json> versions) => [
  for (final v in versions) ...['  ${v['text']}', '      ${(v['states'] as List).join(' ')}'],
];

/// The places that a dictionary article cites, one after the other.
String _cited(Json entry) =>
    [for (final p in _list(entry, 'places')) '${p['work']}:${p['ref']}'].join(' ');

Json _source(PackInfo info) => {
  'id': info.id,
  'title': info.title,
  'edition': ?info.edition,
  'translator': ?translatorOfPack(info),
  'licence': info.licence.id,
  'attribution': info.attribution,
};

/// What a remark says. `shown` only tells that the text itself reads so.
String _remark(Map<Object?, Object?> data) => [
  for (final MapEntry(:key, :value) in data.entries)
    if (key != noteOf && !placementKeys.contains(key)) key == 'shown' ? 'in the text' : value,
].join(' · ');
