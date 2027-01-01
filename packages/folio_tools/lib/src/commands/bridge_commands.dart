part of '../commands.dart';

const _bridgeCommands = <Command>[_methodsAppendixCommand, _bridgeClientCommand];

const _methodsAppendixCommand = Command(
  'methods-appendix',
  'export_methods_appendix',
  'Generates a Zenodo-ready reproducible Methods Appendix (pack SHA-256 checksums, '
      'SPDX licences, attributions, optional .folio analysis script, parameter recipes, '
      'CSV tables, CITATION.cff, and manifest.json) (DH-43).',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', fallback: 'all'),
    Param(
      'title',
      'Appendix title for METHODS_APPENDIX.md and CITATION.cff',
      fallback: 'CrispFolio Reproducible Methods Appendix',
    ),
    Param('script', 'Optional reproducible .folio workbench script to embed in analysis.folio'),
    Param('author', 'Optional comma-separated author names for CITATION.cff'),
    Param(
      'include_dfm',
      'yes: attach a document-feature matrix CSV (tables/dfm.csv) for included texts',
      fallback: 'no',
    ),
    Param('format', 'Primary output field: markdown, json, cff, or bundle', fallback: 'markdown'),
  ],
  _methodsAppendix,
  _showMethodsAppendix,
);

Future<Json> _methodsAppendix(Library library, Json a) async {
  final packs = await _resolveTextPacks(library, a['text'] as String);
  final title = (a['title'] as String).trim();
  final script = (a['script'] as String?)?.trim() ?? '';
  final authorRaw = (a['author'] as String?) ?? '';
  final authors = [
    for (final s in authorRaw.split(','))
      if (s.trim().isNotEmpty) s.trim(),
  ];
  final includeDfm = (a['include_dfm'] as String).trim().toLowerCase() == 'yes';
  final fmt = (a['format'] as String).trim().toLowerCase();
  if (!const {'markdown', 'json', 'cff', 'bundle'}.contains(fmt)) {
    throw UserError('Unknown format "${a['format']}": use markdown, json, cff, or bundle');
  }

  final tables = <String, String>{};
  final recipes = <String, Object?>{'text': a['text'], 'include_dfm': includeDfm};
  if (includeDfm && packs.isNotEmpty) {
    final dfm = buildDocumentFeatureMatrix(packs, maxFeatures: 200);
    tables['dfm.csv'] = dfm.toCsv();
    tables['docvars.csv'] = dfm.toDocvarsCsv();
  }

  final appendix = buildMethodsAppendix(
    title: title.isEmpty ? 'CrispFolio Reproducible Methods Appendix' : title,
    packs: packs,
    folioVersion: folioVersion,
    script: script,
    recipes: recipes,
    tables: tables,
    authors: authors,
  );

  final output = switch (fmt) {
    'markdown' => appendix.toMarkdown(),
    'cff' => appendix.toCitationCff(),
    'json' => appendix.toManifestJson(),
    'bundle' => appendix.toMarkdown(),
    _ => appendix.toMarkdown(),
  };

  return {
    'title': appendix.title,
    'format': fmt,
    'folio_version': appendix.folioVersion,
    'pack_count': appendix.packs.length,
    'licences': appendix.licences,
    'provisional_ocr_share': double.parse(appendix.provisionalOcrShare.toStringAsFixed(4)),
    'manifest': appendix.toManifest(),
    'citation_cff': appendix.toCitationCff(),
    'files': appendix.toBundleFiles(),
    'output': output,
  };
}

String _showMethodsAppendix(Json r) => r['output'] as String? ?? '';

const _bridgeClientCommand = Command(
  'bridge-client',
  'data_bridge_client',
  'Generates a thin R (folio_bridge.R) or Python (folio_bridge.py) helper module '
      'for connecting to the local-only `folio serve-data` loopback data bridge (DH-43).',
  [
    Param('lang', 'Client language: r or python', fallback: 'python'),
    Param('url', 'Loopback bridge URL', fallback: 'http://127.0.0.1:8787'),
    Param('token', 'Optional bearer token printed by `folio serve-data`'),
  ],
  _bridgeClient,
  _showBridgeClient,
);

Future<Json> _bridgeClient(Library library, Json a) async {
  final lang = (a['lang'] as String).trim().toLowerCase();
  final url = (a['url'] as String).trim();
  final token = (a['token'] as String?)?.trim();
  final (filename, code) = switch (lang) {
    'r' => ('folio_bridge.R', generateRBridgeModule(baseUrl: url, token: token)),
    'python' || 'py' => ('folio_bridge.py', generatePythonBridgeModule(baseUrl: url, token: token)),
    _ => throw UserError('Unknown lang "${a['lang']}": use r or python'),
  };
  return {'lang': lang == 'py' ? 'python' : lang, 'filename': filename, 'output': code};
}

String _showBridgeClient(Json r) => r['output'] as String? ?? '';
