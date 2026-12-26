import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' as widgets;
import 'package:folio_core/folio_core.dart' show EditionGapDashboard, Licence, PackInfo;
import 'package:folio_import/folio_import.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../parts/common.dart';
import '../words/words.dart';

const _asset = 'assets/medieval_sources.json';
const _historicalAsset = 'assets/historical_arabic_judaica_facsimiles.json';
const _historicalBase =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    'd11db1a9ffda71abe68f26daa5afb88e03022364';
const _permissive = {
  'https://creativecommons.org/publicdomain/mark/1.0/',
  'https://creativecommons.org/publicdomain/zero/1.0/',
  'https://creativecommons.org/licenses/by/3.0/',
  'https://creativecommons.org/licenses/by/4.0/',
};
const _hosts = {
  'mdz': {'api.digitale-sammlungen.de'},
  'fragmentarium': {'fragmentarium.ms'},
  'fragmentarium-leuven': {'fragmentarium.ms', 'lib.is'},
  'fragmentarium-ghent': {'fragmentarium.ms', 'adore.ugent.be'},
  'fragmentarium-leipzig': {'fragmentarium.ms', 'iiif.ub.uni-leipzig.de'},
};

String _canonical(Object? value) {
  if (value is! String) return '';
  final url = value.trim().replaceFirst(RegExp(r'^http://'), 'https://');
  return url.endsWith('/') ? url : '$url/';
}

bool _trusted(String url, Set<String> hosts) {
  final uri = Uri.tryParse(url);
  return uri != null &&
      uri.scheme == 'https' &&
      hosts.contains(uri.host) &&
      uri.userInfo.isEmpty &&
      (!uri.hasPort || uri.port == 443) &&
      !uri.hasFragment;
}

bool _hasOnlyPermissiveRights(Object? node) {
  if (node is List<Object?>) return node.every(_hasOnlyPermissiveRights);
  if (node is! Map<Object?, Object?>) return true;
  for (final entry in node.entries) {
    if (entry.key == 'rights' || entry.key == 'license') {
      final values = entry.value is List<Object?> ? entry.value as List<Object?> : [entry.value];
      if (values.isEmpty || !values.every((v) => _permissive.contains(_canonical(v)))) {
        return false;
      }
    } else if (!const {
      'metadata',
      'description',
      'requiredStatement',
      '@context',
    }.contains(entry.key)) {
      if (!_hasOnlyPermissiveRights(entry.value)) return false;
    }
  }
  return true;
}

/// Independently curated source facts, not an imported proprietary catalogue.
class MedievalWitness {
  const MedievalWitness(this.data);

  final Map<String, Object?> data;

  String value(String key) => data[key]?.toString() ?? '';
  String get title => value('title');
  String get author => value('author');
  String get shelfmark => value('shelfmark');
  String get source => value('source');
  String get status => value('status');
  String get rights => value('image_rights');
  String get credit => value('credit');
  int get count => data['canvases'] as int? ?? 0;
  int get openingIndex {
    final scan = data['opening_scan'];
    return scan is int && scan >= 1 && scan <= count ? scan - 1 : 0;
  }

  /// Labels are reviewed individually. No assumption of continuous foliation.
  Map<int, String> get landmarks {
    final raw = data['landmarks'];
    if (raw is! Map<Object?, Object?>) return const {};
    final result = <int, String>{};
    for (final entry in raw.entries) {
      final scan = int.tryParse('${entry.key}');
      final label = entry.value;
      if (scan != null &&
          scan >= 1 &&
          scan <= count &&
          label is String &&
          label.trim().isNotEmpty) {
        result[scan - 1] = label.trim();
      }
    }
    return result;
  }

  Set<String> get hosts => _hosts[value('provider')] ?? const {};
  // The PDF has no IIIF manifest. Restrict its exception to the reviewed
  // shelfmark, document, rights record and page, even for malformed assets.
  bool get clearedPdf =>
      status == 'cleared' &&
      value('id') == 'wroclaw-if724' &&
      value('provider') == 'wroclaw' &&
      shelfmark == 'Wrocław I F 724' &&
      source == 'https://bibliotekacyfrowa.pl/dlibra/publication/32901/' &&
      value('rights_evidence') == source &&
      credit.isNotEmpty &&
      rights == 'https://creativecommons.org/publicdomain/mark/1.0/' &&
      value('pdf_url') == 'https://bibliotekacyfrowa.pl/Content/41059/PDF/document.pdf#page=166' &&
      value('pdf_sha256') == 'd89a662719ec895d5e5f54aae4c3faf079e5eb0c681b2c4f5e2521a4aa2d83e4' &&
      data['pdf_pages'] == 203;

