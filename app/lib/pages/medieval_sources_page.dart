import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' as widgets;
import 'package:folio_core/folio_core.dart' show EditionGapDashboard;
import 'package:folio_import/folio_import.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../parts/common.dart';
import '../words/words.dart';

const _asset = 'assets/medieval_sources.json';
const _permissive = {
  'https://creativecommons.org/publicdomain/mark/1.0/',
  'https://creativecommons.org/publicdomain/zero/1.0/',
  'https://creativecommons.org/licenses/by/3.0/',
  'https://creativecommons.org/licenses/by/4.0/',
};
const _hosts = {
  'mdz': {'api.digitale-sammlungen.de'},
  'fragmentarium': {'fragmentarium.ms'},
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
  bool get cleared =>
      status == 'cleared' &&
      _permissive.contains(_canonical(rights)) &&
      credit.isNotEmpty &&
      _trusted(value('manifest'), hosts);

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
  if (!witness.cleared) throw const FormatException('Image rights not cleared');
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
  return manifest;
}

String _imageAddress(MedievalWitness witness, IiifCanvas canvas) {
  final scaled = canvas.imageUriForHeight(2200).toString();
  return _trusted(scaled, witness.hosts) ? scaled : canvas.image!.url;
}

Future<List<MedievalWitness>> _readRegistry() async {
  final decoded = jsonDecode(await rootBundle.loadString(_asset)) as Map<String, Object?>;
  if (decoded['version'] != 1) throw const FormatException('Unknown registry version');
  return [
    for (final row in decoded['witnesses'] as List<Object?>)
      MedievalWitness(Map<String, Object?>.from(row as Map<String, Object?>)),
  ];
}

Future<IiifManifest> _loadManifest(MedievalWitness witness) async {
  if (!witness.cleared) throw const FormatException('Image rights not cleared');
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
                    '${entry.shelfmark}\n${entry.cleared ? '${entry.count} canvases' : entry.status} '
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
        if (entry.value('id') == 'wroclaw-if724' &&
            _permissive.contains(_canonical(entry.rights)) &&
            entry.value('pdf_url').isNotEmpty)
          FilledButton.icon(
            onPressed: () => _openLink(context, entry.value('pdf_url')),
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
            _imageAddress(widget.entry, canvas),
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