  String? get historicalPdf {
    final path = value('historical_path');
    if (status != 'cleared' ||
        value('provider') != 'historical-arabic-judaica' ||
        _canonical(rights) != 'https://creativecommons.org/publicdomain/mark/1.0/' ||
        credit.isEmpty ||
        !_trusted(source, const {'archive.org'}) ||
        !_trusted(value('rights_evidence'), const {'archive.org', 'commons.wikimedia.org'}) ||
        !RegExp(r'^authors/[a-z0-9-]+/works/[a-z0-9-]+/[a-z0-9_-]+/[a-z]+-facsimile\.pdf$')
            .hasMatch(path) ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(value('pdf_sha256'))) {
      return null;
    }
    return '$_historicalBase/$path';
  }

  bool get cleared => clearedPdf || historicalPdf != null || clearedIiif;
  bool get clearedIiif =>
      status == 'cleared' &&
      _permissive.contains(_canonical(rights)) &&
      credit.isNotEmpty &&
      _trusted(value('manifest'), hosts);

  /// Only complete, verified mirrors. The reader counts from zero, HF from one.
  String? archivedScan(int index) {
    const root =
        'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
        'a226bbe0dd6cb4215cdf35989ea9992793315c08/digitizations';
    if (clearedPdf && index == 0) return '$root/wroclaw/if724/document.pdf#page=166';
    // Bind scan numbers to the exact reviewed manifest, even when a
    // replacement has the same number of canvases.
    const snapshots = {
      'f-lv10': (2, 'f109d970ff5545b5191b87ad0c539632d8ea658ebe867e61b63f5a47641a9f22'),
      'f-wpad': (6, '0923c87a9ca8b27d63b141233fa7d1341c178f1c8b24ec1e16e8f11c4a248451'),
      'bsb00106067': (433, '4600207f4333245dc77836e0aa46b9cb310094f23ce0ce1a545d34d8d96844e1'),
      'bsb00083909': (217, '6f83f08178a6967928c858d08b1d9df472c586a70dcbc38070b8e3825210b4cd'),
      'bsb00140532': (400, 'c59f176b4da58bae894a7d465f15e501a73e80b706aaf0d3ab457ddfcd5b8fd2'),
      'ald-fragment': (3, 'b081bdca9cb7b82380455fa35b021a19e4b6287f0270140d8098fa43d8cf44f3'),
      'f-u0ji': (2, 'cb012f659579d4b0da528a9c45e39c81caa07a15ba2168a31cf500179ab6d14e'),
      'f-jdwh': (4, '43d654faee926ced2f06a43f22bdbf32b73ed2a2ae0b1cca147521cbf409ad0f'),
      'f-boxn': (5, '9595a2cffa0f3787dd1bd1d4941e0d48629752412a48b0b7e0b2ee9f985ab313'),
      'f-ylvg': (2, '22031802570bd6964b0b0ccb7ce4b3f3fbc634259d56429562b303e92a06885e'),
      'f-4gqc': (2, '0191684176ed8d6dd82f7c3033e4046299f8fd254aca6fcfd7c74ffdc02b219d'),
      'f-fdre': (2, '75cd0c2e60d86d7e7459c676bef29fefecc3cf8ed5e4f3f88e7aa85c71ca82b2'),
      'f-7odh': (4, '7ae57a8cfa4d22e727ef679bbfdf1a3259383b420a26cd3eb3ca79d231c8e9d3'),
      'f-r4bb': (2, '2783188c86ace7d99d2b750169d59e84a92dbf08f36cc049b9537c82d92325b5'),
      'bsb00126898': (294, '11df8a699492c796626426015e7241d8c5c5c99652cac5d53ef3a650bc6e46de'),
    };
    final id = value('id');
    final snapshot = snapshots[id];
    if (snapshot == null ||
        !clearedIiif ||
        index < 0 ||
        index >= count ||
        snapshot != (count, value('manifest_sha256'))) {
      return null;
    }
    const pd = 'https://creativecommons.org/publicdomain/mark/1.0/';
    const by = 'https://creativecommons.org/licenses/by/4.0/';
    if (rights != (id == 'f-boxn' ? by : pd)) return null;
    final scan = (index + 1).toString().padLeft(5, '0');
    if (id.startsWith('bsb')) {
      if (value('provider') != 'mdz' ||
          value('manifest') !=
              'https://api.digitale-sammlungen.de/iiif/presentation/v2/$id/manifest') {
        return null;
      }
      return '$root/mdz/$id/$scan.jpg';
    }
    final folder = id == 'ald-fragment' ? 'f-7nce' : id;
    final fragment = 'F${folder.substring(1)}';
    final provider = switch (id) {
      'f-lv10' => 'fragmentarium-leuven',
      'f-wpad' => 'fragmentarium-ghent',
      _ => 'fragmentarium',
    };
    if (value('provider') != provider ||
        value('manifest') != 'https://fragmentarium.ms/metadata/iiif/$fragment/manifest.json' ||
        source != 'https://fragmentarium.ms/overview/$fragment' ||
        (id == 'f-boxn' && credit != 'Fragmentarium; Toruń Ob.6.II.4682')) {
      return null;
    }
    return '$root/fragmentarium/$folder/$scan.jpg';
  }

  // The legacy Ghent painting URLs return 404. Leuven reports zero
  // dimensions. Use verified originals only at the reviewed canvas positions.
  bool get usesArchive => const {'f-lv10', 'f-wpad'}.contains(value('id'));

  String? archiveForCanvas(int index, String canvasId) {
    final ids = data['archive_canvases'];
    if (!usesArchive ||
        ids is! List<Object?> ||
        ids.length != count ||
        index < 0 ||
        index >= count ||
        ids[index] != canvasId) {
      return null;
    }
    return archivedScan(index);
  }

  bool matches(String query) {
    final text =
        '$author $title $shelfmark ${value('group')} ${value('note')} '
        '${value('id')} ${value('kind')} ${landmarks.values.join(' ')}';
    return query.toLowerCase().split(RegExp(r'\s+')).every(text.toLowerCase().contains);
  }
}

/// Validate rights and the original image origin before exposing a remote scan.
/// A permissive metadata licence never substitutes for the image licence.
IiifManifest checkedMedievalManifest(MedievalWitness witness, String json) {
  if (!witness.clearedIiif) throw const FormatException('Image rights not cleared');
  final decoded = jsonDecode(json);
  if (decoded is! Map<String, Object?> ||
      (decoded['id'] ?? decoded['@id']) != witness.value('manifest') ||
      !_hasOnlyPermissiveRights(decoded) ||
      _canonical(decoded['rights'] ?? decoded['license']) != _canonical(witness.rights)) {
    throw const FormatException('Manifest rights or identity changed');
  }
  if (decoded['sequences'] case final List<Object?> sequences when sequences.length != 1) {
    throw const FormatException('Multiple sequences require review');
  }
  final manifest = parseIiifManifest(json);
  final ids = <String>{};
  if (manifest.canvases.length != witness.count ||
      manifest.canvases.any(
        (c) => c.id.isEmpty || !ids.add(c.id) || !_trusted(c.image?.url ?? '', witness.hosts),
      )) {
    throw const FormatException('Manifest canvases or image origins changed');
  }
  if (witness.usesArchive) {
    for (final (index, canvas) in manifest.canvases.indexed) {
      if (witness.archiveForCanvas(index, canvas.id) == null) {
        throw const FormatException('Archive canvas identity or order changed');
      }
    }
  }
  return manifest;
}

String _imageAddress(MedievalWitness witness, IiifCanvas canvas, int index) {
  if (witness.usesArchive) return witness.archiveForCanvas(index, canvas.id)!;
  final scaled = canvas.imageUriForHeight(2200).toString();
  return _trusted(scaled, witness.hosts) ? scaled : canvas.image!.url;
}

/// Each view represents one work in a witness. Counts in the edition
/// dashboard continue to use the physical records, not these entry points.
class MedievalReading {
  MedievalReading(this.info, this.witness);

  final PackInfo info;
  final MedievalWitness witness;

  static Iterable<MedievalReading> fromWitness(MedievalWitness witness) sync* {
    if (!witness.cleared) return;
    final licence = switch (_canonical(witness.rights)) {
      'https://creativecommons.org/publicdomain/mark/1.0/' => 'LicenseRef-Public-Domain',
      'https://creativecommons.org/licenses/by/4.0/' => 'CC-BY-4.0',
      _ => null,
    };
    final readings = witness.data['readings'];
    if (licence == null || readings is! List<Object?>) return;
    for (final item in readings) {
      if (item is! Map<String, Object?>) continue;
      final title = item['title'], language = item['language'], scan = item['scan'];
      if (title is! String || title.isEmpty || language is! String || language.isEmpty) continue;
      if (scan != null && (scan is! int || !witness.landmarks.containsKey(scan - 1))) continue;
      final view = scan == null
          ? witness
          : MedievalWitness({...witness.data, 'opening_scan': scan});
      yield MedievalReading(
        PackInfo(
          id: 'facsimile.${witness.value('id')}.${view.openingIndex + 1}',
          title: title,
          author: item['author'] as String? ?? witness.author,
          language: language,
          edition: [witness.shelfmark, ?item['scope'] as String?].join(' · '),
          source: witness.source,
          attribution: witness.credit,
          licence: Licence.parse(licence),
        ),
        view,
      );
    }
  }

  /// A line that opens the pages. If it stands [alone], it also names the work.
  Widget tile({bool alone = false}) => Builder(
    builder: (context) => ListTile(
      contentPadding: alone ? EdgeInsets.zero : null,
      title: Text(alone ? info.title : tr('Open facsimile')),
      subtitle: Text(
        [
          if (alone) ?info.author,
          '${info.edition} · ${info.licence.name}',
          if (alone) tr('Open facsimile'),
        ].join('\n'),
      ),
      onTap: () => open(context),
    ),
  );

  void open(BuildContext context) => unawaited(
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => _WitnessPage(entry: witness))),
  );
}

Future<List<MedievalReading>> medievalReadings() async => [
  for (final witness in await _readRegistry()) ...MedievalReading.fromWitness(witness),
];

// Reuse the resolved JSON across page openings without retaining an async
// operation or sharing mutable witness maps between readers.
String? _registryText;
String? _historicalRegistryText;

Future<List<MedievalWitness>> _readRegistry() async {
  final raw = _registryText ??= await rootBundle.loadString(_asset, cache: false);
  final historical = _historicalRegistryText ??= await rootBundle.loadString(
    _historicalAsset,
    cache: false,
  );
  final decoded = jsonDecode(raw) as Map<String, Object?>;
  if (decoded['version'] != 1) throw const FormatException('Unknown registry version');
  return [
    for (final row in decoded['witnesses'] as List<Object?>)
      MedievalWitness(Map<String, Object?>.from(row as Map<String, Object?>)),
    for (final row in (jsonDecode(historical) as List<Object?>).cast<Map<String, Object?>>())
      MedievalWitness({
        'id': row['source'],
        'author': row['author_name'],
        'title': row['work_title'],
        'shelfmark': row['identifier'],
        'group': 'Historical Arabic and Judaica',
        'kind': 'PDF facsimile',
        'source': row['source_url'],
        'provider': 'historical-arabic-judaica',
        'credit': row['credit'],
        'note': row['notes'],
        'editorial_status': 'PDF facsimile',
        'status': 'cleared',
        'rights_evidence': row['rights_evidence'],
        'image_rights': row['rights_uri'],
        'historical_path': row['path'],
        'pdf_sha256': row['sha256'],
        'readings': [
          {
            'title': row['work_title'],
            'language': row['language'],
            'scope': '${row['year']} · PDF',
          },
        ],
      }),
  ];
}

Future<IiifManifest> _loadManifest(MedievalWitness witness) async {
  if (!witness.clearedIiif) throw const FormatException('Image rights not cleared');
  final client = http.Client();
  try {
    final request = http.Request('GET', Uri.parse(witness.value('manifest')))
      ..followRedirects = false;
    final response = await client.send(request).timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) throw FormatException('HTTP ${response.statusCode}');
    final bytes = <int>[];
    await for (final chunk in response.stream.timeout(const Duration(seconds: 30))) {
      if (bytes.length + chunk.length > 16000000) {
        throw const FormatException('Manifest too large');
      }
      bytes.addAll(chunk);
    }
    return checkedMedievalManifest(witness, utf8.decode(bytes));
  } finally {
    client.close();
  }
}

Future<void> _openLink(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https') return;
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Cannot open link'))));
  }
}

class MedievalSourcesTile extends StatelessWidget {
  const MedievalSourcesTile({super.key});

  @override
  Widget build(BuildContext context) {
    // It is const, and speaks another language when the app does.
    FolioWords.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.auto_stories_outlined),
      title: Text(tr('Medieval manuscripts and early prints')),
      subtitle: Text(tr('Sentences commentaries, Eckhart, Cusanus and mystical theology')),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const MedievalSourcesPage())),
    );
  }
}

class MedievalSourcesPage extends StatefulWidget {
  const MedievalSourcesPage({super.key});

  @override
  State<MedievalSourcesPage> createState() => _MedievalSourcesPageState();
}

class _MedievalSourcesPageState extends State<MedievalSourcesPage> {
  late final _entries = _readRegistry();
  String _query = '';
  bool _onlyCleared = true;

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    return PageFrame(
      title: tr('Medieval manuscripts and early prints'),
      children: [
        TextField(
          decoration: InputDecoration(labelText: tr('Search authors, works or shelfmarks')),
          onChanged: (value) => setState(() => _query = value),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr('Only rights-cleared digitised witnesses')),
          value: _onlyCleared,
          onChanged: (value) => setState(() => _onlyCleared = value),
        ),
        Later(_entries, (entries) {
          final gap = EditionGapDashboard.fromCuratedRecords([for (final e in entries) e.data]);
          final shown = entries.where((e) => (!_onlyCleared || e.cleared) && e.matches(_query));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  '{0} works · {1} witnesses ({2} cleared, {3} pending, {4} restricted) · {5} canvases',
                  [
                    '${gap.workCount}',
                    '${gap.witnessCount}',
                    '${gap.clearedWitnessCount}',
                    '${gap.pendingWitnessCount}',
                    '${gap.restrictedWitnessCount}',
                    '${gap.totalCanvases}',
                  ],
                ),
              ),
              Text(tr('Source records: {0}', ['${shown.length}'])),
              for (final entry in shown)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${entry.author}: ${entry.title}'),
                  subtitle: Text(
                    '${entry.shelfmark}\n${entry.clearedPdf || entry.historicalPdf != null
                        ? 'PDF'
                        : entry.cleared
                        ? '${entry.count} canvases'
                        : entry.status} '
                    '· ${entry.value('group')}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => _WitnessPage(entry: entry))),
                ),
            ],
          );
        }, explain: (error) => '$error'),
      ],
    );
  }
}

class _WitnessPage extends StatelessWidget {
  const _WitnessPage({required this.entry});

  final MedievalWitness entry;

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    return PageFrame(
      title: entry.title,
      children: [
        Text(entry.author, style: Theme.of(context).textTheme.titleLarge),
        SelectableText(entry.shelfmark),
        Text(entry.value('note')),
        Text('${tr('Edition status')}: ${entry.value('editorial_status')}'),
        if (entry.data['relation'] case final Map<String, Object?> relation) ...[
          Text('${relation['target']}: ${relation['note']}'),
          if (relation['evidence'] case final String evidence)
            TextButton(
              onPressed: () => _openLink(context, evidence),
              child: Text(tr('Source relationship evidence')),
            ),
        ],
        Credit(entry.credit),
        SelectableText(entry.rights.isEmpty ? tr('Image rights unverified') : entry.rights),
        TextButton(
          onPressed: () => _openLink(context, entry.source),
          child: Text(tr('Open source record')),
        ),
        if (entry.value('rights_evidence').isNotEmpty)
          TextButton(
            onPressed: () => _openLink(context, entry.value('rights_evidence')),
            child: Text(tr('Rights evidence')),
          ),
        if ((entry.historicalPdf ?? (entry.clearedPdf ? entry.value('pdf_url') : null))
            case final pdf?)
          FilledButton.icon(
            onPressed: () => _openLink(context, pdf),
            icon: const Icon(Icons.auto_stories_outlined),
            label: Text(tr('Open facsimile')),
          )
        else if (entry.cleared)
          FilledButton.icon(
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => _FacsimilePage(entry: entry))),
            icon: const Icon(Icons.auto_stories_outlined),
            label: Text(tr('Open facsimile')),
          )
        else
          Message(tr('Discovery only. Image download and redistribution are not cleared.')),
        if (entry.archivedScan(entry.openingIndex) case final url?)
          TextButton(
            onPressed: () => _openLink(context, url),
            child: Text(
              entry.clearedPdf
                  ? 'Hugging Face · PDF · 294 MB'
                  : 'Hugging Face · JPEG · ${entry.openingIndex + 1}',
            ),
          ),
      ],
    );
  }
}

class _FacsimilePage extends StatefulWidget {
  const _FacsimilePage({required this.entry});

  final MedievalWitness entry;

  @override
  State<_FacsimilePage> createState() => _FacsimilePageState();
}

class _FacsimilePageState extends State<_FacsimilePage> {
  late final _manifest = _loadManifest(widget.entry);
  late int _index = widget.entry.openingIndex;
  int? _preview;
  bool _boost = false;

  // Anchor white at 255 so faint microfilm strokes darken. Display only.
  static const _contrast = ui.ColorFilter.matrix(<double>[
    3,
    0,
    0,
    0,
    -510,
    0,
    3,
    0,
    0,
    -510,
    0,
    0,
    3,
    0,
    -510,
    0,
    0,
    0,
    1,
    0,
  ]);

  void _go(int index) => setState(() {
    _preview = null;
    _index = index;
  });

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    return PageFrame(
      title: widget.entry.shelfmark,
      children: [
        Later(_manifest, (manifest) {
          final canvas = manifest.canvases[_index];
          final image = Image.network(
            _imageAddress(widget.entry, canvas, _index),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Message('$error'),
          );
          return Column(
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  for (final mark in widget.entry.landmarks.entries)
                    TextButton(
                      onPressed: mark.key == _index ? null : () => _go(mark.key),
                      child: Text(mark.value),
                    ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: tr('Previous page'),
                    onPressed: _index == 0 ? null : () => _go(_index - 1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Flexible(
                    child: Text('${canvas.label} · ${_index + 1}/${manifest.canvases.length}'),
                  ),
                  IconButton(
                    tooltip: tr('Next page'),
                    onPressed: _index + 1 == manifest.canvases.length
                        ? null
                        : () => _go(_index + 1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              if (manifest.canvases.length > 1)
                Slider(
                  value: (_preview ?? _index).toDouble(),
                  label: '${(_preview ?? _index) + 1}',
                  max: (manifest.canvases.length - 1).toDouble(),
                  divisions: manifest.canvases.length - 1,
                  // Avoid downloading every intervening canvas during a drag.
                  onChanged: (value) => setState(() => _preview = value.round()),
                  onChangeEnd: (value) => _go(value.round()),
                ),
              SizedBox(
                height: 520,
                child: InteractiveViewer(
                  key: ValueKey(canvas.id),
                  minScale: 1,
                  maxScale: 6,
                  child: _boost
                      ? widgets.ColorFiltered(colorFilter: _contrast, child: image)
                      : image,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr('Darken faint ink')),
                value: _boost,
                onChanged: (value) => setState(() => _boost = value),
              ),
              SelectableText(canvas.id),
              if (widget.entry.archivedScan(_index) case final url?)
                TextButton(
                  onPressed: () => _openLink(context, url),
                  child: Text('Hugging Face · JPEG · ${_index + 1}'),
                ),
              Credit('${widget.entry.credit}\n${manifest.rights}'),
              TextButton(
                onPressed: () => _openLink(context, widget.entry.source),
                child: Text(tr('Open source record')),
              ),
            ],
          );
        }, explain: (error) => '${tr('Could not open facsimile')}: $error'),
      ],
    );
  }
}
